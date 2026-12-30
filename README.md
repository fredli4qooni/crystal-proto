# crystal-proto

Repositori kontrak gRPC dan Protocol Buffers bersama untuk ekosistem polyrepo **CRYSTAL.AI** (`CreditRiskService`).

## Isi Repositori
- `proto/credit_risk.proto`: Definisi layanan dan pesan gRPC antara `crystal-gateway` (Go) dan `crystal-ml-engine` (Python). Tanpa field PII mentah.
- `scripts/gen-proto.ps1`: Skrip generasi *stub* Python dan Go ke repositori saudara (`../crystal-ml-engine` dan `../crystal-gateway`).

## Cara Menjalankan
```powershell
.\scripts\gen-proto.ps1
```
Atau arahkan ke path repo kustom:
```powershell
.\scripts\gen-proto.ps1 -MlEngineDir "D:\path\crystal-ml-engine" -GatewayDir "D:\path\crystal-gateway"
```
