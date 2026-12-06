# =============================================================================
# Tac gia   : C - Bui Xuan Sang
# Muc dich  : Phuc hoi (Restore) CSDL PostgreSQL tu file .dump bang pg_restore
#             Ho tro ca Docker (cinema-postgres) lan PostgreSQL cuc bo.
# Vi du goi :
#   .\database\backup\C_restore.ps1 -BackupFile .\database\backup\cinema_booking_backup_20261127_220000.dump
#   .\database\backup\C_restore.ps1 -BackupFile cinema_booking_backup_xxx.dump -Force
# =============================================================================

[CmdletBinding()]
param(
  [Parameter(Mandatory = $false)]
  [string]$BackupFile,
  [ValidateSet('Auto', 'Docker', 'Local')]
  [string]$Mode = 'Auto',
  [string]$ContainerName = 'cinema-postgres',
  [switch]$Force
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

if (-not $BackupFile) {
  Write-Host 'Su dung: .\database\backup\C_restore.ps1 -BackupFile <duong_dan_file.dump>'
  Write-Host ''
  Write-Host 'Cac file backup hien co:'
  Get-ChildItem $ScriptDir -Filter '*.dump' | Sort-Object LastWriteTime -Descending |
    Format-Table Name, @{Label='Size(KB)'; Expression={[math]::Round($_.Length/1KB, 2)}}, LastWriteTime -AutoSize
  exit 1
}

if (-not (Test-Path $BackupFile)) {
  $candidate = Join-Path $ScriptDir $BackupFile
  if (Test-Path $candidate) {
    $BackupFile = $candidate
  } else {
    throw "Khong tim thay file backup: $BackupFile"
  }
}

$BackupFile = (Resolve-Path $BackupFile).Path

$DbName = if ($env:POSTGRES_DB) { $env:POSTGRES_DB } else { 'cinema_booking' }
$DbUser = if ($env:POSTGRES_USER) { $env:POSTGRES_USER } else { 'cinema_owner' }
$DbPass = $env:POSTGRES_PASSWORD
$DbHost = if ($env:DB_HOST) { $env:DB_HOST } else { 'localhost' }
$DbPort = if ($env:DB_PORT) { $env:DB_PORT } else { '5432' }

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
Write-Host '  PHUC HOI CO SO DU LIEU (pg_restore)'
Write-Host '============================================'
Write-Host "  Che do    : $(if ($UseDocker) { "Docker ($ContainerName)" } else { "Local (${DbHost}:${DbPort})" })"
Write-Host "  Database  : $DbName"
Write-Host "  User      : $DbUser"
Write-Host "  File nguon: $BackupFile"
Write-Host '--------------------------------------------'

if (-not $Force) {
  Write-Host 'CANH BAO: Thao tac nay se GHI DE du lieu hien tai trong DB!' -ForegroundColor Yellow
  $Confirm = Read-Host 'Nhap YES de xac nhan phuc hoi'
  if ($Confirm -cne 'YES') {
    Write-Host 'Da huy thao tac restore.'
    exit 0
  }
}

if ($UseDocker) {
  $cmdLine = "docker exec -i -e PGPASSWORD=`"$DbPass`" $ContainerName pg_restore --username=$DbUser --dbname=$DbName --clean --if-exists --no-owner --no-privileges --single-transaction < `"$BackupFile`""
  cmd /c $cmdLine
  if ($LASTEXITCODE -ne 0) {
    throw "pg_restore qua Docker that bai (ma loi $LASTEXITCODE)."
  }
} else {
  $pgRestore = Find-PgTool -ToolName 'pg_restore'
  if (-not $pgRestore) {
    throw 'Khong tim thay pg_restore. Hay cai PostgreSQL hoac bat Docker Desktop.'
  }
  $prevPgPass = $env:PGPASSWORD
  try {
    if ($DbPass) { $env:PGPASSWORD = $DbPass }
    & $pgRestore `
      "--host=$DbHost" `
      "--port=$DbPort" `
      "--username=$DbUser" `
      "--dbname=$DbName" `
      '--clean' `
      '--if-exists' `
      '--no-owner' `
      '--no-privileges' `
      '--single-transaction' `
      $BackupFile
    if ($LASTEXITCODE -ne 0) {
      throw "pg_restore that bai (ma loi $LASTEXITCODE)."
    }
  } finally {
    $env:PGPASSWORD = $prevPgPass
  }
}

Write-Host ''
Write-Host '  [OK] Phuc hoi du lieu thanh cong!'
Write-Host '  Goi y: Chay lai C_roles_grants.sql neu can dong bo lai GRANT/REVOKE cho cac role.'
Write-Host '============================================'
