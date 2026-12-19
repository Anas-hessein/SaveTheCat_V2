#requires -Version 5.1
<#
    Generates the raccoon combat animations from the left-facing walk row
    of assets/sRaccoon_free.png.

    assets/sRaccoon_hurt_death.png (512x64, each frame 64x32):
        Row 0 (y=0)  : hurt  - 4 frames
        Row 1 (y=32) : death - 8 frames

    assets/sRaccoon_attack.png (320x32, each frame 64x32):
        Row 0 (y=0)  : attack / deal damage - 5 frames

    Every frame keeps the raccoon facing LEFT and keeps its feet on the
    original ground line (y=31 inside the cell).

    Usage:
        powershell -ExecutionPolicy Bypass -File tools/generate_raccoon_anims.ps1
#>
[CmdletBinding()]
param(
    [string]$SourcePath,
    [string]$OutputPath,
    [string]$AttackOutputPath
)

Add-Type -AssemblyName System.Drawing

$ProjectRoot = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($SourcePath)) {
    $SourcePath = Join-Path $ProjectRoot 'assets\sRaccoon_free.png'
}
if ([string]::IsNullOrWhiteSpace($OutputPath)) {
    $OutputPath = Join-Path $ProjectRoot 'assets\sRaccoon_hurt_death.png'
}
if ([string]::IsNullOrWhiteSpace($AttackOutputPath)) {
    $AttackOutputPath = Join-Path $ProjectRoot 'assets\sRaccoon_attack.png'
}

$CellWidth = 64
$CellHeight = 32
$SourceRow = 1          # row 1 is the walk cycle that faces left
$GroundY = 31           # last row of the sprite inside a 64x32 cell
$BodyCenterX = 33       # visible body is x=20..46 in the source frames
$DeathFrames = 8
$HurtFrames = 4
$AttackFrames = 5

function New-TransparentBitmap([int]$Width, [int]$Height) {
    return New-Object System.Drawing.Bitmap $Width, $Height, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
}

function New-PixelGraphics([System.Drawing.Bitmap]$Bitmap) {
    $graphics = [System.Drawing.Graphics]::FromImage($Bitmap)
    $graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
    $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
    $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
    $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
    return $graphics
}

function Get-SourceFrame([System.Drawing.Bitmap]$Sheet, [int]$Column) {
    $frame = New-TransparentBitmap $CellWidth $CellHeight
    $graphics = New-PixelGraphics $frame
    $sourceRect = New-Object System.Drawing.Rectangle ($Column * $CellWidth), ($SourceRow * $CellHeight), $CellWidth, $CellHeight
    $destRect = New-Object System.Drawing.Rectangle 0, 0, $CellWidth, $CellHeight
    $graphics.DrawImage($Sheet, $destRect, $sourceRect, [System.Drawing.GraphicsUnit]::Pixel)
    $graphics.Dispose()
    return $frame
}

function New-ShadedFrame([System.Drawing.Bitmap]$Frame, [int[]]$Tint, [double]$TintAmount, [double]$Brightness) {
    $shaded = New-TransparentBitmap $CellWidth $CellHeight
    for ($y = 0; $y -lt $CellHeight; $y++) {
        for ($x = 0; $x -lt $CellWidth; $x++) {
            $pixel = $Frame.GetPixel($x, $y)
            if ($pixel.A -eq 0) { continue }

            $red = (($pixel.R * (1.0 - $TintAmount)) + ($Tint[0] * $TintAmount)) * $Brightness
            $green = (($pixel.G * (1.0 - $TintAmount)) + ($Tint[1] * $TintAmount)) * $Brightness
            $blue = (($pixel.B * (1.0 - $TintAmount)) + ($Tint[2] * $TintAmount)) * $Brightness

            $red = [int][Math]::Round([Math]::Min(255.0, [Math]::Max(0.0, $red)))
            $green = [int][Math]::Round([Math]::Min(255.0, [Math]::Max(0.0, $green)))
            $blue = [int][Math]::Round([Math]::Min(255.0, [Math]::Max(0.0, $blue)))

            $shaded.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($pixel.A, $red, $green, $blue))
        }
    }
    return $shaded
}

function Get-OpaqueBounds([System.Drawing.Bitmap]$Bitmap) {
    $minX = $Bitmap.Width
    $minY = $Bitmap.Height
    $maxX = -1
    $maxY = -1

    for ($y = 0; $y -lt $Bitmap.Height; $y++) {
        for ($x = 0; $x -lt $Bitmap.Width; $x++) {
            if ($Bitmap.GetPixel($x, $y).A -gt 0) {
                if ($x -lt $minX) { $minX = $x }
                if ($x -gt $maxX) { $maxX = $x }
                if ($y -lt $minY) { $minY = $y }
                if ($y -gt $maxY) { $maxY = $y }
            }
        }
    }

    if ($maxX -lt 0) {
        throw 'Frame contains no opaque pixels.'
    }

    return [pscustomobject]@{
        Left   = $minX
        Top    = $minY
        Right  = $maxX
        Bottom = $maxY
        Width  = ($maxX - $minX + 1)
        Height = ($maxY - $minY + 1)
    }
}

