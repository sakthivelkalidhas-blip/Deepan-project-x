#!/usr/bin/env python3
"""Structural audit for the project's animated glTF character assets."""
from __future__ import annotations

import json
import struct
import sys
from pathlib import Path

ROOT = Path("assets/glb")
REPORT = Path("build/reports/character_asset_audit.json")


def inspect(path: Path) -> dict:
    data = path.read_bytes()
    if len(data) < 20:
        raise ValueError("file is shorter than a GLB header")
    magic, version, declared_size, json_length, chunk_type = struct.unpack_from("<4sIIII", data, 0)
    if magic != b"glTF":
        raise ValueError("invalid GLB magic")
    if version != 2:
        raise ValueError(f"expected glTF 2.0 container, found version {version}")
    if declared_size != len(data):
        raise ValueError(f"header size {declared_size} differs from file size {len(data)}")
    if chunk_type != 0x4E4F534A:
        raise ValueError("first GLB chunk is not JSON")
    document = json.loads(data[20:20 + json_length].decode("utf-8").rstrip("\x00"))
    accessors = document.get("accessors", [])
    nodes = document.get("nodes", [])
    skins = document.get("skins", [])
    animations = document.get("animations", [])
    issues: list[str] = []
    primitive_count = 0
    weighted_count = 0
    jointed_count = 0
    vertex_count = 0

    for mesh_index, mesh in enumerate(document.get("meshes", [])):
        for primitive_index, primitive in enumerate(mesh.get("primitives", [])):
            primitive_count += 1
            attributes = primitive.get("attributes", {})
            has_weights = "WEIGHTS_0" in attributes
            has_joints = "JOINTS_0" in attributes
            weighted_count += int(has_weights)
            jointed_count += int(has_joints)
            if has_weights != has_joints:
                issues.append(f"mesh {mesh_index} primitive {primitive_index}: JOINTS_0/WEIGHTS_0 mismatch")
            if "POSITION" in attributes and attributes["POSITION"] < len(accessors):
                vertex_count += int(accessors[attributes["POSITION"]].get("count", 0))
            for attribute_name in ("POSITION", "JOINTS_0", "WEIGHTS_0"):
                accessor_index = attributes.get(attribute_name)
                if accessor_index is not None and not 0 <= accessor_index < len(accessors):
                    issues.append(f"mesh {mesh_index} primitive {primitive_index}: invalid {attribute_name} accessor")

    for skin_index, skin in enumerate(skins):
        if not skin.get("joints"):
            issues.append(f"skin {skin_index}: no joint nodes")
        for joint in skin.get("joints", []):
            if not 0 <= joint < len(nodes):
                issues.append(f"skin {skin_index}: joint node index {joint} is out of range")
        skeleton = skin.get("skeleton")
        if skeleton is not None and not 0 <= skeleton < len(nodes):
            issues.append(f"skin {skin_index}: skeleton node index {skeleton} is out of range")

    for animation_index, animation in enumerate(animations):
        if not animation.get("channels"):
            issues.append(f"animation {animation_index} ({animation.get('name', 'unnamed')}): no channels")
        for channel in animation.get("channels", []):
            target = channel.get("target", {}).get("node")
            if target is not None and not 0 <= target < len(nodes):
                issues.append(f"animation {animation_index}: target node {target} is out of range")

    return {
        "file": str(path),
        "bytes": len(data),
        "nodes": len(nodes),
        "meshes": len(document.get("meshes", [])),
        "primitives": primitive_count,
        "vertices": vertex_count,
        "skins": len(skins),
        "skin_joint_count": sum(len(s.get("joints", [])) for s in skins),
        "weighted_primitives": weighted_count,
        "jointed_primitives": jointed_count,
        "animations": [a.get("name", f"animation_{i}") for i, a in enumerate(animations)],
        "issues": issues,
    }


def main() -> int:
    REPORT.parent.mkdir(parents=True, exist_ok=True)
    files = sorted(ROOT.glob("q-*.glb"))
    results = []
    errors = []
    for path in files:
        try:
            results.append(inspect(path))
        except Exception as exc:
            errors.append({"file": str(path), "error": str(exc)})
    report = {
        "character_files_scanned": len(files),
        "animated_files": sum(bool(item["animations"]) for item in results),
        "skinned_files": sum(bool(item["skins"]) for item in results),
        "weighted_files": sum(item["weighted_primitives"] > 0 for item in results),
        "files": results,
        "errors": errors,
    }
    REPORT.write_text(json.dumps(report, indent=2), encoding="utf-8")
    for item in results:
        print(
            f"{item['file']}: skins={item['skins']} joints={item['skin_joint_count']} "
            f"animations={len(item['animations'])} weighted_primitives={item['weighted_primitives']}"
        )
        for issue in item["issues"]:
            print(f"  WARNING: {issue}")
    for error in errors:
        print(f"ERROR: {error['file']}: {error['error']}", file=sys.stderr)
    if not files:
        print(f"No q-*.glb character assets found in {ROOT}", file=sys.stderr)
        return 1
    if errors or any(item["issues"] for item in results):
        return 1
    print(f"Character asset audit report: {REPORT}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
