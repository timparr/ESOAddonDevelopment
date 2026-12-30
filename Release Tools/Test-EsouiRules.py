"""Tests for Check-EsouiRules.py, on a made-up game, library and addon."""
import importlib.util
import sys
import tempfile
import unittest
from pathlib import Path

sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("rules", Path(__file__).with_name("Check-EsouiRules.py"))
rules = importlib.util.module_from_spec(spec)
spec.loader.exec_module(rules)

DOCUMENTATION = """h2. Global Variables
* BAG_BACKPACK
* CURT_MONEY
h2. Game API
* GetItemId(*integer* _slot_)
h2. Object API
h2. Events
* EVENT_INVENTORY_SINGLE_SLOT_UPDATE (*integer* _bagId_)
h2. UI XML Layout
h4. Attributes:
* alpha *number*
h5. Surface
* _attribute:_ *string* _name_
* _attribute:_ *[Type|#Type]* _inherits_
"""
LISTENER = "EVENT_MANAGER:RegisterForEvent(%s, EVENT_INVENTORY_SINGLE_SLOT_UPDATE, function(_, bag) if bag then d(bag) end end)\n"
FILTER = "EVENT_MANAGER:AddFilterForEvent(%s, EVENT_INVENTORY_SINGLE_SLOT_UPDATE,\n REGISTER_FILTER_BAG_ID, BAG_BACKPACK)\n"


class RulesTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.base = Path(folder.name)
        self.write("game/ESOUIDocumentation.txt", DOCUMENTATION)
        self.write("game/esoui/libraries/a.lua", "function d() end EVENT_MANAGER = GetManager() ZO_SavedVars = {} "
                                                 "REGISTER_FILTER_BAG_ID = 1 function zo_callLater() end")
        self.write("game/esoui/libraries/a.xml", '<GuiXml><Controls><Control name="ZO_Box"><Control name="$(parent)Lid"/>'
                                                 "</Control></Controls></GuiXml>")
        self.write("AddOns/LibMenu/LibMenu.txt", "## Title: LibMenu\nLibMenu.lua")
        self.write("AddOns/LibMenu/LibMenu.lua", "LibMenu = {} function AddCustomMenuItem() end")

    def write(self, name, text):
        path = self.base / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")

    def keys(self, lua="", xml="", manifest=""):
        self.write("AddOns/Mine/Mine.txt", f"## Title: Mine\n## SavedVariables: Mine_Saved\n{manifest}\nCore/Mine.lua\nMine.xml")
        self.write("AddOns/Mine/Core/Mine.lua", lua)
        self.write("AddOns/Mine/Mine.xml", xml or "<GuiXml/>")
        root = self.base / "AddOns/Mine"
        return set(rules.check(root, root / "Mine.txt", root.parent, self.base / "game"))

    def test_sound_addon_passes(self):
        lua = 'Mine = {} local x = GetItemId(BAG_BACKPACK) d(Mine_Saved, ZO_BoxLid, GetManager, CURT_ITERATION_BEGIN, MineBoxLid)\n'
        self.assertEqual(self.keys(lua, '<GuiXml><Controls><Control name="MineBox" alpha="1" inherits="ZO_Box"/></Controls></GuiXml>'), set())

    def test_unlisted_library(self):
        for use in ("AddCustomMenuItem()", "local f = _G['AddCustomMenuItem']", "rawget(_G, 'AddCustomMenuItem')"):
            self.assertEqual(self.keys(use), {"unlisted AddCustomMenuItem"})
            self.assertEqual(self.keys(use, manifest="## DependsOn: LibMenu>=1"), set())
            self.assertEqual(self.keys(use, manifest="## OptionalDependsOn: LibMenu"), set())

    def test_listed_addon_that_only_uses_the_same_library(self):
        self.write("AddOns/Other/Other.txt", "## Title: Other\nOther.lua")
        self.write("AddOns/Other/Other.lua", 'Other = {} AddCustomMenuItem() for _, id in ipairs({ "SI_OTHER" }) do ZO_CreateStringId(id, "") end')
        self.assertEqual(self.keys("AddCustomMenuItem(SI_OTHER)", manifest="## OptionalDependsOn: Other"), {"unlisted AddCustomMenuItem"})

    def test_library_that_builds_its_name(self):
        self.write("AddOns/LibLog-1.0/LibLog-1.0.txt", "## Title: LibLog\nLibLog.lua")
        self.write("AddOns/LibLog-1.0/LibLog.lua", 'local id = "LibLog" _G[id] = {}')
        self.write("AddOns/LibMenu/LibMenu.lua", "LibMenu = {} if LibLog then LibLog() end")
        use = "if LibLog then LibLog() end"
        self.assertEqual(self.keys(use, manifest="## DependsOn: LibMenu>=1"), {"unlisted LibLog"})
        self.assertEqual(self.keys(use, manifest="## OptionalDependsOn: LibLog-1.0"), set())

    def test_unlisted_library_in_a_layout_script(self):
        xml = '<GuiXml><Controls><Button name="MineButton"><OnClicked>AddCustomMenuItem(self, button)</OnClicked></Button></Controls></GuiXml>'
        self.assertIn("unlisted AddCustomMenuItem", self.keys(xml=xml))

    def test_names_in_comments_and_strings_do_not_count(self):
        self.assertEqual(self.keys('-- AddCustomMenuItem()\nlocal a = "AddCustomMenuItem" --[[ _G.Other ]]'), set())

    def test_minimum_version(self):
        self.assertEqual(self.keys(manifest="## DependsOn: LibMenu"), {"minimum-version LibMenu"})
        self.assertEqual(self.keys(manifest="## OptionalDependsOn: LibMenu"), set())

    def test_replaced_names(self):
        for lua in ("GetItemId = function() end", "function GetItemId() end", "_G.GetItemId = 1", "_G['GetItemId'] = 1",
                    "rawset(_G, 'GetItemId', 1)", "function _G.GetItemId() end"):
            self.assertEqual(self.keys(lua), {"replaced GetItemId Core/Mine.lua"})
        self.assertEqual(self.keys("local GetItemId = GetItemId GetItemId = 1 local t = { GetItemId = 1 }"), set())

    def test_layout_attributes(self):
        xml = '<GuiXml><Controls><Control name="MineBox" parentKey="x" alpha="1"/></Controls></GuiXml>'
        self.assertEqual(self.keys(xml=xml), {"attribute parentKey Mine.xml"})

    def test_attributes_that_only_the_game_files_show(self):
        self.write("game/esoui/libraries/b.xml", '<Bindings><Layer name="L"><Action name="A" hideAction="true"/></Layer></Bindings>')
        self.assertEqual(self.keys(xml='<Bindings><Layer name="L"><Action name="M" hideAction="true"/></Layer></Bindings>'), set())

    def test_settings_by_character_name(self):
        for call in ("ZO_SavedVars:NewCharacterNameSettings('Mine_Saved', 1)", "ZO_SavedVars:New('Mine_Saved', 1)",
                     "local s = ZO_SavedVars s:NewCharacterNameSettings('Mine_Saved', 1)",
                     "ZO_SavedVars.NewCharacterNameSettings(ZO_SavedVars, 'Mine_Saved', 1)"):
            self.assertEqual(self.keys(call), {"character-name Core/Mine.lua"})
        self.assertEqual(self.keys("ZO_SavedVars:NewCharacterIdSettings('Mine_Saved', 1) ZO_SavedVars:NewAccountWide('Mine_Saved', 1)"), set())

    def test_slot_listeners(self):
        self.assertEqual(self.keys(LISTENER % '"A"'), {'bag-filter Core/Mine.lua "A"'})
        self.assertEqual(self.keys(LISTENER % '"A"' + FILTER % '"A"'), set())
        self.assertEqual(self.keys(LISTENER % '"A"' + LISTENER % '"B"' + FILTER % '"A"'), {'bag-filter Core/Mine.lua "B"'})
        self.assertEqual(self.keys("local events = { [EVENT_INVENTORY_SINGLE_SLOT_UPDATE] = d }"), {"bag-filter Core/Mine.lua indirect"})
        self.assertEqual(self.keys("EVENT_MANAGER:UnregisterForEvent('A', EVENT_INVENTORY_SINGLE_SLOT_UPDATE)"), set())

    def test_slot_listeners_that_share_a_variable_name(self):
        good, bad = (f"local function f() local n = 1 {code} end\n" for code in (LISTENER % "n" + FILTER % "n", LISTENER % "n"))
        for lua in (good + bad, bad + good):
            self.assertEqual(self.keys(lua), {"bag-filter Core/Mine.lua n"})

    def test_words_and_brackets_in_strings(self):
        self.assertEqual(self.keys("EVENT_MANAGER:RegisterForEvent('A', EVENT_X, function() d('ask if ( ready') end)"), {"unlisted EVENT_X"})

    def test_what_cannot_be_checked_is_an_error(self):
        with self.assertRaises(rules.CannotCheck):
            self.keys("this is not Lua")

    def test_accepted_needs_a_reason(self):
        self.write("review.md", "- ESOUI check `a b` accepted: it is right\n- ESOUI check `c` accepted: <reason>\n- ESOUI check `d` accepted: \n- x\n")
        self.assertEqual(rules.accepted_in(self.base / "review.md"), {"a b": "it is right"})


if __name__ == "__main__":
    unittest.main()
