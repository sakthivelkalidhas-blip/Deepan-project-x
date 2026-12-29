#!/usr/bin/env python3
"""Report texture dimensions, source footprint, and configured mobile import limits."""
import hashlib
import json
import struct
from pathlib import Path

REPORT = Path("build/reports/texture_budget.json")
EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp"}


def dimensions(path: Path):
    with path.open("rb") as stream:
        header = stream.read(32)
    if header.startswith(b"\x89PNG\r\n\x1a\n") and len(header) >= 24:
        return struct.unpack(">II", header[16:24])
    if header[:2] == b"\xff\xd8":
        data = path.read_bytes()
        i = 2
        while i + 9 < len(data):
            if data[i] != 0xFF:
                i += 1
                continue
            marker = data[i + 1]
            i += 2
            if marker in (0xD8, 0xD9) or 0xD0 <= marker <= 0xD7:
                continue
            if i + 2 > len(data):
                break
            length = int.from_bytes(data[i:i + 2], "big")
            if marker in (0xC0, 0xC1, 0xC2, 0xC3, 0xC5, 0xC6, 0xC7, 0xC9, 0xCA, 0xCB, 0xCD, 0xCE, 0xCF):
                return int.from_bytes(data[i + 5:i + 7], "big"), int.from_bytes(data[i + 3:i + 5], "big")
            i += max(length, 2)
    return None


def main():
    files = [p for p in Path("assets").rglob("*") if p.is_file() and p.suffix.lower() in EXTENSIONS]
    rows = []
    duplicates = {}
    for path in files:
        data = path.read_bytes()
        dims = dimensions(path)
        digest = hashlib.sha256(data).hexdigest()
        duplicates.setdefault(digest, []).append(str(path))
        sidecar = Path(str(path) + ".import")
        import_text = sidecar.read_text(encoding="utf-8") if sidecar.exists() else ""
        rows.append({
            "file": str(path),
            "bytes": len(data),
            "width": dims[0] if dims else None,
            "height": dims[1] if dims else None,
            "import_compress_mode_2": "compress/mode=2" in import_text,
            "mipmaps_enabled": "mipmaps/generate=true" in import_text,
            "import_size_limit_2048": "process/size_limit=2048" in import_text,
        })
    report = {
        "files_scanned": len(rows),
        "source_bytes": sum(row["bytes"] for row in rows),
        "over_2048": [row for row in rows if row["width"] and max(row["width"], row["height"]) > 2048],
        "not_configured": [row["file"] for row in rows if not row["import_compress_mode_2"]],
        "duplicate_groups": [paths for paths in duplicates.values() if len(paths) > 1],
        "largest_files": sorted(rows, key=lambda row: row["bytes"], reverse=True)[:20],
    }
    REPORT.parent.mkdir(parents=True, exist_ok=True)
    REPORT.write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(f"Texture audit: {len(rows)} images, {report['source_bytes'] / (1024 * 1024):.1f} MiB source data.")
    print(f"Images above 2048 px: {len(report['over_2048'])}; duplicate groups: {len(report['duplicate_groups'])}.")
    print(f"Mobile import settings missing: {len(report['not_configured'])}.")
    print(f"Texture audit report: {REPORT}")


if __name__ == "__main__":
    main()
