#!/usr/bin/env python3
"""Solve one seed or test the same 100 seeds against each 0.7.2 ending."""
from __future__ import annotations

import argparse
import base64
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
import csv
import json
import os
from pathlib import Path
import shutil
import statistics
import subprocess
import sys
import webbrowser

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
VERSION = "0.7.2"
SEEDS = tuple(map(str, range(1, 101)))
TARGETS = {
    "gold": {"players_card"},
    "rourke": {"showdown_survived"},
    "crew": {"heist_clean_sweep", "heist_out_hot", "heist_somebody_got_pinched"},
}
PREFIX = "BTH_SEEDED_RESULT "


def validate(row: dict, ending: str) -> None:
    seed = row["seed"]
    if ending not in TARGETS or row["version"] != VERSION or row["ending_target"] != ending:
        raise ValueError(f"Unexpected game version or target for seed {seed}")
    if not row["steps"] or row["actions"] != len(row["steps"]) or not isinstance(row["victory"], bool):
        raise ValueError(f"Incomplete trace for {ending} seed {seed}")
    if row["victory"] and not (
        row["report_seed"] == seed and row["ending"] in TARGETS[ending]
        and row["reason"] == "terminal" and not row["error"]
    ):
        raise ValueError(f"Unverified victory for {ending} seed {seed}")
    if row["victory"] and "grade" in row:
        allowed = {"walk_out_clean", "shown_the_door", "showdown_survived"} if ending == "rourke" else {row["ending"]}
        if row["grade"] not in allowed:
            raise ValueError(f"Unexpected victory grade for {ending} seed {seed}")


def grade(row: dict) -> str:
    """Distinguish the two winning showdown outcomes in early 0.7.2 traces."""
    if not row["victory"]:
        return ""
    if row["ending"] != "showdown_survived" or row.get("grade"):
        return row.get("grade", row["ending"])
    # On a win only Walk Out Clean cashes in a nonempty rack. If the
    # player brought no chips there is not enough evidence to tell.
    if len(row["steps"]) > 1 and row["steps"][-2]["chips"] > 0:
        return "walk_out_clean" if row["steps"][-1]["chips"] == 0 else "shown_the_door"
    return row["ending"]


def read_log(log: Path, ending: str, seeds: tuple[str, ...]) -> list[dict]:
    """Fail on bad engine runs, even when Godot returned zero."""
    rows = []
    with log.open(encoding="utf-8") as stream:
        for line in stream:
            if line.lstrip().startswith(("SCRIPT ERROR:", "ERROR:")):
                raise ValueError(f"{log}: {line.strip()}")
            if not line.startswith(PREFIX):
                continue
            row = json.loads(line.removeprefix(PREFIX))
            validate(row, ending)
            row["grade"] = grade(row)
            rows.append(row)
    if tuple(row["seed"] for row in rows) != seeds:
        raise ValueError(f"Missing, duplicate or out-of-order seeds in {log}")
    return rows


def run_worker(godot: str, output: Path, ending: str, seeds: tuple[str, ...]) -> list[dict]:
    work = output / ending
    work.mkdir()
    env = {key: value for key, value in os.environ.items() if not key.startswith("BTH_")}
    for key in ("XDG_DATA_HOME", "XDG_CONFIG_HOME", "XDG_CACHE_HOME", "APPDATA", "LOCALAPPDATA",
                "HOME", "USERPROFILE", "TEMP", "TMP", "TMPDIR"):
        folder = work / key.lower()
        folder.mkdir()
        env[key] = str(folder)
    command = [
        godot, "--headless", "--fixed-fps", "60", "--path", str(ROOT),
        "--log-file", str(work / "godot.log"), "--script",
        "res://tests/ending_solvers/seeded/solve.gd", "--", ending, *seeds,
    ]
    log = output / f"{ending}.log"
    with log.open("w", encoding="utf-8") as dest:
        with subprocess.Popen(command, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                              text=True, encoding="utf-8") as process:
            print(f"Solving {ending} · {len(seeds)} seed(s)", flush=True)
            for line in process.stdout:
                dest.write(line)
                if line.startswith(PREFIX):
                    dest.flush()
                    row = json.loads(line.removeprefix(PREFIX))
                    result = row["ending"] if row["victory"] else row["reason"]
                    print(f"{ending} · {row['seed']} · {result}", flush=True)
            code = process.wait()
    rows = read_log(log, ending, seeds)
    if code != int(any(not row["victory"] for row in rows)):
        raise RuntimeError(f"Unexpected engine exit {code}. See {log}")
    return rows


def artwork() -> dict[str, Path]:
    art = ROOT / "assets" / "art"
    assets = {
        "logo": ROOT / "branding/content-packages/c00-trailer/preview/m/logo.png",
        "felt": art / "games/craps_felt.webp",
        "gold": art / "victory/players_card.webp",
        "crew": art / "victory/bullion.webp",
        "rourke": art / "victory/chip_rack.webp",
    }
    assets.update({path.stem: path for path in (art / "travel/backdrops").glob("*.png")})
    return assets


