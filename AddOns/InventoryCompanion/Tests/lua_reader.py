"""Divides Lua source into tokens and into the statements at its top level, for the checks that compare code."""
import re
from dataclasses import dataclass

TOKEN = re.compile(r"""--\[(=*)\[.*?\]\1\]|--[^\n]*|\[(=*)\[.*?\]\2\]|"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'"""
    r"""|[A-Za-z_]\w*|\d[\w.]*|\.\.\.|\.\.|[=~<>]=|\s+|.""", re.S)


def tokens(source: str):
    """(start, end, text) of each token, without spaces and comments."""
    for match in TOKEN.finditer(source):
        if not match[0].isspace() and not match[0].startswith("--"):
            yield match.start(), match.end(), match[0]


def comments(source: str) -> list[str]:
    return [line.strip() for match in TOKEN.finditer(source) if match[0].startswith("--")
        for line in match[0].splitlines()]


@dataclass
class Statement:
    file: str
    names: tuple  # What it defines. For any other statement, its first few words.
    text: str
    words: list
    is_definition: bool  # A function or a local, and not something that runs while loading.
    line: int

    def fetched(self) -> bool:
        """Only takes values from other tables, such as `local X = checks.X`."""
        if self.words[0] != "local" or "=" not in self.words:
            return False
        value = self.words[self.words.index("=") + 1:]
        return "." in value and all(word in (".", ",") or re.fullmatch(r"[A-Za-z_]\w*", word) and word not in OPERATORS
            for word in value)

    def fetched_as(self) -> list[tuple[str, str]]:
        """(own name, where it comes from) for each name of such a line."""
        value = "".join(self.words[self.words.index("=") + 1:]).split(",")
        return list(zip(self.names, value, strict=True))

    def handed_out(self) -> bool:
        """Only puts one of the file's own names in its table, such as `checks.X = X`."""
        return len(self.words) == 5 and self.words[1] == "." and self.words[3] == "=" \
            and self.words[2] == self.words[4] and self.words[0] != "this"

    def shares(self) -> list[str]:
        """The file's own names that it fetches from another table, or puts in one."""
        if self.fetched():
            return list(self.names)
        same = len(self.words) == 5 and self.words[1] == "." and self.words[3] == "=" and self.words[2] == self.words[4]
        return [self.words[4]] if same else []

    def assigned(self) -> dict[str, bool]:
        """The file's own names that this statement gives a new value, leaving out those that are local to a function.
        True when a function does it, and False when it only happens while the file loads."""
        return assigned(self.words)


OPERATORS = {"and", "or", "not"}


def assigned(words: list[str]) -> dict[str, bool]:
    found = {}
    blocks = [("do", set())]  # What is open at this point: blocks with their local names, and brackets.
    loop_names = set()
    waiting = []  # (depth, names) of each "local X = ...", as X is only known after that statement.

    def is_local(name):
        return any(name in names for _, names in blocks)

    def add(name):
        if not is_local(name):
            found[name] = found.get(name, False) or any(kind == "function" for kind, _ in blocks)

    for index, word in enumerate(words):
        # A word straight after a value starts a new statement.
        if waiting and len(blocks) == waiting[-1][0] and re.match(r"[A-Za-z_;]", word) and word not in OPERATORS \
                and re.match(r"""[\w"'\[\])}]|\.\.\.$""", words[index - 1]) and words[index - 1] not in OPERATORS | {"local"}:
            blocks[-1][1].update(waiting.pop()[1])
        if word == "function":
            start = words.index("(", index)
            if start == index + 2 and (index == 0 or words[index - 1] != "local"):
                add(words[index + 1])
            blocks.append(("function", set(words[start + 1:words.index(")", start)])))
        elif word == "for":
            end = next(at for at in range(index, len(words)) if words[at] in ("in", "="))
            loop_names = set(words[index + 1:end])
        elif word == "do":
            blocks.append(("do", loop_names))
            loop_names = set()
        elif word in ("then", "repeat"):
            blocks.append(("do", set()))
        elif word in ("{", "(", "["):
            blocks.append((word, set()))
        elif word in ("end", "until", "}", ")", "]", "elseif"):
            blocks.pop()
            while waiting and waiting[-1][0] > len(blocks):
                waiting.pop()
        elif word == "else":
            blocks[-1] = ("do", set())
        elif word == "local" and index > 0:
            at = index + 1
            if words[at] == "function":
                blocks[-1][1].add(words[at + 1])
                continue
            names = {words[at]}
            while at + 2 < len(words) and words[at + 1] == ",":
                at += 2
                names.add(words[at])
            if at + 1 < len(words) and words[at + 1] == "=":
                waiting.append((len(blocks), names))
            else:
                blocks[-1][1].update(names)
        elif word == "=" and blocks[-1][0] != "{":
            targets, at = set(), index - 1
            while True:
                end = at
                while words[at] == "]" or words[at - 1] == ".":  # A field, such as a.b or a[b].
                    if words[at] == "]":
                        depth = 1
                        while depth:
                            at -= 1
                            depth += (words[at] == "]") - (words[at] == "[")
                        at -= 1
                    else:
                        at -= 2
                if at == end:
                    targets.add(words[at])
                if words[at - 1] != ",":
                    break
                at -= 2
            if at == 0 or words[at - 1] not in ("local", "for"):
                for name in targets:
                    add(name)
    return found


def statements(source: str, file: str = "") -> tuple[list[Statement], list[str]]:
    """The statements at the top level, each of which starts at the beginning of a line, and the comments between them."""
    groups, current, depth = [], [], 0
    for start, end, text in tokens(source):
        at_line_start = start == 0 or source[start - 1] == "\n"
        if depth == 0 and at_line_start and current and text not in ("end", "}", ")"):
            groups.append(current)
            current = []
        current.append((start, end, text))
        if text in ("function", "if", "do", "repeat", "{", "(", "["):
            depth += 1
        elif text in ("end", "until", "}", ")", "]"):
            depth -= 1
    groups.append(current)
    assert depth == 0, f"{file}: blocks don't match up"
    result, between, position = [], [], 0
    for group in groups:
        start, end, words = group[0][0], group[-1][1], [token[2] for token in group]
        between += comments(source[position:start])
        position = end
        definition = True
        if words[:2] == ["local", "function"]:
            names = (words[2],)
        elif words[0] == "function":
            names = ("".join(words[1:words.index("(")]),)
        elif words[0] == "local":
            names = tuple(word for word in words[1:words.index("=") if "=" in words else None] if word != ",")
        else:
            definition = False
            names = ("".join(words[:words.index("=")]) if "=" in words[:6] else " ".join(words[:6]),)
        result.append(Statement(file, names, source[start:end], words, definition, source.count("\n", 0, start) + 1))
    return result, between + comments(source[position:])
