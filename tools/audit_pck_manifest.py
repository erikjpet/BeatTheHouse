#!/usr/bin/env python3
"""Enumerate a Godot PCK v3 directory and reject development-only content."""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import struct
import sys
from pathlib import Path

MAGIC = b"GDPC"
HEADER_BYTES = 112
FORBIDDEN_PATHS = {
    "assets/art/ui/source_index.json",
    "data/art/art_manifest.json",
}
WINDOWS_IMPORT_SCRIPTS = {
    "scripts/ui/city/import_city_batches.gd",
    "scripts/ui/city/city_mesh_batch.gd",
    "scripts/ui/city/city_surface_tiles.gd",
}
FORBIDDEN_PATHS.update(
    source + suffix
    for source in WINDOWS_IMPORT_SCRIPTS | {
        "scripts/ui/diagnostics/perf_telemetry_overlay.gd",
        "scripts/ui/diagnostics/performance_fixture_setup.gd",
    }
    for suffix in ("", "c", ".remap")
)
FORBIDDEN_PREFIXES = (
    ".tmp/",
    "branding/",
    "builds/",
    "docs/",
    "native/",
    "reports/",
    "review_artifacts/",
    "scripts/tests/",
    "tests/",
    "tools/",
)
FORBIDDEN_SUFFIXES = (
    ".bat", ".cmd", ".env", ".key", ".lock", ".log", ".orig", ".pdb",
    ".pem", ".pfx", ".ps1", ".py", ".pyc", ".sh", ".tmp",
)
ALLOWED_SUFFIXES = (
    ".bin", ".binary", ".bthadpcm", ".bthpcm", ".bthsfx", ".bthstems", ".cfg", ".css", ".csv", ".ctex", ".data", ".dll",
    ".fontdata", ".gd", ".gdc", ".gdextension", ".gdshader", ".glsl", ".gz", ".html",
    ".ico", ".import", ".ini", ".jpeg", ".jpg", ".js", ".json", ".mo",
    ".mp3", ".ogg", ".otf", ".po", ".png", ".res", ".sample", ".scn",
    ".remap", ".shader", ".svg", ".tres", ".tscn", ".ttf", ".txt", ".uid", ".wasm",
    ".wav", ".webp", ".xml",
)
SENSITIVE_FRAGMENTS = ("credential", "private_key", "secret", "token_dump")
RUNTIME_SHADER_INCLUDES = {
    "scripts/ui/city/city_surface.gdshaderinc",
    "scripts/ui/city/route_width.gdshaderinc",
}


def u32(data: bytes, offset: int) -> int:
    return struct.unpack_from("<I", data, offset)[0]


def u64(data: bytes, offset: int) -> int:
    return struct.unpack_from("<Q", data, offset)[0]


def parse_directory(data: bytes, start: int) -> dict | None:
    if start < 0 or start + HEADER_BYTES > len(data) or data[start : start + 4] != MAGIC:
        return None
    version = u32(data, start + 4)
    file_base = u64(data, start + 24)
    directory_offset = u64(data, start + 32) if version >= 3 else 0
    directory_start = start + directory_offset if version >= 3 else start + 100
    if directory_start + 4 > len(data):
        return None
    count = u32(data, directory_start)
    if version not in (2, 3) or count <= 0 or count > 1_000_000:
        return None
    cursor = directory_start + 4
    entries: list[dict] = []
    try:
        for _ in range(count):
            length = u32(data, cursor)
            cursor += 4
            if length <= 0 or length > 1_048_576 or cursor + length > len(data):
                return None
            raw_path = data[cursor : cursor + length]
            cursor += length
            cursor += (-length) % 4
            path = raw_path.rstrip(b"\0").decode("utf-8")
            if not path or "\0" in path:
                return None
            offset = u64(data, cursor)
            size = u64(data, cursor + 8)
            digest = data[cursor + 16 : cursor + 32].hex()
            flags = u32(data, cursor + 32)
            cursor += 36
            entries.append({"path": path.removeprefix("res://"), "offset": offset, "bytes": size, "md5": digest, "flags": flags})
    except (UnicodeDecodeError, struct.error):
        return None
    return {
        "pck_version": version,
        "engine_version": [u32(data, start + 8), u32(data, start + 12), u32(data, start + 16)],
        "pack_offset": start,
        "file_base": file_base,
        "file_count": count,
        "entries": entries,
    }


