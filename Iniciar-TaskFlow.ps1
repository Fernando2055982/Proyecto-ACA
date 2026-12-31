param(
    [string]$Backend = (Join-Path $PSScriptRoot 'backend'),
    [string]$Flutter,
    [switch]$SoloBackend
)

$ErrorActionPreference = 'Stop'
$backendPath = (Resolve-Path -LiteralPath $Backend).Path
$webPort = 8080
$webUrl = "http://localhost:$webPort"
$previousFlutterRoot = $env:FLUTTER_ROOT
& (Join-Path $backendPath 'iniciar-local.ps1')
if ($SoloBackend) { return }

Push-Location -LiteralPath (Join-Path $PSScriptRoot 'frontend\Taskflow')
try {
    if (Get-NetTCPConnection -State Listen -LocalPort $webPort -ErrorAction SilentlyContinue) {
        try {
            $page = Invoke-WebRequest -Uri $webUrl -UseBasicParsing -TimeoutSec 5
            if ($page.Content -match '<title>\s*taskflow_front\s*</title>' -and
                $page.Content -match 'flutter_bootstrap\.js') {
                Write-Host "TaskFlow Web ya está activo en $webUrl"
                return
            }
        } catch {
            throw "El puerto $webPort está en uso y la web de TaskFlow no respondió en $webUrl."
        }
        throw "El puerto $webPort está ocupado por otro sitio. Libéralo para iniciar TaskFlow Web."
    }

    if (!$Flutter) {
        $installed = Get-Command flutter.bat -ErrorAction SilentlyContinue
        $Flutter = if ($installed) { $installed.Source } else {
            Join-Path $PSScriptRoot '..\tmp\flutter-sdk\bin\flutter.bat'
        }
    }
    $flutterPath = (Resolve-Path -LiteralPath $Flutter).Path
    $flutterBin = Split-Path -Parent $flutterPath
    $dart = Join-Path $flutterBin 'dart.bat'
    $env:FLUTTER_ROOT = Split-Path -Parent $flutterBin
    & $dart pub get
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    & $flutterPath run --no-pub -d web-server --web-hostname localhost --web-port $webPort --dart-define=API_BASE_URL=http://127.0.0.1:8010/api
    exit $LASTEXITCODE
} finally {
    $env:FLUTTER_ROOT = $previousFlutterRoot
    Pop-Location
}
