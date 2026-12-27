# SPDX-License-Identifier: MIT
"""Linux CI tool installer; downloads only pinned artifacts and checks bytes."""
import hashlib
import io
import json
import pathlib
import stat
import urllib.request
import zipfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
TOOLS = ROOT / ".tools"
TOOLS.mkdir(exist_ok=True)
lock = json.loads((ROOT / "toolchain.lock.json").read_text())
allowed = {"luau", "luau-analyze", "luau-compile", "rojo", "luau-lsp"}
for tool in lock["tools"]:
    print("Fetching", tool["name"], tool["version"], flush=True)
    req = urllib.request.Request(tool["url"], headers={"User-Agent": "Roblox-DevKit-CI"})
    with urllib.request.urlopen(req, timeout=90) as response:
        payload = response.read(75_000_001)
    if len(payload) > 75_000_000 or hashlib.sha256(payload).hexdigest() != tool["sha256"]:
        raise SystemExit(f"Checksum mismatch: {tool['name']}")
    if tool["archive"]:
        with zipfile.ZipFile(io.BytesIO(payload)) as zip_file:
            for item in zip_file.infolist():
                name = pathlib.PurePosixPath(item.filename).name
                if name in allowed and not item.is_dir():
                    output = TOOLS / name
                    output.write_bytes(zip_file.read(item))
                    output.chmod(output.stat().st_mode | stat.S_IXUSR)
    else:
        (TOOLS / tool["filename"]).write_bytes(payload)
for name in allowed | {"globalTypes.d.luau"}:
    if not (TOOLS / name).is_file():
        raise SystemExit(f"Missing tool: {name}")
print("All pinned tool artifacts verified.")
