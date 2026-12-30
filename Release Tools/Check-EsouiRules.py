"""Check an addon's released files for faults that ESOUI's moderators have reported before.

Usage: python Check-EsouiRules.py ADDON_ROOT [--manifest FILE] [--addons FOLDER] [--game FOLDER] [--review FILE]

It checks the files the manifest lists, and changes nothing. It needs lupa: python -m pip install lupa.
Exit codes: 0 when nothing is left to do, 1 when it found something, 2 when it could not check.

A finding that is right as it is passes once the review has its line, with the reason:
- ESOUI check `<key>` accepted: <reason>
"""
import argparse
import re
import struct
import sys
import xml.etree.ElementTree as ElementTree
from pathlib import Path

try:
    from lupa.lua51 import LuaRuntime
except ImportError:
    print("Could not check: this needs lupa. Install it with: python -m pip install lupa")
    sys.exit(2)

SLOT_EVENT = "EVENT_INVENTORY_SINGLE_SLOT_UPDATE"
BAG_FILTER = "REGISTER_FILTER_BAG_ID"
LUA_NAMES = set("""_G _VERSION assert collectgarbage coroutine debug error getfenv getmetatable ipairs loadstring math next
os pairs pcall print rawequal rawget rawset select setfenv setmetatable string table tonumber tostring type unpack xpcall
""".split())
# Calls whose first argument becomes a global name.
NAMING_CALLS = ("ZO_CreateStringId", "CreateControl", "CreateControlFromVirtual", "CreateTopLevelWindow")
GLOBAL_READ, GLOBAL_WRITE = 5, 7  # GETGLOBAL and SETGLOBAL in Lua 5.1


class CannotCheck(Exception):
    pass


compile_lua = LuaRuntime(encoding=None).eval(
    b"function(source, name) local f, e = loadstring(source, name) if not f then return e end return string.dump(f) end")


def read(path):
    return path.read_bytes().removeprefix(b"\xef\xbb\xbf")


def globals_in(source, name):
    """The global names that Lua code reads and writes, each with its first line."""
    chunk = compile_lua(source, b"=" + name.encode())
    if not chunk.startswith(b"\x1bLua"):
        raise CannotCheck(f"Lua does not compile: {chunk.decode('latin-1')}")
    int_size, size_size, _, number_size = chunk[7:11]
    position = 12
    reads, writes = {}, {}

    def take(size):
        nonlocal position
        position += size
        return chunk[position - size:position]

    def integer(size=int_size):
        return int.from_bytes(take(size), "little")

    def text():
        return take(integer(size_size))[:-1].decode("latin-1")

    def function():
        text()
        take(2 * int_size + 4)
        code = struct.unpack(f"<{(count := integer())}I", take(4 * count))
        constants = []
        for _ in range(integer()):
            kind = take(1)[0]
            constants.append(text() if kind == 4 else take({0: 0, 1: 1, 3: number_size}[kind]))
        for _ in range(integer()):
            function()
        lines = [integer() for _ in range(integer())]
        for _ in range(integer()):
            text()
            take(2 * int_size)
        for _ in range(integer()):
            text()
        for instruction, line in zip(code, lines):
            found = {GLOBAL_READ: reads, GLOBAL_WRITE: writes}.get(instruction & 0x3F)
            if found is not None:
                name = constants[instruction >> 14]
                found[name] = min(line, found.get(name, line))

    function()
    return reads, writes


def blank(source, strings=False):
    """The code with its comments, and if asked its strings, replaced by spaces. Positions and lines stay the same."""
    pattern = r"""--\[(=*)\[.*?\]\1\]|--[^\n]*|\[(=*)\[.*?\]\2\]|"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'"""

    def replace(match):
        if not strings and not match[0].startswith("--"):
            return match[0]
        return re.sub(r"[^\n]", " ", match[0])

    return re.sub(pattern, replace, source, flags=re.S)


def line_of(source, position):
    return source.count("\n", 0, position) + 1


def named_through_g(code):
    """Names read and written through _G, as in _G.Name, _G["Name"], rawget(_G, "Name") and function _G.Name()."""
    reads, writes = {}, {}
    pattern = r"""(\bfunction\s+)?\b_G\s*(?:\.\s*(\w+)|\[\s*["'](\w+)["']\s*\])(\s*=(?!=))?|\braw([gs]et)\s*\(\s*_G\s*,\s*["'](\w+)["']"""
    for match in re.finditer(pattern, code):
        name = match[2] or match[3] or match[6]
        written = match[1] or match[4] or match[5] == "set"
        (writes if written else reads).setdefault(name, line_of(code, match.start()))
    return reads, writes


