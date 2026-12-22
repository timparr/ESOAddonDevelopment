# QuestingTools

QuestingTools manages an exact-name Auto-Refuse list for newly acquired quests,
provides manual **Drop Now** and list-management controls, and adds independent
previous/next, enable-toggle and settings hotkeys. The addon does not modify
AutoAbandonContracts or QuestCycleHotKeys.

The installed checkout is `QuestingTools` under ESO's `live\AddOns`. It
requires `LibAddonMenu-2.0>=43` and `LibTimsUtilities>=10101`. Configure the
account-wide enabled and message settings, choose the shared or character
Auto-Refuse list, and manage active quests in **Settings → Addons →
QuestingTools**. Automatic drops happen only when a quest is acquired; **Drop
Always** does not drop a quest that is already active. **Drop Now** acts on
the selected active quest without confirmation.

Run the isolated Lua 5.1 offline tests from the MAS root:

```powershell
python .\AddOns\QuestingTools\Tests\Run-QuestingToolsTests.py
```

The in-game Release Test Suite is launched by QuestingTools' **Debug Key**.
It records its result in `QuestingTools_Diagnostics`; it uses only synthetic
quest names and does not mutate saved quest lists or live inventory.