function New-StagedFrame([System.Drawing.Bitmap]$Cell, [hashtable]$Options) {
    # A 128x128 scratch canvas gives rotated/squashed poses plenty of room.
    $stage = New-TransparentBitmap 128 128
    $graphics = New-PixelGraphics $stage
    $graphics.DrawImage($Cell, 32, 48, $CellWidth, $CellHeight)
    $graphics.Dispose()

    # Optional vertical flip (belly-up death pose). Flip around the visible
    # body's own center so the body stays at the same height.
    if ($Options.FlipV) {
        $bounds = Get-OpaqueBounds $stage
        $centerY = ($bounds.Top + $bounds.Bottom) / 2.0
        $flipped = New-TransparentBitmap 128 128
        $graphics = New-PixelGraphics $flipped
        $graphics.TranslateTransform(0, 2.0 * $centerY)
        $graphics.ScaleTransform(1, -1)
        $graphics.DrawImageUnscaled($stage, 0, 0)
        $graphics.Dispose()
        $stage.Dispose()
        $stage = $flipped
    }

    # Squash towards the ground line (stage ground is 31 + 48 = 79).
    $squash = [double]$Options.Squash
    if ([Math]::Abs($squash - 1.0) -gt 0.001) {
        $squashed = New-TransparentBitmap 128 128
        $graphics = New-PixelGraphics $squashed
        $stageGround = 79.0
        $destY = [int][Math]::Round($stageGround - ($stageGround * $squash))
        $destHeight = [int][Math]::Round(128.0 * $squash)
        $destRect = New-Object System.Drawing.Rectangle 0, $destY, 128, $destHeight
        $sourceRect = New-Object System.Drawing.Rectangle 0, 0, 128, 128
        $graphics.DrawImage($stage, $destRect, $sourceRect, [System.Drawing.GraphicsUnit]::Pixel)
        $graphics.Dispose()
        $stage.Dispose()
        $stage = $squashed
    }

    # Horizontal stretch around the visible body center. Used by the attack
    # lunge to make the raccoon look stretched forward.
    $stretchX = 1.0
    if ($Options.ContainsKey('StretchX')) {
        $stretchX = [double]$Options.StretchX
    }
    if ([Math]::Abs($stretchX - 1.0) -gt 0.001) {
        $stretched = New-TransparentBitmap 128 128
        $graphics = New-PixelGraphics $stretched
        $stageCenterX = 65.0
        $destWidth = [int][Math]::Round(128.0 * $stretchX)
        $destX = [int][Math]::Round($stageCenterX - ($stageCenterX * $stretchX))
        $destRect = New-Object System.Drawing.Rectangle $destX, 0, $destWidth, 128
        $sourceRect = New-Object System.Drawing.Rectangle 0, 0, 128, 128
        $graphics.DrawImage($stage, $destRect, $sourceRect, [System.Drawing.GraphicsUnit]::Pixel)
        $graphics.Dispose()
        $stage.Dispose()
        $stage = $stretched
    }

    # Small tilt, rotated around the visible body center.
    $angle = [double]$Options.Angle
    if ([Math]::Abs($angle) -gt 0.001) {
        $bounds = Get-OpaqueBounds $stage
        $pivotX = ($bounds.Left + $bounds.Right) / 2.0
        $pivotY = ($bounds.Top + $bounds.Bottom) / 2.0
        $rotated = New-TransparentBitmap 128 128
        $graphics = New-PixelGraphics $rotated
        $graphics.TranslateTransform($pivotX, $pivotY)
        $graphics.RotateTransform($angle)
        $graphics.TranslateTransform(-$pivotX, -$pivotY)
        $graphics.DrawImageUnscaled($stage, 0, 0)
        $graphics.Dispose()
        $stage.Dispose()
        $stage = $rotated
    }

    return $stage
}

