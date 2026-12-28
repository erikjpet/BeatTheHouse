#!/usr/bin/env python3
"""Private browser player. Solve new seeds on demand using the same batch worker."""
from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import mimetypes
import os
from pathlib import Path
import tempfile
from threading import Lock

import solver


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN", "godot"))
    parser.add_argument("--bind", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=3000)
    parser.add_argument("--runs", type=Path, help="optional runs.jsonl from solver.py")
    parser.add_argument("--scratch", type=Path, default=Path(r"D:\CodexQA\BTH") if os.name == "nt"
                        else solver.ROOT.parent / "solver-scratch")
    args = parser.parse_args()
    engine = solver.check_engine(args.godot)
    scratch = args.scratch.resolve()
    solver.check_output(scratch)
    scratch.mkdir(exist_ok=True, parents=True)
    art = solver.artwork()
    cache = {}
    loaded = None

    def load_traces():
        nonlocal loaded
        if not args.runs:
            return
        stamp = args.runs.stat().st_mtime_ns
        if loaded == stamp:
            return
        with args.runs.open(encoding="utf-8") as traces:
            for line in traces:
                row = json.loads(line)
                solver.validate(row, row["ending_target"])
                if row["victory"]:
                    row["grade"] = solver.grade(row)
                    cache[row["ending_target"], row["seed"]] = row

        loaded = stamp

    load_traces()

    def solve(ending, seed):
        with tempfile.TemporaryDirectory(dir=scratch) as folder:
            return solver.run_worker(engine, Path(folder), ending, (seed,))[0]

    # One active job. Short polling requests keep long Godot runs independent
    # of a browser connection or HTTP proxy timeout.
    pending = {}
    lock = Lock()

    class Player(BaseHTTPRequestHandler):
        def respond(self, status, body=b"", mime="application/json"):
            self.send_response(status)
            self.send_header("Content-Type", mime)
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store" if not mime.startswith("image/") else "private, max-age=3600")
            self.end_headers()
            self.wfile.write(body)

        def do_GET(self):
            name = self.path.partition("?")[0]
            if name == "/":
                with lock:
                    load_traces()
                    first = list(cache.values())[:1]
                images = {key: "/art/" + key for key in art}
                page = solver.player(images, first, live=True)
                self.respond(200, page.encode(), "text/html; charset=utf-8")
            elif name.startswith("/art/") and name[5:] in art:
                path = art[name[5:]]
                self.respond(200, path.read_bytes(), mimetypes.guess_type(path)[0])
            else:
                self.respond(404)

        def do_POST(self):
            if self.path != "/solve" or self.headers.get("Content-Type") != "application/json":
                return self.respond(400)
            try:
                size = int(self.headers.get("Content-Length", 0))
                if not 1 <= size <= 2048:
                    return self.respond(400)
                body = json.loads(self.rfile.read(size))
                key = ending, seed = body["ending"], body["seed"]
                if ending not in solver.TARGETS or not isinstance(seed, str) or not solver.valid_seed(seed):
                    return self.respond(400)
            except (KeyError, ValueError, TypeError):
                return self.respond(400)
            with lock:
                result = self.find_or_schedule(key)
            if result is None:
                return self.respond(202)
            if result is False:
                return self.respond(500)
            self.respond(200, json.dumps(result).encode())

        def find_or_schedule(self, key):
            load_traces()
            if key not in cache:
                # Collect a completed request even if its original tab closed.
                for previous, job in list(pending.items()):
                    if job.done():
                        del pending[previous]
                        try:
                            cache[previous] = job.result()
                        except Exception as exc:
                            self.log_error("Solver failed: %s", exc)
                            if key == previous:
                                return False
                if key not in cache:
                    if not pending:
                        pending[key] = pool.submit(solve, *key)
                    return None
            return cache[key]

    with ThreadPoolExecutor(max_workers=1) as pool, ThreadingHTTPServer((args.bind, args.port), Player) as server:
        print(f"Run replay at http://{args.bind}:{server.server_port}/", flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()
