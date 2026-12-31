param(
    [string]$Runtime = (Join-Path $PSScriptRoot '..\..\taskflow-backend\.local'),
    [switch]$SinMqtt
)

$ErrorActionPreference = 'Stop'
$runtimePath = (Resolve-Path -LiteralPath $Runtime).Path
$php = Join-Path $runtimePath 'php\php.exe'
$mysql = Get-ChildItem -LiteralPath $runtimePath -Directory -Filter 'mysql-*-winx64' | Select-Object -First 1
if (!(Test-Path -LiteralPath $php -PathType Leaf) -or !$mysql) {
    throw 'Faltan PHP o MySQL en las herramientas locales. Consulta README.md.'
}

foreach ($file in @('.env', 'vendor\autoload.php')) {
    if (!(Test-Path -LiteralPath (Join-Path $PSScriptRoot $file) -PathType Leaf)) {
        throw "Falta $file en el backend. Consulta README.md."
    }
}

function Start-LocalProcess {
    param([string]$Executable, [string[]]$Arguments, [string]$Service)

    $statePath = Join-Path $runtimePath "$Service.pid"
    if (Test-Path -LiteralPath $statePath -PathType Leaf) {
        $saved = Get-Content -LiteralPath $statePath
        if ($saved.Count -eq 2 -and $saved[0] -match '^\d+$') {
            $running = Get-Process -Id $saved[0] -ErrorAction SilentlyContinue
            if ($running -and $running.Path -eq $Executable -and
                "$($running.StartTime.ToUniversalTime().Ticks)" -eq $saved[1]) {
                return $running
            }
        }
    }

    $started = Start-Process -FilePath $Executable -ArgumentList $Arguments -PassThru `
        -WorkingDirectory $PSScriptRoot -WindowStyle Hidden `
        -RedirectStandardOutput (Join-Path $runtimePath "$Service-stdout.log") `
        -RedirectStandardError (Join-Path $runtimePath "$Service-stderr.log")
    if (!$started.HasExited) {
        Set-Content -LiteralPath $statePath -Value @($started.Id, $started.StartTime.ToUniversalTime().Ticks)
    }
    return $started
}

$mysqld = Join-Path $mysql.FullName 'bin\mysqld.exe'
$mysqlIni = Join-Path $runtimePath 'mysql.ini'
$database = Get-Process -Name mysqld -ErrorAction SilentlyContinue | Where-Object Path -EQ $mysqld | Select-Object -First 1
if (!$database) {
    $database = Start-LocalProcess $mysqld @('--defaults-file="{0}"' -f $mysqlIni) 'mysql'
}

$phpOptions = @('-d', 'display_errors=0')
$opcache = Join-Path $runtimePath 'php\ext\php_opcache.dll'
if (Test-Path -LiteralPath $opcache -PathType Leaf) {
    $phpOptions += @('-d', 'opcache.enable_cli=1', '-d', 'opcache.validate_timestamps=1', '-d', 'opcache.revalidate_freq=0')
    $loaded = & $php -r 'echo extension_loaded("Zend OPcache") ? "yes" : "no";'
    if ($loaded -eq 'no') {
        $phpOptions += @('-d', 'zend_extension=opcache')
    }
}

$health = 'http://127.0.0.1:8010/api/salud'
$public = Join-Path $PSScriptRoot 'public'
$apiArguments = $phpOptions + @('-S', '127.0.0.1:8010', '-t', ('"{0}"' -f $public), 'public/index.php')
$apiProcess = Start-LocalProcess $php $apiArguments 'taskflow-api'
$api = $null
for ($attempt = 0; $attempt -lt 15; $attempt++) {
    if ($apiProcess.HasExited -or $database.HasExited) {
        throw "Un servicio de TaskFlow se cerró. Revisa los registros en $runtimePath."
    }
    try {
        $api = Invoke-RestMethod -Uri $health -TimeoutSec 2
        if ($api.servicio -eq 'taskflow' -and $api.status -eq 'ok') { break }
    } catch {
        Start-Sleep -Seconds 1
    }
}
if ($api.servicio -ne 'taskflow' -or $api.status -ne 'ok') {
    throw "TaskFlow no respondió en $health. Revisa taskflow-api-stderr.log y mysql-server.log en $runtimePath."
}

$config = Join-Path $runtimePath 'mqtt\mosquitto.conf'
if (!$SinMqtt -and (Test-Path -LiteralPath $config -PathType Leaf)) {
    $broker = Join-Path $runtimePath 'mosquitto\mosquitto.exe'
    $mqtt = Start-LocalProcess $broker @('-c', ('"{0}"' -f $config)) 'taskflow-mqtt'
    $artisan = Join-Path $PSScriptRoot 'artisan'
    $worker = Start-LocalProcess $php @('-d', 'display_errors=0', ('"{0}"' -f $artisan), 'taskflow:publicar-eventos', '--continuo') 'taskflow-eventos'
    if ($mqtt.HasExited -or $worker.HasExited) {
        throw "MQTT no arrancó. Revisa taskflow-mqtt-stderr.log y taskflow-eventos-stderr.log en $runtimePath."
    }
}

Write-Host "TaskFlow activo en $health"
