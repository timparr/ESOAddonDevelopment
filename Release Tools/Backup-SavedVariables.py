"""Zip ESO's whole SavedVariables folder, and keep the newest backups.

Usage: python Backup-SavedVariables.py SOURCE DESTINATION [--keep 14] [--report SCHEDULE]

It reads the files as they are on disk, so it works while the game runs: they hold the state of the last
/reloadui or logout. Only its own zips are ever removed, and only once the new one has been checked.
--report names the scheduler's script, which is then told whether the backup was made.
"""
import argparse
import subprocess
import sys
import time
import zipfile
from datetime import datetime
from pathlib import Path

PREFIX = "SavedVariables-"


def read_unchanged(path):
    """Read a file, and read it again when the game was writing it meanwhile."""
    for _ in range(5):
        before = path.stat()
        data = path.read_bytes()
        after = path.stat()
        if (before.st_mtime_ns, before.st_size) == (after.st_mtime_ns, after.st_size) and len(data) == after.st_size:
            return data
        time.sleep(1)
    raise RuntimeError(f"{path.name} kept changing while it was read")


def back_up(source, destination, keep):
    files = sorted(p for p in source.rglob("*") if p.is_file())
    if not files:
        raise RuntimeError(f"there are no files in {source}")
    destination.mkdir(parents=True, exist_ok=True)
    target = destination / f"{PREFIX}{datetime.now():%Y-%m-%d-%H%M%S}.zip"
    partial = target.with_suffix(".partial")
    try:
        with zipfile.ZipFile(partial, "w", zipfile.ZIP_DEFLATED) as archive:
            for path in files:
                archive.writestr(path.relative_to(source).as_posix(), read_unchanged(path))
        with zipfile.ZipFile(partial) as archive:
            if archive.testzip() is not None or len(archive.namelist()) != len(files):
                raise RuntimeError("the new zip is damaged or incomplete")
        partial.rename(target)
    finally:
        partial.unlink(missing_ok=True)
    for old in sorted(destination.glob(f"{PREFIX}*.zip"))[:-keep]:
        old.unlink()
    return target, len(files)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    parser.add_argument("--keep", type=int, default=14)
    parser.add_argument("--report", type=Path)
    arguments = parser.parse_args()
    if arguments.keep < 1:
        parser.error("--keep must be at least 1")
    failure = None
    try:
        target, count = back_up(arguments.source, arguments.destination, arguments.keep)
        print(f"{target}: {count} files, {target.stat().st_size / 1e6:.1f} MB")
    except (OSError, RuntimeError, zipfile.BadZipFile) as error:
        failure = f"The backup failed: {error}"
    if arguments.report:
        outcome = ["failed", "--why", failure] if failure else ["done"]
        subprocess.run([sys.executable, str(arguments.report), "report", *outcome], check=True)
    if failure:
        sys.exit(failure)


if __name__ == "__main__":
    main()
