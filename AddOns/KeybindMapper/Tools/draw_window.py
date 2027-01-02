"""Draws Keybind Mapper's window as a picture, from the controls that its code makes outside the game.

python draw_window.py <picture.png> [--binding-screen] [Lua code to run before drawing]

With --binding-screen it is the game's own screen with our changes.

The actions and keys are the mock-up's examples. Fonts and the game's own parts only come close.
"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

here = Path(__file__).resolve().parent
sys.path.insert(0, str(here.parent / "Tests"))
import standin

plan = next(here.parent.glob("*/KeybindMapper/Mock-up/data.js"))
lines = plan.read_text(encoding="utf-8").splitlines()
examples = {name: json.JSONDecoder().raw_decode(next(line for line in lines if line.startswith(f"const {name}="))[len(name) + 7:])[0] for name in ("KEYS", "ACTS")}
LAYERS = {"normal": "GENERAL", "menus": "USER_INTERFACE_SHORTCUTS", "popups": "DIALOG", "housing": "HOUSING_EDITOR", "siege": "SIEGE", "bg": "BATTLEGROUNDS"}
fonts = {}


def font(size):
    return fonts.setdefault(size, ImageFont.truetype("ARIALN.TTF", int(size)))


lua, run = standin.load(standin.ADDON_ROOT)
game = lua.globals()
game.MeasureText = lambda text, size: font(size).getlength(text)
for key, name in examples["KEYS"].items():
    game.Game.keyNames[int(key)] = name.replace("\\\\", "\\")
for key, name in {193: "`", 109: "'", 105: "#", 103: "\\"}.items():
    game.Game.keyNames[key] = name
game.Game.Start()
for action in examples["ACTS"]:
    if action["src"] == "Collectibles":
        continue
    layer = game.GetString(game["SI_KEYBINDINGS_LAYER_" + LAYERS[action["ctx"]]]) if action["ctx"] in LAYERS else "Another set"
    keys = lua.table_from(["".join(letter for letter in "CAS" if letter in modifiers) + str(key) for key, modifiers in action["b"]])
    game.Game.AddActions(layer, action["cat"] or "", lua.table_from([lua.table_from({1: action["id"], 2: action["name"], "defaults": keys})]))
game.AddOurActions()
game.Game.Reload()
is_binding_screen = "--binding-screen" in sys.argv
if is_binding_screen:
    sys.argv.remove("--binding-screen")
lua.execute("KEYBINDINGS_FRAGMENT:Show(true)" if is_binding_screen else "KeybindMapper.Window.Toggle()")
if len(sys.argv) > 2:
    lua.execute(" ".join(sys.argv[2:]))

picture = Image.new("RGB", (1705, 820) if is_binding_screen else (1600, 940), "#11120f" if is_binding_screen else "#39434a")
shift_x, shift_y = (-210, -150) if is_binding_screen else (-160, -70)


def color(value, alpha=1):
    return tuple(int(value[index] * 255) for index in (1, 2, 3)) + (int((value[4] or 1 if value[4] != 0 else 0) * alpha * 255),)


def draw(kind, rect, control, clip, size):
    x, y, width, height = rect.x + shift_x, rect.y + shift_y, rect.width, rect.height
    layer = Image.new("RGBA", picture.size)
    brush = ImageDraw.Draw(layer)
    if kind == "BackdropControl":
        brush.rectangle([x, y, x + width - 1, y + height - 1], fill=color(control.center, control.alpha) if control.center else None)
        if control.edgeColor and control.edgeColor[4] != 0:
            brush.rectangle([x, y, x + width - 1, y + height - 1], outline=color(control.edgeColor, control.alpha), width=int(control.thickness or 1))
    elif kind in ("LabelControl", "EditControl"):
        text = control.text or control.defaultText or ""
        limit, lines, line = (control.maxLineCount or 1) if kind == "LabelControl" else 1, [], ""
        for word in text.split(" "):
            trial = (line + " " + word).strip()
            if line and font(size).getlength(trial) > width and len(lines) < limit - 1:
                lines.append(line)
                line = word
            else:
                line = trial
        lines.append(line)
        while font(size).getlength(lines[-1]) > width + 1 and len(lines[-1]) > 1:
            lines[-1] = lines[-1][:-2] + "…"
        step = size * 1.2
        top = y if control.verticalAlignment == game.TEXT_ALIGN_TOP else y + (height - step * len(lines)) / 2
        for index, line in enumerate(lines):
            start = x + {1: .5, 2: 1}.get(control.horizontalAlignment, 0) * (width - font(size).getlength(line))
            brush.text((start, top + index * step), line, font=font(size), fill=color(control.color, control.alpha) if control.color else (233, 230, 218, 255))
    elif kind == "TextureControl":
        brush.rectangle([x + 2, y + 2, x + width - 3, y + height - 3], outline="#c9bd93", fill="#000000")
        if "indeterminate" in control.texture:
            brush.line([x + 5, y + height / 2, x + width - 6, y + height / 2], fill="#e0a85a", width=3)
        elif "unchecked" not in control.texture:
            brush.line([x + 5, y + height / 2, x + 9, y + height - 6, x + width - 5, y + 5], fill="#c9bd93", width=3)
    if clip:
        mask = Image.new("L", picture.size)
        ImageDraw.Draw(mask).rectangle([clip.x + shift_x, clip.y + shift_y, clip.x + clip.width + shift_x, clip.y + clip.height + shift_y], fill=255)
        layer.putalpha(Image.composite(layer.getchannel("A"), Image.new("L", picture.size), mask))
    picture.paste(layer, (0, 0), layer)


game.Game.Draw(draw)
picture.save(sys.argv[1])
