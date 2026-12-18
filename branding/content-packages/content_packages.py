#!/usr/bin/env python3
"""Inventory, verify and bundle the content team's files with Python 3.11+."""

import argparse
from contextlib import contextmanager
import hashlib
from html.parser import HTMLParser
import json
from pathlib import Path, PureWindowsPath
from posixpath import normpath
import re
from shutil import copyfileobj
import stat
import sys
from tempfile import NamedTemporaryFile, TemporaryFile
from urllib.parse import unquote, urlsplit
from zipfile import ZIP_STORED, ZipFile, ZipInfo


ROOT = Path(__file__).resolve().parent
PACKAGE_ID = re.compile(r"[a-z0-9]+(?:-[a-z0-9]+)*")
MANIFEST = "manifest.json"
PREVIEW = "preview/index.html"
WORKFLOW = "https://github.com/erikjpet/BeatTheHouse/actions/workflows/content-packages.yml"
DOWNLOAD_LINK = f'data-package-download href="{WORKFLOW}"'


class PreviewLinks(HTMLParser):
    def __init__(self):
        super().__init__()
        self.paths = set()
        self.has_download = False

    def handle_starttag(self, tag, attrs):
        attributes = dict(attrs)
        if tag == "a" and "data-package-download" in attributes and attributes.get("href") == WORKFLOW:
            self.has_download = True
        for key in ("src", "poster", "href"):
            value = attributes.get(key)
            if not value:
                continue
            url = urlsplit(value)
            if url.scheme == "file":
                raise ValueError(f"Preview uses an absolute file URL: {value}")
            if url.scheme or url.netloc or not url.path:
                continue
            path = unquote(url.path)
            normalized = normpath(f"{path}/index.html" if path.endswith("/") else path)
            if normalized == ".." or normalized.startswith(("/", "../")) or "\\" in path:
                raise ValueError(f"Preview paths must stay inside preview/: {value}")
            self.paths.add(normalized)


def preview_page(folder, files):
    if PREVIEW not in files:
        raise ValueError(f"{folder.name} requires {PREVIEW}")
    if f"preview/{folder.name}.zip" in files:
        raise ValueError(f"preview/{folder.name}.zip is reserved for the generated download")
    page = (folder / PREVIEW).read_bytes().decode("utf-8")
    links = PreviewLinks()
    links.feed(page)
    links.close()
    if not links.has_download or page.count(DOWNLOAD_LINK) != 1:
        raise ValueError(f"{folder.name}/{PREVIEW} requires one package download link. See the content package README.")
    missing = {f"preview/{path}" for path in links.paths}.difference(files)
    if missing:
        raise ValueError(f"{folder.name}/{PREVIEW} references missing files: {', '.join(sorted(missing))}")
    return page


def regular_entry(path):
    info = path.lstat()
    if getattr(info, "st_file_attributes", 0) & stat.FILE_ATTRIBUTE_REPARSE_POINT:
        raise ValueError(f"Linked files and folders are unsupported: {path}")
    if stat.S_ISDIR(info.st_mode):
        return False
    if stat.S_ISREG(info.st_mode):
        return True
    raise ValueError(f"Expected a regular file or directory: {path}")


def package_path(name):
    if not PACKAGE_ID.fullmatch(name):
        raise ValueError(f"Invalid package ID: {name!r}")
    folder = ROOT / name
    if regular_entry(folder):
        raise ValueError(f"Expected a package directory: {folder}")
    return folder


def package_files(folder):
    seen = set()
    pending = [folder]
    files = []
    while pending:
        for path in pending.pop().iterdir():
            relative = path.relative_to(folder).as_posix()
            if (relative.casefold() in seen or path.name.endswith((" ", "."))
                    or re.search(r'[\x00-\x1f<>:"\\|?*]', path.name)
                    or PureWindowsPath(path.name).is_reserved()):
                raise ValueError(f"Path is ambiguous or unsupported on Windows: {relative}")
            seen.add(relative.casefold())
            if regular_entry(path):
                if relative != MANIFEST:
                    files.append(relative)
            else:
                pending.append(path)
    if "PACKAGE.md" not in files:
        raise ValueError(f"{folder.name} requires a PACKAGE.md")
    return sorted(files)


def file_records(folder, *, draft=False, archive=None):
    records = []
    files = package_files(folder)
    if not draft or PREVIEW in files:
        preview_page(folder, files)
    for name in files:
        with (folder / name).open("rb") as source:
            size = source.seek(0, 2)
            source.seek(0)
            if archive is None:
                digest = hashlib.file_digest(source, "sha256")
            else:
                # Hash the delivered bytes in the same pass that writes the ZIP.
                digest = hashlib.sha256()
                with archive.open(zip_entry(f"{folder.name}/{name}", size), "w") as target:
                    for chunk in iter(lambda: source.read(1024 * 1024), b""):
                        digest.update(chunk)
                        target.write(chunk)
                size = source.tell()
            records.append({"path": name, "bytes": size, "sha256": digest.hexdigest()})
    return records


def manifest_bytes(folder, records, *, draft=False):
    manifest = {"schema": 1, "package": folder.name}
    if draft:
        manifest["draft"] = True
    manifest["files"] = records
    return (json.dumps(manifest, ensure_ascii=False, indent=2) + "\n").encode("utf-8")


