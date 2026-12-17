Add-Type -AssemblyName System.Drawing
$directory = Join-Path $PSScriptRoot '../lobby/previews'
$canvas = [Drawing.Bitmap]::new(1440, 890)
$brush = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(210, 222, 227))
$highlight = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(86, 229, 177))
$graphics = [Drawing.Graphics]::FromImage($canvas)
$title = [Drawing.Font]::new('Segoe UI', 22, [Drawing.FontStyle]::Bold)
$caption = [Drawing.Font]::new('Segoe UI', 13)
try {
  $graphics.Clear([Drawing.Color]::FromArgb(20, 30, 36))
  $graphics.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $graphics.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
  $graphics.DrawString('HIW    /    LIVING AVATAR', $title, $highlight, 24, 15)
  $graphics.DrawString('V2     •     Blender     /     Mobile GLB', $caption, $brush, 1110, 29)
  $subjects = @('Adam','Eve')
  $views = @('face','smile','blink','profile','hair')
  $labels = @('Neutral','Smile','Blink','Profile','Hair')
  for ($i=0; $i -lt 2; $i++) {
    $y = 82 + 398 * $i
    $graphics.DrawString($subjects[$i], $title, $brush, 24, $y)
    for ($j=0; $j -lt $views.Length; $j++) {
      $x = 28 + 280 * $j
      $picture = [Drawing.Image]::FromFile((Join-Path $directory ($subjects[$i] + '-' + $views[$j] + '.png')))
      try {
        $width = [int](285 * $picture.Width / $picture.Height)
        $graphics.DrawImage($picture, $x, $y+49, $width, 285)
      } finally { $picture.Dispose() }
      $graphics.DrawString($labels[$j], $caption, $brush, $x, $y+340)
    }
  }
  $canvas.Save((Join-Path $directory 'HIW-lobby.png'), [Drawing.Imaging.ImageFormat]::Png)
  if (Test-Path (Join-Path $directory 'Eve-portrait.png')) {
    $graphics.Dispose()
    $canvas.Dispose()
    $canvas = [Drawing.Bitmap]::new(1264, 699)
    $graphics = [Drawing.Graphics]::FromImage($canvas)
    $graphics.Clear([Drawing.Color]::FromArgb(20, 30, 36))
    $graphics.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $graphics.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $graphics.DrawString('HIW    /    EVE', $title, $highlight, 22, 12)
    $graphics.DrawString('Blender     /     Mobile GLB', $caption, $brush, 1026, 23)
    $views = @('portrait','full','side')
    $labels = @('Resting expression','Front','Profile')
    $x = 24
    for ($j=0; $j -lt 3; $j++) {
      $picture = [Drawing.Image]::FromFile((Join-Path $directory ('Eve-' + $views[$j] + '.png')))
      try {
        $width = [int](570 * $picture.Width / $picture.Height)
        $graphics.DrawImage($picture, $x, 65, $width, 570)
        $graphics.DrawString($labels[$j], $caption, $brush, $x, 647)
        $x += $width + 22
      } finally { $picture.Dispose() }
    }
    $canvas.Save((Join-Path $directory 'Eve-fit.png'), [Drawing.Imaging.ImageFormat]::Png)
  }
} finally {
  $graphics.Dispose()
  $title.Dispose()
  $caption.Dispose()
  $brush.Dispose()
  $highlight.Dispose()
  $canvas.Dispose()
}
