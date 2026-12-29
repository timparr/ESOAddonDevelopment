# QuestBlocker

QuestBlocker manages an exact-name Auto-Refuse list for newly acquired quests,
provides manual **Drop Now** and list-management controls, and adds independent
previous/next, enable-toggle and settings hotkeys. The addon does not modify
AutoAbandonContracts or QuestCycleHotKeys.

The installed checkout is `QuestBlocker` under ESO's `live\AddOns`. It
requires `LibAddonMenu-2.0>=43` and `LibTimsUtilities>=10100`. Configure the
account-wide enabled and message settings, choose the shared or character
Auto-Refuse list, and manage active quests in **Settings → Addons →
QuestBlocker**. Automatic drops happen only when a quest is acquired; **Drop
Always** does not drop a quest that is already active. **Drop Now** acts on
the selected active quest without confirmation.

It also learns who gives each quest, and skips the conversations of the givers of
listed quests, or everyone's with **Skip all dialog**. See the
[SkipConversations specification](<Archived Plans/SkipConversations/001 SkipConversations - Specification.md>).

Run the isolated Lua 5.1 offline tests from the MAS root:

```powershell
python .\AddOns\QuestBlocker\Tests\Run-QuestBlockerTests.py
```

The in-game Release Test Suite is launched by QuestBlocker's **Debug Key**.
It records its result in `QuestBlocker_Diagnostics`; it uses only synthetic
quest names and does not mutate saved quest lists or live inventory.
