$proj = 'C:\Users\cesar\Desktop\Practica007-movil'
$branding = Join-Path $proj 'assets\branding'
$flavors = @('main','development','staging')
$densities = @('mipmap-mdpi','mipmap-hdpi','mipmap-xhdpi','mipmap-xxhdpi','mipmap-xxxhdpi','mipmap-anydpi-v26')
$timestamp = (Get-Date).ToString('yyyyMMddHHmmss')
foreach ($fl in $flavors) {
  $resBase = Join-Path $proj "android\app\src\$fl\res"
  foreach ($d in $densities) {
    $dir = Join-Path $resBase $d
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $dest1 = Join-Path $dir 'ic_launcher.png'
    $dest2 = Join-Path $dir 'ic_launcher_round.png'
    if (Test-Path $dest1) { Copy-Item $dest1 "$dest1.bak_$timestamp" -Force }
    if (Test-Path $dest2) { Copy-Item $dest2 "$dest2.bak_$timestamp" -Force }
    Copy-Item (Join-Path $branding 'new_icon.png') $dest1 -Force
    Copy-Item (Join-Path $branding 'new_icon.png') $dest2 -Force
  }
  # drawable for splash
  $drawable = Join-Path $resBase 'drawable'
  if (-not (Test-Path $drawable)) { New-Item -ItemType Directory -Path $drawable -Force | Out-Null }
  $sDest = Join-Path $drawable 'ic_launch_image.png'
  if (Test-Path $sDest) { Copy-Item $sDest "$sDest.bak_$timestamp" -Force }
  Copy-Item (Join-Path $branding 'new_splash.png') $sDest -Force
}
Write-Output "DONE_REPLACE"
