# Atajos para Windows (PowerShell) sin necesitar make ni bash.
# Uso, desde la carpeta raíz del proyecto (donde está docker-compose.yml):
#   .\scripts\windows\bd.ps1 levantar     # postgres + minio + grafana del lakehouse
#   .\scripts\windows\bd.ps1 datos        # seed + etl + ml
#   .\scripts\windows\bd.ps1 apply        # esquema del deber (sql/10..20); se puede repetir
#   .\scripts\windows\bd.ps1 demo-datos   # datos de demostración (compras y empaques)
#   .\scripts\windows\bd.ps1 check        # Data Trust Gate: 13 controles
#   .\scripts\windows\bd.ps1 sql deberes\bases-de-datos\demo\01_romper_recepcion_duplicada.sql
#   .\scripts\windows\bd.ps1 bajar        # apaga todo (los datos quedan en el volumen)
param([Parameter(Mandatory = $true)][string]$accion, [string]$archivo)
$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $false
Set-Location (Join-Path $PSScriptRoot "..\..")
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
$BD = "deberes\bases-de-datos"

function Invoke-Sql([string]$ruta, [switch]$silencioso) {
    $sql = Get-Content -Raw -Encoding UTF8 $ruta
    # Windows PowerShell 5.1 convierte cualquier línea de stderr (p. ej. NOTICE) en error;
    # aquí se muestra como texto y el resultado real se decide con $LASTEXITCODE.
    $ErrorActionPreference = "Continue"
    if ($silencioso) { $sql | docker compose exec -T postgres psql -U lp -d logistpulse -v ON_ERROR_STOP=1 -q -tA 2>&1 | ForEach-Object { "$_" } }
    else { $sql | docker compose exec -T postgres psql -U lp -d logistpulse -v ON_ERROR_STOP=1 2>&1 | ForEach-Object { "$_" } }
}

switch ($accion) {
    "levantar" { docker compose up -d --build postgres minio minio-init grafana; if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE } }
    "datos" {
        foreach ($servicio in @('seed', 'etl', 'ml')) {
            docker compose run --rm --build $servicio
            if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        }
    }
    "apply" {
        $archivos = Get-ChildItem "$BD\sql\*.sql" | Sort-Object Name
        foreach ($f in ($archivos | Where-Object { $_.Name -notlike "*privilege_tests*" })) { Write-Host ">> $($f.Name)"; Invoke-Sql $f.FullName -silencioso | Out-Null; if ($LASTEXITCODE -ne 0) { throw "falló $($f.Name)" } }
        foreach ($f in ($archivos | Where-Object { $_.Name -like "*privilege_tests*" })) { Write-Host ">> $($f.Name)"; Invoke-Sql $f.FullName -silencioso | Out-Null; if ($LASTEXITCODE -ne 0) { throw "falló $($f.Name)" } }
        Write-Host "Esquema aplicado sin errores."
    }
    "demo-datos" { Invoke-Sql "$BD\demo\00_datos_demo.sql"; if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE } }
    "check" {
        $runAt = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.fffffffZ"); $valores = @(); $fallas = 0
        $controles = @(Get-ChildItem "$BD\checks\dq_*.sql" | Sort-Object Name)
        if ($controles.Count -ne 13) { throw "Se esperaban 13 controles; encontrados: $($controles.Count)" }
        foreach ($f in $controles) {
            $out = @(Invoke-Sql $f.FullName -silencioso | Where-Object { $_ -ne "" })
            if ($LASTEXITCODE -ne 0) { Write-Host "ERROR  $($f.Name)" -ForegroundColor Yellow; $out | ForEach-Object { Write-Host "         $_" }; $fallas++; continue }
            if ($out.Count -gt 0) { Write-Host "FALLA  $($f.Name)" -ForegroundColor Red; $out | Select-Object -First 5 | ForEach-Object { Write-Host "         $_" }; $fallas++ }
            else { Write-Host "OK     $($f.Name)" -ForegroundColor Green }
            $valores += "('$runAt','$($f.BaseName)',$($out.Count))"
        }
        $ins = "DO `$`$ BEGIN IF to_regclass('mart_agent.dq_result') IS NOT NULL THEN INSERT INTO mart_agent.dq_result VALUES " + ($valores -join ",") + " ON CONFLICT DO NOTHING; END IF; END `$`$;"
        if ($valores.Count -gt 0) {
            $ErrorActionPreference = "Continue"
            $ins | docker compose exec -T postgres psql -U lp -d logistpulse -v ON_ERROR_STOP=1 -q 2>&1 | ForEach-Object { "$_" }
            if ($LASTEXITCODE -ne 0) { throw "No se pudo guardar el historial del gate" }
        }
        if ($fallas -eq 0) { Write-Host "`n13 de 13 controles en OK" -ForegroundColor Green } else { Write-Host "`n$fallas control(es) en falla" -ForegroundColor Red; exit 1 }
    }
    "sql" { Invoke-Sql $archivo; if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE } }
    "psql" { docker compose exec postgres psql -U lp -d logistpulse }
    "bajar" { docker compose down; if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE } }
    default { throw "Acciones: levantar, datos, apply, demo-datos, check, sql <archivo>, psql, bajar" }
}