def player(images: dict, rows: list[dict], live=False) -> str:
    payload = json.dumps({"images": images, "runs": rows, "live": live}, separators=(",", ":"))
    return (HERE / "player.html").read_text(encoding="utf-8").replace("/*PAYLOAD*/", payload.replace("<", "\\u003c"))


def write_replay(output: Path, rows: list[dict]) -> Path:
    # A local file needs no server, network, browser permissions or saved game.
    assets = artwork()
    included = {"logo", "felt", "back_alley", "grand_casino", *TARGETS}
    included.update(step["room"] for row in rows for step in row["steps"])
    images = {}
    for key in sorted(included.intersection(assets)):
        path = assets[key]
        data = base64.b64encode(path.read_bytes()).decode("ascii")
        images[key] = f"data:image/{path.suffix[1:]};base64,{data}"
    page = output / "replay.html"
    page.write_text(player(images, rows), encoding="utf-8")
    return page


def publish(output: Path, groups: list[list[dict]]) -> Path:
    rows = [row for group in groups for row in group]
    with (output / "runs.jsonl").open("w", encoding="utf-8") as traces, \
            (output / "runs.csv").open("w", encoding="utf-8-sig", newline="") as table:
        writer = csv.writer(table)
        writer.writerow(["seed", "target", "won", "outcome", "grade", "reason", "actions", "cash",
                         "chips", "heat", "route", "rolls", "wagers", "decisions"])
        for row in rows:
            print(json.dumps(row, ensure_ascii=False), file=traces)
            last = row["steps"][-1]
            route = " → ".join(s["location"] for s in row["steps"] if s.get("data", {}).get("destination"))
            wagers = [s["action"] for s in row["steps"] if s.get("data", {}).get("action_id") == "roll_craps"]
            decisions = " → ".join(s["action"] for s in row["steps"][1:])
            seed = row["seed"]
            if seed.startswith(("=", "+", "-", "@")):
                seed = "'" + seed
            writer.writerow([seed, row["ending_target"], row["victory"], row["ending"], grade(row),
                             row["error"] or row["reason"], row["actions"],
                             last["cash"], last["chips"], last["heat"], route, len(wagers), " → ".join(wagers), decisions])
    for group in groups:
        wins = [row for row in group if row["victory"]]
        counts = Counter(grade(row) if row["victory"] else row["reason"] for row in group)
        print(group[0]["ending_target"], f"{len(wins)}/{len(group)}", dict(counts))
        if wins:
            print("Median actions per win", statistics.median(r["actions"] for r in wins))
    return write_replay(output, rows)


def check_output(output: Path) -> None:
    if output.is_relative_to(ROOT):
        raise ValueError("Choose a new output folder outside the game directory.")
    if os.name == "nt" and not output.is_relative_to(Path(r"D:\CodexQA\BTH")):
        raise ValueError(r"Use a new folder under D:\CodexQA\BTH for Windows QA.")


def valid_seed(seed: str) -> bool:
    return bool(seed) and seed == seed.strip() and seed.isprintable()


def check_engine(executable: str) -> str:
    godot = shutil.which(executable)
    if not godot:
        raise ValueError("Set --godot to the Godot 4.6 executable.")
    version = subprocess.check_output([godot, "--version"], text=True).strip()
    if not version.startswith("4.6."):
        raise ValueError(f"Use Godot 4.6 for this benchmark. Found {version}")
    if not (ROOT / ".godot/global_script_class_cache.cfg").is_file():
        raise ValueError("Import project.godot once with Godot 4.6 before running the solver.")
    return str(Path(godot).resolve())


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN", "godot"))
    parser.add_argument("--ending", choices=TARGETS, help="default: all three in parallel")
    parser.add_argument("--seed", help="literal seed text, default: 1 through 100")
    parser.add_argument("--output", type=Path, required=True, help="new folder outside the checkout")
    parser.add_argument("--watch", action="store_true", help="open replay.html after solving")
    parser.add_argument("--from-logs", type=Path, help="rebuild from the matching worker logs without Godot")
    args = parser.parse_args()
    output = args.output.resolve()
    check_output(output)
    if args.seed is not None and not valid_seed(args.seed):
        parser.error("Use a nonempty seed with no surrounding spaces or control characters.")
    endings = [args.ending] if args.ending else list(TARGETS)
    seeds = (args.seed,) if args.seed is not None else SEEDS
    if not args.from_logs:
        godot = check_engine(args.godot)
    output.mkdir(parents=True)
    if args.from_logs:
        groups = [read_log(args.from_logs / f"{ending}.log", ending, seeds) for ending in endings]
    else:
        with ThreadPoolExecutor(max_workers=len(endings)) as pool:
            workers = [pool.submit(run_worker, godot, output, ending, seeds) for ending in endings]
            groups = [worker.result() for worker in workers]
    page = publish(output, groups)
    print(page)
    if args.watch:
        webbrowser.open(page.as_uri())
    return int(any(not row["victory"] for group in groups for row in group))


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, ValueError, KeyError, RuntimeError, subprocess.CalledProcessError) as exc:
        sys.exit(f"Solver stopped. {exc}")
