-- The game's procedural cats: fixes, and fixed ("pinned") cats for specific roles.
--
-- The generator (UWrcNPCGenerationManager) keeps the generated cats per rank (NPCClansData: EGiverRole -> list of
-- FCatCustomData, each with its ClanType) and the story cats per story role (NarrativeCustomDataMap: ENarrativeRole ->
-- FCatCustomData). Spawned NPCs carry a copy in their SwtAdventureCustomizableMeshComponent.CustomData. All of it is
-- saved by the game, so everything here only ever writes VANILLA values (existing name ids, table indices): the save
-- stays valid without the mod.
--
-- 1. Doubled names: a suffix that repeats the prefix ("Blaze" + "blaze") is replaced by another suffix that cats of
--    the same rank already use - picked deterministically from the prefix, so the same cat always gets the same name.
-- 2. Pinned cats (config/roster.ini lists roster files; every mod's content/roster.ini too): a section per cat -
--      [Narrative.ThunderClanDeputy]   a story cat (wacaroles.lua: ENarrativeRole)
--      [ThunderClan.Leader]            the first cat of that rank in that clan (EClanType . EGiverRole)
--      [ThunderClan.Warrior.3]         the third one
--    keys: any FCatCustomData field (WaCa.CAT_DATA_FIELDS: FurColorIdx = 4, PatternIdx = 12, BodyValue = 3, CatSize =
--    1.1, AccesoryHeadId = ..., PrefixNameId = STR_CAT_NAME12, SuffixNameId = _HEART ...), Name = <any text> (the
--    shown name), and the appearance.ini keys (Fur = #hex, Tail.Fur, MarkingsMask = game:M12_Mask, Look = ...).
local Roster = {}
local roles = require("wacaroles")

local WaCa, log, modDir, modsDir, lookOf
local fieldSet = {}

local function enumName(enum, value)
    for k, v in pairs(roles[enum]) do if v == value then return k end end
    return tostring(value)
end

local function hash(s)
    local h = 7
    for i = 1, #s do h = (h * 31 + s:byte(i)) % 2147483647 end
    return h
end

local function isDoubled(prefixId, suffixId)
    if suffixId == "_KIT" or suffixId == "_PAW" then return false end
    local p, s = WaCa.NamePrefixText(prefixId):lower(), WaCa.NameSuffixText(prefixId, suffixId):lower()
    return p ~= "" and p == s
end

-- FCatCustomData values from a proxy, as plain strings
local function str(v) return v and v.ToString and v:ToString() or tostring(v) end

-- the generator's lists: calls fn(data, rank value, index within its clan + rank) for every generated cat
local function eachGenerated(manager, fn)
    local counters = {}
    manager.NPCClansData:ForEach(function(k, v)
        local rank = k:get()
        v:get().CustomDataArray:ForEach(function(_, e)
            local d = e:get()
            local key = tostring(d.ClanType) .. "." .. tostring(rank)
            counters[key] = (counters[key] or 0) + 1
            fn(d, rank, counters[key])
        end)
    end)
end

-- the suffixes each rank uses (for replacing a doubled one with a natural choice)
local function suffixPools(manager)
    local pools = {}
    eachGenerated(manager, function(d, rank)
        local s = str(d.SuffixNameId)
        pools[rank] = pools[rank] or { set = {}, list = {} }
        if s ~= "" and not pools[rank].set[s] then
            pools[rank].set[s] = true
            table.insert(pools[rank].list, s)
        end
    end)
    for _, p in pairs(pools) do table.sort(p.list) end
    return pools
end

local renamed = {}   -- old full key -> new suffix id (also applied to spawned NPCs with that name)
local function fixDoubled(d, rank, pools)
    local prefixId, suffixId = str(d.PrefixNameId), str(d.SuffixNameId)
    if prefixId == "" or not isDoubled(prefixId, suffixId) then return end
    local pool = pools[rank] or pools[roles.EGiverRole.Warrior] or { list = {} }
    local candidates = {}
    for _, s in ipairs(pool.list) do
        if not isDoubled(prefixId, s) and s ~= "_KIT" and s ~= "_PAW" then table.insert(candidates, s) end
    end
    if #candidates == 0 then return end
    local new = candidates[hash(prefixId) % #candidates + 1]
    renamed[prefixId .. suffixId] = new
    d.SuffixNameId = new
    log("renamed %s -> %s (doubled name)", WaCa.GetText(prefixId .. suffixId), WaCa.GetText(prefixId .. new))
end

-- the active roster sections, merged in config/roster.ini's order (later files win per key)
local function loadRosters()
    local cfg = WaCa.ReadIni(modDir .. "/config/roster.ini")
    local list = cfg and cfg["Roster"] and cfg["Roster"].Rosters or ""
    local sections = {}
    for raw in list:gmatch("[^,]+") do
        local name = raw:gsub("^%s+", ""):gsub("%s+$", "")
        local path = name:find("[/\\]") and (modsDir .. "/" .. name) or (modDir .. "/rosters/" .. name .. ".ini")
        local ini = WaCa.ReadIni(path)
        if not ini then
            log("roster '%s' not found (%s)", name, path)
        else
            for section, t in pairs(ini) do
                if section ~= "" then
                    sections[section] = sections[section] or { __order = {} }
                    for _, k in ipairs(t.__order) do
                        if sections[section][k] == nil then table.insert(sections[section].__order, k) end
                        sections[section][k] = t[k]
                    end
                end
            end
        end
    end
    -- and every enabled mod's own content/roster.ini (a story pack brings its cats without editing this mod's
    -- config - the library exercise 2026-10-30), after the listed rosters: later mods win per key
    pcall(function()
        for _, mod in ipairs(WaCa.EnabledMods(modsDir)) do
            local ini = mod ~= "WaCaLooks" and WaCa.ReadIni(modsDir .. "/" .. mod .. "/content/roster.ini")
            for section, t in pairs(ini or {}) do
                if section ~= "" and type(t) == "table" then
                    sections[section] = sections[section] or { __order = {} }
                    for _, k in ipairs(t.__order or {}) do
                        if sections[section][k] == nil then table.insert(sections[section].__order, k) end
                        sections[section][k] = t[k]
                    end
                    log("roster: [%s] from %s", section, mod)
                end
            end
        end
    end)
    return sections
end

local pinnedLooks = {}   -- full name key -> roster section (for its appearance keys, applied to the spawned NPC)
local lookBuilt = {}     -- component -> true once rebuilt for its pinned look

-- NAMEPLATES BUILT BEFORE A RENAME (library exercise 2026-11-02: Troutwing pinned as Mossfeather spoke and fought as
-- Mossfeather, but her floating nameplate still read "Troutwing" - the game copies the name into the plate when it
-- builds it, natively, no function to hook). After a rename, the plates already built with the old name are set anew;
-- plates built later read the new name themselves.
local function renamePlates(old, new)
    if not old or old == "" or old == new then return 0 end
    local n = 0
    for _, t in ipairs(FindAllOf("TextBlock") or {}) do
        pcall(function()
            if t:GetFName():ToString() == "mcGuiTextName" and t:GetText():ToString() == old
                and t:GetOuter():GetOuter():GetClass():GetFName():ToString() == "WBP_GuiQuestActorName_C" then
                t:SetText(FText(new))
                n = n + 1
            end
        end)
    end
    return n
end

local function pin(d, section, label)
    local before = str(d.PrefixNameId) .. str(d.SuffixNameId)
    local oldName
    pcall(function() oldName = WaCa.GetText(before) end)
    for _, k in ipairs(section.__order) do
        if fieldSet[k] then
            local v = section[k]
            local cur = d[k]
            if type(cur) == "boolean" then v = (v == "true" or v == "1")
            elseif type(cur) == "number" then v = tonumber(v) end
            if v ~= nil then pcall(function() d[k] = v end) end
        end
    end
    local key = str(d.PrefixNameId) .. str(d.SuffixNameId)
    if section.Name and section.Name ~= "" and WaCa.GetText(key) ~= section.Name then WaCa.SetText(key, section.Name) end
    if section.Name and section.Name ~= "" then
        -- (the old name as the text read before, or as the section names the cat - [Cat.Troutwing] - after a reload)
        for _, old in ipairs({ oldName, tostring(label or ""):match("^Cat%.(.+)$") }) do
            local n = renamePlates(old, section.Name)
            if n > 0 then log("roster: %d nameplate(s) already built read %s - now %s", n, old, section.Name) end
        end
    end
    pinnedLooks[key] = section
    if before ~= key then renamed[before] = str(d.SuffixNameId) end
    return label
end

-- LIVE PINS (library exercise 2026-10-30: this game's generator keeps no lists - NPCClansData and
-- NarrativeCustomDataMap are empty on the VM and in the operator's log no pass ever ran - so pins by rank never found
-- a cat): a section can name the cat as it is in the world - [Cat.<its name now>] (Troutwing) or [Narrative.<story
-- role>] - and is applied to that cat's own data when it shows up.
local liveSections                  -- the roster sections, for live pins (loaded with the first pass)
local liveTried = {}                -- name key -> true once looked up
local liveTaken = {}                -- a [<Clan>.<GiverRole>] section -> true once a cat has it
local liveCount = {}                -- "<Clan>.<GiverRole>" -> how many such cats have shown up
-- STABLE NUMBERED PINS (canon roster draft, VM 2026-10-31: [RiverClan.Warrior.1] was Nightheart one session, Slatefire
-- the next - the game brings its cats in another order each time): which game cat (its own name key) holds which
-- [<Clan>.<Job>.<n>] is kept with the save (WrcGame.<slot>.WaCaLooks.ini [Pins]); the same cat takes the same pin, a
-- new one the first number nobody holds
local pins                          -- "<Clan>.<Job>.<n>" -> the cat's own name key, for this save (nil: not read yet)
local pinsSlot
local function pinFile() return WaCa.SlotFile and WaCa.SlotFile("WaCaLooks") or nil end
local function loadPins()
    local slot = WaCa.CurrentSlot and WaCa.CurrentSlot() or nil
    if pins and pinsSlot == slot then return pins end
    pinsSlot, pins = slot, {}
    local data = WaCa.ReadIni(pinFile() or "") or {}
    for k, v in pairs(data["Pins"] or {}) do if k ~= "__order" then pins[k] = v end end
    return pins
end
local function savePins()
    local path = pinFile()
    if not path then return end
    local sec, order = {}, {}
    for k, v in pairs(pins) do sec[k] = v order[#order + 1] = k end
    table.sort(order)
    sec.__order = order
    WaCa.WriteIni(path, { Pins = sec, __order = { "Pins" } }, "; WaCa Looks - which of this save's cats holds which numbered roster pin")
end
local function livePin(comp, d, key)
    if liveTried[key] then return nil end
    liveTried[key] = true
    liveSections = liveSections or loadRosters()
    local section, label
    local name = WaCa.GetText(key)
    if name and name ~= "" and liveSections["Cat." .. name] then
        section, label = liveSections["Cat." .. name], "Cat." .. name
    else
        pcall(function()
            local role = (WaCa.Live(comp:GetOwner()) or error("no owner")).narrativeRole
            local roleName = type(role) == "number" and enumName("ENarrativeRole", role)
            if roleName and liveSections["Narrative." .. roleName] then
                section, label = liveSections["Narrative." .. roleName], "Narrative." .. roleName
            end
        end)
    end
    -- (a camp cat with a job and no story part - the medicine cat, an elder: [<Clan>.<GiverRole>] or its first
    -- [<Clan>.<GiverRole>.1] - the first such cat that shows up; one cat per section)
    if not section then
        pcall(function()
            local owner = comp:GetOwner()
            local clan = enumName("EClanType", owner.ClanType)
            local giver = enumName("EGiverRole", owner.GiverRole)
            -- (the n-th cat of that job to show up: [RiverClan.Warrior.3] - a canon roster's warriors; the order is the
            -- order the game brings the cats in)
            local job = clan .. "." .. giver
            liveCount[job] = (liveCount[job] or 0) + 1
            local keys = {}
            -- (this cat's own numbered pin from earlier, else the first number nobody holds in this save)
            local held = loadPins()
            for k, who in pairs(held) do
                if who == key and k:sub(1, #job + 1) == job .. "." then keys[#keys + 1] = k end
            end
            if #keys == 0 then
                for n = 1, 64 do
                    local k = job .. "." .. n
                    if not held[k] and not liveTaken[k] then
                        if liveSections[k] then held[k] = key savePins() end
                        keys[1] = k
                        break
                    end
                end
            end
            if liveCount[job] == 1 then keys[#keys + 1] = job end
            for _, k in ipairs(keys) do
                if not section and liveSections[k] and not liveTaken[k] then
                    section, label = liveSections[k], k
                    liveTaken[k] = true
                end
            end
        end)
    end
    if not section then return nil end
    pin(d, section, label)
    log("roster: %s (%s) pinned%s", label, name or key, section.Name and (" as " .. section.Name) or "")
    return str(d.PrefixNameId) .. str(d.SuffixNameId)
end

-- copy the pinned / fixed values onto one spawned NPC's own data (it was copied from the generator at spawn)
local function syncCat(comp)
    if not comp or not comp:IsValid() then return end
    local d = comp.CustomData
    local prefixId, suffixId = str(d.PrefixNameId), str(d.SuffixNameId)
    local key = prefixId .. suffixId
    if prefixId ~= "" and not pinnedLooks[key] then
        local ok, newKey = pcall(livePin, comp, d, key)
        if ok and newKey then key = newKey end
    end
    local changed = false
    if renamed[key] then
        d.SuffixNameId = renamed[key]
        key = prefixId .. renamed[key]
        changed = true
    end
    local section = pinnedLooks[key]
    if section then
        for _, k in ipairs(section.__order) do
            if fieldSet[k] and k ~= "PrefixNameId" and k ~= "SuffixNameId" then
                local v = section[k]
                local cur = d[k]
                if type(cur) == "boolean" then v = (v == "true" or v == "1")
                elseif type(cur) == "number" then v = tonumber(v) end
                if v ~= nil and cur ~= v then pcall(function() d[k] = v end) changed = true end
            end
        end
        -- its look goes on with the game's next build of it (the CatLookPart hook asks Roster.LookFor): one rebuild
        local id = comp:GetFullName()
        if not lookBuilt[id] then
            lookBuilt[id] = true
            changed = true
        end
    end
    if changed then pcall(function() comp:RefreshShape() end) end
end

-- the WaCa look of a pinned cat (its roster section, merged like the player's look), or nil
local lookCache = {}
function Roster.LookFor(comp)
    local ok, key = pcall(function() return str(comp.CustomData.PrefixNameId) .. str(comp.CustomData.SuffixNameId) end)
    local section = ok and pinnedLooks[key]
    if not section then return nil end
    lookCache[key] = lookCache[key] or lookOf(section)
    return lookCache[key]
end

-- every cat already in the world (after the generator ran: the ones spawned before it)
local function syncSpawned()
    for _, comp in ipairs(FindAllOf("SwtAdventureCustomizableMeshComponent") or {}) do syncCat(comp) end
end

-- a cat began play (the CatSpawned event): its own copy of the data gets the pinned / fixed values
function Roster.SyncCat(comp)
    syncCat(comp)
end

local lastStamp = nil
-- one pass over the generator's cats; cheap when nothing changed (force = after a generation / a load)
function Roster.Run(force)
    local manager = FindFirstOf("WrcNPCGenerationManager")
    if not manager or not manager:IsValid() then return end
    local count = 0
    pcall(function() eachGenerated(manager, function() count = count + 1 end) end)
    if count == 0 then
        -- (no generator lists in this game version: live pins only - the cats in the world)
        if force or not liveSections then
            liveSections, liveTried, liveTaken, liveCount = loadRosters(), {}, {}, {}
            local n = 0
            for _ in pairs(liveSections) do n = n + 1 end
            log("procedural cats: the generator keeps no lists - %d roster section(s) for the cats in the world", n)
        end
        syncSpawned()
        return
    end
    local stamp = tostring(count) .. "/" .. tostring(WaCa.CurrentSlot())
    if not force and stamp == lastStamp then
        syncSpawned()
        return
    end
    lastStamp = stamp
    lookCache = {}                      -- the roster is read again: its looks too
    local sections = loadRosters()
    liveSections, liveTried, liveTaken, liveCount = sections, {}, {}, {}
    local pools = suffixPools(manager)
    local pinned = {}
    eachGenerated(manager, function(d, rank, index)
        local clan = enumName("EClanType", d.ClanType)
        local rankName = enumName("EGiverRole", rank)
        local section = sections[clan .. "." .. rankName .. "." .. index] or (index == 1 and sections[clan .. "." .. rankName])
        if section then table.insert(pinned, pin(d, section, clan .. "." .. rankName .. "." .. index))
        else fixDoubled(d, rank, pools) end
    end)
    manager.NarrativeCustomDataMap:ForEach(function(k, v)
        local d = v:get()
        local section = sections["Narrative." .. enumName("ENarrativeRole", k:get())]
        if section then table.insert(pinned, pin(d, section, "Narrative." .. enumName("ENarrativeRole", k:get())))
        else fixDoubled(d, d.Role, pools) end
    end)
    log("procedural cats: %d checked, %d pinned%s", count, #pinned, #pinned > 0 and (" (" .. table.concat(pinned, ", ") .. ")") or "")
    syncSpawned()
end

-- THE ROSTER CHECKED (library pre-work 2026-11-03, a pack's own cat: a misspelled key, a colour that isn't one, or a
-- [Cat.<name>] for a name no cat has did nothing, without a word): each key one of the cat's data fields, a coat slot
-- (Fur ...), <Part>.<slot>, a mask, Look or Name; each coat colour a colour (or, per part, a slot's name); and, once the
-- world is up, each [Cat.<name>] a name some cat of this save has - else named in the log, with the nearest real one.
local function nearest(word, pool)
    local best, bestD
    for k in pairs(pool) do
        local a, b = tostring(word):lower(), tostring(k):lower()
        local prev = {}
        for j = 0, #b do prev[j] = j end
        for i = 1, #a do
            local cur = { [0] = i }
            for j = 1, #b do
                cur[j] = math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + ((a:sub(i, i) == b:sub(j, j)) and 0 or 1))
            end
            prev = cur
        end
        if not bestD or prev[#b] < bestD then best, bestD = k, prev[#b] end
    end
    return best, bestD
end
local function checkKeys(sections)
    local keys = { Name = true, Look = true, PatternMask = true, MarkingsMask = true }
    for f in pairs(fieldSet) do keys[f] = true end
    for slot in pairs(WaCa.COAT_COLORS or {}) do keys[slot] = true end
    local problems = 0
    for name, sec in pairs(sections) do
        for _, k in ipairs(sec.__order or {}) do
            local part, slot = tostring(k):match("^(%w+)%.(%w+)$")
            local isSlot = (WaCa.COAT_COLORS or {})[k] or (part and (WaCa.COAT_COLORS or {})[slot])
            if not keys[k] and not (part and (WaCa.COAT_COLORS or {})[slot]) then
                local near, d = nearest(k, keys)
                log("roster: [%s] %s isn't a roster key - left out%s", name, k, (near and d <= 3) and (" (did you mean " .. near .. "?)") or "")
                problems = problems + 1
            elseif isSlot and not WaCa.ParseColor(sec[k]) and not (part and (WaCa.COAT_COLORS or {})[sec[k]]) then
                log("roster: [%s] %s = %s isn't a colour (#RRGGBB)%s", name, k, tostring(sec[k]), part and " or a coat slot's name" or "")
                problems = problems + 1
            end
        end
    end
    return problems
end
-- the game's name prefixes ("Trout", "Moss" ... - STR_CAT_NAME<n> as far as the text table goes)
local namePrefixes
local function prefixes()
    if namePrefixes then return namePrefixes end
    namePrefixes = {}
    local misses = 0
    for n = 1, 600 do
        local kit = WaCa.GetText("STR_CAT_NAME" .. n .. "_KIT")
        local p = kit and kit:match("^(.-)kit$")
        if p and p ~= "" then namePrefixes[p] = true misses = 0
        else
            misses = misses + 1
            if misses > 20 then break end
        end
    end
    return namePrefixes
end
-- a [Cat.<name>]: some cat of the save has it, or it can be one (one of the game's prefixes + a suffix) - else named,
-- with the nearest name of the game's own parts (a camp cat far away isn't in the world: by the name tables, not by
-- who is about - [Cat.Troutwing] was flagged only because she wasn't near, VM 2026-11-03)
local function checkNames(sections)
    local known = {}
    pcall(function() for _, c in ipairs(WaCa.StoryCats() or {}) do if c.name then known[c.name] = true end end end)
    pcall(function() for _, c in ipairs(WaCa.Cats() or {}) do if c.name then known[c.name] = true end end end)
    local pre = prefixes()
    if not next(pre) then return end
    for name in pairs(sections) do
        local cat = tostring(name):match("^Cat%.(.+)$")
        if cat and not known[cat] then
            local formable = false
            for p in pairs(pre) do
                if #cat > #p and cat:sub(1, #p) == p then formable = true break end
            end
            if not formable then
                -- (the nearest: a prefix close to the name's start + the rest as it is)
                local best, bestD
                for i = 3, #cat - 2 do
                    local head, rest = cat:sub(1, i), cat:sub(i + 1)
                    local near, d = nearest(head, pre)
                    if near and (not bestD or d < bestD) then best, bestD = near .. rest, d end
                end
                log("roster: [%s] - %s isn't a name the game can give a cat (one of its prefixes + a suffix)%s", name, cat,
                    (best and bestD <= 2) and (" - did you mean " .. best .. "?") or "")
            end
        end
    end
end

function Roster.Init(ctx)
    WaCa, log, modDir, modsDir, lookOf = ctx.WaCa, ctx.log, ctx.modDir, ctx.modsDir, ctx.lookOf
    for _, f in ipairs(WaCa.CAT_DATA_FIELDS) do fieldSet[f] = true end
    pcall(function() checkKeys(loadRosters()) end)
    -- (the names: once a save's cats are in the world - its HUD shown)
    local namesChecked = false
    WaCa.On("ScreenShown", function(screen)
        if namesChecked then return end
        local ok, n = pcall(function() return screen:GetClass():GetFName():ToString() end)
        if not (ok and n:find("^WBP_GuiHudGame")) then return end
        namesChecked = true
        ExecuteInGameThreadWithDelay(20000, function() pcall(checkNames, loadRosters()) end)
    end)
    pcall(RegisterHook, "/Script/SwtQuest.QuestManager:OnNPCGenerationCompleted", function() end, function()
        ExecuteInGameThread(function() Roster.Run(true) end)
    end)
end

return Roster
