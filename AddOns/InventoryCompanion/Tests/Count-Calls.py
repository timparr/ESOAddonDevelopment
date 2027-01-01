"""Count which of the addon's files use each other, for one or more versions.

python Count-Calls.py ADDON_ROOT COMMIT [COMMIT ...] [--pairs]     "." stands for the files as they are.
It reads the text of the code: InventoryCompanion.Name and InventoryCompanion.Table.Name. A name that is put together
at run time is not seen. --pairs lists the pairs that use each other both ways, with the names.
"""
import argparse
import re
from pathlib import Path

from addon_source import AddonSource
from lua_reader import tokens

parser = argparse.ArgumentParser()
parser.add_argument("addon_root", type=Path)
parser.add_argument("commits", nargs="+")
parser.add_argument("--pairs", action="store_true")
args = parser.parse_args()
WORD = re.compile(r"[A-Za-z_]\w*$")


def references(source: str):
    """(path, kind) for each use of the addon's table; kind is function, set or use."""
    words = [token[2] for token in tokens(source)]
    aliases = {"this": (), "InventoryCompanion": ()}
    for i in range(len(words) - 5):
        # local log = this.DiagnosticLog, and this.PanelLayout = layout
        if words[i] == "local" and words[i + 2:i + 5] == ["=", "this", "."] and words[i + 6] not in ("(", ".", "[", ":", ".."):
            aliases[words[i + 1]] = (words[i + 5],)
        if words[i:i + 2] == ["this", "."] and words[i + 3] == "=" and words[i + 2][0].isupper() \
                and f"local {words[i + 4]} = {{" in source:
            aliases.setdefault(words[i + 4], (words[i + 2],))
    for i, word in enumerate(words):
        if word in aliases and (i == 0 or words[i - 1] not in (".", ":")):
            path, j = aliases[word], i + 1
            while j + 1 < len(words) and words[j] in (".", ":") and len(path) < 2 and WORD.match(words[j + 1]):
                path, j = path + (words[j + 1],), j + 2
            if path:
                after = words[j] if j < len(words) else ""
                yield path, "function" if i and words[i - 1] == "function" else "set" if after == "=" else "use"


def count(commit):
    source = AddonSource(args.addon_root, None if commit == "." else commit)
    found = {name: list(references(source.read(name))) for name in source.files}
    owner = {}
    for name, entries in found.items():
        for path, kind in entries:
            if kind == "function" or kind == "set" and path[-1][0].isupper():
                owner.setdefault(path, name)
    pairs = {}
    for name, entries in found.items():
        for path, kind in entries:
            known = next((part for part in (path, path[:1]) if part in owner), None)
            if kind == "use" and known and owner[known] != name:
                pairs.setdefault((name, owner[known]), set()).add(".".join(known))
    both = sorted({tuple(sorted(pair)) for pair in pairs if pair[::-1] in pairs})

    def reach(start):
        seen, waiting = {start}, [start]
        while waiting:
            here = waiting.pop()
            for user, used in pairs:
                if user == here and used not in seen:
                    seen.add(used)
                    waiting.append(used)
        return seen
    reached = {name: reach(name) for name in source.files}
    knot = max((sum(other in reached[name] and name in reached[other] for other in source.files) for name in source.files))
    with_database = sum(any(name in source.database_files for name in pair) for pair in both)
    print(f"{commit}: {len(source.files)} files, {len(pairs)} one-way pairs, {len(both)} two-way pairs, "
        f"{with_database} of them with ItemDatabase or what replaced it, {knot} files in the knot")
    if args.pairs:
        for first, second in both:
            print(f"  {first} -> {second}: {', '.join(sorted(pairs[first, second]))}")
            print(f"  {second} -> {first}: {', '.join(sorted(pairs[second, first]))}")


for commit in args.commits:
    count(commit)
