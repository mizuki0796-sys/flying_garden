"""Re-export the game and bundle the verified Windows CPU runtime from the offline kit."""
import argparse
import hashlib
import os
from pathlib import Path
import subprocess
import zipfile


ROOT = Path(__file__).resolve().parents[1]
MODEL_SHA256 = "6a1a2eb6d15622bf3c96857206351ba97e1af16c30d7a74ee38970e434e9407e"
RUNTIME = [
    "grandpa.gguf", "llama-completion.exe", "llama-completion-impl.dll",
    "llama-common.dll", "llama.dll", "ggml.dll", "ggml-base.dll",
    "libomp.dll", "ggml-cpu-x64.dll", "msvcp140.dll", "vcruntime140.dll",
    "vcruntime140_1.dll", "vcruntime140_threads.dll",
]
LICENSES = [
    "Godot-LICENSE.txt", "Godot-COPYRIGHT.txt", "llama.cpp-LICENSE.txt",
    "Qwen-LICENSE.txt", "LICENSE-LLVM-OpenMP", "lucide-LICENSE.txt",
    "THIRD_PARTY_NOTICES.md",
]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--kit", type=Path, default=ROOT / "artifacts/elder-windows",
                        help="Unpacked player bundle containing offline/ and licenses/")
    args = parser.parse_args()
    kit = args.kit.resolve()
    runtime = kit / "offline"
    contents = {Path("offline") / name: runtime / name for name in RUNTIME}
    for dll in runtime.glob("ggml-cpu-*.dll"):
        contents[Path("offline") / dll.name] = dll
    for name in LICENSES:
        contents[Path("licenses") / name] = kit / "licenses" / name
    contents[Path("licenses/THIRD_PARTY_NOTICES.md")] = ROOT / "game/THIRD_PARTY_NOTICES.md"
    for path in contents.values():
        if not path.is_file():
            parser.error(f"Missing offline kit file: {path}")
    with (runtime / "grandpa.gguf").open("rb") as model:
        if hashlib.file_digest(model, "sha256").hexdigest() != MODEL_SHA256:
            parser.error("Qwen GGUF checksum mismatch")

    out = ROOT / "artifacts/elder-windows"
    out.mkdir(parents=True, exist_ok=True)
    exe = out / "FlyingGarden.exe"
    subprocess.run([args.godot, "--headless", "--path", str(ROOT / "game"),
                    "--export-release", "Windows Offline", str(exe)], check=True)
    for path in [exe, exe.with_suffix(".pck")]:
        contents[Path(path.name)] = path
    target = out.parent / "FlyingGarden-Windows-x64-offline.zip"
    temporary = target.with_suffix(".zip.part")
    with zipfile.ZipFile(temporary, "w", zipfile.ZIP_DEFLATED, compresslevel=1) as archive:
        for name, path in contents.items():
            archive.write(path, name)
    os.replace(temporary, target)
    print(target)


if __name__ == "__main__":
    main()
