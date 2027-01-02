local function Begin(...)
    AddExampleActions(); Game.Reload()
    for _, token in ipairs({ ... }) do KeybindMapper.Slots.Take(token) end
end
local function Press(number, duration) KeybindMapper.Use.OnKeyDown(number); Game.Advance(duration); KeybindMapper.Use.OnKeyUp(number) end
local function Tap(number) Press(number or 1, 100) end
local function Hold(number) Press(number or 1, 700) end

Test("a tap brings or swaps, and a hold on any key sends away", function()
    Begin("c101", "c102")
    Tap(); Game.Advance(300); Equal(Game.out[1], 101); Tap(); Game.Advance(3000); Equal(Game.out[1], 101, "a second tap"); Equal(#Game.uses, 1)
    Tap(2); Game.Advance(300); Equal(Game.out[1], 102, "a swap"); Equal(#Game.uses, 2)
    KeybindMapper.Use.OnKeyDown(1); Game.Advance(450); Equal(Game.out[1], 102); Game.Advance(300); Equal(Game.out[1], 0, "while the key is still down")
    KeybindMapper.Use.OnKeyUp(1); Game.Advance(3000); Equal(Game.out[1], 0); Equal(#Game.uses, 3)
    Hold(); Game.Advance(3000); Equal(#Game.uses, 3); assert(Said("No assistant is out")); Equal(Game.CountTimers(), 0, "timers")
end)

Test("a hold straight after a tap waits its turn", function()
    Begin("c101")
    Tap(); Hold(); Game.Advance(8000); Equal(Game.out[1], 0); Equal(#Game.uses, 2)
    Game.ResetCollectibles(); Game.slow = 1200; Tap(); Hold(); Equal(Game.out[1], 0, "still arriving"); Game.Advance(8000); Equal(Game.out[1], 0); Equal(#Game.uses, 2)
    Game.ResetCollectibles(); Game.noDismissUntil = Game.now + 2500; Tap(); Hold(); Equal(Game.out[1], 101); Game.Advance(8000); Equal(Game.out[1], 0, "after refusals")
    Equal(Game.CountTimers(), 0, "timers")
end)

Test("a tap while a companion is on the way", function()
    Begin("c101", "c201")
    Tap(2); Equal(Game.uses[1], 201); Tap(1); Game.Advance(2000); Equal(Game.out[1], 0); Game.Advance(6000); Equal(Game.out[1], 101, "remembered")
    Game.ResetCollectibles(); Game.SendCompanion(201, 20000); Tap(); Game.Advance(19000); Equal(Game.out[1], 0); Game.Advance(3000); Equal(Game.out[1], 101, "the wait doesn't count")
    Game.ResetCollectibles(); Game.SendCompanion(201, 3000); Tap(); Hold(); Game.Advance(9000); Equal(Game.out[1], 0, "a hold cancels it"); Equal(#Game.uses, 0)
end)

Test("it gives up and says so", function()
    Begin("c101")
    Game.refuseSummon = true; Tap(); Game.Advance(7000); assert(Said("can't come now")); Game.refuseSummon = false; Game.Advance(3000); Equal(Game.out[1], 0); Equal(Game.CountTimers(), 0)
end)

Test("companions, cooldowns, emotes and the rest", function()
    Begin("c202", "c901", "e182", "c201")
    Tap(1); Equal(#Game.uses, 0); assert(Said("hasn't met Stranger"))
    Game.collectibles[901].cooldown = 4200; Tap(2); Equal(#Game.uses, 0); assert(Said("Lantern is ready again in 5 s"))
    Game.collectibles[901].cooldown = nil; Tap(2); Equal(Game.uses[1], 901); Tap(3); Equal(Game.emote, 2)
    Game.out[2] = 201; Tap(4); Equal(#Game.uses, 1, "a companion's key never sends them away")
end)

Test("the list and the names", function()
    Begin()
    local names = {}
    for _, item in ipairs(KeybindMapper.Catalogue.Build()) do names[#names + 1] = item.name end
    Equal(table.concat(names, "|"), "Ezabi (banker)|First Helper, the Banker|Second Helper|Friend|Lantern|Hat|Bow|Wave")
end)

Test("a hundred collectibles, and a free one again", function()
    Begin()
    for id = 1, 100 do Equal(KeybindMapper.Slots.Take("c" .. id), id) end
    Equal(KeybindMapper.Slots.Take("c6376"), nil, "the 101st")
    KeybindMapper.Store.Assign(KeybindMapper.Slots.GetId(7), 1, "60"); assert(KeybindMapper.Slots.Tidy())
    Equal(KeybindMapper.Slots.Find("c7"), 7); Equal(KeybindMapper.Slots.Find("c8"), nil); Equal(KeybindMapper.Slots.Take("c6376"), 1)
end)

Test("a collectible's key works without a reload, and on other characters", function()
    Begin()
    local number = KeybindMapper.Slots.Take("c6376"); KeybindMapper.Slots.RefreshLists()
    local id = KeybindMapper.Slots.GetId(number)
    KeybindMapper.Sync.Apply(KeybindMapper.Store.Assign(id, 1, "A60"))
    Equal(KeybindMapper.Actions.FullName(KeybindMapper.Actions.Get(id)), "Ezabi (banker) (Collectibles)"); Equal(Game.Keys(id), "A60,,,")
    Game.Reload("char2"); Equal(Game.Keys(id), "A60,,,"); Equal(KeybindMapper.Actions.Get(id).text, "Ezabi (banker)")
end)
