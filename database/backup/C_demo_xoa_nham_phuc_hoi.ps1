# =============================================================================
# Tac gia   : C - Bui Xuan Sang
# Muc dich  : Kich ban DEMO xoa nham du lieu roi phuc hoi bang pg_dump / pg_restore
#             (Phuc vu bao cao va van dap Moc M3)
# Vi du goi : .\database\backup\C_demo_xoa_nham_phuc_hoi.ps1
# =============================================================================

[CmdletBinding()]
param(
  [ValidateSet('Auto', 'Docker', 'Local')]
  [string]$Mode = 'Auto',
  [string]$ContainerName = 'cinema-postgres'
)

$ErrorActionPreference = 'Stop'

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot = Resolve-Path (Join-Path $ScriptDir '..\..')
$EnvFile = Join-Path $RepoRoot '.env'

if (Test-Path $EnvFile) {
  Get-Content $EnvFile | ForEach-Object {
    $line = $_.Trim()
    if ($line -and -not $line.StartsWith('#') -and $line.Contains('=')) {
      $parts = $line.Split('=', 2)
      $key = $parts[0].Trim()
      $val = $parts[1].Trim().Trim('"').Trim("'")
      if (-not [Environment]::GetEnvironmentVariable($key, 'Process')) {
        [Environment]::SetEnvironmentVariable($key, $val, 'Process')
      }
    }
  }
}

$DbName = if ($env:POSTGRES_DB) { $env:POSTGRES_DB } else { 'cinema_booking' }
$DbUser = if ($env:POSTGRES_USER) { $env:POSTGRES_USER } else { 'cinema_owner' }
$DbPass = $env:POSTGRES_PASSWORD
$DbHost = if ($env:DB_HOST) { $env:DB_HOST } else { 'localhost' }
$DbPort = if ($env:DB_PORT) { $env:DB_PORT } else { '5432' }

$UseDocker = $false
if ($Mode -eq 'Docker') {
  $UseDocker = $true
} elseif ($Mode -eq 'Auto') {
  $dockerCmd = Get-Command docker -ErrorAction SilentlyContinue
  if ($dockerCmd) {
    $running = & docker ps --filter "name=^/${ContainerName}$" --format '{{.Names}}' 2>$null
    if ($running -eq $ContainerName) { $UseDocker = $true }
  }
}

function Invoke-PsqlQuery {
  param([string]$Sql)
  if ($UseDocker) {
    $out = & docker exec -e "PGPASSWORD=$DbPass" $ContainerName psql --username=$DbUser --dbname=$DbName -t -A -c $Sql
    if ($LASTEXITCODE -ne 0) { throw "Loi psql trong Docker." }
    return $out
  } else {
    $psql = (Get-Command psql -ErrorAction SilentlyContinue).Source
    if (-not $psql) {
      $pgDirs = Get-ChildItem 'C:\Program Files\PostgreSQL\*\bin' -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending
      foreach ($d in $pgDirs) {
        $p = Join-Path $d.FullName 'psql.exe'
        if (Test-Path $p) { $psql = $p; break }
      }
    }
    if (-not $psql) { throw 'Khong tim thay psql.' }
    $prev = $env:PGPASSWORD
    try {
      if ($DbPass) { $env:PGPASSWORD = $DbPass }
      $out = & $psql "--host=$DbHost" "--port=$DbPort" "--username=$DbUser" "--dbname=$DbName" -t -A -c $Sql
      if ($LASTEXITCODE -ne 0) { throw "Loi psql cuc bo." }
      return $out
    } finally {
      $env:PGPASSWORD = $prev
    }
  }
}

Write-Host '=== BUOC 1: Kiem tra du lieu truoc khi backup ===' -ForegroundColor Cyan
$beforeCount = Invoke-PsqlQuery "SELECT 'vai_tro=' || COUNT(*) FROM vai_tro;"
$beforeUsers = Invoke-PsqlQuery "SELECT 'nguoi_dung=' || COUNT(*) FROM nguoi_dung;"
$beforeTickets = Invoke-PsqlQuery "SELECT 've=' || COUNT(*) FROM ve;"
Write-Host "  Truoc su co: $beforeCount | $beforeUsers | $beforeTickets"

Write-Host ''
Write-Host '=== BUOC 2: Tao ban sao luu (pg_dump -Fc) ===' -ForegroundColor Cyan
$backupOutput = & (Join-Path $ScriptDir 'C_backup.ps1') -Mode $Mode -ContainerName $ContainerName
$backupFile = $backupOutput | Select-Object -Last 1
Write-Host "  File backup da tao: $backupFile"

Write-Host ''
Write-Host '=== BUOC 3: Gia lap su co XOA NHAM DU LIEU ===' -ForegroundColor Yellow
# Chen 1 ban ghi mau neu bang nguoi_dung dang trong de demo nhin thay ro su thay doi
Invoke-PsqlQuery "INSERT INTO vai_tro (ten, mo_ta) VALUES ('demo_tam', 'Ban ghi gia lap de demo backup') ON CONFLICT (ten) DO NOTHING;" | Out-Null
$afterInsert = Invoke-PsqlQuery "SELECT COUNT(*) FROM vai_tro WHERE ten = 'demo_tam';"
Write-Host "  Da xac nhan ban ghi truoc khi xoa (demo_tam count = $afterInsert), tao backup lai de giu moc moi nhat..."
$backupOutput = & (Join-Path $ScriptDir 'C_backup.ps1') -Mode $Mode -ContainerName $ContainerName
$backupFile = $backupOutput | Select-Object -Last 1

Write-Host '  Thuc hien lenh xoa nham: DELETE FROM vai_tro WHERE ten = ''demo_tam'';' -ForegroundColor Red
Invoke-PsqlQuery "DELETE FROM vai_tro WHERE ten = 'demo_tam';" | Out-Null
$afterDelete = Invoke-PsqlQuery "SELECT COUNT(*) FROM vai_tro WHERE ten = 'demo_tam';"
Write-Host "  Sau khi xoa nham: demo_tam count = $afterDelete" -ForegroundColor Red

Write-Host ''
Write-Host '=== BUOC 4: Phuc hoi bang C_restore.ps1 (pg_restore) ===' -ForegroundColor Green
& (Join-Path $ScriptDir 'C_restore.ps1') -BackupFile $backupFile -Mode $Mode -ContainerName $ContainerName -Force

Write-Host ''
Write-Host '=== BUOC 5: Kiem tra lai du lieu sau phuc hoi ===' -ForegroundColor Green
$afterRestore = Invoke-PsqlQuery "SELECT COUNT(*) FROM vai_tro WHERE ten = 'demo_tam';"
Write-Host "  Sau khi phuc hoi: demo_tam count = $afterRestore" -ForegroundColor Green

# Don dep ban ghi demo
Invoke-PsqlQuery "DELETE FROM vai_tro WHERE ten = 'demo_tam';" | Out-Null
Write-Host '  [HOAN TAT] Demo xoa nham va phuc hoi thanh cong!' -ForegroundColor Green
