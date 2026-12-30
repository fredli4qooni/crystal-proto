param(
    [string]$MlEngineDir = "",
    [string]$GatewayDir = ""
)

$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
$WorkspaceParent = Split-Path -Parent $RepoRoot

if ([string]::IsNullOrWhiteSpace($MlEngineDir)) {
    $MlEngineDir = Join-Path $WorkspaceParent "crystal-ml-engine"
}
if ([string]::IsNullOrWhiteSpace($GatewayDir)) {
    $GatewayDir = Join-Path $WorkspaceParent "crystal-gateway"
}

$ProtoDir = Join-Path $RepoRoot "proto"
$PyOutDir = Join-Path $MlEngineDir "src\crystal_ml\grpc_gen"
$GoOutDir = Join-Path $GatewayDir "gen\creditriskpb"

if (-not (Test-Path $MlEngineDir)) {
    throw "Direktori repo crystal-ml-engine tidak ditemukan: $MlEngineDir"
}
if (-not (Test-Path $GatewayDir)) {
    throw "Direktori repo crystal-gateway tidak ditemukan: $GatewayDir"
}

New-Item -ItemType Directory -Force -Path $PyOutDir | Out-Null
New-Item -ItemType Directory -Force -Path $GoOutDir | Out-Null

$GoPath = (go env GOPATH).Trim()
$GoBin = Join-Path $GoPath "bin"
if (Test-Path $GoBin) {
    $env:PATH = "$GoBin;$env:PATH"
}

foreach ($Plugin in @("protoc-gen-go.exe", "protoc-gen-go-grpc.exe")) {
    if (-not (Get-Command $Plugin -ErrorAction SilentlyContinue)) {
        throw "Plugin $Plugin tidak ditemukan di PATH ($GoBin). Jalankan go install terlebih dahulu."
    }
}

Push-Location $MlEngineDir
try {
    uv run python -m grpc_tools.protoc `
        "-I$ProtoDir" `
        "--python_out=$PyOutDir" `
        "--grpc_python_out=$PyOutDir" `
        "--pyi_out=$PyOutDir" `
        "--go_out=$GoOutDir" `
        "--go_opt=paths=source_relative" `
        "--go-grpc_out=$GoOutDir" `
        "--go-grpc_opt=paths=source_relative" `
        (Join-Path $ProtoDir "credit_risk.proto")
    if ($LASTEXITCODE -ne 0) {
        throw "grpc_tools.protoc gagal dengan kode keluar $LASTEXITCODE"
    }
} finally {
    Pop-Location
}

$GrpcPyFile = Join-Path $PyOutDir "credit_risk_pb2_grpc.py"
$Content = Get-Content -Path $GrpcPyFile -Raw -Encoding UTF8
$Fixed = $Content -replace '(?m)^import credit_risk_pb2 as ', 'from . import credit_risk_pb2 as '
Set-Content -Path $GrpcPyFile -Value $Fixed -Encoding UTF8 -NoNewline

$InitFile = Join-Path $PyOutDir "__init__.py"
Set-Content -Path $InitFile -Value @"
"""Generated gRPC and Protobuf stubs for CRYSTAL.AI CreditRiskService."""

from . import credit_risk_pb2, credit_risk_pb2_grpc

__all__ = ["credit_risk_pb2", "credit_risk_pb2_grpc"]
"@ -Encoding UTF8

Write-Host "PROTO_GENERATION_OK"
Write-Host "  Python: $PyOutDir"
Write-Host "  Go    : $GoOutDir"