def find_directory(data: bytes) -> dict:
    positions: list[int] = []
    cursor = 0
    while True:
        found = data.find(MAGIC, cursor)
        if found < 0:
            break
        positions.append(found)
        cursor = found + 1
    for position in reversed(positions):
        parsed = parse_directory(data, position)
        if parsed is not None:
            return parsed
    raise ValueError("no valid unencrypted Godot PCK v2/v3 directory found")


def audit(entries: list[dict]) -> list[str]:
    failures: list[str] = []
    paths: set[str] = set()
    for entry in entries:
        path = str(entry["path"]).replace("\\", "/").lstrip("/")
        lowered = path.lower()
        paths.add(lowered)
        if lowered in FORBIDDEN_PATHS:
            failures.append(f"development-only resource: {path}")
            continue
        if lowered.startswith(FORBIDDEN_PREFIXES):
            failures.append(f"development-only prefix: {path}")
            continue
        if lowered.endswith(FORBIDDEN_SUFFIXES):
            failures.append(f"forbidden file type: {path}")
            continue
        if any(fragment in lowered for fragment in SENSITIVE_FRAGMENTS):
            failures.append(f"sensitive-looking resource: {path}")
            continue
        if not lowered.endswith(ALLOWED_SUFFIXES) and path not in RUNTIME_SHADER_INCLUDES:
            failures.append(f"unexpected file type: {path}")
    font = "assets/fonts/young_serif/youngserif-regular.ttf"
    if (font in paths or font + ".import" in paths) and "assets/fonts/young_serif/ofl.txt" not in paths:
        failures.append("Young Serif font is missing its OFL.txt notice")
    return failures


def verify_project_settings(project: bytes, version: str) -> None:
    if not project.startswith(b"ECFG"):
        raise ValueError("invalid embedded Godot project")
    # ECFG stores length-prefixed key/Variant pairs. Only decode string Variants.
    strings = {}
    cursor = 8
    for _ in range(u32(project, 4)):
        end = cursor + 4 + u32(project, cursor)
        key = project[cursor + 4:end]
        cursor = end + 4 + u32(project, end)
        value = project[end + 4:cursor]
        if u32(value, 0) == 4:
            strings[key] = value[8:8 + u32(value, 4)].decode()
    if strings.get(b"application/config/version") != version:
        raise ValueError("embedded project version differs from the release manifest")
    if "distribution_build" not in strings.get(b"_custom_features", "").split(","):
        raise ValueError("embedded project is missing the distribution_build feature")


def verify_depot_paths(paths: set[str]) -> None:
    """Match the release preset to the game's catalog, including dynamically loaded resources."""
    root = Path(__file__).resolve().parents[1]
    expected = {
        "icon.svg", "icon.svg.import", "default_bus_layout.tres.remap", "project.binary",
        "build_manifest.json", "addons/coin_pusher_native/coin_pusher_native.gdextension",
        ".godot/extension_list.cfg", ".godot/global_script_class_cache.cfg", ".godot/uid_cache.bin",
    }
    # The test room selector ships on Web for NEXT. Both Steam builds
    # leave its scene and artwork out, including the photo sheet loaded by path.
    excluded = FORBIDDEN_PATHS | {
        "scenes/night_bus_station.tscn",
        "assets/art/travel/night_bus_terminal.png",
        "assets/art/travel/night_bus_photos.webp",
    }
    for folder in ("assets", "data", "scenes", "scripts"):
        for source in (root / folder).rglob("*"):
            path = source.relative_to(root).as_posix()
            if path in excluded or path.startswith(("scripts/tests/", "assets/audio/music_web/", "assets/audio/sfx_web/")):
                continue
            if source.suffix == ".gd":
                expected.update((path + ".remap", path + "c"))
            elif source.suffix in {".tres", ".tscn"}:
                expected.add(path + ".remap")
            elif source.suffix in {".png", ".webp", ".svg", ".glb", ".ttf", ".wav"}:
                expected.add(path if path in paths else path + ".import")
            elif source.suffix in {".gdshader", ".gdshaderinc", ".json", ".bthpcm", ".bthstems"}:
                expected.add(path)
    expected.add("assets/fonts/young_serif/OFL.txt")
    # Godot assigns hashes to the converted resources referenced by remaps and imports.
    actual = {p for p in paths if not p.startswith((".godot/imported/", ".godot/exported/"))}
    if expected != actual:
        raise ValueError(f"depot resource mismatch: missing {sorted(expected - actual)[:8]}, "
                         f"unexpected {sorted(actual - expected)[:8]}")