function Add-FrameToSheet(
    [System.Drawing.Bitmap]$Sheet,
    [System.Drawing.Bitmap]$Stage,
    [int]$Column,
    [int]$RowY,
    [int]$ShiftX,
    [int]$ShiftY
) {
    $bounds = Get-OpaqueBounds $Stage
    $targetCenterX = $BodyCenterX + $ShiftX
    $targetBottom = $GroundY + $ShiftY

    $destX = $Column * $CellWidth + [int][Math]::Round($targetCenterX - ($bounds.Width / 2.0))
    $destY = $RowY + $targetBottom - $bounds.Height + 1

    $graphics = New-PixelGraphics $Sheet
    $sourceRect = New-Object System.Drawing.Rectangle $bounds.Left, $bounds.Top, $bounds.Width, $bounds.Height
    $destRect = New-Object System.Drawing.Rectangle $destX, $destY, $bounds.Width, $bounds.Height
    $graphics.DrawImage($Stage, $destRect, $sourceRect, [System.Drawing.GraphicsUnit]::Pixel)
    $graphics.Dispose()
}

function Add-SpeedLines([System.Drawing.Bitmap]$Sheet, [int]$Column, [int]$RowY, [int[]]$Ys) {
    $lineColor = [System.Drawing.Color]::FromArgb(255, 169, 164, 141) # palette cream
    $cellX = $Column * $CellWidth
    $lengths = @(7, 10, 6)

    for ($i = 0; $i -lt $Ys.Count; $i++) {
        $length = $lengths[$i % $lengths.Count]
        $startX = 50 - ($i % 2)
        for ($x = 0; $x -lt $length; $x++) {
            $px = $cellX + $startX + $x
            if ($px -ge ($cellX + $CellWidth)) { break }
            $Sheet.SetPixel($px, $RowY + $Ys[$i], $lineColor)
        }
    }
}

# frame = source column from the left-facing walk row
$hurtOptions = @(
    @{ Frame = 0; Tint = @(255, 255, 255); TintAmount = 0.85; Brightness = 1.00; FlipV = $false; Squash = 1.00; Angle =  0.0; ShiftX = 3; ShiftY = -2 },
    @{ Frame = 1; Tint = @(255,  42,  42); TintAmount = 0.55; Brightness = 1.00; FlipV = $false; Squash = 0.90; Angle = -4.0; ShiftX = 5; ShiftY = -2 },
    @{ Frame = 2; Tint = @(255,  42,  42); TintAmount = 0.30; Brightness = 1.00; FlipV = $false; Squash = 1.00; Angle = -2.0; ShiftX = 3; ShiftY =  0 },
    @{ Frame = 3; Tint = @(  0,   0,   0); TintAmount = 0.00; Brightness = 1.00; FlipV = $false; Squash = 1.00; Angle =  0.0; ShiftX = 0; ShiftY =  0 }
)

$deathOptions = @(
    @{ Frame = 0; Tint = @(255, 255, 255); TintAmount = 0.90; Brightness = 1.00; FlipV = $false; Squash = 1.00; Angle =   0.0; ShiftX = 3; ShiftY = -2 },
    @{ Frame = 1; Tint = @(255,  42,  42); TintAmount = 0.65; Brightness = 0.96; FlipV = $false; Squash = 0.92; Angle =  -5.0; ShiftX = 5; ShiftY = -2 },
    @{ Frame = 1; Tint = @(255,  42,  42); TintAmount = 0.40; Brightness = 0.94; FlipV = $false; Squash = 0.78; Angle =  -9.0; ShiftX = 5; ShiftY = -1 },
    @{ Frame = 2; Tint = @(  0,   0,   0); TintAmount = 0.00; Brightness = 0.90; FlipV = $false; Squash = 0.62; Angle = -12.0; ShiftX = 4; ShiftY =  0 },
    @{ Frame = 2; Tint = @(  0,   0,   0); TintAmount = 0.00; Brightness = 0.90; FlipV = $false; Squash = 0.58; Angle = -15.0; ShiftX = 4; ShiftY =  0 },
    @{ Frame = 2; Tint = @(  0,   0,   0); TintAmount = 0.00; Brightness = 0.95; FlipV = $true;  Squash = 0.66; Angle =  -8.0; ShiftX = 3; ShiftY =  0 },
    @{ Frame = 2; Tint = @(  0,   0,   0); TintAmount = 0.00; Brightness = 0.90; FlipV = $true;  Squash = 0.60; Angle =  -4.0; ShiftX = 2; ShiftY =  0 },
    @{ Frame = 2; Tint = @(  0,   0,   0); TintAmount = 0.00; Brightness = 0.86; FlipV = $true;  Squash = 0.56; Angle =   0.0; ShiftX = 2; ShiftY =  0 }
)

