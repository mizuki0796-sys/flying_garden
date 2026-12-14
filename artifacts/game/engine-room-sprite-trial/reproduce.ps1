$ErrorActionPreference = 'Stop'
$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$godotBinary = Join-Path $projectRoot '.codex_tmp\godot-4.7.2\Godot_v4.7.2-stable_win64.exe'
$gamePath = Join-Path $projectRoot 'game'
$logFile = Join-Path $PSScriptRoot 'godot.log'
$process = Start-Process -FilePath $godotBinary -ArgumentList @('--path', ('"' + $gamePath + '"'), '--script', 'res://tests/engine_room_sprite_preview.gd', '--rendering-method', 'gl_compatibility', '--audio-driver', 'Dummy', '--position', '-20000,-20000', '--log-file', ('"' + $logFile + '"')) -WindowStyle Hidden -PassThru
if (-not $process.WaitForExit(60000)) {
    throw "Render is still running (PID $($process.Id)); inspect godot.log before exporting."
}
if ($process.ExitCode -ne 0) { throw "Godot failed: $($process.ExitCode)" }
$skillRoot = 'C:\Users\USER\.codex\skills\sprite-gen'
& (Join-Path $skillRoot '.venv\Scripts\python.exe') (Join-Path $projectRoot 'game\art_templates\complex_ui\export_sprite_trial.py') --skill-root $skillRoot
if ($LASTEXITCODE -ne 0) { throw 'Export or scope verification failed' }
