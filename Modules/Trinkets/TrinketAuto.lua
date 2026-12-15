local _, ns = ...
local db = ns.db

--------------------------------------------------------------------------------
-- Trinket rotation, mount and swim swap and Argent Dawn swap (warriors only)
-- Adapted from Forever Trinket Menu by sk0lu (MIT, see Licenses/ForeverTrinketMenu.txt).
--   rotation     each trinket slot can have a list of trinkets in priority
--                order (Alt+click one in the swap list, see Trinkets.lua;
--                ordered on the Trinket tab). When the one worn is on
--                cooldown, the first one on the list that is ready goes on.
--                One with 30 seconds or less left counts as ready, as putting
--                a trinket on starts a 30 second cooldown anyway. A ready
--                trinket stays on until used, and one without a "Use:" effect
--                (put on by hand) is left alone.
--   mount swap   on mounting, your riding trinket goes in the chosen trinket
--                slot: The Desert Rose in sandy zones, otherwise Carrot on a
--                Stick or Riding Crop. Riding into or out of a sandy zone
--                swaps between them (or back to your own trinket when you
--                have no riding trinket for that zone). On getting off, the
--                one it replaced goes back. Until it is back, the rotation
--                leaves that trinket in the bags so it is there to go back.
--                A flight path doesn't count as mounting: nothing is swapped
--                while the flight map is open, while you fly, or for HOLD
--                seconds after either ends.
--   swim swap    part of the mount swap: while you swim (not mounted), the
--                Hyjal Postal Clasp (5% running and swimming speed) goes in
--                the mount slot, and the one it replaced goes back when you
--                leave the water. It is treated as a riding trinket while on.
--   Argent Dawn  in the Plaguelands, Stratholme, Scholomance and Naxxramas
--                (where Scourgestones drop and the Seal's and Rune's undead
--                bonus counts), your best Argent Dawn trinket goes in the
--                chosen slot: Seal of the Dawn, then Rune of the Dawn, then
--                Argent Dawn Commission. On leaving, the one it replaced goes
--                back. If the mount swap uses the same slot, the Argent Dawn
--                trinket wins there: it stays on while you ride, and the
--                riding trinket only goes on away from those zones. Until the
--                replaced trinket is back, the rotation leaves it in the bags.
-- The game won't change gear in combat, and all three only put items on:
-- nothing ever uses an item or casts for the player. In combat the rotation
-- and the swap back off a mount queue their swap instead (see ns.Equip): the
-- slot shows it waiting and it goes on when combat ends; the Argent Dawn swap
-- just waits for combat to end. While you're dead or a ghost none swaps: the
-- game refuses it, so trying would only fail twice a second. All are checked
-- twice a second, as Forever Trinket Menu does. A cooldown the game hides in
-- combat is never read or worked around: the rotation just waits until it can
-- see it.
-- Events: TAXIMAP_OPENED, TAXIMAP_CLOSED (the flight map, see CheckMount)
-- SavedVariables: trinketQueue, rotate13Off, rotate14Off, mountSwapOff,
--   swimSwapOff, mountSlot, mountPrev (the trinket that belongs in the mount slot),
--   dawnSwapOff, dawnSlot, dawnPrev (the trinket that belongs in the Argent
--   Dawn slot)
--------------------------------------------------------------------------------
local RIDING = { 11122, 25653 } -- Carrot on a Stick, Riding Crop
local DESERT_ROSE = 274648 -- mount speed in sandy zones only
local CLASP = 260308 -- Hyjal Postal Clasp: running and swimming speed, for the swim swap
-- Sandy zones by UiMapID: Tanaris, Silithus. Each zone is listed under both
-- its Mainline and its Classic map ID, as which one Forever uses is unconfirmed.
local SANDY = { [71] = true, [1446] = true, [81] = true, [1451] = true }
local DAWN = { 13209, 19812, 12846 } -- Seal of the Dawn, Rune of the Dawn, Argent Dawn Commission: best first
-- Where they help: Western and Eastern Plaguelands by UiMapID (both IDs, as
-- for SANDY), and Stratholme, Scholomance and Naxxramas by instance ID.
local DAWN_ZONES = { [22] = true, [1422] = true, [23] = true, [1423] = true }
local DAWN_INSTANCES = { [329] = true, [289] = true, [533] = true }
local READY = 30 -- seconds left that count as ready
local INTERVAL = 0.5 -- seconds between checks
local RETRY = 3 -- seconds between tries at a mount swap the game refused
local HOLD = 3 -- seconds the mount swap keeps waiting after a flight path or the flight map
local mounted, swimming, inDawn, nextTry, taxiMap, taxiEnd

