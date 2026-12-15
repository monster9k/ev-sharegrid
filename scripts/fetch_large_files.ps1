# Tải các file lớn đã đưa ra khỏi Git từ GitHub Release, kiểm SHA-256 theo scripts/large_files.sha256.
#
#   .\scripts\fetch_large_files.ps1          # tải tất cả
#   .\scripts\fetch_large_files.ps1 data/    # chỉ file có đường dẫn bắt đầu bằng data/

$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$base = $env:EVSG_ASSETS_URL
if (-not $base) { $base = 'https://github.com/monster9k/ev-sharegrid/releases/download/data-assets-v1' }

$status = 0
foreach ($line in Get-Content 'scripts/large_files.sha256') {
    $parts = $line -split '\s+', 2
    if ($parts.Count -lt 2) { continue }
    $sum = $parts[0]
    $path = $parts[1].Trim()
    if ($args.Count -gt 0 -and -not ($args | Where-Object { $path.StartsWith([string]$_) })) { continue }
    if ((Test-Path $path) -and ((Get-FileHash -Algorithm SHA256 $path).Hash.ToLowerInvariant() -eq $sum)) {
        Write-Host "  ok      $path"
        continue
    }
    $asset = $path -replace '/', '__'
    $dir = Split-Path -Parent $path
    if ($dir) { New-Item -ItemType Directory -Force $dir | Out-Null }
    $tmp = "$path.part"
    try {
        Invoke-WebRequest -UseBasicParsing -Uri "$base/$asset" -OutFile $tmp -ErrorAction Stop
    } catch {
        Write-Host "  LỖI     không tải được $asset"
        Remove-Item -Force -ErrorAction SilentlyContinue $tmp
        $status = 1
        continue
    }
    if ((Get-FileHash -Algorithm SHA256 $tmp).Hash.ToLowerInvariant() -ne $sum) {
        Write-Host "  LỖI     sai SHA-256: $path"
        Remove-Item -Force $tmp
        $status = 1
        continue
    }
    Move-Item -Force $tmp $path
    Write-Host "  tải về  $path"
}
exit $status
