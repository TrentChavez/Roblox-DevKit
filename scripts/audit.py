# SPDX-License-Identifier: MIT
"""Repository hygiene checks, not a legal clearance or similarity detector."""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
errors = []
count = 0
for path in ROOT.rglob("*"):
    relative = path.relative_to(ROOT)
    if any(part in {".git", ".tools", "build", "__pycache__"} for part in relative.parts):
        continue
    if not path.is_file():
        continue
    if path.is_symlink():
        errors.append(f"{relative}: symbolic link not allowed")
        continue
    if path.suffix not in {".luau", ".md", ".json", ".yml", ".yaml", ".py", ".sh", ".txt", ".toml", ""} and path.name not in {".gitignore", ".editorconfig", ".luaurc"}:
        errors.append(f"{relative}: unexpected file type")
    if path.suffix == ".luau":
        count += 1
        source = path.read_text()
        if not source.startswith("--!strict\n-- SPDX-License-Identifier: MIT"):
            errors.append(f"{relative}: missing strict/SPDX markers")
        if re.search(r"rbxassetid://\d+", source):
            errors.append(f"{relative}: unapproved Roblox asset ID")
        if re.search(r"require\s*\(\s*\d+", source):
            errors.append(f"{relative}: remote numeric module require")
        if re.search(r"\bloadstring\s*\(", source):
            errors.append(f"{relative}: dynamic execution")
if "MIT License" not in (ROOT / "LICENSE").read_text():
    errors.append("Missing MIT license")
lock = json.loads((ROOT / "toolchain.lock.json").read_text())
if lock["runtimePackages"]:
    errors.append("Review new runtime dependency before shipping")
for tool in lock["tools"]:
    if not re.fullmatch(r"[a-f0-9]{64}", tool["sha256"]):
        errors.append(f"{tool['name']}: invalid SHA256")
    if not tool["url"].startswith(("https://github.com/", "https://raw.githubusercontent.com/")):
        errors.append(f"{tool['name']}: unexpected download host")
for action in lock["githubActions"]:
    if not re.fullmatch(r"[a-f0-9]{40}", action["ref"]):
        errors.append(f"{action['name']}: unpinned action")
workflow = (ROOT / ".github/workflows/ci.yml").read_text()
for name, ref in re.findall(r"uses:\s*([^@\s]+)@([^\s#]+)", workflow):
    if not any(a["name"] == name and a["ref"] == ref for a in lock["githubActions"]):
        errors.append(f"{name}: action absent from lock")
for issue in errors:
    print("FAIL", issue)
print(f"Audited {count} strict Luau files; {len(errors)} issue(s).")
sys.exit(bool(errors))
