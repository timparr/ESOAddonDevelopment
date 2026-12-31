-- Tests for the four helpers that came from InventoryCompanion. Runs after LibraryTests.lua, with its stand-ins.

-- InventoryCompanion's own code as it was on 31/12/26, before it moved onto the library: Core/Events.lua,
-- Tracking/ItemDatabase.lua and Tracking/PanelLayout.lua. Only the lines around the copies are made up here.
local function CreateOriginalQueue()
local pendingActions = {}
local callLaterHandle = nil
local DEFAULT_DELAY_MS = 500

local function SchedulePendingActions(delayMs)
    if callLaterHandle or next(pendingActions) == nil then return end
    callLaterHandle = zo_callLater(function()
        callLaterHandle = nil
        local executing = pendingActions
        pendingActions = {}
        for _, action in pairs(executing) do
            if action.stillNeeded() then action.run() end
        end
    end, delayMs)
end

local function Enqueue(key, func, delayMs, stillNeeded)
    assert(type(stillNeeded) == "function", "Queued refresh requires a current-consumer predicate")
    delayMs = delayMs or DEFAULT_DELAY_MS
    pendingActions[key] = { run = func, stillNeeded = stillNeeded }
    SchedulePendingActions(delayMs)
end

local function PrunePendingActions()
    for key, action in pairs(pendingActions) do
        if not action.stillNeeded() then pendingActions[key] = nil end
    end
    if next(pendingActions) == nil and callLaterHandle then
        zo_removeCallLater(callLaterHandle)
        callLaterHandle = nil
    end
end
    return { Enqueue = Enqueue, PrunePendingActions = PrunePendingActions }
end

local CompilePatterns
CompilePatterns = function(patterns)
    local compiled = {}
    for _, pattern in ipairs(patterns) do
        if pattern ~= "" then
            local cleaned = pattern:lower()
            if cleaned:find("*", 1, true) then
                local p = cleaned:gsub("([%^%$%(%)%%%.%[%+%-%?])", "%%%1")
                p = p:gsub("%*", ".*")
                table.insert(compiled, "^" .. p .. "$")
            else
                local p = cleaned:gsub("([%^%$%(%)%%%.%[%+%-%?])", "%%%1")
                table.insert(compiled, p)
            end
        end
    end
    return compiled
end