# Lunge attack: crouch/wind-up, launch, strike, follow-through, recover.
$attackOptions = @(
    @{ Frame = 0; Tint = @(  0,   0,   0); TintAmount = 0.00; Brightness = 0.95; FlipV = $false; Squash = 0.92; StretchX = 0.97; Angle =  4.0; ShiftX =  2; ShiftY =  0; SpeedLines = $false },
    @{ Frame = 1; Tint = @(  0,   0,   0); TintAmount = 0.00; Brightness = 1.00; FlipV = $false; Squash = 1.00; StretchX = 1.05; Angle = -4.0; ShiftX = -2; ShiftY = -1; SpeedLines = $true },
    @{ Frame = 2; Tint = @(  0,   0,   0); TintAmount = 0.00; Brightness = 1.00; FlipV = $false; Squash = 0.98; StretchX = 1.15; Angle = -8.0; ShiftX = -7; ShiftY = -1; SpeedLines = $true },
    @{ Frame = 3; Tint = @(  0,   0,   0); TintAmount = 0.00; Brightness = 1.00; FlipV = $false; Squash = 1.00; StretchX = 1.07; Angle = -4.0; ShiftX = -4; ShiftY =  0; SpeedLines = $true },
    @{ Frame = 0; Tint = @(  0,   0,   0); TintAmount = 0.00; Brightness = 1.00; FlipV = $false; Squash = 1.00; StretchX = 1.00; Angle =  0.0; ShiftX = -1; ShiftY =  0; SpeedLines = $false }
)

if (-not (Test-Path -LiteralPath $SourcePath)) {
    throw "Source sprite sheet not found: $SourcePath"
}

$source = [System.Drawing.Bitmap]::FromFile((Resolve-Path -LiteralPath $SourcePath))
$sheet = New-TransparentBitmap ($CellWidth * $DeathFrames) ($CellHeight * 2)
$attackSheet = New-TransparentBitmap ($CellWidth * $AttackFrames) $CellHeight
$sourceFrames = @{}
for ($i = 0; $i -lt 4; $i++) {
    $sourceFrames[$i] = Get-SourceFrame $source $i
}

try {
    for ($i = 0; $i -lt $HurtFrames; $i++) {
        $options = $hurtOptions[$i]
        $cell = New-ShadedFrame $sourceFrames[$options.Frame] $options.Tint $options.TintAmount $options.Brightness
        $stage = New-StagedFrame $cell $options
        Add-FrameToSheet $sheet $stage $i 0 $options.ShiftX $options.ShiftY
        $stage.Dispose()
        $cell.Dispose()
    }

    for ($i = 0; $i -lt $DeathFrames; $i++) {
        $options = $deathOptions[$i]
        $cell = New-ShadedFrame $sourceFrames[$options.Frame] $options.Tint $options.TintAmount $options.Brightness
        $stage = New-StagedFrame $cell $options
        Add-FrameToSheet $sheet $stage $i $CellHeight $options.ShiftX $options.ShiftY
        $stage.Dispose()
        $cell.Dispose()
    }

    for ($i = 0; $i -lt $AttackFrames; $i++) {
        $options = $attackOptions[$i]
        $cell = New-ShadedFrame $sourceFrames[$options.Frame] $options.Tint $options.TintAmount $options.Brightness
        $stage = New-StagedFrame $cell $options
        Add-FrameToSheet $attackSheet $stage $i 0 $options.ShiftX $options.ShiftY
        if ($options.ContainsKey('SpeedLines') -and $options.SpeedLines) {
            $speedLineRows = switch ($i) {
                1 { @(20, 26) }
                2 { @(19, 24, 29) }
                3 { @(21, 27) }
                default { @() }
            }
            if ($speedLineRows.Count -gt 0) {
                Add-SpeedLines $attackSheet $i 0 $speedLineRows
            }
        }
        $stage.Dispose()
        $cell.Dispose()
    }

    $outputDirectory = Split-Path -Parent $OutputPath
    if (-not (Test-Path -LiteralPath $outputDirectory)) {
        New-Item -ItemType Directory -Path $outputDirectory | Out-Null
    }
    $attackOutputDirectory = Split-Path -Parent $AttackOutputPath
    if (-not (Test-Path -LiteralPath $attackOutputDirectory)) {
        New-Item -ItemType Directory -Path $attackOutputDirectory | Out-Null
    }

    $sheet.Save($OutputPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $attackSheet.Save($AttackOutputPath, [System.Drawing.Imaging.ImageFormat]::Png)
    Write-Host "Wrote $OutputPath ($($sheet.Width)x$($sheet.Height))"
    Write-Host "Wrote $AttackOutputPath ($($attackSheet.Width)x$($attackSheet.Height))"
}
finally {
    foreach ($frame in $sourceFrames.Values) { $frame.Dispose() }
    $attackSheet.Dispose()
    $sheet.Dispose()
    $source.Dispose()
}
