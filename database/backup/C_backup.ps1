# =============================================================================
# Tac gia   : C - Bui Xuan Sang
# Muc dich  : Sao luu (Backup) CSDL PostgreSQL bang pg_dump (--format=custom -> .dump)
#             Ho tro ca moi truong Docker (cinema-postgres) lan PostgreSQL cai dat cuc bo.
# Vi du goi :
#   .\database\backup\C_backup.ps1
#   .\database\backup\C_backup.ps1 -Mode Local -RetentionDays 7
# =============================================================================

[CmdletBinding()]
param(
  [ValidateSet('Auto', 'Docker', 'Local')]
  [string]$Mode = 'Auto',
  [string]$ContainerName = 'cinema-postgres',
  [int]$RetentionDays = 7
)

$ErrorActionPreference = 'Stop'

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot = Resolve-Path (Join-Path $ScriptDir '..\..')
$EnvFile = Join-Path $RepoRoot '.env'

# Doc bien moi truong tu file .env neu co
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

$Timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$BackupFile = Join-Path $ScriptDir "${DbName}_backup_${Timestamp}.dump"

function Find-PgTool {
  param([string]$ToolName)
  $cmd = Get-Command $ToolName -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }
  $pgDirs = Get-ChildItem 'C:\Program Files\PostgreSQL\*\bin' -Directory -ErrorAction SilentlyContinue |
    Sort-Object Name -Descending
  foreach ($dir in $pgDirs) {
    $candidate = Join-Path $dir.FullName "${ToolName}.exe"
    if (Test-Path $candidate) { return $candidate }
  }
  return $null
}

# Xac dinh che do chay (Docker hay Local)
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

Write-Host '============================================'
Write-Host '  SAO LUU CO SO DU LIEU (pg_dump -Fc)'
Write-Host '============================================'
Write-Host "  Che do    : $(if ($UseDocker) { "Docker ($ContainerName)" } else { "Local (${DbHost}:${DbPort})" })"
Write-Host "  Database  : $DbName"
Write-Host "  User      : $DbUser"
Write-Host "  File dich : $BackupFile"
Write-Host '--------------------------------------------'

if ($UseDocker) {
  # Xuat file dump truc tiep ra may host bang cmd redirection de giu nguyen du lieu nhi phan
  $cmdLine = "docker exec -e PGPASSWORD=`"$DbPass`" $ContainerName pg_dump --username $DbUser --dbname $DbName --format=custom --no-owner --no-privileges > `"$BackupFile`""
  cmd /c $cmdLine
  if ($LASTEXITCODE -ne 0) {
    throw "Backup qua Docker that bai (ma loi $LASTEXITCODE)."
  }
} else {
  $pgDump = Find-PgTool -ToolName 'pg_dump'
  if (-not $pgDump) {
    throw 'Khong tim thay pg_dump. Hay cai PostgreSQL hoac bat Docker Desktop.'
  }
  $prevPgPass = $env:PGPASSWORD
  try {
    if ($DbPass) { $env:PGPASSWORD = $DbPass }
    & $pgDump `
      "--host=$DbHost" `
      "--port=$DbPort" `
      "--username=$DbUser" `
      "--dbname=$DbName" `
      '--format=custom' `
      '--no-owner' `
      '--no-privileges' `
      "--file=$BackupFile"
    if ($LASTEXITCODE -ne 0) {
      throw "pg_dump that bai (ma loi $LASTEXITCODE)."
    }
  } finally {
    $env:PGPASSWORD = $prevPgPass
  }
}

if (-not (Test-Path $BackupFile) -or (Get-Item $BackupFile).Length -eq 0) {
  throw 'File backup khong duoc tao hoac bi rong.'
}

$SizeKB = [math]::Round((Get-Item $BackupFile).Length / 1KB, 2)
Write-Host "  [OK] Backup thanh cong! Kich thuoc: ${SizeKB} KB"

if ($RetentionDays -gt 0) {
  $Cutoff = (Get-Date).AddDays(-$RetentionDays)
  Get-ChildItem $ScriptDir -Filter "${DbName}_backup_*.dump" |
    Where-Object { $_.LastWriteTime -lt $Cutoff } |
    Remove-Item -Force -ErrorAction SilentlyContinue
}

Write-Host '============================================'
Write-Output $BackupFile