def names_given_to_calls(code):
    # LibAddonMenu makes a control with the name in "reference".
    return set(re.findall(rf"""\b(?:(?:{"|".join(NAMING_CALLS)})\s*\(|reference\s*=)\s*["'](\w+)["']""", code))


def arguments(code, plain, start):
    """The arguments of a call as text, from just after its opening bracket. In plain, the strings are blank."""
    found, depth, begin = [], 0, start
    for match in re.compile(r"[(){}\[\],]|\bfunction\b|\bif\b|\bdo\b|\bend\b").finditer(plain, start):
        token = match[0]
        if token in ("(", "{", "[", "function", "if", "do"):
            depth += 1
        elif depth and token != ",":
            depth -= 1
        elif not depth and token in (",", ")"):
            found.append(re.sub(r"\s+", "", code[begin:match.start()]))
            begin = match.end()
            if token == ")":
                return found
    raise CannotCheck(f"the call on line {line_of(code, start)} has no closing bracket")


def parse_xml(path):
    try:
        return ElementTree.fromstring(read(path))
    except ElementTree.ParseError as error:
        raise CannotCheck(f"{path.name} is not valid XML: {error}") from error


def scan(path):
    """Global names that one Lua or XML file reads and writes."""
    if path.suffix.lower() == ".lua":
        source = read(path)
        reads, writes = globals_in(source, path.name)
        code = blank(source.decode("latin-1"))
        more_reads, more_writes = named_through_g(code)
        writes = {**dict.fromkeys(names_given_to_calls(code), 0), **more_writes, **writes}
        return {**more_reads, **reads}, writes
    reads, writes = {}, {}
    layout = parse_xml(path)
    for element in layout.iter():
        name = element.get("name")
        # In a file with key bindings, the names are not controls.
        if name and "$(" not in name and layout.tag != "Bindings":
            writes[name] = 0
        if element.text and re.match(r"On[A-Z]|Down$|Up$", element.tag):
            script_reads, script_writes = globals_in(element.text.encode(), path.name)
            # The game hands these to a script by name.
            arguments_given = set(re.split(r"\W+", element.get("args", ""))) | {"self"}
            reads.update({name: 0 for name in script_reads if name not in arguments_given})
            writes.update(dict.fromkeys(script_writes, 0))
    return reads, writes


def child_names(path):
    """The part after $(parent) in the names of a layout file's controls."""
    return set(re.findall(r'\bname="\$\(parent\)(\w+)"', read(path).decode("latin-1")))


def is_child(name, parents, children):
    """Whether a name is that of a known control followed by those of its children, as $(parent) makes them."""
    return any(name.endswith(child) and (name.removesuffix(child) in parents or is_child(name.removesuffix(child), parents, children))
               for child in children if len(child) < len(name))


def files_in(folder):
    return [path for path in folder.rglob("*") if path.suffix.lower() in (".lua", ".xml")]


def names_in(files):
    """The names that files which aren't ours read and write, and those of child controls."""
    reads, writes, children = set(), set(), set()
    for path in files:
        try:
            more_reads, more_writes = scan(path)
        except CannotCheck:
            continue  # What it defines stays unknown, and is then reported as unlisted.
        reads.update(more_reads)
        writes.update(more_writes)
        if path.suffix.lower() == ".xml":
            children |= child_names(path)
    return reads, writes, children


def game_names(game):
    documentation = game / "ESOUIDocumentation.txt"
    if not documentation.is_file():
        raise CannotCheck(f"The game's API list is missing: {documentation}")
    text = documentation.read_text(encoding="utf-8", errors="replace")
    # The game's own files are all in subfolders.
    folders = [folder for folder in (game / "esoui").iterdir() if folder.is_dir()]
    # What the game's code reads without defining it, such as GuiRoot, comes from the game's program.
    files = [path for folder in folders for path in files_in(folder)]
    reads, writes, children = names_in(files)
    names = LUA_NAMES | reads | writes
    names.update(re.findall(r"^\* (\w+)", text.split("h2. Object API")[0], re.M))
    names.update(re.findall(r"^\* (EVENT_\w+)", text, re.M))
    layout = text.split("h2. UI XML Layout")[1]
    attributes = set(re.findall(r"^\* (\w+) \*", layout, re.M)) | set(re.findall(r"_attribute:_ \*.*\* _(\w+)_", layout))
    # Those of key bindings are only in the game's own files.
    for path in files:
        if path.suffix.lower() == ".xml":
            attributes.update(re.findall(r'\s(\w+)\s*=\s*"', read(path).decode("latin-1")))
    return names, attributes, children