def write_manifest(folder, *, draft=False):
    records = file_records(folder, draft=draft)
    with NamedTemporaryFile(dir=ROOT, delete=False) as pending:
        temp = Path(pending.name)
        try:
            pending.write(manifest_bytes(folder, records, draft=draft))
            pending.close()
            temp.replace(folder / MANIFEST)
        finally:
            temp.unlink(missing_ok=True)
    print(f"Wrote {folder.name}/{MANIFEST} ({len(records)} files)")


def verify(folder, archive=None):
    path = folder / MANIFEST
    if not path.is_file():
        raise ValueError(f"{folder.name} is missing {MANIFEST}. Run manifest {folder.name}.")
    regular_entry(path)
    stored = path.read_bytes()
    inventory = json.loads(stored)
    if not isinstance(inventory, dict):
        raise ValueError(f"{folder.name}/{MANIFEST} must contain a JSON object.")
    draft = inventory.get("draft") is True
    if archive is not None:
        archive.writestr(zip_entry(f"{folder.name}/{MANIFEST}", len(stored)), stored)
    records = file_records(folder, draft=draft, archive=archive)
    generated = manifest_bytes(folder, records, draft=draft)
    if stored != generated:
        expected = {item["path"]: item for item in inventory["files"]}
        actual = {item["path"]: item for item in records}
        for name in sorted(expected.keys() - actual.keys()):
            print(f"Missing: {name}", file=sys.stderr)
        for name in sorted(actual.keys() - expected.keys()):
            print(f"Unlisted: {name}", file=sys.stderr)
        for name in sorted(expected.keys() & actual.keys()):
            if expected[name] != actual[name]:
                print(f"Changed: {name}", file=sys.stderr)
        draft_option = " --draft" if draft else ""
        raise ValueError(f"{folder.name}/{MANIFEST} differs from the package. Review the files, then run manifest {folder.name}{draft_option}.")
    print(f"Verified {folder.name} ({len(records)} files)")
    return records


def zip_entry(path, size):
    entry = ZipInfo(path, (1980, 1, 1, 0, 0, 0))
    entry.create_system = 3
    entry.external_attr = (stat.S_IFREG | 0o644) << 16
    entry.compress_type = ZIP_STORED
    entry.file_size = size
    return entry


@contextmanager
def new_archive(output):
    output = output.resolve()
    if output.is_relative_to(ROOT):
        raise ValueError("Write the ZIP outside the content-packages directory.")
    with output.open("xb") as stream:
        try:
            with ZipFile(stream, "w") as archive:
                yield archive
        except BaseException:
            stream.close()
            output.unlink()
            raise
    print(f"Wrote {output}")


def write_review(folder, output):
    download = f"{folder.name}.zip"
    if not (folder / PREVIEW).is_file():
        raise ValueError(f"A review bundle for {folder.name} requires {PREVIEW}. Use pack to export the current files.")
    with new_archive(output) as review, TemporaryFile(dir=output.resolve().parent) as package:
        with ZipFile(package, "w") as archive:
            records = verify(folder, archive)
        # Build the offline preview from the verified download, including its media.
        with ZipFile(package) as archive:
            page = archive.read(f"{folder.name}/{PREVIEW}").decode("utf-8")
            page = page.replace(DOWNLOAD_LINK, f'href="{download}" download').encode("utf-8")
            review.writestr(zip_entry("index.html", len(page)), page)
            for record in records:
                name = record["path"]
                if name.startswith("preview/") and name != PREVIEW:
                    entry = zip_entry(name.removeprefix("preview/"), record["bytes"])
                    with archive.open(f"{folder.name}/{name}") as source, review.open(entry, "w") as target:
                        copyfileobj(source, target)
        size = package.seek(0, 2)
        package.seek(0)
        with review.open(zip_entry(download, size), "w") as target:
            copyfileobj(package, target)


def main():
    command = argparse.ArgumentParser(description=__doc__)
    actions = command.add_subparsers(dest="action", required=True)
    actions.add_parser("check", help="verify one package or all packages").add_argument("package", nargs="?")
    inventory = actions.add_parser("manifest", help="record the current package files")
    inventory.add_argument("package")
    inventory.add_argument("--draft", action="store_true", help="allow archiving a draft whose preview has yet to be supplied")
    for action, help_text in (
        ("pack", "build a reproducible ZIP from a verified package"),
        ("review", "bundle the preview page with a downloadable full package ZIP"),
    ):
        bundle = actions.add_parser(action, help=help_text)
        bundle.add_argument("package")
        bundle.add_argument("--output", required=True, type=Path, help="new ZIP path in an existing output directory")
    args = command.parse_args()

    try:
        if args.action == "check" and args.package is None:
            for path in sorted(ROOT.iterdir()):
                if not path.name.startswith(".") and not regular_entry(path):
                    verify(package_path(path.name))
            return 0

        folder = package_path(args.package)
        if args.action == "manifest":
            write_manifest(folder, draft=args.draft)
        elif args.action == "pack":
            with new_archive(args.output) as archive:
                verify(folder, archive)
        elif args.action == "review":
            write_review(folder, args.output)
        else:
            verify(folder)
    except (OSError, ValueError, TypeError, KeyError) as error:
        print(error, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
