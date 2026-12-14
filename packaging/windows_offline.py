"""Export the Windows game with its bundled asset and engine notices."""
import argparse
import os
from pathlib import Path
import subprocess
import zipfile


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "artifacts/elder-windows"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--kit", type=Path, default=OUT,
                        help="Directory containing the Godot notices under licenses/")
    args = parser.parse_args()
    licenses = args.kit / "licenses"
    contents = {
        "licenses/Godot-LICENSE.txt": licenses / "Godot-LICENSE.txt",
        "licenses/Godot-COPYRIGHT.txt": licenses / "Godot-COPYRIGHT.txt",
        "licenses/lucide-LICENSE.txt": ROOT / "game/assets/ui/lucide/LICENSE",
        "licenses/THIRD_PARTY_NOTICES.md": ROOT / "game/THIRD_PARTY_NOTICES.md",
    }
    for path in contents.values():
        if not path.is_file():
            parser.error(f"Missing license file: {path}")

    OUT.mkdir(parents=True, exist_ok=True)
    exe = OUT / "空中旅人.exe"
    subprocess.run([args.godot, "--headless", "--path", str(ROOT / "game"),
                    "--export-release", "Windows Offline", str(exe)], check=True)
    for path in [exe, exe.with_suffix(".pck")]:
        contents[path.name] = path
    target = OUT.parent / "空中旅人-Windows-x64-offline.zip"
    temporary = target.with_suffix(".zip.part")
    with zipfile.ZipFile(temporary, "w", zipfile.ZIP_DEFLATED, compresslevel=1) as archive:
        for name, path in contents.items():
            archive.write(path, name)
    os.replace(temporary, target)
    print(target)


if __name__ == "__main__":
    main()