local this = {}
function this.GetMovedSequence(sequence, selection, movement)
    assert(movement == "top" or movement == "bottom"
        or movement == -1 or movement == 1 or movement == -5 or movement == 5
        or movement == -10 or movement == 10, "Unknown sequence movement")
    local present = {}
    for _, key in ipairs(sequence) do present[key] = true end
    for key, selected in pairs(selection) do
        assert(selected == true and present[key], "Selection references a missing entry: " .. tostring(key))
    end
    local result = {}
    if movement == "top" or movement == "bottom" then
        for _, selected in ipairs({ movement == "top", movement ~= "top" }) do
            for _, key in ipairs(sequence) do
                if (selection[key] == true) == selected then result[#result + 1] = key end
            end
        end
    else
        for index, key in ipairs(sequence) do result[index] = key end
        local first, last, step = 2, #result, 1
        if movement > 0 then first, last, step = #result - 1, 1, -1 end
        for _ = 1, math.abs(movement) do
            for index = first, last, step do
                local neighbour = index - step
                if selection[result[index]] and not selection[result[neighbour]] then
                    result[index], result[neighbour] = result[neighbour], result[index]
                end
            end
        end
    end
    for index, key in ipairs(result) do
        if key ~= sequence[index] then return result, true end
    end
    return result, false
end

-- Stands in for InventoryCompanion's panels and windows. Its own lines for snapping stay as they are.
local function OriginalSnap(dropped, options)
    local SNAP_DISTANCE, SNAP_GAP = options.distance, options.gap
    local Intersects = LibTimsUtilities.Geometry.Intersects
    local function Control(rect)
        return {
            GetLeft = function() return rect.x end, GetTop = function() return rect.y end,
            GetWidth = function() return rect.width end, GetHeight = function() return rect.height end,
            IsHidden = function() return false end,
        }
    end
    local panels, order, storagePanel, activeKey = {}, {}, nil, "test"
    for index, rect in ipairs(options.panels) do panels[index], order[index] = Control(rect), index end
    local function ResolveContext() return activeKey, true end
    local function CollectObstacles() return options.keepFree end
    local GuiRoot = Control({ x = 0, y = 0, width = options.screenWidth, height = options.screenHeight })
    local SnapDrop
local function Rectangle(control, position)
    return { x = position.offsetX, y = position.offsetY,
        width = control:GetWidth(), height = control:GetHeight() }
end
SnapDrop = function(key, position, movingControl)
    local context, window = ResolveContext()
    if context ~= activeKey then return position end
    local obstacles = window and CollectObstacles(context, window) or {}
    local rect = Rectangle(movingControl, position)
    local width, height = GuiRoot:GetWidth(), GuiRoot:GetHeight()
    local targets, overlaps = {}, {}
    local function AddTarget(control)
        local target = Rectangle(control, { offsetX = control:GetLeft(), offsetY = control:GetTop() })
        targets[#targets + 1] = target
        if Intersects(rect, target, 0) then overlaps[#overlaps + 1] = target end
    end
    for _, other in ipairs(order) do
        local control = panels[other]
        if other ~= key and not control:IsHidden() then AddTarget(control) end
    end
    if storagePanel and storagePanel ~= movingControl and not storagePanel:IsHidden() then AddTarget(storagePanel) end
    local clearingOverlap = #overlaps > 0
    local best, bestPriority, bestDistance = position, 0, math.huge
    local function Consider(dx, dy, priority)
        local distance = dx * dx + dy * dy
        if (distance == 0 and priority == 1)
            or (not clearingOverlap and distance > SNAP_DISTANCE ^ 2) or priority < bestPriority
            or (priority == bestPriority and distance >= bestDistance) then return end
        local candidate = { x = rect.x + dx, y = rect.y + dy, width = rect.width, height = rect.height }
        if candidate.x < 0 or candidate.y < 0 or candidate.x + rect.width > width
            or candidate.y + rect.height > height then return end
        for _, obstacle in ipairs(obstacles) do
            if obstacle.control ~= movingControl and Intersects(candidate, obstacle, 0) then return end
        end
        for _, target in ipairs(targets) do
            if Intersects(candidate, target, 0) then return end
        end
        best = distance == 0 and position or { offsetX = candidate.x, offsetY = candidate.y }
        bestPriority, bestDistance = priority, distance
    end
    for _, target in ipairs(clearingOverlap and overlaps or targets) do
        local x, y = target.x, target.y
        local right, bottom = x + target.width, y + target.height
        local dockX = { x - SNAP_GAP - rect.width - rect.x, right + SNAP_GAP - rect.x }
        local dockY = { y - SNAP_GAP - rect.height - rect.y, bottom + SNAP_GAP - rect.y }
        if clearingOverlap then
            -- For an overlapping drop, choose the shortest clear move, without realigning the other axis.
            for _, dx in ipairs(dockX) do Consider(dx, 0, 1) end
            for _, dy in ipairs(dockY) do Consider(0, dy, 1) end
        else
            local alignX = { x - rect.x, right - rect.x - rect.width }
            local alignY = { y - rect.y, bottom - rect.y - rect.height }
            local gapX = math.max(x - rect.x - rect.width, rect.x - right, 0)
            local gapY = math.max(y - rect.y - rect.height, rect.y - bottom, 0)
            if gapY <= SNAP_DISTANCE then
                for _, dx in ipairs(alignX) do Consider(dx, 0, 1) end
            end
            if gapX <= SNAP_DISTANCE then
                for _, dy in ipairs(alignY) do Consider(0, dy, 1) end
            end
            for _, dx in ipairs(dockX) do
                if gapY == 0 then Consider(dx, 0, 2) end
                for _, dy in ipairs(alignY) do Consider(dx, dy, 3) end
            end
            for _, dy in ipairs(dockY) do
                if gapX == 0 then Consider(0, dy, 2) end
                for _, dx in ipairs(alignX) do Consider(dx, dy, 3) end
            end
        end
    end
    return best
end
    local position = SnapDrop("dropped", { offsetX = dropped.x, offsetY = dropped.y }, Control(dropped))
    return position.offsetX, position.offsetY
end

function GetInventoryCompanionHelperTests()
    local lib = LibTimsUtilities
    local tests = {}
    local function Add(name, run) tests[#tests + 1] = { name = name, run = run } end
    local function Fails(...) return not pcall(...) end

    -- Made-up values that are the same in every run.
    local seed
    local function Random(limit)
        seed = (seed * 16807) % 2147483647
        return seed % limit + 1
    end

    -- Stands in for the game's delays. Advance(ms) lets time pass and runs what is due.
    local function WithDelays(run)
        local oldLater, oldRemove = zo_callLater, zo_removeCallLater
        local waits, lastId, clock = {}, 0, 0
        zo_callLater = function(callback, delay)
            lastId = lastId + 1
            waits[lastId] = { callback = callback, due = clock + delay }
            return lastId
        end
        zo_removeCallLater = function(id)
            assert(waits[id], "Stopped a wait that isn't running")
            waits[id] = nil
        end
        local function Advance(ms)
            clock = clock + ms
            for id = 1, lastId do
                local wait = waits[id]
                if wait and wait.due <= clock then
                    waits[id] = nil
                    wait.callback(id)
                end
            end
        end
        local function CountWaits()
            local count = 0
            for _ in pairs(waits) do count = count + 1 end
            return count
        end
        local ok, failure = pcall(run, Advance, CountWaits)
        zo_callLater, zo_removeCallLater = oldLater, oldRemove
        if not ok then error(failure, 0) end
    end
    local function Always() return true end
    local function Never() return false end

    Add("the first refresh starts the wait, and the same name replaces", function()
        WithDelays(function(Advance, CountWaits)
            local ran = {}
            local function Run(name) return function() ran[#ran + 1] = name end end
            local queue = lib.CreateRefreshQueue(500)
            assert(CountWaits() == 0)
            queue.Request("a", Run("old"), Always)
            Advance(400)
            queue.Request("a", Run("new"), Always)
            assert(CountWaits() == 1)
            Advance(99)
            assert(#ran == 0)
            Advance(1)
            assert(#ran == 1 and ran[1] == "new" and CountWaits() == 0)
            queue.Request("b", Run("b"), Never)
            Advance(500)
            assert(#ran == 1 and CountWaits() == 0)
        end)
    end)

    Add("a refresh asked for during a run waits for a new round", function()
        WithDelays(function(Advance, CountWaits)
            local count = 0
            local queue = lib.CreateRefreshQueue(500)
            local function Run()
                count = count + 1
                if count == 1 then queue.Request("a", Run, Always) end
            end
            queue.Request("a", Run, Always)
            Advance(500)
            assert(count == 1 and CountWaits() == 1)
            Advance(499)
            assert(count == 1)
            Advance(1)
            assert(count == 2 and CountWaits() == 0)
        end)
    end)

    Add("dropping stops the wait only when nothing is left, and queues stand alone", function()
        WithDelays(function(Advance, CountWaits)
            local count, needed = 0, true
            local function Run() count = count + 1 end
            local first, second = lib.CreateRefreshQueue(500), lib.CreateRefreshQueue(200)
            first.DropUnneeded()
            first.Request("a", Run, function() return needed end)
            first.Request("b", Run, Always)
            second.Request("a", Run, Always)
            needed = false
            first.DropUnneeded()
            needed = true
            assert(CountWaits() == 2)
            Advance(200)
            assert(count == 1 and CountWaits() == 1)
            Advance(300)
            assert(count == 2 and CountWaits() == 0, "a dropped refresh came back")
            first.Request("a", Run, Never)
            second.Request("a", Run, Always)
            first.DropUnneeded()
            assert(CountWaits() == 1)
            first.Request("a", Run, Always)
            assert(CountWaits() == 2)
            Advance(500)
            assert(count == 4)
        end)
    end)

    Add("a refresh queue shows errors, works on after one, and refuses wrong arguments", function()
        WithDelays(function(Advance)
            local queue, count = lib.CreateRefreshQueue(0), 0
            queue.Request("a", function() error("synthetic") end, Always)
            assert(Fails(Advance, 0))
            queue.Request("a", function() count = count + 1 end, Always)
            Advance(0)
            assert(count == 1)
            assert(Fails(queue.Request, "a", Always) and Fails(queue.Request, "a", nil, Always))
            assert(Fails(queue.Request, nil, Always, Always) and Fails(queue.Request, "", Always, Always))
            assert(Fails(lib.CreateRefreshQueue) and Fails(lib.CreateRefreshQueue, "500") and Fails(lib.CreateRefreshQueue, -1))
        end)
    end)

    Add("the refresh queue does the same as InventoryCompanion's", function()
        seed = 6
        for case = 1, 1000 do
            local steps = {}
            for index = 1, 20 do steps[index] = { Random(4), Random(4), Random(3), Random(300) } end
            local function Play(request, drop)
                local log, needed = {}, { true, true, true, true }
                WithDelays(function(Advance, CountWaits)
                    for index, step in ipairs(steps) do
                        local kind, key = step[1], step[2]
                        if kind == 1 then
                            request("key" .. key, function()
                                log[#log + 1] = index
                                if step[3] == 1 then
                                    request("again" .. key, function() log[#log + 1] = -index end, function() return needed[key] end)
                                end
                            end, function() return needed[key] end)
                        elseif kind == 2 then needed[key] = not needed[key]
                        elseif kind == 3 then drop()
                        end
                        local before = #log
                        if kind == 4 then Advance(step[4]) end
                        -- The order within a round isn't set.
                        local round = {}
                        while #log > before do round[#round + 1] = table.remove(log) end
                        table.sort(round)
                        log[#log + 1] = table.concat(round, ",") .. "/" .. CountWaits()
                    end
                end)
                return table.concat(log, " ")
            end
            local original, queue = CreateOriginalQueue(), lib.CreateRefreshQueue(500)
            local expected = Play(function(name, run, stillNeeded) original.Enqueue(name, run, 500, stillNeeded) end,
                original.PrunePendingActions)
            local actual = Play(queue.Request, queue.DropUnneeded)
            assert(actual == expected, "case " .. case .. ": " .. actual .. " instead of " .. expected)
        end
    end)

    local function Matches(text, ...) return lib.Text.MatchesWildcards(text, lib.Text.PrepareWildcards({ ... })) end

    Add("wildcards fit whole texts, and patterns without one are found anywhere", function()
        for index, case in ipairs({
            { true, "Dragon Rune", "rune" }, { true, "dragon rune", "GON R" }, { false, "Dragon Rune", "runes" },
            { true, "Dragon Rune", "*rune" }, { false, "Dragon Runes", "*rune" }, { true, "Dragon Rune", "dragon*" },
            { false, "A Dragon Rune", "dragon*" }, { true, "A Dragon Rune", "*dragon*" }, { true, "Dragon Rune", "d*n*e" },
            { true, "ab", "a*b" }, { true, "ab", "a**b" }, { true, "", "*" }, { true, "anything", "*" },
            { false, "", "a" }, { false, "", "" }, { false, "anything", "" }, { false, "anything" },
            { true, "two\nlines", "two*lines" }, { true, "Cr\195\168me", "cr\195\168me" }, { true, "Cr\195\168me", "cr*me" },
        }) do
            assert(Matches(case[2], case[3]) == case[1], "case " .. index)
        end
        assert(Matches("Dragon Rune", "", "scroll", "rune") and not Matches("Dragon Rune", "scroll", "potion"))
        for character in ("^$()%.[]+-?{}|\\/'\""):gmatch(".") do
            assert(Matches("a" .. character .. "b", "a" .. character .. "b"), character)
            assert(Matches("xa" .. character .. "b", "*a" .. character .. "*"), character)
            assert(not Matches("aab", "a" .. character .. "b") and not Matches("aab", "a" .. character .. "*"), character)
        end
        local patterns = { "", "A*" }
        lib.Text.PrepareWildcards(patterns)
        assert(#patterns == 2 and patterns[2] == "A*")
        assert(Fails(lib.Text.PrepareWildcards, "a*") and Fails(lib.Text.PrepareWildcards, { 5 }))
        assert(Fails(lib.Text.MatchesWildcards, "a") and Fails(lib.Text.MatchesWildcards, nil, {}))
    end)

    Add("wildcards are right when texts take turns, and lower a repeated text once", function()
        local rune, scroll = lib.Text.PrepareWildcards({ "*RUNE" }), lib.Text.PrepareWildcards({ "scroll" })
        local texts = { { "Dragon Rune", true, false }, { "DRAGON RUNE", true, false }, { "dragon rune", true, false },
            { "Dragon Scroll", false, true }, { "", false, false }, { "dragon SCROLL", false, true }, { "Potion", false, false } }
        local function Check(case)
            assert(lib.Text.MatchesWildcards(case[1], rune) == case[2], case[1])
            assert(lib.Text.MatchesWildcards(case[1], scroll) == case[3], case[1])
        end
        for _, first in ipairs(texts) do
            for _, second in ipairs(texts) do
                Check(first)
                Check(second)
                Check(first)
            end
        end

        local oldLower, count = string.lower, 0
        string.lower = function(text) count = count + 1; return oldLower(text) end
        local ok, failure = pcall(function()
            lib.Text.MatchesWildcards("A Text Not Seen Before", rune)
            assert(count == 1, "the stand-in for lower isn't used")
            for _ = 1, 10 do lib.Text.MatchesWildcards("A Text Not Seen Before", scroll) end
            assert(count == 1, "lowered " .. count .. " times")
        end)
        string.lower = oldLower
        if not ok then error(failure, 0) end
    end)

    Add("wildcards give the same as InventoryCompanion's matching", function()
        seed = 7
        local pieces = { "a", "A", "b", "B", " ", "*", "*", ".", "%", "-", "+", "?", "[", "]", "^", "$", "(", ")", "|", "\195\169", "\195\137" }
        local function RandomText(limit)
            local parts = {}
            for index = 1, Random(limit) - 1 do parts[index] = pieces[Random(#pieces)] end
            return table.concat(parts)
        end
        local found = 0
        for _ = 1, 20000 do
            local patterns = {}
            for index = 1, Random(4) - 1 do patterns[index] = RandomText(5) end
            local text, expected = RandomText(9), false
            for _, pattern in ipairs(CompilePatterns(patterns)) do
                if text:lower():match(pattern) ~= nil then expected = true end
            end
            if expected then found = found + 1 end
            assert(Matches(text, unpack(patterns)) == expected, string.format("%q in %q", table.concat(patterns, " , "), text))
        end
        assert(found > 1000 and found < 19000)
    end)

    local function List(text)
        local entries = {}
        for entry in text:gmatch(".") do entries[#entries + 1] = entry end
        return entries
    end
    local function Selection(text)
        local selected = {}
        for entry in text:gmatch(".") do selected[entry] = true end
        return selected
    end

    Add("selected entries move, stay in order and stop at the ends", function()
        for index, case in ipairs({
            { "abcde", "c", -1, "acbde" }, { "abcde", "c", 1, "abdce" }, { "abcde", "bd", -1, "badce" },
            { "abcde", "bc", 2, "adebc" }, { "abcde", "bd", 2, "acebd" }, { "abcde", "ab", -1, "abcde" },
            { "abcde", "ac", -5, "acbde" }, { "abcde", "de", 3, "abcde" }, { "abcde", "ac", "bottom", "bdeac" },
            { "abcde", "ce", "top", "ceabd" }, { "abcde", "ab", "top", "abcde" }, { "abcde", "", 1, "abcde" },
            { "abcde", "abcde", -10, "abcde" }, { "a", "a", 1, "a" }, { "", "", 1, "" }, { "", "", "top", "" },
            { "abcde", "a", 1000000000, "bcdea" }, { "abcde", "ce", -1000000000, "ceabd" },
        }) do
            local entries, selected = List(case[1]), Selection(case[2])
            local result, changed = lib.MoveSelected(entries, selected, case[3])
            local expected = case[4]
            assert(table.concat(result) == expected, "case " .. index .. ": " .. table.concat(result))
            assert(changed == (expected ~= case[1]), "case " .. index)
            assert(result ~= entries and table.concat(entries) == case[1])
            assert(lib.ValuesEqual(selected, Selection(case[2])))
        end
        for _, movement in ipairs({ 0, 0.5, "up", true, math.huge }) do
            assert(Fails(lib.MoveSelected, { "a" }, {}, movement), tostring(movement))
        end
        assert(Fails(lib.MoveSelected, { "a" }, {}) and Fails(lib.MoveSelected, { "a" }, { b = true }, 1))
        assert(Fails(lib.MoveSelected, { "a" }, { a = false }, 1) and Fails(lib.MoveSelected, nil, {}, 1))
    end)

    Add("moving entries gives the same as InventoryCompanion's function", function()
        seed = 8
        local movements = { "top", "bottom", -1, 1, -5, 5, -10, 10 }
        for _ = 1, 5000 do
            local entries, selected = {}, {}
            for index = 1, Random(14) - 1 do
                entries[index] = "entry" .. index
                if Random(3) == 1 then selected[entries[index]] = true end
            end
            local movement = movements[Random(#movements)]
            local expected, expectedChanged = this.GetMovedSequence(entries, selected, movement)
            local result, changed = lib.MoveSelected(entries, selected, movement)
            assert(lib.ValuesEqual(result, expected) and changed == expectedChanged)

            local places, step = Random(16), Random(2) == 1 and 1 or -1
            expected = entries
            for _ = 1, places do expected = this.GetMovedSequence(expected, selected, step) end
            assert(lib.ValuesEqual((lib.MoveSelected(entries, selected, places * step)), expected))
        end
    end)

    local function Rect(x, y, width, height) return { x = x, y = y, width = width, height = height } end
    local function Options(panels, keepFree, changes)
        local options = { panels = panels, keepFree = keepFree or {}, screenWidth = 1000, screenHeight = 800, distance = 12, gap = 5 }
        for key, value in pairs(changes or {}) do options[key] = value end
        return options
    end

    Add("a dropped panel snaps beside others, clears them, and stays on the screen", function()
        local panel = Rect(400, 300, 100, 100)
        for index, case in ipairs({
            -- Beside the panel and in line with it, on each side.
            { Rect(508, 303, 50, 40), { panel }, 505, 300 }, { Rect(340, 355, 50, 40), { panel }, 345, 360 },
            { Rect(402, 410, 50, 40), { panel }, 400, 405 }, { Rect(447, 250, 50, 40), { panel }, 450, 255 },
            -- Beside it, too far from its corners to line up.
            { Rect(508, 330, 50, 40), { panel }, 505, 330 },
            -- Just within the distance, and just outside.
            { Rect(517, 330, 50, 40), { panel }, 505, 330 }, { Rect(518, 330, 50, 40), { panel }, 518, 330 },
            -- In line only: 10 below, 8 to the side.
            { Rect(408, 600, 50, 40), { panel }, 408, 600 },
            -- Covering one panel, by the shortest way; and two, where the way has to be clear of both.
            { Rect(480, 330, 50, 40), { panel }, 505, 330 }, { Rect(430, 390, 50, 40), { panel }, 430, 405 },
            { Rect(480, 330, 50, 40), { panel, Rect(505, 300, 100, 100) }, 480, 255 },
            -- No panels at all.
            { Rect(3, 3, 50, 40), {}, 3, 3 },
            -- A place that has to stay free, and the edge of the screen, are in the way.
            { Rect(508, 330, 50, 40), { panel }, 508, 330, { Rect(500, 300, 6, 100) } },
            { Rect(480, 330, 50, 40), { panel }, 480, 405, { Rect(505, 0, 50, 380) } },
            { Rect(960, 330, 40, 40), { Rect(850, 300, 105, 100) }, 960, 330 },
            { Rect(955, 330, 40, 40), { Rect(860, 300, 100, 100) }, 955, 255 },
        }) do
            local options = Options(case[2], case[5])
            local x, y = lib.Geometry.SnapPanel(case[1], options)
            assert(x == case[3] and y == case[4], string.format("case %d: %s, %s", index, x, y))
            local originalX, originalY = OriginalSnap(case[1], options)
            assert(x == originalX and y == originalY, "case " .. index .. " differs from InventoryCompanion")
        end
        -- In line with a panel exactly as far away as the distance, and one further.
        for left, expectedY in pairs({ [512] = 300, [513] = 303 }) do
            local dropped, options = Rect(left, 303, 50, 40), Options({ panel }, nil, { gap = 30 })
            local x, y = lib.Geometry.SnapPanel(dropped, options)
            local originalX, originalY = OriginalSnap(dropped, options)
            assert(x == left and y == expectedY and x == originalX and y == originalY, left .. ": " .. x .. ", " .. y)
        end
        -- Nothing fits on a screen that the panel fills.
        local x, y = lib.Geometry.SnapPanel(Rect(10, 10, 50, 40), Options({ Rect(0, 0, 100, 100) }, nil, { screenWidth = 100, screenHeight = 100 }))
        assert(x == 10 and y == 10)
    end)

    Add("snapping refuses missing options and wrong rectangles", function()
        local dropped = Rect(1, 1, 1, 1)
        for _, key in ipairs({ "panels", "keepFree", "screenWidth", "screenHeight", "distance", "gap" }) do
            local options = Options({})
            options[key] = nil
            assert(Fails(lib.Geometry.SnapPanel, dropped, options), key)
        end
        assert(Fails(lib.Geometry.SnapPanel, dropped) and Fails(lib.Geometry.SnapPanel, { x = 1 }, Options({})))
        assert(Fails(lib.Geometry.SnapPanel, dropped, Options({ {} })) and Fails(lib.Geometry.SnapPanel, dropped, Options({}, { {} })))
    end)

    Add("snapping gives the same as InventoryCompanion's", function()
        seed = 9
        local moved, stayed = 0, 0
        for case = 1, 20000 do
            local function RandomRect() return Rect(Random(320) - 11, Random(320) - 11, Random(90) + 9, Random(90) + 9) end
            local panels, keepFree = {}, {}
            for index = 1, Random(5) - 1 do panels[index] = RandomRect() end
            for index = 1, Random(3) - 1 do keepFree[index] = RandomRect() end
            local options = Options(panels, keepFree, { screenWidth = 300 + Random(50), screenHeight = 300 + Random(50),
                distance = Random(30) - 1, gap = Random(12) - 1 })
            local dropped = RandomRect()
            local x, y = lib.Geometry.SnapPanel(dropped, options)
            local expectedX, expectedY = OriginalSnap(dropped, options)
            assert(x == expectedX and y == expectedY,
                string.format("case %d: %s, %s instead of %s, %s", case, x, y, expectedX, expectedY))
            if x == dropped.x and y == dropped.y then stayed = stayed + 1 else moved = moved + 1 end
        end
        assert(moved > 2000 and stayed > 2000, moved .. " moved, " .. stayed .. " stayed")
    end)

    return tests
end
