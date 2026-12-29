#!/usr/bin/env python3
"""Apply a mobile-friendly Godot import budget to image sidecar files.

Run after the first Godot import. Source images remain untouched; Godot reimports
them into GPU-compressed, mipmapped resources with a 2048-pixel size ceiling.
"""
from pathlib import Path
import re

ROOTS = (Path("assets"),)
IMAGE_EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp"}
SETTINGS = {
    "compress/mode": "2",
    "compress/high_quality": "false",
    "compress/lossy_quality": "0.75",
    "mipmaps/generate": "true",
    "process/size_limit": "2048",
}


def update_params(text: str) -> str:
    lines = text.splitlines()
    params_start = -1
    params_end = len(lines)
    for index, line in enumerate(lines):
        if line.strip() == "[params]":
            params_start = index
            for later in range(index + 1, len(lines)):
                if lines[later].strip().startswith("[") and lines[later].strip().endswith("]"):
                    params_end = later
                    break
            break
    if params_start < 0:
        if lines and lines[-1].strip():
            lines.append("")
        lines.append("[params]")
        params_start = len(lines) - 1
        params_end = len(lines)
    block = lines[params_start + 1:params_end]
    for key, value in SETTINGS.items():
        pattern = re.compile(r"^\s*" + re.escape(key) + r"\s*=")
        matches = [i for i, line in enumerate(block) if pattern.match(line)]
        replacement = f'{key}={value}'
        if matches:
            block[matches[0]] = replacement
            for duplicate in reversed(matches[1:]):
                del block[duplicate]
        else:
            block.append(replacement)
    lines[params_start + 1:params_end] = block
    return "\n".join(lines) + "\n"


def main() -> int:
    updated = 0
    missing = 0
    for root in ROOTS:
        for image in root.rglob("*"):
            if not image.is_file() or image.suffix.lower() not in IMAGE_EXTENSIONS:
                continue
            sidecar = Path(str(image) + ".import")
            if not sidecar.exists():
                missing += 1
                continue
            original = sidecar.read_text(encoding="utf-8")
            modified = update_params(original)
            if modified != original:
                sidecar.write_text(modified, encoding="utf-8")
                updated += 1
    print(f"Configured {updated} texture import sidecars; {missing} images had no generated sidecar.")
    print("Mobile import budget: GPU compression, mipmaps, maximum imported dimension 2048.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
