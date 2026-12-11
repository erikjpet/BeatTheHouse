"""Package the interactive city as a portable HTML file for static hosting."""
import argparse
import base64
import gzip
import json
import re
from pathlib import Path

TEMPLATE = Path(__file__).resolve().parent / "atlas" / "index.html"
FILES = re.compile(r'(<script id="map-files" type="application/json">)([^<]+)(</script>)')


def export(destination):
    page = TEMPLATE.read_text(encoding="utf-8")
    inputs = FILES.search(page)
    resources = json.loads(inputs[2])
    for name, relative in resources.items():
        raw = (TEMPLATE.parent / relative).read_bytes()
        zipped = gzip.compress(raw, compresslevel=6, mtime=0)
        resources[name] = "data:application/gzip;base64," + base64.b64encode(zipped).decode("ascii")
    page = page[:inputs.start(2)] + json.dumps(resources, separators=(",", ":")) + page[inputs.end(2):]
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text(page, encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, nargs="?", default=TEMPLATE.parents[3] / "builds/Night-City.html")
    export(parser.parse_args().output)
