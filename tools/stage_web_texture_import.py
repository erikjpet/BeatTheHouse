"""Make a disposable Web export project with an independent Godot import cache."""
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

DOORWAY_VENUES = (
    "apartment", "bar", "corner_store", "gas_station_casino", "grand_casino",
    "house", "jazz_club", "kitty_cat_lounge", "motel", "motel_room",
    "pawn_shop", "small_underground_casino",
)
BACKDROP_VENUES = DOORWAY_VENUES + ("back_alley", "beach", "delta_queen")
# Use the source checkout for build tooling and stage only player resources.
SKIP_ROOTS = {
    ".codex", ".git", ".github", ".godot", ".tmp", ".tools", "branding", "builds",
    "docs", "native", "release", "reports", "review_artifacts", "tests", "tools",
}


def travel_illustrations(project: Path):
    travel = project / "assets/art/travel"
    for folder, illustrations in (
        ("backdrops", BACKDROP_VENUES),
        ("doorways", DOORWAY_VENUES),
        ("vehicle_interiors", ("bus", "taxi", "night_cab")),
    ):
        for name in illustrations:
            yield travel / folder / f"{name}.png"


def stage(source: Path, destination: Path) -> None:
    if destination.exists():
        raise ValueError(f"Web import destination must not exist: {destination}")
    destination.mkdir()
    rows = subprocess.check_output([
        "git", "-C", str(source), "ls-files", "-z", "--cached", "--others", "--exclude-standard"
    ]).decode("utf-8").split("\0")
    for name in sorted(set(rows).difference({""})):
        relative = Path(name)
        if relative.parts[0] in SKIP_ROOTS or relative.parts[:2] in {
            ("scripts", "tests"), ("addons", "coin_pusher_native"),
        }:
            continue
        origin = source / relative
        if origin.is_file():
            if origin.is_symlink() or not origin.resolve().is_relative_to(source):
                raise ValueError(f"Web source escapes its checkout: {relative}")
            target = destination / relative
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(origin, target)
    extension = Path("addons/coin_pusher_native")
    shutil.copytree(source / extension, destination / extension,
                    ignore=shutil.ignore_patterns(".git", ".godot", "*.pdb"))
    configure_travel_texture_imports(destination)
    # The Web audio bridge needs PCM16 for recorded effects.
    for wav in recorded_effects(destination):
        wav.with_suffix(".wav.import").write_text(
            '[remap]\n\nimporter="wav"\ntype="AudioStreamWAV"\n\n'
            '[params]\n\ncompress/mode=0\n', encoding="utf-8")
    stage_table_prints(destination)
    compact_web_content_json(destination)


def recorded_effects(project: Path):
    audio = project / "assets/audio"
    yield from audio.glob("slot_*.wav")
    yield from audio.glob("craps/*.wav")


def table_prints(project: Path):
    layers = project / "assets/art/scratch_tickets/layers"
    for source in sorted(layers.glob("**/*")):
        if source.suffix in {".png", ".webp"} and "table" not in source.relative_to(layers).parts:
            yield source, layers / "table" / source.relative_to(layers)


def stage_table_prints(project: Path) -> None:
    # The swap table displays many different prints together, each at most
    # 47 table units long. Let Godot scale copies at import, before WebGL upload.
    for source, preview in table_prints(project):
        preview.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, preview)
        Path(str(preview) + ".import").write_text(
            '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n'
            '[params]\n\nprocess/size_limit=128\n', encoding="utf-8")


def configure_travel_texture_imports(destination: Path) -> None:
    for png in travel_illustrations(destination):
        if not png.is_file():
            raise ValueError(f"Missing Web compression input: {png}")
        sidecar = png.with_suffix(".png.import")
        content = sidecar.read_text(encoding="utf-8") if sidecar.exists() else (
            '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n'
        )
        if 'importer="texture"' not in content or "[params]" not in content:
            raise ValueError(f"Unexpected Web texture import settings: {sidecar}")
        for setting, value in (("compress/mode", "1"), ("compress/lossy_quality", "0.93")):
            key = re.escape(setting)
            if re.search(rf"^{key}=.*$", content, re.M):
                content = re.sub(rf"^{key}=.*$", f"{setting}={value}", content, flags=re.M)
            else:
                content = content.replace("[params]\n", f"[params]\n{setting}={value}\n", 1)
        sidecar.write_text(content, encoding="utf-8")


# Match strings before whitespace so the original JSON tokens stay byte-identical.
_JSON_STRING_OR_SPACE = re.compile(rb'"(?:[^"\\]|\\.)*"|[ \t\r\n]+')


