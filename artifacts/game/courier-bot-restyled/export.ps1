param([Parameter(Mandatory)] [string] $SourceFrames)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$master = [Drawing.Bitmap]::new((Join-Path $PSScriptRoot 'paint-master.png'))
$outline = [Drawing.ColorTranslator]::FromHtml('#201929')
$fallback = @{
    '0E1B18'='201929'; '5A3A1C'='5B3229'; '8C5A2E'='A25928'
    'A86018'='CA7730'; 'A84818'='943E24'; 'D87818'='D96A29'
    'F09018'='F99844'; 'F7D96A'='FFDD85'
}
# Source rectangles on the painted master and their corresponding logical rectangles on pose 0.
# Outboard propellers inherit each original pose directly.
$patches = @(
    @(28,2,7,9, 559,71,135,169),
    @(16,11,33,7, 336,235,583,130),
    @(12,17,40,4, 300,360,654,59),
    @(14,21,36,23, 335,418,576,400),
    @(18,43,28,5, 398,811,455,75),
    @(20,47,24,14, 398,872,454,306)
)
$bobs = 0,1,2,3,2,1
for ($i = 0; $i -lt 6; $i++) {
    $name = 'frame-{0:D3}.png' -f $i
    $original = [Drawing.Bitmap]::new((Join-Path $SourceFrames $name))
    $frame = [Drawing.Bitmap]::new(64,64)
    for ($y=0; $y -lt 64; $y++) {
        $row = $y - $bobs[$i]
        for ($x=0; $x -lt 64; $x++) {
            $pixel = $original.GetPixel($x,$y)
            if (!$pixel.A) { continue }
            $key = '{0:X2}{1:X2}{2:X2}' -f $pixel.R,$pixel.G,$pixel.B
            $color = $pixel
            if ($fallback.ContainsKey($key)) {
                $color = [Drawing.ColorTranslator]::FromHtml('#'+$fallback[$key])
            }
            if ($key -ne '0E1B18') {
                foreach ($patch in $patches) {
                    $left,$top,$w,$h,$sx,$sy,$sw,$sh = $patch
                    if ($x -lt $left -or $x -ge $left+$w -or $row -lt $top -or $row -ge $top+$h) { continue }
                    $u = [math]::Floor($sx + ($x-$left+0.5)*$sw/$w)
                    $v = [math]::Floor($sy + ($row-$top+0.5)*$sh/$h)
                    $sample = $master.GetPixel($u,$v)
                    if ($sample.A -gt 180) { $color = [Drawing.Color]::FromArgb(255,$sample.R,$sample.G,$sample.B) }
                }
            }
            $frame.SetPixel($x,$y,$color)
        }
    }
    $frame.Save((Join-Path $PSScriptRoot "frames/$name"))
    $original.Dispose()
    $frame.Dispose()
}
$master.Dispose()
