Param()

function Ensure-Dir($p){ if (-not (Test-Path $p)) { New-Item -ItemType Directory -Path $p | Out-Null } }

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot ".." )).ProviderPath
$branding = Join-Path $projectRoot "assets/branding"
if (-not (Test-Path $branding)) { Write-Error "No existe $branding. Copia new_icon.png y new_splash.png ahi."; exit 1 }

$iconSrc = Join-Path $branding 'new_icon.png'
$splashSrc = Join-Path $branding 'new_splash.png'
if (-not (Test-Path $iconSrc) -or -not (Test-Path $splashSrc)) { Write-Error "Faltan new_icon.png o new_splash.png en assets/branding"; exit 1 }

# flavors to update (include main)
$flavors = @('main','development','staging')

# mipmap sizes (px) recommended for Android
$mipmapSizes = @{ 'mipmap-mdpi' = 48; 'mipmap-hdpi' = 72; 'mipmap-xhdpi' = 96; 'mipmap-xxhdpi' = 144; 'mipmap-xxxhdpi' = 192 }

Add-Type -AssemblyName System.Drawing

foreach ($fl in $flavors) {
    $resBase = Join-Path $projectRoot "android/app/src/$fl/res"
    Ensure-Dir $resBase

    try {
        $orig = [System.Drawing.Bitmap]::FromFile((Resolve-Path $iconSrc).ProviderPath)
    } catch {
        Write-Error "Cannot load icon source $iconSrc : $_"; continue
    }

    # find bounding box of non-transparent pixels
    $width = $orig.Width; $height = $orig.Height
    $minX = $width; $minY = $height; $maxX = 0; $maxY = 0
    for ($y=0; $y -lt $height; $y++){
        for ($x=0; $x -lt $width; $x++){
            $px = $orig.GetPixel($x,$y)
            if ($px.A -gt 10) {
                if ($x -lt $minX) { $minX = $x }
                if ($y -lt $minY) { $minY = $y }
                if ($x -gt $maxX) { $maxX = $x }
                if ($y -gt $maxY) { $maxY = $y }
            }
        }
    }
    if ($maxX -lt $minX -or $maxY -lt $minY) {
        # image fully transparent or detection failed - use whole image
        $minX = 0; $minY = 0; $maxX = $width - 1; $maxY = $height - 1
    }

    # crop to bounding box and make square by expanding the shorter side
    $cropW = $maxX - $minX + 1; $cropH = $maxY - $minY + 1
    if ($cropW -gt $cropH) {
        $diff = $cropW - $cropH
        $minY = [Math]::Max(0, $minY - [Math]::Floor($diff/2))
        $cropH = $cropW
        if ($minY + $cropH -gt $height) { $minY = $height - $cropH }
    } elseif ($cropH -gt $cropW) {
        $diff = $cropH - $cropW
        $minX = [Math]::Max(0, $minX - [Math]::Floor($diff/2))
        $cropW = $cropH
        if ($minX + $cropW -gt $width) { $minX = $width - $cropW }
    }

    $cropRect = New-Object System.Drawing.Rectangle $minX, $minY, $cropW, $cropH
    $cropped = New-Object System.Drawing.Bitmap $cropW, $cropH
    $gC = [System.Drawing.Graphics]::FromImage($cropped)
    $gC.CompositingQuality = 'HighQuality'
    $gC.InterpolationMode = 'HighQualityBicubic'
    $gC.SmoothingMode = 'HighQuality'
    $gC.DrawImage($orig, 0,0, $cropRect, [System.Drawing.GraphicsUnit]::Pixel)
    $gC.Dispose()

    foreach ($entry in $mipmapSizes.GetEnumerator()){
        $folder = Join-Path $resBase $entry.Key
        Ensure-Dir $folder
        $size = $entry.Value
        $dest = Join-Path $folder 'ic_launcher.png'
        $destRound = Join-Path $folder 'ic_launcher_round.png'
        $destFg = Join-Path $folder 'ic_launcher_foreground.png'

        try {
            # full-bleed launcher image (use original scaled to square)
            $bmp = New-Object System.Drawing.Bitmap $size, $size
            $g = [System.Drawing.Graphics]::FromImage($bmp)
            $g.CompositingQuality = 'HighQuality'
            $g.InterpolationMode = 'HighQualityBicubic'
            $g.SmoothingMode = 'HighQuality'
            $g.DrawImage($orig, 0,0, $size, $size)
            $bmp.Save($dest, [System.Drawing.Imaging.ImageFormat]::Png)
            $bmp.Dispose(); $g.Dispose()

            # foreground: centered cropped artwork (adjustable scale). Current: 66% (0.66)
            # Cambia este valor si quieres probar otro tamaño (por ejemplo 0.64, 0.68, 0.70, 0.72)
            $fgSize = [Math]::Floor($size * 0.66)
            $fgBmp = New-Object System.Drawing.Bitmap $size, $size
            $g2 = [System.Drawing.Graphics]::FromImage($fgBmp)
            $g2.CompositingQuality = 'HighQuality'
            $g2.InterpolationMode = 'HighQualityBicubic'
            $g2.SmoothingMode = 'HighQuality'
            $g2.Clear([System.Drawing.Color]::Transparent)
            $xOff = [Math]::Floor(($size - $fgSize)/2)
            $yOff = $xOff
            $g2.DrawImage($cropped, $xOff, $yOff, $fgSize, $fgSize)
            $fgBmp.Save($destFg, [System.Drawing.Imaging.ImageFormat]::Png)
            $g2.Dispose(); $fgBmp.Dispose()

            # round icon: same as launcher (keeps compatibility)
            Copy-Item -Path $dest -Destination $destRound -Force

            Write-Output ("Wrote {0} and {1} and fg {2}" -f $dest, $destRound, $destFg)
        } catch {
            Write-Error "Failed to create mipmap size $size for flavor $fl : $_"
        }
    }

    $orig.Dispose(); $cropped.Dispose()

    # adaptive icon XML
    $anydpi = Join-Path $resBase 'mipmap-anydpi-v26'
    Ensure-Dir $anydpi
    $icXml = @'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
'@
    $icXmlPath = Join-Path $anydpi 'ic_launcher.xml'
    $icXml | Out-File -FilePath $icXmlPath -Encoding utf8
    Write-Output ("Wrote {0}" -f $icXmlPath)

    # background color resource (only write if missing)
    $values = Join-Path $resBase 'values'
    Ensure-Dir $values
    $bgPath = Join-Path $values 'ic_launcher_background.xml'
    if (-not (Test-Path $bgPath)){
        $bgXml = "<?xml version='1.0' encoding='utf-8'?><resources><color name='ic_launcher_background'>#FFFFFF</color></resources>"
        $bgXml | Out-File -FilePath $bgPath -Encoding utf8
        Write-Output ("Wrote {0}" -f $bgPath)
    }

    # copy splash image to drawable
    $drawable = Join-Path $resBase 'drawable'
    Ensure-Dir $drawable
    $splashDest = Join-Path $drawable 'ic_launch_image.png'
    Copy-Item -Path $splashSrc -Destination $splashDest -Force
    Write-Output ("Copied splash to {0}" -f $splashDest)
}

Write-Output "DONE_GENERATE"