def compact_scenario_package(package: dict) -> None:
    # Each record ends with its ordered field list's index. A null marker
    # distinguishes ordinary arrays, including empty ones, from records.
    fields = {}

    def pack(value):
        if isinstance(value, list):
            return [*(pack(item) for item in value), None]
        if isinstance(value, dict):
            index = fields.setdefault(tuple(value), len(fields))
            return [*(pack(item) for item in value.values()), index]
        return value

    package["scenarios"] = pack(package["scenarios"])
    package["web_sequence_fields"] = list(fields)


def compact_placement_slots(catalog: dict) -> None:
    # Keep the original key order, including slots with optional fields.
    fields = []
    for room in catalog.get("layouts", catalog.get("maps", [])):
        for collection in ("fixed_slots", "event_slots", "scenario_slots", "exit_slots"):
            slots = room.get(collection, [])
            for index, slot in enumerate(slots):
                keys = list(slot)
                if keys not in fields:
                    fields.append(keys)
                slots[index] = [fields.index(keys), *slot.values()]
    catalog["web_slot_fields"] = fields


def compact_web_catalog(source: bytes, scenario_package: bool) -> bytes:
    def encode(catalog):
        return json.dumps(catalog, ensure_ascii=False, separators=(",", ":")).encode()

    catalog = json.loads(source)
    if "web_slot_fields" in catalog or "web_sequence_fields" in catalog or encode(catalog) != source:
        return source
    if scenario_package:
        if not isinstance(catalog.get("scenarios"), list):
            return source
        compact_scenario_package(catalog)
    else:
        compact_placement_slots(catalog)
    return encode(catalog)


def compact_web_content_json(destination: Path) -> int:
    data = destination / "data"
    removed_bytes = 0
    for path in data.rglob("*.json"):
        relative = path.relative_to(data).as_posix()
        # Old saves use byte-verified fixtures. Web placement reports use the
        # source digests embedded in the build manifest before compaction.
        if relative.startswith("environments/scenario_sequence_compatibility/"):
            continue
        original = path.read_bytes()
        compacted = _JSON_STRING_OR_SPACE.sub(
            lambda match: match[0] if match[0].startswith(b'"') else b"", original
        )
        scenario_package = relative.startswith("environments/scenario_sequences/")
        if scenario_package or relative in ("environments/placement_surfaces.json", "environments/scenario_slot_layouts.json"):
            compacted = compact_web_catalog(compacted, scenario_package)
        if len(compacted) != len(original):
            path.write_bytes(compacted)
            removed_bytes += len(original) - len(compacted)
    return removed_bytes


def imported_settings(destination: Path, source: Path) -> str:
    sidecar = Path(str(source) + ".import")
    content = sidecar.read_text(encoding="utf-8")
    imported = re.search(r'^path="res://(\.godot/imported/[^"]+\.(?:ctex|sample))"$', content, re.M)
    if not imported or not (destination / imported[1]).is_file():
        raise ValueError(f"Missing imported Web resource: {source}")
    return content


def verify(destination: Path) -> None:
    for wav in recorded_effects(destination):
        if not re.search(r"^compress/mode=0$", imported_settings(destination, wav), re.M):
            raise ValueError(f"Web recording did not import as PCM: {wav}")
    index = destination / "data/environments/punchline_interiors.json"
    room = json.loads(index.read_text(encoding="utf-8"))["punchline_club"]
    for sheet in {layer["sheet"] for layer in room["layers"]}:
        imported_settings(destination, destination / "assets/art/environments" / f"{sheet}.png")
    for _, preview in table_prints(destination):
        settings = imported_settings(destination, preview)
        if not re.search(r"^process/size_limit=128$", settings, re.M):
            raise ValueError(f"Missing Web table print size limit: {preview}")
    for png in travel_illustrations(destination):
        content = imported_settings(destination, png)
        if (not re.search(r"^compress/mode=1$", content, re.M)
                or not re.search(r"^compress/lossy_quality=0\.93$", content, re.M)):
            raise ValueError(f"Web texture import did not produce the requested compression: {png}")


if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "stage":
        stage(Path(sys.argv[2]).resolve(), Path(sys.argv[3]).resolve())
    elif len(sys.argv) == 3 and sys.argv[1] == "verify":
        verify(Path(sys.argv[2]).resolve())
    else:
        raise SystemExit("usage: stage_web_texture_import.py stage SOURCE DEST | verify DEST")
