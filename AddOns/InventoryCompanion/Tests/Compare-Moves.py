"""Compare every function, variable and statement of two versions of the addon, wherever they moved to.

python Compare-Moves.py ADDON_ROOT BEFORE [AFTER]
BEFORE and AFTER are commits or tags; without AFTER, the files in ADDON_ROOT are used as they are.
Lists every difference. Ends with 1 when something changed, is missing, is new or has a second copy.
Also lists, as GOES OUT OF DATE, each name that a file fetches or hands out and also gives a new value: the other files
go on using the old one.
Lines that only hand out a name to other files, or fetch one, are counted, as long as the name stays the same:
`checks.X = X` and `local X = checks.X`. So are the lines that make and fetch a part's table: `local checks = {}` with
`this.SettingsChecks = checks`, and `local checks = this.SettingsChecks`. Check-Loading.py finds a name that isn't there.
"""
import argparse
from collections import Counter
from difflib import unified_diff
from pathlib import Path

from addon_source import AddonSource
from lua_reader import statements

parser = argparse.ArgumentParser()
parser.add_argument("addon_root", type=Path)
parser.add_argument("before")
parser.add_argument("after", nargs="?")
args = parser.parse_args()


def read(commit):
    source = AddonSource(args.addon_root, commit)
    found, notes = [], Counter()
    for name in source.files:
        parts, between = statements(source.read(name), name)
        found += parts
        notes.update(between)
    return found, notes


def pair(before, after, key):
    """Take out the pairs that have the same key, and return them."""
    waiting, pairs = {}, []
    for entry in after:
        waiting.setdefault(key(entry), []).append(entry)
    for entry in list(before):
        if waiting.get(key(entry)):
            other = waiting[key(entry)].pop(0)
            pairs.append((entry, other))
    taken = {id(entry) for both in pairs for entry in both}
    before[:] = [entry for entry in before if id(entry) not in taken]
    after[:] = [entry for entry in after if id(entry) not in taken]
    return pairs


(before, notes_before), (after, notes_after) = read(args.before), read(args.after)
known = {name for entry in before for name in entry.names}
HEADER = ["local", "this", "=", "InventoryCompanion"]
# A part's table: "this.SettingsChecks" -> "checks", for each file that makes one.
made = {(entry.file, entry.names[0]) for entry in after if entry.words[0] == "local" and entry.words[2:] == ["=", "{", "}"]}
tables = {entry.names[0]: entry.words[-1] for entry in after
    if len(entry.words) == 5 and entry.words[:2] == ["this", "."] and (entry.file, entry.words[-1]) in made}
shared = {}
for entry in after:
    for name in entry.shares():
        shared.setdefault((entry.file, name), entry.line)
# A value that is set while the file loads, before the line that shares it, can't go out of date.
outdated = [(entry, name, shared[entry.file, name]) for entry in after for name, later in sorted(entry.assigned().items())
    if (entry.file, name) in shared and (later or entry.line > shared[entry.file, name])]
total = len(before), len(after)
stayed = pair(before, after, lambda entry: (entry.file, entry.names, entry.text))
moved = pair(before, after, lambda entry: (entry.names, entry.text))
making = [entry for entry in after if entry.names[0] in tables and entry.words[0] == "this"
    or (entry.file, entry.names[0]) in made and entry.names[0] in tables.values()]


def keeps_name(entry):
    return all(tables[origin] == name if origin in tables else origin.split(".")[-1] == name
        for name, origin in entry.fetched_as())


fetches = [entry for entry in after if entry.fetched() and keeps_name(entry)]
handed = [entry for entry in after if entry.handed_out()]
expected = {id(entry) for entry in making + fetches + handed}
after = [entry for entry in after if id(entry) not in expected and entry.words != HEADER]
changed = pair(before, after, lambda entry: entry.names)

print(f"{total[0]} statements before, {total[1]} after: {len(stayed)} the same in the same file, {len(moved)} the same in another file")
for (old, new), number in sorted(Counter((old.file, new.file) for old, new in moved).items()):
    print(f"  {number:4} moved from {old} to {new}")
for entries, what in ((fetches, "fetch"), (handed, "hand out"), (making, "make")):
    for file, number in sorted(Counter(entry.file for entry in entries).items()):
        print(f"  {number:4} new lines in {file} that only {what} {'its table' if entries is making else 'a name'}")
running = [(old, new) for old, new in moved if not old.is_definition]
for old, new in running:
    print(f"RUNS WHILE LOADING, and moved: {' '.join(old.names)} ({old.file}:{old.line} -> {new.file}:{new.line})")
for old, new in changed:
    print(f"CHANGED {', '.join(old.names)} ({old.file}:{old.line} -> {new.file}:{new.line})")
    for line in list(unified_diff(old.text.splitlines(), new.text.splitlines(), lineterm="", n=1))[2:]:
        print("    " + line)
for entry in before:
    print(f"MISSING {', '.join(entry.names)} ({entry.file}:{entry.line})")
for entry in after:
    kind = "SECOND COPY" if entry.is_definition and known & set(entry.names) else "NEW"
    print(f"{kind} {', '.join(entry.names)} ({entry.file}:{entry.line})")
    print("\n".join("    " + line for line in entry.text.splitlines()))
for entry, name, line in outdated:
    print(f"GOES OUT OF DATE {name}: shared at {entry.file}:{line}, and given a new value in {entry.names[0]} ({entry.file}:{entry.line})")
for label, difference in (("gone", notes_before - notes_after), ("new", notes_after - notes_before)):
    for text in difference.elements():
        print(f"COMMENT {label}: {text}")
print(f"{len(changed)} changed, {len(before)} missing, {len(after)} new, {len(outdated)} that go out of date")
raise SystemExit(1 if changed or before or after or outdated else 0)
