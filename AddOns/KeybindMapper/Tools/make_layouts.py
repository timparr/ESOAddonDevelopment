"""Writes Keybind Mapper's Layouts.lua: where each key of the game sits on each keyboard layout of Windows.

python make_layouts.py <path of the addon's Window/Layouts.lua>

It loads each layout without switching to it (KLF_NOTELLSHELL), asks Windows which key and which character sits at each
place, and unloads it again. A layout that was loaded before is never unloaded.
"""
import ctypes
import sys
from ctypes import wintypes
from pathlib import Path

user32 = ctypes.WinDLL("user32", use_last_error=True)
user32.LoadKeyboardLayoutW.restype = wintypes.HKL
user32.LoadKeyboardLayoutW.argtypes = [wintypes.LPCWSTR, wintypes.UINT]
user32.UnloadKeyboardLayout.argtypes = [wintypes.HKL]
user32.MapVirtualKeyExW.argtypes = [wintypes.UINT, wintypes.UINT, wintypes.HKL]
user32.MapVirtualKeyExW.restype = wintypes.UINT
user32.GetKeyboardLayoutList.argtypes = [ctypes.c_int, ctypes.POINTER(wintypes.HKL)]
NOTELLSHELL = 0x80

# id, name, the Windows number, shape
LAYOUTS = [
    ("uk", "English (UK)", "00000809", "iso"),
    ("us", "English (US)", "00000409", "ansi"),
    ("us_international", "English (US, International)", "00020409", "ansi"),
    ("german", "German", "00000407", "iso"),
    ("swiss_german", "German (Switzerland)", "00000807", "iso"),
    ("french", "French", "0000040C", "iso"),
    ("swiss_french", "French (Switzerland)", "0000100C", "iso"),
    ("belgian", "Belgian", "0000080C", "iso"),
    ("canadian_french", "French (Canada)", "00001009", "iso"),
    ("spanish", "Spanish", "0000040A", "iso"),
    ("latin_american", "Spanish (Latin America)", "0000080A", "iso"),
    ("portuguese", "Portuguese", "00000816", "iso"),
    ("brazilian", "Portuguese (Brazil)", "00000416", "iso"),
    ("italian", "Italian", "00000410", "iso"),
    ("dutch", "Dutch", "00000413", "iso"),
    ("danish", "Danish", "00000406", "iso"),
    ("norwegian", "Norwegian", "00000414", "iso"),
    ("swedish", "Swedish, Finnish", "0000041D", "iso"),
    ("icelandic", "Icelandic", "0000040F", "iso"),
    ("polish", "Polish", "00000415", "iso"),
    ("czech", "Czech", "00000405", "iso"),
    ("slovak", "Slovak", "0000041B", "iso"),
    ("hungarian", "Hungarian", "0000040E", "iso"),
    ("romanian", "Romanian", "00010418", "iso"),
    ("croatian", "Croatian, Slovenian", "0000041A", "iso"),
    ("turkish", "Turkish", "0000041F", "iso"),
    ("greek", "Greek", "00000408", "iso"),
    ("russian", "Russian", "00000419", "iso"),
    ("ukrainian", "Ukrainian", "00020422", "iso"),
    ("bulgarian", "Bulgarian", "00030402", "iso"),
]
# The places whose key differs between layouts, by scan code. Names follow the US key that sits there.
PLACES = {
    0x29: "GRAVE", 0x02: "1", 0x03: "2", 0x04: "3", 0x05: "4", 0x06: "5", 0x07: "6", 0x08: "7", 0x09: "8", 0x0A: "9", 0x0B: "0",
    0x0C: "MINUS", 0x0D: "EQUALS",
    0x10: "Q", 0x11: "W", 0x12: "E", 0x13: "R", 0x14: "T", 0x15: "Y", 0x16: "U", 0x17: "I", 0x18: "O", 0x19: "P",
    0x1A: "LEFT_BRACKET", 0x1B: "RIGHT_BRACKET",
    0x1E: "A", 0x1F: "S", 0x20: "D", 0x21: "F", 0x22: "G", 0x23: "H", 0x24: "J", 0x25: "K", 0x26: "L",
    0x27: "SEMICOLON", 0x28: "APOSTROPHE", 0x2B: "HASH", 0x56: "ISO",
    0x2C: "Z", 0x2D: "X", 0x2E: "C", 0x2F: "V", 0x30: "B", 0x31: "N", 0x32: "M", 0x33: "COMMA", 0x34: "PERIOD", 0x35: "SLASH",
}
OEM = {
    0xBA: "KEY_OEM_1_SEMICOLON", 0xBF: "KEY_OEM_2_FORWARD_SLASH", 0xC0: "KEY_OEM_3_TICK", 0xDB: "KEY_OEM_4_LEFT_SQUARE_BRACKET",
    0xDC: "KEY_OEM_5_BACK_SLASH", 0xDD: "KEY_OEM_6_RIGHT_SQUARE_BRACKET", 0xDE: "KEY_OEM_7_SINGLE_QUOTE", 0xDF: "KEY_OEM_8_BACK_TICK",
    0xE2: "KEY_OEM_102_GERMAN_LESS_THAN", 0xBB: "KEY_OEM_PLUS", 0xBC: "KEY_OEM_COMMA", 0xBD: "KEY_OEM_MINUS", 0xBE: "KEY_OEM_PERIOD",
}