class Manifest:
    def __init__(self, path):
        if not path.is_file():
            raise CannotCheck(f"Manifest not found: {path}")
        self.files, self.required, self.optional, self.saved = [], [], [], set()
        for line in read(path).decode("latin-1").splitlines():
            line = line.strip()
            directive = re.match(r"##\s*(\w+)\s*:\s*(.*)", line)
            if directive:
                name, values = directive[1], directive[2].split()
                if name in ("DependsOn", "PCDependsOn", "ConsoleDependsOn"):
                    self.required += values
                elif name == "OptionalDependsOn":
                    self.optional += values
                elif name == "SavedVariables":
                    self.saved.update(values)
            elif line and not line.startswith(("#", ";", "--")):
                self.files.append(line.replace("\\", "/"))

    def dependencies(self):
        return {re.split(r"[<>=]", value)[0] for value in self.required + self.optional}


def plain_name(name):
    """LibAddonMenu for LibAddonMenu-2.0 and LibAddonMenu2, in lower case."""
    return re.sub(r"[\W_\d]+$|[\W_]", "", name).lower()


def installed(addons):
    """Every installed addon and library, by name, also those inside another addon's folder."""
    found = {}
    for depth in ("*", "*/*", "*/*/*"):
        for path in addons.glob(f"{depth}/*"):
            if path.suffix.lower() in (".txt", ".addon") and path.stem == path.parent.name:
                found.setdefault(path.stem, path.parent)
    return found


def who_defines(names, folders, own_root):
    """Which installed addon defines each name, to say so in the finding."""
    found = {}
    pattern = re.compile(rb"\b(" + b"|".join(re.escape(name.encode()) for name in names) + rb")\b")
    for addon, folder in sorted(folders.items(), key=lambda item: not item[0].startswith("Lib")):
        if folder == own_root:
            continue
        for path in folder.rglob("*"):
            if path.suffix.lower() in (".lua", ".xml") and path.stat().st_size < 2_000_000 and pattern.search(read(path)):
                try:
                    for name in names & scan(path)[1].keys():
                        found.setdefault(name, addon)
                except CannotCheck:
                    continue
    return found


def check_slot_listeners(code):
    """Yield a key and line for each inventory slot listener without a bag filter."""
    plain = blank(code, strings=True)
    unfiltered = {}
    covered = []
    for match in re.finditer(r"[:.]\s*(RegisterForEvent|AddFilterForEvent|UnregisterForEvent)\s*\(", plain):
        given = arguments(code, plain, match.end())
        if len(given) < 2 or given[1] != SLOT_EVENT:
            continue
        covered.append(plain.index(SLOT_EVENT, match.end()))
        namespace = given[0]
        if match[1] == "RegisterForEvent":
            # A filter counts for the registration before it: two functions can use the same variable for their names.
            if namespace in unfiltered:
                yield namespace, unfiltered[namespace]
            unfiltered[namespace] = line_of(code, match.start())
        elif match[1] == "AddFilterForEvent" and BAG_FILTER in given[2:]:
            unfiltered.pop(namespace, None)
    yield from unfiltered.items()
    # The event can also reach a registration through a table or a function of the addon's own.
    if BAG_FILTER not in plain:
        for match in re.finditer(rf"\b{SLOT_EVENT}\b", plain):
            if match.start() not in covered:
                yield "indirect", line_of(code, match.start())
                break


