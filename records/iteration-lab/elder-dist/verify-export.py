"""Check both archived Windows builds with their respective offline dialogue tests."""
from contextlib import ExitStack
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import zipfile

cache = Path(__file__).resolve().parent
artifacts = cache.parents[1] / "artifacts"
tests = artifacts / "backups/爷爷旧发布工程-20261213/game/tests"
december = artifacts / "backups/爷爷点选对话前-20261213/空中旅人.pck"


def verify(exe, app, test):
    folder = exe.parent
    app.mkdir()
    log = app / "qa-export.log"
    probe = app / "probe.gd"
    source = (tests / test).read_text("utf8")
    # The later test runs as a SceneTree in the editor and as an autoload in the player.
    if source.startswith("extends SceneTree"):
        source = source.replace("extends SceneTree", "extends Node").replace("func _init()", "func _ready()")
        source = source.replace("await process_frame", "await get_tree().process_frame")
        source = source.replace("root.add_child", "get_tree().root.add_child")
        source = source.replace("await create_timer", "await get_tree().create_timer").replace("quit(", "get_tree().quit(")
    probe.write_text(source, "utf8")
    override = folder / "override.cfg"
    with override.open("x", encoding="utf8") as config:
        config.write(f'[autoload]\nOfflineTest="{probe.as_posix()}"\n')
    try:
        result = subprocess.run([exe, "--headless", "--log-file", log, "--quit-after", "2800", "--max-fps", "120"],
                                cwd=folder, env={**os.environ, "APPDATA": str(app)}, timeout=55)
        output = log.read_text("utf8")
        print(app.name, output)
        result.check_returncode()
        if "OFFLINE ELDER: 0 failures" not in output:
            raise RuntimeError(f"{test} did not finish successfully")
    finally:
        override.unlink()


with tempfile.TemporaryDirectory(dir=cache) as temp:
    stage = Path(temp)
    player = cache / "player-unpacked"
    if not player.exists():
        player = stage / "player"
        with zipfile.ZipFile(artifacts / "FlyingGarden-Windows-x64-offline.zip") as bundle:
            bundle.extractall(player)
    exe = player / "FlyingGarden.exe"
    verify(exe, stage / "20261120", "elder_offline_20261120.gd")
    # Both builds look for offline/ next to the executable and a PCK with the same basename.
    with ExitStack() as cleanup:
        restored = player / "空中旅人.exe"
        for source, dest in [(exe, restored), (december, restored.with_suffix(".pck"))]:
            with source.open("rb") as src, dest.open("xb") as target:
                cleanup.callback(dest.unlink)
                shutil.copyfileobj(src, target)
        verify(restored, stage / "20261207", "elder_offline_test.gd")