def verify_windows_depot(data: bytes, pack: dict, manifest_sha256: str) -> None:
    """Check what Godot will load after the loose candidate manifest is left behind."""
    start = pack["pack_offset"]
    # Godot 4.6 embeds a PCK v3 with offsets relative to the start of the pack.
    if (not data.startswith(b"MZ") or not data.endswith(MAGIC) or pack["pck_version"] != 3
            or start != len(data) - 12 - u64(data, -12) or u32(data, start + 20) != 2):
        raise ValueError("expected a Windows executable with an embedded Godot PCK v3")
    entries = {}
    descriptor = "addons/coin_pusher_native/coin_pusher_native.gdextension"
    for row in pack["entries"]:
        path = row["path"]
        if path in entries or "\\" in path or any(part in ("", ".", "..") for part in path.split("/")):
            raise ValueError(f"duplicate or invalid depot resource: {path}")
        if path.startswith((".godot/imported/", ".godot/exported/")) and not path.endswith((".ctex", ".scn", ".res", ".sample", ".fontdata")):
            raise ValueError(f"unexpected converted resource: {path}")
        entries[path] = row
    verify_depot_paths(set(entries))

    def resource(path: str) -> bytes:
        row = entries.get(path)
        if not row or row["flags"]:
            raise ValueError(f"missing or unsupported embedded resource: {path}")
        offset = start + pack["file_base"] + row["offset"]
        end = offset + row["bytes"]
        if end > start + u64(data, start + 32) or hashlib.md5(data[offset:end]).hexdigest() != row["md5"]:
            raise ValueError(f"corrupt embedded resource: {path}")
        return data[offset:end]

    embedded = resource("build_manifest.json")
    if hashlib.sha256(embedded).hexdigest() != manifest_sha256:
        raise ValueError("embedded build manifest differs from the registered Windows manifest")
    manifest = json.loads(embedded)
    if not isinstance(manifest, dict) or not re.fullmatch("[a-f0-9]{64}", str(manifest.get("engine_sha256"))):
        raise ValueError("invalid embedded engine identity")
    if resource(".godot/extension_list.cfg").decode().splitlines() != ["res://" + descriptor]:
        raise ValueError("expected only the Coin Pusher native extension to be registered")
    template = Path(__file__).resolve().parents[1] / "native/coin_pusher/coin_pusher_native.gdextension.template"
    libraries = resource(descriptor).decode().splitlines()
    native = manifest.get("native_library_path")
    binding = f'windows.release.x86_64 = "res://addons/coin_pusher_native/bin/{native}"'
    if libraries != template.read_text(encoding="utf-8").splitlines() or binding not in libraries:
        raise ValueError("embedded Coin Pusher extension does not bind the registered release DLL")

    verify_project_settings(resource("project.binary"), manifest.get("release_version"))


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("package", type=Path)
    parser.add_argument("--out", type=Path)
    parser.add_argument("--depot-manifest-sha256", help="verify the Windows depot against its registered build manifest")
    args = parser.parse_args()
    data = args.package.read_bytes()
    try:
        result = find_directory(data)
        if args.depot_manifest_sha256 is not None:
            verify_windows_depot(data, result, args.depot_manifest_sha256)
    except (ValueError, struct.error) as exc:
        print(f"PCK AUDIT FAIL: {exc}", file=sys.stderr)
        return 1
    failures = audit(result["entries"])
    report = {
        "schema": "beat_the_house.pck_manifest_audit/v1",
        "package": args.package.name,
        "package_bytes": len(data),
        "package_sha256": hashlib.sha256(data).hexdigest(),
        "pck_version": result["pck_version"],
        "engine_version": result["engine_version"],
        "pack_offset": result["pack_offset"],
        "file_count": result["file_count"],
        "passed": not failures,
        "failures": failures,
        "files": sorted(result["entries"], key=lambda row: str(row["path"])),
    }
    if args.out:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    if failures:
        print(f"PCK AUDIT FAIL ({len(failures)}): " + " | ".join(failures[:12]), file=sys.stderr)
        return 1
    print(f"PCK AUDIT PASS files={result['file_count']} package={args.package}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