def check(root, manifest_path, addons, game):
    manifest = Manifest(manifest_path)
    known, attributes, children = game_names(game)
    findings = {}

    def find(key, where, problem):
        findings.setdefault(key, f"{where}: {problem}")

    for value in manifest.required:
        if not re.fullmatch(r"[^<>=]+>=\d+", value):
            find(f"minimum-version {value}", manifest_path.name, f"{value} is required without a minimum version")

    scanned = {}
    for name in manifest.files:
        path = root / name
        if path.suffix.lower() in (".lua", ".xml"):
            if not path.is_file():
                raise CannotCheck(f"The manifest lists a file that does not exist: {name}")
            scanned[name] = path, *scan(path)
            if path.suffix.lower() == ".xml":
                children |= child_names(path)
    own = set(manifest.saved).union(*(writes for _, _, writes in scanned.values()))

    folders = installed(addons)
    listed, listed_text = set(), b""
    for dependency in manifest.dependencies() & folders.keys():
        files = files_in(folders[dependency])
        _, writes, more_children = names_in(files)
        listed |= writes
        children |= more_children
        listed_text += b"\n".join(read(path) for path in files)

    # A name that the addon itself also writes is either its own or a replacement, which is reported as that.
    unlisted = {name for _, reads, _ in scanned.values() for name in reads} - known - own - listed
    unlisted = {name for name in unlisted
                # The first and last value of the game's lists aren't in its documentation.
                if not ((edge := re.fullmatch(r"(\w+_)(?:ITERATION_BEGIN|ITERATION_END|MIN_VALUE|MAX_VALUE)", name))
                        and any(value.startswith(edge[1]) for value in known))
                and not is_child(name, known | own | listed, children)}
    sources = who_defines(unlisted, folders, root) if unlisted else {}
    # Some libraries build their global names while they run. Of a listed one, that is accepted only for a name like its
    # own, and for the texts (SI_...) in its files: a listed addon that mentions any other name may only use it too.
    listed_names = {plain_name(name) for name in manifest.dependencies()}
    unlisted = {name for name in unlisted
                if name in sources or not (plain_name(name) in listed_names or name.startswith("SI_")
                                           and re.search(rb"\b" + name.encode() + rb"\b", listed_text))}
    for name, (path, reads, writes) in scanned.items():
        for used in sorted(reads.keys() & unlisted):
            where = f"{name}:{reads[used]}" if reads[used] else name
            source = f"comes from {sources[used]}, which the manifest doesn't list" if used in sources else \
                "is not the game's, the addon's or a listed library's"
            find(f"unlisted {used}", where, f"{used} {source}")
        for written in sorted(writes.keys() & (known | listed)):
            where = f"{name}:{writes[written]}" if writes[written] else name
            owner = "the game's" if written in known else "another addon's"
            find(f"replaced {written} {name}", where, f"replaces {owner} {written}")
        if path.suffix.lower() == ".xml":
            for element in parse_xml(path).iter():
                for attribute in element.attrib:
                    # Attributes of the root, such as xsi:noNamespaceSchemaLocation, come with their namespace.
                    if attribute not in attributes and not attribute.startswith("{"):
                        find(f"attribute {attribute} {name}", name, f"ESO has no attribute {attribute} (in {element.tag})")
        else:
            code = blank(read(path).decode("latin-1"), strings=True)
            for match in re.finditer(r"\b(NewCharacterNameSettings)\b|\bZO_SavedVars\s*[:.]\s*(New)\s*\(", code):
                find(f"character-name {name}", f"{name}:{line_of(code, match.start())}",
                     f"ZO_SavedVars:{match[1] or match[2]} stores settings by character name; use NewCharacterIdSettings")
            try:
                listeners = list(check_slot_listeners(blank(read(path).decode("latin-1"))))
            except CannotCheck as error:
                raise CannotCheck(f"{name}: {error}") from error
            for namespace, line in listeners:
                find(f"bag-filter {name} {namespace}".replace("`", ""), f"{name}:{line}",
                     f"{SLOT_EVENT} is listened to without {BAG_FILTER}")
    return findings


def accepted_in(review):
    text = review.read_text(encoding="utf-8-sig") if review and review.is_file() else ""
    return dict(re.findall(r"^- ESOUI check `([^`\n]+)` accepted: ([^<\s].*)$", text, re.M))


def main():
    parser = argparse.ArgumentParser(description="Check an addon's released files for faults ESOUI's moderators have reported.")
    parser.add_argument("root", type=Path)
    parser.add_argument("--manifest", type=Path, help="default: <root's name>.txt in the root")
    parser.add_argument("--addons", type=Path, help="the folder with the installed addons; default: the root's parent")
    parser.add_argument("--game", type=Path, default=Path(r"C:\git\EsoUi\esoui"), help="the game's source and API list")
    parser.add_argument("--review", type=Path, help="default: ReleaseReview.md in the root")
    options = parser.parse_args()
    sys.stdout.reconfigure(encoding="utf-8")
    root = options.root.resolve()
    try:
        findings = check(root, options.manifest or root / f"{root.name}.txt", options.addons or root.parent, options.game)
    except CannotCheck as error:
        print(f"Could not check: {error}")
        return 2
    accepted = accepted_in(options.review or root / "ReleaseReview.md")
    open_findings = {key: text for key, text in findings.items() if key not in accepted}
    for key, text in findings.items():
        print(f"accepted  {text} ({accepted[key].strip()})" if key in accepted else f"FOUND     {text}\n          key: {key}")
    if open_findings:
        print(f"\n{len(open_findings)} to fix. If one is right as it is, add its line under Findings in ReleaseReview.md:")
        print("- ESOUI check `<key>` accepted: <reason>")
        return 1
    print(f"ESOUI rules check passed: {len(findings)} accepted in the review.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
