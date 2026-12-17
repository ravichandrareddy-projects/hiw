Add-Type -AssemblyName System.Drawing
$folder = Join-Path $PSScriptRoot '../v2/previews'
function Save-ReviewSheet($name, $states, $labels, $width, $height) {
    $margin = 14
    $header = 36
    $rows = @('Adam','Eve')
    $canvas = [Drawing.Bitmap]::new($margin+($width+$margin)*$states.Count, $margin+($height+$header+$margin)*2)
    $g = [Drawing.Graphics]::FromImage($canvas)
    $font = [Drawing.Font]::new('Segoe UI', 12)
    $brush = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(235,240,239))
    try {
        $g.Clear([Drawing.Color]::FromArgb(28,36,39))
        $g.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        for ($i=0; $i -lt $rows.Count; $i++) {
            for ($j=0; $j -lt $states.Count; $j++) {
                $x = $margin+($width+$margin)*$j
                $y = $margin+($height+$header+$margin)*$i
                $path = Join-Path $folder ($rows[$i].ToLower()+'_'+$states[$j]+'.png')
                $photo = [Drawing.Image]::FromFile($path)
                try { $g.DrawImage($photo,$x,$y,$width,$height) } finally { $photo.Dispose() }
                $g.DrawString(($rows[$i]+'  /  '+$labels[$j]),$font,$brush,$x+2,$y+$height+7)
            }
        }
        $canvas.Save((Join-Path $folder $name), [Drawing.Imaging.ImageFormat]::Png)
    } finally { $g.Dispose(); $canvas.Dispose(); $font.Dispose(); $brush.Dispose() }
}
Save-ReviewSheet 'faces-v1-v2.png' @('v1_neutral','v2_neutral','v2_smile','v2_blink') @('V1 neutral','V2 neutral','V2 smile','V2 blink') 250 280
Save-ReviewSheet 'pose-review.png' @('v2_front','v2_side','v2_back') @('Front','Profile','Back') 210 332
