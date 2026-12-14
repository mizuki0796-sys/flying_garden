param(
    [string]$OutputDirectory = (Join-Path $PSScriptRoot 'run-green')
)

$ErrorActionPreference = 'Stop'
$skillRoot = 'C:\Users\USER\.codex\skills\sprite-gen'
$launcher = Join-Path $skillRoot 'run-sprite-gen.ps1'
$python = Join-Path $skillRoot '.venv\Scripts\python.exe'
$ffmpeg = Join-Path $skillRoot '.tools\ffmpeg-9.0.2-essentials_build\bin\ffmpeg.exe'
$source = Join-Path $skillRoot 'docs\assets\attack-slime.gif'

if (Test-Path -LiteralPath $OutputDirectory) {
    throw "Output already exists. Pass a new -OutputDirectory: $OutputDirectory"
}
New-Item -ItemType Directory -Path $OutputDirectory | Out-Null
Copy-Item -LiteralPath $source -Destination (Join-Path $OutputDirectory 'upstream-example.gif')

# Format conversion only: three repeats of the upstream animation on a key color.
# This is a local processing test, not AI image-to-video generation.
$clip = Join-Path $OutputDirectory 'example-keyed.mp4'
& $ffmpeg -v error -stream_loop 2 -ignore_loop 1 -i $source -f lavfi -i 'color=c=0x00FF00:s=326x310:r=25' -filter_complex '[1:v][0:v]overlay=16:16:shortest=1,format=yuv420p' -t 3.36 -r 25 -c:v libx264 -crf 10 -an $clip
if ($LASTEXITCODE -ne 0) { throw 'FFmpeg example conversion failed' }

& $launcher video-frames --clip $clip --out-dir (Join-Path $OutputDirectory 'frames') --key green
if ($LASTEXITCODE -ne 0) { throw 'sprite-gen video-frames failed' }
$framesReport = Get-Content -Raw -LiteralPath (Join-Path $OutputDirectory 'frames\frames.report.json') | ConvertFrom-Json

& $launcher video-loop --frames-dir (Join-Path $OutputDirectory 'frames\keyed') --out-dir (Join-Path $OutputDirectory 'loop') --fps $framesReport.fps --gif-fps 25 --state attack --cycle periodic --min-len 14 --max-len 40 --repair off --name slime-attack
if ($LASTEXITCODE -ne 0) { throw 'sprite-gen video-loop failed' }

& $python (Join-Path $PSScriptRoot 'verify-result.py') --run-dir $OutputDirectory --source $source
if ($LASTEXITCODE -ne 0) { throw 'Local output verification failed' }
