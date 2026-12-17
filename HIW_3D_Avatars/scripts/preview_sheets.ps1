param([Parameter(Mandatory=$true)][string]$PreviewDirectory)
Add-Type -AssemblyName System.Drawing
$root = (Resolve-Path -LiteralPath $PreviewDirectory).Path

function Write-PreviewSheet($filename, $suffixes, $labels, $width, $height) {
    $rowHeight = $height + 32
    $bitmap = [Drawing.Bitmap]::new($width * $suffixes.Count, $rowHeight * 2)
    $graphics = [Drawing.Graphics]::FromImage($bitmap)
    $font = [Drawing.Font]::new('Segoe UI', 14, [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
    try {
        $graphics.Clear([Drawing.Color]::FromArgb(25,32,34))
        $graphics.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
        $names = @('Adam','Eve')
        for ($row = 0; $row -lt $names.Count; $row++) {
            for ($col = 0; $col -lt $suffixes.Count; $col++) {
                $part = $names[$row].ToLowerInvariant() + '_' + $suffixes[$col] + '.png'
                $picture = [Drawing.Image]::FromFile((Join-Path $root $part))
                try {
                    $x = $col * $width
                    $y = $row * $rowHeight
                    $graphics.DrawImage($picture, $x, $y, $width, $height)
                    $label = $names[$row] + '  /  ' + $labels[$col]
                    $graphics.DrawString($label,$font,[Drawing.Brushes]::White,$x+12,$y+$height+5)
                } finally { $picture.Dispose() }
            }
        }
        $bitmap.Save((Join-Path $root $filename),[Drawing.Imaging.ImageFormat]::Png)
    } finally {
        $font.Dispose()
        $graphics.Dispose()
        $bitmap.Dispose()
    }
}
Write-PreviewSheet 'turnarounds.png' @('front','side','back') @('Front','Side','Back') 320 394
Write-PreviewSheet 'expressions.png' @('face_neutral','face_smile','face_serious','face_frustrated') @('Normal','Smile','Serious','Frustrated') 304 352