def constant(vk):
    if 0x30 <= vk <= 0x39 or 0x41 <= vk <= 0x5A:
        return "KEY_" + chr(vk)
    return OEM.get(vk)


def loaded_layouts():
    count = user32.GetKeyboardLayoutList(0, None)
    buffer = (wintypes.HKL * count)()
    user32.GetKeyboardLayoutList(count, buffer)
    return set(buffer)


def read_layout(number, shape):
    before = loaded_layouts()
    handle = user32.LoadKeyboardLayoutW(number, NOTELLSHELL)
    if not handle:
        raise SystemExit(f"Windows could not load the layout {number}")
    # Windows gives another layout when it doesn't have this one, so the low word has to fit.
    if (handle & 0xFFFF) != int(number[-4:], 16):
        raise SystemExit(f"Windows gave {handle & 0xFFFFFFFF:08X} for {number}")
    keys, characters = {}, {}
    for scan, place in PLACES.items():
        if place == "ISO" and shape == "ansi":
            continue
        vk = user32.MapVirtualKeyExW(scan, 3, handle)
        name = constant(vk)
        if name:
            keys[place] = name
            character = user32.MapVirtualKeyExW(vk, 2, handle) & 0xFFFF
            if name.startswith("KEY_OEM") and character:
                characters[name] = chr(character)
    if handle not in before:
        user32.UnloadKeyboardLayout(handle)
    return keys, characters


def lua_text(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


out = ["-- Made by Tools/make_layouts.py in ESOAddonDevelopment from the keyboard layouts of Windows. Don't edit it by hand.",
       "-- keys: the game's key at each place that differs between layouts. characters: what each of those keys types, which tells layouts apart.",
       "KeybindMapper.LayoutList = {"]
for layout_id, name, number, shape in LAYOUTS:
    keys, characters = read_layout(number, shape)
    missing = [p for s, p in PLACES.items() if p not in keys and not (p == "ISO" and shape == "ansi")]
    print(layout_id, len(keys), "missing", missing, " ".join(f"{k[4:]}={v}" for k, v in characters.items()))
    out.append(f"    {{ id = {lua_text(layout_id)}, name = {lua_text(name)}, shape = {lua_text(shape)},")
    out.append("        keys = { " + ", ".join(f"[{lua_text(p)}] = {k}" for p, k in keys.items()) + " },")
    out.append("        characters = { " + ", ".join(f"[{k}] = {lua_text(v)}" for k, v in characters.items()) + " } },")
out.append("}")
Path(sys.argv[1]).write_text("\n".join(out) + "\n", encoding="utf-8", newline="\n")
