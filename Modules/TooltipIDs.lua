local _, ns = ...
local db = ns.db

--------------------------------------------------------------------------------
-- Tooltip IDs (all classes, off until turned on)
-- Adds a grey "Item ID" or "Spell ID" line under item, toy, spell, buff and
-- debuff tooltips, for looking things up or setting up other addons. Uses
-- the game's TooltipDataProcessor post-calls, which Blizzard made for addons:
-- they run apart from Blizzard's own tooltip code, so nothing is tainted. A
-- tooltip the game keeps from addons (forbidden) and an ID the game hides
-- (secret) are skipped.
-- Turned on with "Show item and spell IDs on tooltips" on the General tab
-- (Setup on warriors).
-- Events: none
-- SavedVariables: tooltipIds
--------------------------------------------------------------------------------
local T = Enum.TooltipDataType
local LABELS = { [T.Item] = "Item ID", [T.Toy] = "Item ID", [T.Spell] = "Spell ID", [T.UnitAura] = "Spell ID" }

-- Adds data's ID to tooltip as a line labelled label, while turned on.
local function AddID(tooltip, data, label)
  if not db.tooltipIds or tooltip:IsForbidden() then return end
  local id = data and data.id
  if id == nil or issecretvalue(id) then return end
  tooltip:AddDoubleLine(ns.L[label], id, 0.6, 0.6, 0.6, 1, 1, 1)
  tooltip:Show() -- resizes it for the new line
end

function ns.BuildTooltipIDs()
  for kind, label in pairs(LABELS) do
    TooltipDataProcessor.AddTooltipPostCall(kind, function(tooltip, data) AddID(tooltip, data, label) end)
  end
end