-- Adds item id to slot's rotation, or takes it off. Used by the swap list.
function ns.ToggleRotation(slot, id)
  local list = db.trinketQueue[slot]
  local i = tIndexOf(list, id)
  if i then table.remove(list, i) else list[#list + 1] = id end
end

-- Seconds left on item id's cooldown, worn in slot or in the bags, or nil
-- while the game hides it.
local function Left(id, slot)
  if slot and GetInventoryItemID("player", slot) == id then
    return ns.CooldownLeft(GetInventoryItemCooldown("player", slot))
  end
  return ns.CooldownLeft(C_Item.GetItemCooldown(id))
end

-- True when item id is one of the riding trinkets, or the Hyjal Postal Clasp
-- while the swim swap is on.
local function IsRiding(id)
  return id == DESERT_ROSE or tContains(RIDING, id) or (id == CLASP and not db.swimSwapOff)
end

-- True when item id is one of the Argent Dawn trinkets.
local function IsDawn(id)
  return tContains(DAWN, id)
end

-- Puts the first ready trinket on slot's list on (queued in combat), while
-- the one worn is on cooldown. Nothing changes while a swap already waits for
-- the slot, so a pick made by hand in combat is kept, and a trinket queued
-- for the other slot is skipped. While mounted or swimming, the slot the mount swap holds
-- is skipped. While a riding trinket is in that slot, the trinket that goes
-- back there is left in the bags, or the swap back would only trade the
-- riding trinket into the other slot. The same goes for the Argent Dawn
-- slot while you're where it holds an Argent Dawn trinket, and the trinket
-- that goes back there. Nothing happens while you're dead.
local function Rotate(slot)
  local list = db.trinketQueue[slot]
  if db["rotate" .. slot .. "Off"] or #list == 0 or ((mounted or swimming) and slot == db.mountSlot)
    or (inDawn and not db.dawnSwapOff and slot == db.dawnSlot) or UnitIsDeadOrGhost("player") then return end
  if ns.QueuedItem(slot) then return end
  local worn = GetInventoryItemID("player", slot)
  local wornLeft = worn and Left(worn, slot)
  if worn and (not ns.HasUse(worn) or not wornLeft or wornLeft <= READY) then return end
  local held = not db.mountSwapOff and IsRiding(GetInventoryItemID("player", db.mountSlot)) and db.mountPrev
  local dawnHeld = not db.dawnSwapOff and IsDawn(GetInventoryItemID("player", db.dawnSlot)) and db.dawnPrev
  local taken = ns.QueuedItem(slot == 13 and 14 or 13)
  for _, id in ipairs(list) do
    local left = id ~= worn and id ~= held and id ~= dawnHeld and id ~= taken and ns.FindInBags(id) and Left(id)
    if left and left <= READY then
      ns.Equip(id, slot)
      return
    end
  end
end

-- True when item id is in the bags or worn as a trinket.
local function Owned(id)
  return ns.FindInBags(id) or GetInventoryItemID("player", 13) == id or GetInventoryItemID("player", 14) == id
end

-- True when the player is in one of zones (UiMapIDs), or in a subzone, cave
-- or building map inside one (the map's parents are checked).
local function InZones(zones)
  local map = C_Map.GetBestMapForUnit("player")
  while map and map > 0 do
    if zones[map] then return true end
    local info = C_Map.GetMapInfo(map)
    map = info and info.parentMapID
  end
end

-- Starts a mount swap of item id into slot, out of combat only. The game
-- refuses gear swaps while you cast or channel (mining, crafting, both of
-- which also take you off the mount), loot or are dead, so it waits for those
-- to end and then goes at once. Any other refusal is tried again at most once
-- every RETRY seconds, so it doesn't fill the screen with errors.
local function Swap(id, slot)
  local now = GetTime()
  if UnitAffectingCombat("player") or UnitIsDeadOrGhost("player") or UnitCastingInfo("player") or UnitChannelInfo("player")
    or GetNumLootItems() > 0 or (nextTry and now < nextTry) then return end
  nextTry = now + RETRY
  ns.Equip(id, slot)
end

-- The riding trinket to wear here: The Desert Rose in sandy zones, else
-- Carrot on a Stick or Riding Crop. Nil when none is owned for this zone.
local function RidingTrinket()
  if InZones(SANDY) and Owned(DESERT_ROSE) then return DESERT_ROSE end
  for _, id in ipairs(RIDING) do
    if Owned(id) then return id end
  end
end

-- The best Argent Dawn trinket owned (see DAWN), or nil.
local function BestDawn()
  for _, id in ipairs(DAWN) do
    if Owned(id) then return id end
  end
end

-- True when the Argent Dawn swap keeps slot: it is on, uses that slot, and
-- you're where it helps with an Argent Dawn trinket to wear.
local function DawnHolds(slot)
  return not db.dawnSwapOff and slot == db.dawnSlot and inDawn and BestDawn() ~= nil
end

-- mountPrev is the trinket that belongs in the mount slot: whatever other
-- than a riding trinket is worn there while you're not mounted, or when you
-- mount. It is never cleared by a failed swap, so a swap the game refused
-- can't leave the riding trinket on for good.
-- On mounting, the riding trinket for the zone goes on. While mounted,
-- crossing into or out of a sandy zone swaps to the right riding trinket, or
-- back to mountPrev when there is none for the zone; a trinket put on by hand
-- is left alone. Off the mount, while a riding trinket is in the slot,
-- mountPrev is put back, tried again until it takes (see Swap). In combat it
-- is queued instead, whenever nothing else waits for the slot: Charging off
-- the mount leaves it a moment before combat starts, so the first try can be
-- refused before the queue is used. A pick made by hand in the fight is never
-- overwritten, and it is tried again after combat if the queued swap fails.
-- On a flight path IsMounted() is true, and for a moment as the flight
-- starts or ends it can be true while UnitOnTaxi() is not yet (or no longer)
-- true. So the check waits while the flight map is open or you fly, and for
-- HOLD seconds after, leaving the mounted state as it was before the flight.
-- While the Argent Dawn swap keeps the slot (see DawnHolds), nothing goes on
-- while mounted; riding out of its zones, its trinket is swapped for the
-- riding trinket like one of your own.
-- With the swim swap on, swimming while not mounted works the same way, with
-- the Hyjal Postal Clasp in place of the riding trinket (mountPrev when you
-- don't own it).
local function CheckMount()
  if taxiMap or UnitOnTaxi("player") then taxiEnd = GetTime() return end
  if taxiEnd and GetTime() - taxiEnd < HOLD then return end
  local now = IsMounted()
  local swim = not now and not db.swimSwapOff and IsSwimming() or false
  local changed = now ~= mounted or swim ~= swimming
  mounted, swimming = now, swim
  if changed then nextTry = nil end -- first try at a new swap goes at once
  if db.mountSwapOff then return end
  local slot = db.mountSlot
  local worn = GetInventoryItemID("player", slot)
  local active = now or swim
  if not IsRiding(worn) and (changed or not active) then db.mountPrev = worn or 0 end
  local prev = db.mountPrev
  if active then
    if DawnHolds(slot) then return end
    local want = (swim and Owned(CLASP) and CLASP) or (now and RidingTrinket()) or prev
    if want ~= 0 and worn ~= want and (IsRiding(worn) or IsDawn(worn) or (worn or 0) == prev) then
      Swap(want, slot)
    end
  elseif prev ~= 0 and IsRiding(worn) then
    if not UnitAffectingCombat("player") then
      Swap(prev, slot)
    elseif not ns.QueuedItem(slot) then
      ns.Equip(prev, slot)
    end
  end
end

-- dawnPrev is the trinket that belongs in the Argent Dawn slot: whatever
-- other than an Argent Dawn or riding trinket is worn there while you're away
-- from where they help, or when you get there. Getting there puts on the best
-- one you own; while there, a better one you pick up replaces it, and a
-- trinket put on by hand is left alone. Away from there, while one is in the
-- slot, dawnPrev goes back. Both are tried again until they take (see Swap).
-- With the mount swap in the same slot: riding in, the riding trinket is
-- swapped for the Argent Dawn one; riding (or swimming) out, it is left for
-- the mount swap to swap for the riding trinket (or the Hyjal Postal Clasp),
-- and dawnPrev goes back once you're off (or out of the water).
local function CheckDawn()
  if db.dawnSwapOff then return end
  local slot = db.dawnSlot
  local now = DAWN_INSTANCES[select(8, GetInstanceInfo())] or InZones(DAWN_ZONES) or false
  local changed = now ~= inDawn
  inDawn = now
  if changed then nextTry = nil end -- first try at a new swap goes at once
  local worn = GetInventoryItemID("player", slot)
  if not IsDawn(worn) and not IsRiding(worn) and (changed or not now) then db.dawnPrev = worn or 0 end
  local prev = db.dawnPrev
  if now then
    local want = BestDawn()
    if want and worn ~= want and (IsDawn(worn) or IsRiding(worn) or (worn or 0) == prev) then Swap(want, slot) end
  elseif prev ~= 0 and IsDawn(worn) and not ((mounted or swimming) and not db.mountSwapOff and slot == db.mountSlot) then
    Swap(prev, slot)
  end
end

ns.On("TAXIMAP_OPENED", function() taxiMap = true end)
ns.On("TAXIMAP_CLOSED", function()
  taxiMap = false
  taxiEnd = GetTime()
end)

function ns.BuildTrinketAuto()
  local elapsed = 0
  CreateFrame("Frame"):SetScript("OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed < INTERVAL then return end
    elapsed = 0
    CheckDawn() -- first: the mount check asks whether it keeps the slot
    CheckMount()
    Rotate(13)
    Rotate(14)
  end)
end
