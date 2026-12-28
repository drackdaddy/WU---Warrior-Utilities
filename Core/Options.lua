local addonName, ns = ...
local db = ns.db

--------------------------------------------------------------------------------
-- Options page
-- General tab (how to use the addon, the minimap icon switch, the tooltip IDs
-- switch, slash commands, the Discord link and, on warriors, the audio alert voice; warriors get it as
-- the Setup sub-tab, next to a Swing Timer sub-tab) and, on warriors
-- only, a Range tab (the range display, in three sub-tabs, and the out of range
-- alert) and a CDM tab
-- with Stances (each stance's cooldown bar), Abilities (which abilities are
-- on each stance's bar), Battle Shout (the player frame
-- timer), Debuffs (the debuff tracker), Execute (the Execute alert), Custom (the custom cooldown bar) and
-- Appearance (the look the cooldown bars share) sub-tabs, and a Trinket tab
-- (the trinket and gear bars, rotation and mount swap), a Combat tab
-- (moving the game's combat text on its Text Mover sub-tab, the cursor ring on
-- its Cursor sub-tab, and threat, the target highlight and the nameplate
-- health bar style on its Threat sub-tab) and a Fun tab (lightsaber sounds, RP emotes and
-- a proc counter on extra attacks, on its Extra Attack sub-tab). The page is
-- its own window, opened and
-- closed with /wu or the minimap icon, so it opens in combat too (Blizzard's
-- Settings panel won't). Drag it to move it, or its bottom right corner to
-- scale it; Escape or the X closes it. A
-- sidebar on the left picks the tab, with each tab's sub-tabs listed under it.
-- The window's colors are one of four themes, picked on the General tab
-- (Options window > Colors): Standard (the game's own menu look, default),
-- Arms, Fury or Protection. It is
-- a plain frame, and settings that would change secure frames in combat wait
-- for combat to end where they are applied (see Trinkets.lua). All rage bar
-- settings are in Edit Mode (see RageBar.lua), so the page only explains them.
-- The header shows the addon version from the TOC's ## Version line, and a
-- Change Log button at the top right (see Changelog.lua).
-- SavedVariables: minimapOff, optTheme, optScale, tooltipIds, shoutOff, shoutTextOff, shoutFlashOff, shoutWarnOff,
--   shoutWarnSize, shoutColor, debuffOff, sunderOff, demoOff, rendOff, debuffFont,
--   debuffTextColor, debuffTextPos, sunderAlertOff,
--   demoAlertOff, shoutAlertOff, sunderAlertSec, demoAlertSec, shoutAlertSec,
--   execOff, execAxesOff, execSlashOff, execEdgeOff, execColor, execStrength, execSize,
--   execSoundOff, execSound, rendAlertOff, rendAlertSec, rendBleedOff, alertVoice, alertChannel, rangeOff,
--   rangeOocOff, rangeFriendlyOff,
--   rangeLook, rangeTextFont, rangeSize, rangeWidth, rangeHeight, rangeScale,
--   rangeUnitOff, rangeOpacity, rangePlace, rangePlateY, rangePlateScale,
--   rangeFocusOff, rangeMouseOff, rangeLabelScale, rangeAutoOff, rangeZone1,
--   rangeZone2, rangeZone3, rangeColorPrimary, rangeColorSecondary,
--   rangeColorDead, rangeColorFar, oorOff, oorStyle, oorSide, oorFlash, oorSpeed,
--   oorTextSize, oorTextColor, oorBarHeight, oorBarGap, oorBarColor,
--   battleCdOff, defensiveCdOff, berserkerCdOff, battleAlertOff,
--   defensiveAlertOff, berserkerAlertOff, cdHide, cdAdd, cdOrder, cdNoGlow,
--   customOff, customList, glowStyle, glowColor, glowSpeed, glowSize,
--   glowOocOff, cdLook, trinketOff, trinketMenuOff, trinketTipOff, gearOff, trinketQueue,
--   rotate13Off, rotate14Off, mountSwapOff, swimSwapOff, mountSlot, dawnSwapOff, dawnSlot, trinketBorder,
--   trinketMenuSide, ctRaised,
--   ctX, ctY, cursorOff, cursorShow, cursorHideWorld, cursorHideIn, cursorHideMenus,
--   cursorMouselook, cursorGcdOff, cursorStyle, cursorSize, cursorColorMode, cursorColor,
--   cursorAggro, threatOff, threatRole, threatPlateOff, threatNumberOff, threatNameOff,
--   threatColorSafe, threatColorWarn, threatColorDanger, threatColorOther, threatListOff,
--   threatWarnPct, threatWarnSec, targetOff, targetStyle, targetColor, targetSize, targetBarOff, targetBarColor,
--   plateBar, plateLevelOff, swingOff, swingMainColor, swingOffColor, swingTextColor, swingQueueOn,
--   swingHeroicColor, swingCleaveColor, swingSlam, swingSlamMs, swingSlamLineOff,
--   swingSlamColor, swingSparkOff, swingBorderOff, swingFade,
--   funOff, funSound, funChannel, funQuiet, funEmoteOff, funEmoteSec,
--   funCounts, fun<source>SoundOff, fun<source>EmoteOff
--------------------------------------------------------------------------------
local WIDTH, HEIGHT, NAV_W, HEAD_H = 840, 664, 150, 40
local MIN_SCALE, MAX_SCALE = 0.6, 2 -- how far the window can be scaled
local WHITE = "Interface\\Buttons\\WHITE8X8"
-- Window colors per theme (db.optTheme, see ns.LISTS.optTheme in Core.lua),
-- as RRGGBB: window, header and sidebar backgrounds, the border and rule
-- lines, the selected sidebar row, body text, muted text and the accent
-- (headings, bullets, the selected row's bar). The window's edge and
-- background textures, and how far inside the edge the header and sidebar
-- start (inset), are the rounded tooltip border on a flat color unless a
-- theme sets its own: Standard uses the game's dialog box frame, as its
-- menus do, with gold headings and white text.
local THEMES = {
  std = { panel = "ffffff", header = "141414", nav = "0a0a0a", border = "5a4a2a", active = "3a3118",
    text = "ffffff", muted = "a0a0a0", accent = "ffd100",
    edge = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 32, inset = 11,
    bg = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark" },
  arms = { panel = "16120f", header = "1d1814", nav = "100d0b", border = "3a3028", active = "262019",
    text = "e4dbd0", muted = "ada093", accent = "d08a2e" },
  fury = { panel = "121010", header = "1a1616", nav = "0d0b0b", border = "362a2a", active = "241c1c",
    text = "e6dcdc", muted = "ab9c9c", accent = "d8382a" },
  prot = { panel = "10141a", header = "161b23", nav = "0c1015", border = "2a3340", active = "1b2330",
    text = "dbe2ea", muted = "9eabba", accent = "4a8fe0" },
}
local opt
local paints = {} -- functions that color one part of the window from the theme

-- The current theme's colors.
local function Theme()
  return THEMES[db.optTheme]
end

-- r, g, b (0 to 1) and alpha a (1 when nil) from an RRGGBB string.
local function RGB(hex, a)
  return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, a or 1
end

-- Colors part of the window with fn(theme) now, and again on every theme change.
local function Paint(fn)
  paints[#paints + 1] = fn
  fn(Theme())
end

-- Recolors the whole window from the current theme. Used by Colors
-- and when the window opens (after /wu reset).
local function Repaint()
  local t = Theme()
  for _, fn in ipairs(paints) do fn(t) end
end

-- Scales the window to db.optScale, but never larger than the screen, so the
-- corner that scales it stays in reach.
local function ApplyScale()
  opt:SetScale(math.min(db.optScale, UIParent:GetWidth() / WIDTH, UIParent:GetHeight() / HEIGHT))
end

-- Adds the grip in the window's bottom right corner: dragging it scales the
-- window, contents and all, with the top left corner staying put.
local function AddScaleGrip()
  local grip = CreateFrame("Button", nil, opt)
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", -3, 3)
  grip:SetFrameLevel(opt:GetFrameLevel() + 20) -- above the pages
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  local left, top, grabX, grabY -- in screen pixels: the window's corner, and the cursor's offset from the opposite one
  local function Drag()
    local x, y = GetCursorPosition()
    local ui = UIParent:GetEffectiveScale()
    local scale = math.max((x + grabX - left) / WIDTH, (top - y + grabY) / HEIGHT) / ui
    db.optScale = math.min(MAX_SCALE, math.max(MIN_SCALE, scale))
    ApplyScale()
    -- Anchor offsets are in the window's own scale, so place it again.
    local s = opt:GetEffectiveScale()
    opt:ClearAllPoints()
    opt:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left / s, top / s)
  end
  local function Stop() grip:SetScript("OnUpdate", nil) end
  grip:SetScript("OnMouseDown", function(_, button)
    if button ~= "LeftButton" then return end
    local s, x, y = opt:GetEffectiveScale(), GetCursorPosition()
    left, top = opt:GetLeft() * s, opt:GetTop() * s
    grabX, grabY = opt:GetRight() * s - x, y - opt:GetBottom() * s
    grip:SetScript("OnUpdate", Drag)
  end)
  grip:SetScript("OnMouseUp", Stop)
  grip:SetScript("OnHide", Stop) -- closed with Escape while dragging
end

-- Shows the options window, or hides it when shown is false (only built on
-- warriors and druids). Used by the combat text Move mode.
function ns.ShowOptions(shown)
  if opt then opt:SetShown(shown ~= false) end
end

-- Opens the options window, or closes it if open. Used by /wu and the minimap
-- icon.
function ns.ToggleOptions()
  if opt then opt:SetShown(not opt:IsShown()) end
end

function ns.BuildOptions()
  -- Named so Escape can close it (UISpecialFrames holds frame names).
  opt = CreateFrame("Frame", "WUOptionsFrame", UIParent, "BackdropTemplate")
  opt:SetSize(WIDTH, HEIGHT)
  opt:SetPoint("CENTER")
  opt:SetFrameStrata("HIGH") -- below the color picker and other dialogs it opens
  opt:SetToplevel(true)
  opt:SetClampedToScreen(true)
  -- The tooltip border gives the window rounded corners; it is tinted with
  -- the theme's muted color at half strength for a soft edge. A theme with
  -- its own frame (Standard) shows its textures in their own colors.
  Paint(function(t)
    local inset = t.inset or 4
    opt:SetBackdrop({ bgFile = t.bg or WHITE, tile = t.bg ~= nil, tileSize = 32,
      edgeFile = t.edge or "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = t.edgeSize or 16,
      insets = { left = inset, right = inset, top = inset, bottom = inset } })
    opt:SetBackdropColor(RGB(t.panel))
    if t.edge then opt:SetBackdropBorderColor(1, 1, 1) else opt:SetBackdropBorderColor(RGB(t.muted, 0.5)) end
  end)
  opt:EnableMouse(true)
  opt:SetMovable(true)
  opt:RegisterForDrag("LeftButton")
  opt:SetScript("OnDragStart", opt.StartMoving)
  opt:SetScript("OnDragStop", opt.StopMovingOrSizing)
  opt:Hide()
  opt:SetScript("OnShow", function() -- after /wu reset or a new screen size
    Repaint()
    ApplyScale()
  end)
  AddScaleGrip()
  tinsert(UISpecialFrames, "WUOptionsFrame")
  local close = CreateFrame("Button", nil, opt, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", -2, -4)

  -- Header: a band across the top with the addon's logo in a circle ringed in
  -- the accent color, the name and the version (read from the TOC so it is
  -- only ever set in one place).
  local head = opt:CreateTexture(nil, "BACKGROUND", nil, 1)
  local headLine = opt:CreateTexture(nil, "BORDER")
  headLine:SetPoint("TOPLEFT", head, "BOTTOMLEFT")
  headLine:SetPoint("TOPRIGHT", head, "BOTTOMRIGHT")
  headLine:SetHeight(1)
  -- Returns a texture size px across on opt, cut to a circle by a mask.
  local function Circle(size, layer)
    local tex = opt:CreateTexture(nil, layer)
    tex:SetSize(size, size)
    local mask = opt:CreateMaskTexture()
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(tex)
    tex:AddMaskTexture(mask)
    return tex
  end
  local mark = Circle(30, "ARTWORK")
  mark:SetPoint("LEFT", head, "LEFT", 12, 0)
  local logo = Circle(26, "OVERLAY")
  logo:SetPoint("CENTER", mark)
  logo:SetTexture("Interface\\AddOns\\" .. addonName .. "\\Assets\\icon")
  local title = opt:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("LEFT", mark, "RIGHT", 8, 0)
  title:SetTextColor(1, 1, 1)
  title:SetText("WU")
  local subtitle = opt:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  subtitle:SetPoint("LEFT", title, "RIGHT", 8, 0)
  subtitle:SetText("Warrior Utilities")
  local version = opt:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  version:SetPoint("LEFT", subtitle, "RIGHT", 10, 0)
  version:SetText("v" .. C_AddOns.GetAddOnMetadata(addonName, "Version"))
  Paint(function(t)
    local inset = t.inset or 4
    head:ClearAllPoints()
    head:SetPoint("TOPLEFT", inset, -inset)
    head:SetPoint("TOPRIGHT", -inset, -inset)
    head:SetHeight(HEAD_H - inset)
    head:SetColorTexture(RGB(t.header))
    headLine:SetColorTexture(RGB(t.border))
    mark:SetColorTexture(RGB(t.accent))
    subtitle:SetTextColor(RGB(t.muted))
    version:SetTextColor(RGB(t.muted))
  end)

  ------------------------------------------------------------------------------
  -- Tabs
  ------------------------------------------------------------------------------
  -- Builds one page on parent per entry of list ({ key, name } each), from
  -- (x, y) off parent's top left to (right, bottom) off its bottom right.
  -- Returns the pages by key and a function that shows one of them. The
  -- sidebar (built at the end) picks them. A page added to pages afterwards
  -- has no sidebar row (the change log); showing it leaves every row
  -- unselected.
  local function Tabs(parent, list, x, y, right, bottom)
    local pages = {}
    for _, info in ipairs(list) do
      local page = CreateFrame("Frame", nil, parent)
      page:SetPoint("TOPLEFT", x, y)
      page:SetPoint("BOTTOMRIGHT", right, bottom)
      pages[info[1]] = page
    end
    return pages, function(name)
      for k, page in pairs(pages) do page:SetShown(k == name) end
    end
  end

  local TABS = { { "general", "General" } }
  if ns.isWarrior then
    TABS[2] = { "range", "Range" }
    TABS[3] = { "cdm", "CDM" }
    TABS[4] = { "trinket", "Trinket" }
    TABS[5] = { "combat", "Combat" }
    TABS[6] = { "fun", "Fun" }
  end
  local pages, ShowTab = Tabs(opt, TABS, NAV_W + 18, -HEAD_H - 14, -18, 16)
  local subs = {} -- [tab key] = { list = sub-tabs, show = function }, for the sidebar

  ------------------------------------------------------------------------------
  -- Page builders
  -- Each tab is laid out like a short readme: gold headings with a rule under
  -- them, then bullets, commands or checkboxes. Begin(page) starts a page or a
  -- column; each piece is then anchored under the last one placed.
  ------------------------------------------------------------------------------
  local page, prev

  local function Begin(p) page, prev = p, nil end

  -- Splits p into two side-by-side columns 16 px apart; returns left, right.
  -- Pass each to Begin to fill it.
  local function Columns(p)
    local left = CreateFrame("Frame", nil, p)
    left:SetPoint("TOPLEFT")
    left:SetPoint("BOTTOMRIGHT", p, "BOTTOM", -8, 0)
    local right = CreateFrame("Frame", nil, p)
    right:SetPoint("TOPRIGHT")
    right:SetPoint("BOTTOMLEFT", p, "BOTTOM", 8, 0)
    return left, right
  end

  -- Tab buttons across the top of p, one per entry of list ({ key, name }
  -- each), with a page under them for each; the first shows. The shown
  -- tab's name is in the accent color. Returns the pages by key.
  local function InnerTabs(p, list)
    local tabPages, buttons, shown, theme = {}, {}, list[1][1], nil
    local function Draw()
      for k, tabPage in pairs(tabPages) do tabPage:SetShown(k == shown) end
      for k, b in pairs(buttons) do
        if k == shown then b:LockHighlight() else b:UnlockHighlight() end
        if theme then b:GetFontString():SetTextColor(RGB(k == shown and theme.accent or theme.text)) end
      end
    end
    for i, info in ipairs(list) do
      local b = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
      b:SetSize(110, 22)
      b:SetText(info[2])
      b:SetPoint("TOPLEFT", 4 + (i - 1) * 116, -2)
      b:SetScript("OnClick", function()
        shown = info[1]
        Draw()
      end)
      buttons[info[1]] = b
      local tabPage = CreateFrame("Frame", nil, p)
      tabPage:SetPoint("TOPLEFT", 0, -32)
      tabPage:SetPoint("BOTTOMRIGHT")
      tabPages[info[1]] = tabPage
    end
    Paint(function(t)
      theme = t
      Draw()
    end)
    Draw()
    return tabPages
  end

  -- Anchors region under the previous one (gap pixels down, x pixels in). A
  -- stretched region also reaches the page's right edge, so text wraps there.
  local function Place(region, gap, x, stretch)
    if prev then
      region:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", x or 0, -gap)
    else
      region:SetPoint("TOPLEFT", 4, -4)
    end
    if stretch then region:SetPoint("RIGHT", page, "RIGHT", -4, 0) end
    prev = region
  end

  -- White text for names the player looks for on screen (keys, settings).
  local function Key(text) return "|cffffffff" .. text .. "|r" end

  local function Heading(text)
    local fs = page:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    Place(fs, 18, 0, true)
    local rule = page:CreateTexture(nil, "ARTWORK")
    rule:SetHeight(1)
    Place(rule, 4, 0, true)
    Paint(function(t)
      fs:SetTextColor(RGB(t.accent))
      rule:SetColorTexture(RGB(t.accent, 0.35))
    end)
  end

  -- Body text wrapped to the page width; returns the font string.
  local function Text(text, gap, x)
    local fs = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    fs:SetJustifyH("LEFT")
    fs:SetSpacing(4)
    fs:SetText(text)
    Place(fs, gap or 8, x, true)
    Paint(function(t) fs:SetTextColor(RGB(t.text)) end)
    return fs
  end

  -- One text block with an accent-colored bullet before each line.
  local function Bullets(lines)
    local fs = Text("")
    Paint(function(t)
      local bullet = "|cff" .. t.accent .. "\226\128\162|r  "
      fs:SetText(bullet .. table.concat(lines, "\n" .. bullet))
    end)
  end

  -- One slash command: the command in the accent color (w px wide, 88 when nil), then its
  -- description on one line that ends at the page's right edge.
  local function Command(cmd, desc, w)
    local c = page:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    c:SetWidth(w or 88)
    c:SetJustifyH("LEFT")
    c:SetText(cmd)
    local d = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    d:SetPoint("LEFT", c, "RIGHT", 8, 0)
    d:SetPoint("RIGHT", page, "RIGHT", -4, 0)
    d:SetJustifyH("LEFT")
    d:SetWordWrap(false)
    d:SetText(desc)
    Place(c, 6)
    Paint(function(t)
      c:SetTextColor(RGB(t.accent))
      d:SetTextColor(RGB(t.text))
    end)
  end

  -- Setting controls (checkboxes, steppers, dropdowns and color swatches). Each has a label and
  -- a Draw method that draws it from db. All are redrawn when their page
  -- shows (so /wu reset is reflected) and after any of them changes, so a
  -- control whose disabled() returns true is greyed out as soon as the
  -- setting it depends on changes.
  local controls = {}
  local function RefreshControls()
    for _, c in ipairs(controls) do
      local off = c.disabled and c.disabled()
      c:SetEnabled(not off)
      if c.reset then c.reset:SetEnabled(not off) end
      c.label:SetFontObject(off and "GameFontDisable" or "GameFontHighlight")
      c:Draw()
    end
  end

  -- Audio alert settings are read when an alert plays (see Alerts.lua), so
  -- changing one needs nothing else applied.
  local function Nothing() end

  -- Every control's label starts this far right of the page's left edge, so
  -- labels line up whatever the control's size.
  local LABEL_X = 26

  -- Places control under the previous piece with its left edge indent pixels
  -- from the page's left edge, gives it a label at LABEL_X and adds it to
  -- controls. Place offsets from the previous piece, so the previous
  -- control's indent is taken off.
  local function AddControl(control, label, indent, disabled)
    control.disabled, control.indent = disabled, indent
    control.label = control:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    control.label:SetPoint("LEFT", control, "LEFT", LABEL_X - indent, 0)
    control.label:SetText(label)
    control:SetScript("OnShow", RefreshControls)
    Place(control, 6, indent - (prev and prev.indent or 0))
    controls[#controls + 1] = control
  end

  -- Checkbox for an "off" setting: checked while db[key] is false. key can be
  -- a function returning the key, for a page that switches what it shows
  -- (the Stances tab). apply runs after a click.
  local function OnOff(label, key, apply, disabled)
    local function K() return type(key) == "function" and key() or key end
    local cb = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    cb:SetSize(26, 26)
    function cb:Draw() self:SetChecked(not db[K()]) end
    cb:SetScript("OnClick", function(self)
      db[K()] = not self:GetChecked()
      apply()
      RefreshControls()
    end)
    -- The checkbox art has a few transparent pixels around the box, so -4
    -- lines the box up with the text above.
    AddControl(cb, label, -4, disabled)
  end

  -- Number setting db[key], from low to high in steps of step: the label, then
  -- - and + buttons with the value between them. The control itself is an
  -- empty box the size of a checkbox, so the label lines up with the others.
  -- apply runs after every change.
  local function Stepper(label, key, low, high, step, apply, disabled)
    local st = CreateFrame("Frame", nil, page)
    st:SetSize(26, 26)
    local value = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    value:SetWidth(30)
    local function StepButton(text, dir)
      local b = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
      b:SetSize(24, 22)
      b:SetText(text)
      b:SetScript("OnClick", function()
        db[key] = math.min(high, math.max(low, db[key] + dir * step))
        apply()
        RefreshControls()
      end)
      return b
    end
    local minus, plus = StepButton("-", -1), StepButton("+", 1)
    function st:Draw() value:SetText(db[key]) end
    function st:SetEnabled(on)
      minus:SetEnabled(on)
      plus:SetEnabled(on)
      value:SetFontObject(on and "GameFontHighlight" or "GameFontDisable")
    end
    AddControl(st, label, -4, disabled)
    minus:SetPoint("LEFT", st.label, "RIGHT", 10, 0)
    value:SetPoint("LEFT", minus, "RIGHT", 2, 0)
    plus:SetPoint("LEFT", value, "RIGHT", 2, 0)
  end

  -- Slider for a whole number from low to high, in steps of step (1 when
  -- nil): the label, with Blizzard's slider (arrows at each end, the value on
  -- its right) under it. key is a db
  -- key, or { get = function, set = function } for a game setting. apply runs
  -- after the player moves it, not when the page redraws it. The control is an
  -- empty box tall enough for both, so the label lines up with the others.
  local function Slider(label, key, low, high, apply, disabled, step)
    local get = type(key) == "table" and key.get or function() return db[key] end
    local set = type(key) == "table" and key.set or function(v) db[key] = v end
    local sl = CreateFrame("Frame", nil, page)
    sl:SetSize(26, 42)
    local bar = CreateFrame("Frame", nil, page, "MinimalSliderWithSteppersTemplate")
    bar:SetWidth(220)
    local Right = MinimalSliderWithSteppersMixin.Label.Right
    bar:Init(get(), low, high, (high - low) / (step or 1), { [Right] = CreateMinimalSliderFormatter(Right) })
    bar:RegisterCallback("OnValueChanged", function(_, v)
      if v ~= get() then
        set(v)
        apply()
      end
    end, sl)
    function sl:Draw() bar:SetValue(get()) end
    function sl:SetEnabled(on) bar:SetEnabled(on) end
    AddControl(sl, label, -4, disabled)
    sl.label:ClearAllPoints()
    sl.label:SetPoint("TOPLEFT", sl, "TOPLEFT", LABEL_X + 4, 0)
    bar:SetPoint("TOPLEFT", sl.label, "BOTTOMLEFT", -6, -4)
  end

  -- Dropdown: the label, then Blizzard's dropdown button showing the current
  -- choice, one of the { value, name } pairs getList() returns when the menu
  -- opens. get() returns the current value and set(value) stores a pick. Like
  -- the stepper, the control itself is an empty checkbox-sized box so the
  -- label lines up.
  local function Pick(label, getList, get, set, disabled)
    local ch = CreateFrame("Frame", nil, page)
    ch:SetSize(26, 26)
    local dd = CreateFrame("DropdownButton", nil, page, "WowStyle1DropdownTemplate")
    dd:SetWidth(150)
    dd:SetupMenu(function(_, root)
      for _, o in ipairs(getList()) do
        root:CreateRadio(o[2], function() return get() == o[1] end, function()
          set(o[1])
          RefreshControls()
        end)
      end
    end)
    -- Regenerating the menu updates the shown choice (after /wu reset).
    function ch:Draw() dd:GenerateMenu() end
    function ch:SetEnabled(on) dd:SetEnabled(on) end
    AddControl(ch, label, -4, disabled)
    dd:SetPoint("LEFT", ch, "LEFT", 130, 0)
  end

  -- Dropdown for db[key], one of the ns.LISTS[key] choices (see Core.lua), or
  -- of the list getList returns. apply runs after a pick.
  local function Choice(label, key, apply, disabled, getList)
    Pick(label, getList or function() return ns.LISTS[key] end, function() return db[key] end,
      function(v)
        db[key] = v
        apply()
      end, disabled)
  end

  -- Checkbox drawn from get(); set(checked) runs after a click.
  local function Check(label, get, set, disabled)
    local cb = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    cb:SetSize(26, 26)
    function cb:Draw() self:SetChecked(get()) end
    cb:SetScript("OnClick", function(self)
      set(self:GetChecked())
      RefreshControls()
    end)
    AddControl(cb, label, -4, disabled)
  end

  -- Grid of clickable icon slots, perRow to a row and at most max, one per
  -- entry of the list spec.list() returns, in order. spec.look(e) returns the
  -- entry's texture, name, whether it is left off the bar (drawn faded) and
  -- whether it glows (a gold tick in the corner). Clicking a slot selects it
  -- (spec.select(i); spec.selected() says which is, outlined in the accent color), and
  -- dragging a slot onto another runs spec.move(from, to) (no dragging when
  -- spec.move is nil). spec.tip replaces the tooltip's how-to line.
  -- spec.empty is shown while the list is empty.
  local SLOT, SLOT_GAP = 36, 6
  local function SlotGrid(max, perRow, spec)
    local grid = CreateFrame("Frame", nil, page)
    grid:SetSize(perRow * (SLOT + SLOT_GAP), math.ceil(max / perRow) * (SLOT + SLOT_GAP))
    local empty = grid:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    empty:SetPoint("TOPLEFT", 0, -4)
    empty:SetText(spec.empty or "")
    local slots, from = {}, nil
    function grid:Draw()
      local list = spec.list()
      empty:SetShown(#list == 0)
      for i, b in ipairs(slots) do
        local e = list[i]
        b:SetShown(e ~= nil)
        if e then
          local tex, _, off, glow = spec.look(e)
          b.icon:SetTexture(tex)
          b.icon:SetDesaturated(off)
          b.icon:SetAlpha(off and 0.35 or 1)
          b.tick:SetShown(glow)
          b.sel:SetShown(i == spec.selected())
        end
      end
    end
    function grid:SetEnabled(on)
      for _, b in ipairs(slots) do b:SetEnabled(on) end
      grid:SetAlpha(on and 1 or 0.5)
    end
    for i = 1, max do
      local b = CreateFrame("Button", nil, grid)
      b:SetSize(SLOT, SLOT)
      b:SetPoint("TOPLEFT", ((i - 1) % perRow) * (SLOT + SLOT_GAP), -math.floor((i - 1) / perRow) * (SLOT + SLOT_GAP))
      b.icon = b:CreateTexture(nil, "ARTWORK")
      b.icon:SetAllPoints()
      b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
      b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
      b.tick = b:CreateTexture(nil, "OVERLAY")
      b.tick:SetSize(16, 16)
      b.tick:SetPoint("TOPRIGHT", 4, 4)
      b.tick:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
      b.tick:SetVertexColor(1, 0.82, 0.2)
      b.sel = CreateFrame("Frame", nil, b, "BackdropTemplate")
      b.sel:SetPoint("TOPLEFT", -3, 3)
      b.sel:SetPoint("BOTTOMRIGHT", 3, -3)
      b.sel:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
      Paint(function(t) b.sel:SetBackdropBorderColor(RGB(t.accent)) end)
      if spec.move then b:RegisterForDrag("LeftButton") end
      b:SetScript("OnClick", function()
        spec.select(i)
        RefreshControls()
      end)
      b:SetScript("OnDragStart", function(self)
        from = i
        self:SetAlpha(0.4)
      end)
      b:SetScript("OnDragStop", function(self)
        self:SetAlpha(1)
        for to, t in ipairs(slots) do
          if to ~= from and t:IsShown() and t:IsMouseOver() then
            spec.move(from, to)
            RefreshControls()
            break
          end
        end
        from = nil
      end)
      b:SetScript("OnEnter", function(self)
        local _, name = spec.look(spec.list()[i])
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(name or "?", 1, 1, 1)
        GameTooltip:AddLine(spec.tip or "Click: select. Drag: move.", 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
      end)
      b:SetScript("OnLeave", GameTooltip_Hide)
      slots[i] = b
    end
    grid.label = grid:CreateFontString() -- RefreshControls sets every control's label font
    grid:SetScript("OnShow", RefreshControls)
    Place(grid, 8, 0)
    controls[#controls + 1] = grid
    return grid
  end

  -- Moves entry from to position to in list l (the others shift along).
  local function Move(l, from, to)
    table.insert(l, to, table.remove(l, from))
  end

  -- Color swatch for db[key] ({ r, g, b, a }). Clicking it opens Blizzard's
  -- color picker, with opacity unless noAlpha (then a stays 1); changes apply
  -- as the color is picked, and
  -- Cancel puts back the color from before it opened. The Default button next
  -- to it restores the default color. apply runs after every change.
  local function ColorSwatch(label, key, apply, disabled, noAlpha)
    local sw = CreateFrame("Button", nil, page) -- the size of the checkbox's box
    sw:SetSize(20, 20)
    local edge = sw:CreateTexture(nil, "BACKGROUND")
    edge:SetAllPoints()
    edge:SetColorTexture(0.6, 0.58, 0.52, 1)
    local fill = sw:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", 2, -2)
    fill:SetPoint("BOTTOMRIGHT", -2, 2)
    function sw:Draw()
      local c = db[key]
      fill:SetColorTexture(c.r, c.g, c.b, c.a)
    end
    local function Set(r, g, b, a)
      db[key] = { r = r, g = g, b = b, a = a }
      apply()
      RefreshControls()
    end
    local function FromPicker()
      local r, g, b = ColorPickerFrame:GetColorRGB()
      Set(r, g, b, noAlpha and 1 or ColorPickerFrame:GetColorAlpha())
    end
    sw:SetScript("OnClick", function()
      local old = db[key]
      ColorPickerFrame:SetupColorPickerAndShow({
        r = old.r, g = old.g, b = old.b, opacity = old.a, hasOpacity = not noAlpha,
        swatchFunc = FromPicker, opacityFunc = FromPicker,
        cancelFunc = function() Set(old.r, old.g, old.b, old.a) end,
      })
    end)
    AddControl(sw, label, 0, disabled)
    sw.reset = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    sw.reset:SetSize(80, 22)
    sw.reset:SetText("Default")
    sw.reset:SetPoint("LEFT", sw.label, "RIGHT", 12, 0)
    sw.reset:SetScript("OnClick", function()
      local c = ns.Default(key)
      Set(c.r, c.g, c.b, c.a)
    end)
  end

  ------------------------------------------------------------------------------
  -- General tab, in two columns so it fits the window: the rage bar on
  -- the left; the range display (warriors), slash commands and Discord link on
  -- the right. The link is a read-only edit box because addons can't open URLs
  -- or write to the clipboard; clicking it selects the text for Ctrl+C.
  -- Warriors get this page as the Setup sub-tab, with the swing timer's switch,
  -- colors and effects on a second one (see SwingTimer.lua); the rest of its
  -- settings are in Edit Mode.
  ------------------------------------------------------------------------------
  local DISCORD = "https://discord.gg/Xja4mR87Bk"
  local setup = pages.general
  if ns.isWarrior then
    local list = { { "setup", "Setup" }, { "swing", "Swing Timer" } }
    local sub, ShowSub = Tabs(pages.general, list, 0, 0, 0, 0)
    subs.general = { list = list, show = ShowSub }
    setup = sub.setup

    local Apply = ns.RefreshSwingTimer
    local function Off() return db.swingOff end
    local function NoQueue() return db.swingOff or db.swingQueueOn == "none" end
    local function NoSlam() return db.swingOff or db.swingSlam == "never" end
    local left, right = Columns(sub.swing)
    Begin(left)
    Heading("Swing timer")
    Text("A bar for each hand that shows how long until your next swing.")
    OnOff("Turn on Swing Timer", "swingOff", Apply)
    Text("Move it, snap it to the rage bar and set its size, text and when it shows in " .. Key("Edit Mode")
      .. " (" .. Key("WU Swing Timer") .. ").")
    Heading("Colors")
    ColorSwatch("Main hand", "swingMainColor", Apply, Off, true)
    ColorSwatch("Off hand", "swingOffColor", Apply, Off, true)
    ColorSwatch("Text", "swingTextColor", Apply, Off, true)
    Heading("Effects")
    OnOff("Spark at the moving edge", "swingSparkOff", Apply, Off)
    OnOff("Border", "swingBorderOff", Apply, Off)
    Check("Fade out when not attacking", function() return db.swingFade end, function(on)
      db.swingFade = on
      Apply()
    end, Off)

    Begin(right)
    Heading("Heroic Strike and Cleave")
    Text("The bars change color while one waits for your next swing.")
    Choice("Color on", "swingQueueOn", Apply, Off)
    ColorSwatch("Heroic Strike", "swingHeroicColor", Apply, NoQueue, true)
    ColorSwatch("Cleave", "swingCleaveColor", Apply, NoQueue, true)
    Heading("Slam")
    Text("Marks the end of the main-hand bar, where a Slam started then would land with or after your swing, and a global"
      .. " cooldown (1.5 sec) before the swing. Not shown with " .. Key("Improved Slam") .. ".")
    Choice("Show", "swingSlam", Apply, Off)
    Slider("Length of the mark (ms)", "swingSlamMs", 0, 500, Apply, NoSlam, 10)
    OnOff("Global cooldown line", "swingSlamLineOff", Apply, NoSlam)
    ColorSwatch("Mark color", "swingSlamColor", Apply, NoSlam, true)
    Heading("Good to know")
    Bullets({
      "The game has its own swing timer: search " .. Key("swing") .. " in the game's options to turn it off.",
      "In combat, a change in attack speed shows from your next swing.",
    })
    ShowSub("setup")
  end
  local left, right = Columns(setup)

  Begin(left)
  Heading("Rage bar setup")
  Bullets({
    "Press " .. Key("Esc") .. ", choose " .. Key("Edit Mode") .. " and click the " .. Key("WU Rage Bar") .. ".",
    Key("Style") .. ", " .. Key("Border") .. ", " .. Key("Color") .. " and "
      .. Key("Bar Size") .. " change the look.",
    Key("Mark I") .. ", " .. Key("Mark II") .. " and " .. Key("Mark III") .. " set the glow points; 0 turns one off.",
    Key("Only Show in Combat") .. " or " .. Key("Disable Rage Bar") .. " hide it.",
    "Druids only see it in " .. Key("Bear Form") .. " and " .. Key("Dire Bear Form") .. ".",
  })

  Heading("Moving the bar")
  Bullets({
    "Drag it, or click it and use the " .. Key("arrow keys") .. " (" .. Key("Shift") .. ": 10 pixels).",
    "Each Edit Mode layout keeps its own position.",
  })

  if ns.isWarrior then
    Heading("Cooldown bars")
    Bullets({
      "Set them up on the " .. Key("CDM") .. " tab, and the trinket bars on " .. Key("Trinket") .. ".",
      "Move and size them in " .. Key("Edit Mode") .. ", where each has a " .. Key("WU") .. " name.",
    })
  end

  Heading("Minimap icon")
  Text("Click it to open these options" .. (ns.isWarrior and "; right-click to unlock the trinket bars" or "")
    .. ". Drag it around the minimap's edge to move it.")
  OnOff("Show minimap icon", "minimapOff", ns.RefreshMinimap)

  Heading("Options window")
  Choice("Colors", "optTheme", Repaint)

  Begin(right)
  if ns.isWarrior then
    Heading("Range display")
    Bullets({
      "Shows how far your enemy target is, colored by what you can do from there.",
      "Set it up on the " .. Key("Range") .. " tab; move it in " .. Key("Edit Mode") .. " (" .. Key("WU Range Display") .. ").",
    })
  end

  Heading("Slash commands")
  Command("/wu", "Open options")
  Command("/wu 30 60 90", "Set the marks (0 = off)")
  Command("/wu reset", "Reset all settings")
  if ns.isWarrior then Command("/wu range", "Range debug commands") end

  Heading("Bugs, features and questions")
  Text("Join the WU Discord:")
  -- InputBoxTemplate draws its border outside the box, hence the 6px inset.
  local link = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
  link:SetHeight(20)
  link:SetAutoFocus(false)
  link:SetText(DISCORD)
  link:SetCursorPosition(0)
  Place(link, 6, 6)
  link:SetPoint("RIGHT", page, "RIGHT", -6, 0)
  local function SelectAll(self) self:HighlightText() end
  link:SetScript("OnEditFocusGained", SelectAll)
  link:SetScript("OnMouseUp", SelectAll)
  -- Typing or pasting puts the link back, so it can't be changed.
  link:SetScript("OnTextChanged", function(self, userInput)
    if userInput then
      self:SetText(DISCORD)
      self:HighlightText()
    end
  end)
  Text("Click the link, then press Ctrl+C to copy.", 6, -6)

  -- The voice and sound channel every audio alert uses (warriors only).
  if ns.isWarrior then
    Heading("Audio alert voice")
    Choice("Voice", "alertVoice", Nothing)
    Choice("Sound channel", "alertChannel", Nothing)
    local test = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    test:SetSize(80, 22)
    test:SetText("Test")
    test:SetScript("OnClick", function() ns.PlayAlert("sunder_armor") end)
    Place(test, 8, 4)
  end

  -- In the right column, where there is room (the left is full).
  Heading("Tooltips")
  Check("Show item and spell IDs on tooltips", function() return db.tooltipIds end, function(on)
    db.tooltipIds = on
  end)

  ------------------------------------------------------------------------------
  -- Range tab (see Range.lua), in four sub-tabs: Display (what it shows, when
  -- and how it looks), Nameplate & Labels (the nameplate display and the
  -- focus and mouseover labels), Zones (zones set by hand, colours and the
  -- debug commands) and Out of Range (the out of range alert, which has its own
  -- switch, see OutOfRange.lua). On the first three, everything but the display switch is greyed out while the
  -- display is off, and each group's settings while that group is off.
  -- Warriors only (see Tabs).
  ------------------------------------------------------------------------------
  if pages.range then
    local list = {
      { "display", "Display" }, { "plates", "Nameplate & Labels" }, { "zones", "Zones" }, { "alert", "Out of Range" },
    }
    local sub, ShowSub = Tabs(pages.range, list, 0, 0, 0, 0)
    subs.range = { list = list, show = ShowSub }
    local function Off() return db.rangeOff end
    local function NotTape() return db.rangeOff or db.rangeLook ~= "tape" end

    -- Display
    local left, right = Columns(sub.display)
    Begin(left)
    Heading("Distance to your target")
    Bullets({
      Key("Green") .. " melee, " .. Key("blue") .. " Charge, Intercept, Throw or Shoot while you can use it now.",
      Key("Red") .. " dead zone, " .. Key("grey") .. " out of range or a friendly player.",
      Key("no data") .. ": the game gave no range answer.",
      "Move it in " .. Key("Edit Mode") .. " (" .. Key("WU Range Display") .. ").",
    })
    Heading("Show")
    OnOff("Show range display", "rangeOff", ns.RefreshRange)
    OnOff("Show out of combat", "rangeOocOff", ns.RefreshRange, Off)
    OnOff("Show on friendly players", "rangeFriendlyOff", ns.RefreshRange, Off)
    OnOff("Show \"yd\" after the number", "rangeUnitOff", ns.RefreshRange,
      function() return db.rangeOff or db.rangeLook == "badge" end)
    Heading("Credits")
    Text("Thanks to " .. Key("artand") .. " (Andrii Zolotarenko), creator of the "
      .. Key("Good Range") .. " addon, for the idea behind this range display. "
      .. "It is adapted from Good Range under the MIT license.")

    Begin(right)
    Heading("Look")
    Choice("Look", "rangeLook", ns.RefreshRange, Off)
    Choice("Font", "rangeTextFont", ns.RefreshRange, Off)
    Stepper("Font size", "rangeSize", 12, 64, 2, ns.RefreshRange, Off)
    Stepper("Opacity (%)", "rangeOpacity", 10, 100, 10, ns.RefreshRange, Off)
    Heading("Tape")
    Stepper("Width", "rangeWidth", 80, 300, 10, ns.RefreshRange, NotTape)
    Stepper("Height", "rangeHeight", 16, 60, 1, ns.RefreshRange, NotTape)
    Stepper("Pixels per yard", "rangeScale", 10, 40, 2, ns.RefreshRange, NotTape)

    -- Nameplate & Labels
    left, right = Columns(sub.plates)
    Begin(left)
    Heading("Nameplate")
    Bullets({
      "Puts the display on your target's nameplate, with the same look.",
      Key("Nameplate") .. " uses the screen spot while the target has no nameplate.",
    })
    local function NoPlate() return db.rangeOff or db.rangePlace == "screen" end
    Choice("Show on", "rangePlace", ns.RefreshRange, Off)
    Stepper("Height above nameplate", "rangePlateY", 0, 60, 2, ns.RefreshRange, NoPlate)
    Stepper("Nameplate size (%)", "rangePlateScale", 50, 150, 10, ns.RefreshRange, NoPlate)

    Begin(right)
    Heading("Focus and mouseover")
    Bullets({
      "Small labels with the distance to your focus and to the unit under the mouse.",
      "Move the focus label in " .. Key("Edit Mode") .. " (" .. Key("WU Range Focus") .. "); with nameplates on, it sits on the focus's nameplate.",
    })
    OnOff("Focus label", "rangeFocusOff", ns.RefreshRange, Off)
    OnOff("Mouseover label", "rangeMouseOff", ns.RefreshRange, Off)
    Stepper("Label size (%)", "rangeLabelScale", 50, 200, 10, ns.RefreshRange,
      function() return db.rangeOff or db.rangeFocusOff and db.rangeMouseOff end)

    -- Zones
    left, right = Columns(sub.zones)
    Begin(left)
    Heading("Zones")
    Bullets({
      Key("Automatic") .. " zones follow what you can use right now.",
      "Untick it to set them by hand, in a row from 0 yd: each ends where you set it.",
      "Set a zone's end to the one before it to leave it out.",
    })
    local function Auto() return db.rangeOff or not db.rangeAutoOff end
    OnOff("Automatic zones", "rangeAutoOff", ns.RefreshRange, Off)
    Stepper("Melee (green) to", "rangeZone1", 0, 50, 1, ns.RefreshRange, Auto)
    Stepper("Dead zone (red) to", "rangeZone2", 0, 50, 1, ns.RefreshRange, Auto)
    Stepper("Ranged (blue) to", "rangeZone3", 0, 50, 1, ns.RefreshRange, Auto)

    Begin(right)
    Heading("Colors")
    ColorSwatch("Melee", "rangeColorPrimary", ns.RefreshRange, Off, true)
    ColorSwatch("Ranged", "rangeColorSecondary", ns.RefreshRange, Off, true)
    ColorSwatch("Dead zone", "rangeColorDead", ns.RefreshRange, Off, true)
    ColorSwatch("Out of range", "rangeColorFar", ns.RefreshRange, Off, true)
    Heading("Debug commands")
    Command("/wu range list", "Range steps and answers", 112)
    Command("/wu range stats", "The estimate's error", 112)
    Command("/wu range clear", "Clear the stats", 112)

    -- Out of Range: the switch, style and flash on the left; each style's own
    -- settings and a preview on the right. The preview flashes with the
    -- current settings, shrunk to fit its box.
    left, right = Columns(sub.alert)
    local function AlertOff() return db.oorOff end
    local function NotText() return db.oorOff or db.oorStyle ~= "text" end
    local function NotBars() return db.oorOff or db.oorStyle ~= "bars" end
    Begin(left)
    Heading("Out of range alert")
    Bullets({
      "Flashes while your auto attack is on but your target is too far away to hit.",
      "Works with the range display off too.",
      "Move it in " .. Key("Edit Mode") .. " (" .. Key("WU Out of Range Text") .. " or " .. Key("WU Out of Range Bars") .. ").",
    })
    OnOff("Show out of range alert", "oorOff", ns.RefreshOutOfRange)
    Choice("Style", "oorStyle", ns.RefreshOutOfRange, AlertOff)
    Heading("Flash")
    Choice("Type", "oorFlash", ns.RefreshOutOfRange, AlertOff)
    Choice("Speed", "oorSpeed", ns.RefreshOutOfRange, AlertOff)

    Begin(right)
    Heading("Text")
    Stepper("Text size", "oorTextSize", 16, 96, 4, ns.RefreshOutOfRange, NotText)
    ColorSwatch("Text color", "oorTextColor", ns.RefreshOutOfRange, NotText)
    Heading("Curved bars")
    Choice("Show on", "oorSide", ns.RefreshOutOfRange, NotBars)
    Stepper("Height", "oorBarHeight", 100, 600, 20, ns.RefreshOutOfRange, NotBars)
    Stepper("Distance from character", "oorBarGap", 20, 400, 10, ns.RefreshOutOfRange, NotBars)
    ColorSwatch("Bar color", "oorBarColor", ns.RefreshOutOfRange, NotBars)
    Heading("Preview")
    local preview = CreateFrame("Frame", nil, page)
    local BOX_W, BOX_H = 300, 180
    preview:SetSize(BOX_W, BOX_H)
    local samples = { text = ns.NewOutOfRange(preview, "text"), bars = ns.NewOutOfRange(preview, "bars") }
    function preview:Draw()
      for style, sample in pairs(samples) do
        ns.StyleOutOfRange(sample)
        sample:SetPoint("CENTER")
        -- 1.2: room for Swell to grow
        sample:SetScale(math.min(1, BOX_W / (sample:GetWidth() * 1.2), BOX_H / (sample:GetHeight() * 1.2)))
        sample:SetShown(style == db.oorStyle)
      end
    end
    function preview:SetEnabled(on) self:SetAlpha(on and 1 or 0.4) end
    preview.disabled = AlertOff
    preview.label = preview:CreateFontString()
    preview:SetScript("OnShow", RefreshControls)
    Place(preview, 8, 0)
    controls[#controls + 1] = preview

    ShowSub("display")
  end

  ------------------------------------------------------------------------------
  -- CDM tab: sub-tabs for the stance cooldown bars, the abilities on them,
  -- the Battle Shout timer, the debuff tracker, the Execute alert, the custom bar and the look
  -- the cooldown bars share.
  -- Warriors only (see Tabs).
  ------------------------------------------------------------------------------
  if pages.cdm then
    local list = {
      { "stances", "Stances" }, { "abilities", "Abilities" }, { "shout", "Battle Shout" }, { "debuffs", "Debuffs" },
      { "execute", "Execute" }, { "custom", "Custom" }, { "look", "Appearance" },
    }
    local sub, ShowSub = Tabs(pages.cdm, list, 0, 0, 0, 0)
    subs.cdm = { list = list, show = ShowSub }

    -- The stance the Stances and Abilities sub-tabs show (shared, so switching
    -- tabs keeps it) and the selected slot on the Stances tab.
    local stance, selected = ns.STANCES[1], 1
    local function BarKey() return stance.key .. "CdOff" end
    local function GlowKey() return stance.key .. "AlertOff" end
    local function BarOff() return db[BarKey()] end

    -- Adds the Stance dropdown, which picks the stance both sub-tabs show.
    local function StancePick()
      local pick = CreateFrame("Frame", nil, page)
      pick:SetSize(26, 26)
      local dd = CreateFrame("DropdownButton", nil, page, "WowStyle1DropdownTemplate")
      dd:SetWidth(150)
      dd:SetupMenu(function(_, root)
        for _, s in ipairs(ns.STANCES) do
          root:CreateRadio(s.name, function() return stance == s end, function()
            stance, selected = s, 1
            RefreshControls()
          end)
        end
      end)
      function pick:Draw() dd:GenerateMenu() end
      function pick:SetEnabled() end
      AddControl(pick, "Stance", -4)
      dd:SetPoint("LEFT", pick, "LEFT", 130, 0)
    end

    -- Stances sub-tab: one stance at a time, picked from the dropdown at the
    -- top (see CooldownBar.lua). On the left the stance's bar and glow
    -- switches; on the right the abilities on its bar (picked on the
    -- Abilities tab) as icon slots in bar order (click to select, drag to
    -- move) and the selected ability's own settings: glow when ready and its
    -- glow type. Everything is greyed out while that bar is off, and the glow
    -- settings while the stance's glow is off.
    local left, right = Columns(sub.stances)

    Begin(left)
    Heading("Stance bars")
    StancePick()
    Bullets({
      "Each stance has its own bar, shown while you are in it.",
      "Pick which abilities are on it on the " .. Key("Abilities") .. " tab.",
      "Each icon shows its cooldown and the time left.",
      "Abilities you haven't learned are left off.",
      "Change how the icons look on the " .. Key("Appearance") .. " tab; an ability can have its own glow type.",
      "Move it and set its size in " .. Key("Edit Mode") .. " (" .. Key("WU Cooldown Bar") .. ").",
    })
    Heading("Settings")
    OnOff("Show cooldown bar", BarKey, ns.RefreshCooldowns)
    OnOff("Glow when ready", GlowKey, ns.RefreshCooldowns, BarOff)

    Begin(right)
    Heading("Bar order")
    Text(Key("Click") .. " an icon to set it up below. " .. Key("Drag") .. " it onto another to move it"
      .. " (top left is leftmost on the bar).")
    -- The stance's ability on the selected slot (nil when its bar has none).
    -- Moves the selection back in range when abilities were taken off.
    local function Ability()
      local order = ns.CooldownOrder(stance)
      selected = math.min(selected, math.max(#order, 1))
      return order[selected]
    end
    local function NoAbility() return BarOff() or not Ability() end
    SlotGrid(#ns.ABILITIES, 6, {
      list = function() return ns.CooldownOrder(stance) end,
      look = function(id)
        return C_Spell.GetSpellTexture(id), C_Spell.GetSpellName(id), false,
          not db[GlowKey()] and not db.cdNoGlow[stance.key][id]
      end,
      selected = function()
        Ability()
        return selected
      end,
      select = function(i) selected = i end,
      move = function(from, to)
        local order = ns.CooldownOrder(stance)
        Move(order, from, to)
        db.cdOrder[stance.key] = order
        if selected == from then selected = to end
        ns.RefreshCooldowns()
      end,
      empty = "No abilities on this bar. Add them on the Abilities tab.",
    }).disabled = BarOff

    -- The selected ability's own settings.
    local name = CreateFrame("Frame", nil, page)
    name:SetSize(26, 26)
    function name:Draw()
      local id = Ability()
      self.label:SetText(id and "|T" .. C_Spell.GetSpellTexture(id) .. ":18|t  " .. Key(C_Spell.GetSpellName(id)) or "")
    end
    function name:SetEnabled() end
    AddControl(name, "", -4)
    Check("Glow when ready", function() return not db.cdNoGlow[stance.key][Ability()] end, function(on)
      db.cdNoGlow[stance.key][Ability()] = not on or nil
      ns.RefreshCooldowns()
    end, function() return NoAbility() or db[GlowKey()] end)
    Pick("Glow type", function() return ns.GLOW_TYPES end,
      function() return db.cdGlowStyle[stance.key][Ability()] or "default" end, function(v)
        db.cdGlowStyle[stance.key][Ability()] = v ~= "default" and v or nil
        ns.RefreshCooldowns()
      end, function() return NoAbility() or db[GlowKey()] or db.cdNoGlow[stance.key][Ability()] end)

    -- Abilities sub-tab: every warrior ability a stance bar can show
    -- (ns.ABILITIES), ticked when it is on the picked stance's bar. Clicking
    -- one puts it on that bar or takes it off. New ones go at the end of the
    -- bar; move them on the Stances tab.
    Begin(sub.abilities)
    Heading("Stance")
    StancePick()
    Bullets({
      Key("Click") .. " an ability to put it on the stance's bar or take it off. A gold tick marks the ones on it.",
      "An ability you add goes at the end of the bar; move it on the " .. Key("Stances") .. " tab.",
      "Any ability can go on any stance's bar, even one you can't use in that stance (it shows greyed out).",
      "Abilities you haven't learned are left off the bar.",
    })
    Heading("Abilities")
    SlotGrid(#ns.ABILITIES, 10, {
      list = function() return ns.ABILITIES end,
      look = function(id)
        local on = ns.StanceHas(stance, id)
        return C_Spell.GetSpellTexture(id), C_Spell.GetSpellName(id), not on, on
      end,
      selected = function() end,
      select = function(i)
        local id = ns.ABILITIES[i]
        ns.SetStanceHas(stance, id, not ns.StanceHas(stance, id))
        ns.RefreshCooldowns()
      end,
      tip = "Click: put on this stance's bar or take off.",
    })

    -- Battle Shout sub-tab: what the player frame timer shows and its
    -- switches (see ShoutTimer.lua), then its audio alert. The rest of the
    -- timer is greyed out while the whole timer is off.
    Begin(sub.shout)
    local function TimerOff() return db.shoutOff end

    Heading("On the player frame")
    Bullets({
      "A bar behind your name empties as " .. Key("Battle Shout") .. " runs out.",
      "A countdown at the end of your name shows the time left.",
      "Your name flashes " .. Key("red") .. " while Battle Shout is missing in combat.",
      Key("Battle Shout Missing") .. " also shows above the player frame then.",
      "Out of combat, nothing shows while Battle Shout is missing.",
    })

    Heading("Settings")
    OnOff("Show Battle Shout timer", "shoutOff", ns.RefreshShout)
    OnOff("Show countdown", "shoutTextOff", ns.RefreshShout, TimerOff)
    OnOff("Flash when missing in combat", "shoutFlashOff", ns.RefreshShout, TimerOff)
    OnOff("Show \"Battle Shout Missing\" text", "shoutWarnOff", ns.RefreshShout, TimerOff)
    Stepper("Text size", "shoutWarnSize", 10, 30, 2, ns.RefreshShout,
      function() return db.shoutOff or db.shoutWarnOff end)
    ColorSwatch("Bar color", "shoutColor", ns.RefreshShout, TimerOff)

    Heading("Audio alert")
    Text("Says " .. Key("Battle Shout") .. " in combat when it is about to run out, or when you enter combat"
      .. " without it. Voice and sound channel are on the " .. Key("General") .. " tab.")
    OnOff("Battle Shout alert", "shoutAlertOff", Nothing)
    Stepper("Seconds left when it plays", "shoutAlertSec", 0, 10, 1, Nothing, function() return db.shoutAlertOff end)

    -- Debuffs sub-tab: the debuff tracker (see Debuffs.lua) on the left, its
    -- debuff switches greyed out while it is off; the debuff audio alerts
    -- (see Alerts.lua) on the right. Their voice is on the General tab.
    local left, right = Columns(sub.debuffs)
    Begin(left)
    local function TrackerOff() return db.debuffOff end

    Heading("On your target")
    Bullets({
      Key("Sunder Armor") .. " shows its stacks (from 2 up) and the time left.",
      Key("Demoralizing Shout") .. " shows the time left; " .. Key("Demoralizing Roar") .. " and "
        .. Key("Curse of Weakness") .. " count too.",
      Key("Rend") .. " shows the time left (off until you turn it on).",
      "A dimmed icon means that debuff is missing.",
      "It shows while you target an enemy, and counts every player's debuffs.",
      "Move it and set its size in " .. Key("Edit Mode") .. " (" .. Key("WU Debuffs") .. ").",
    })

    Heading("Settings")
    OnOff("Show debuff tracker", "debuffOff", ns.RefreshDebuffs)
    OnOff("Track Sunder Armor", "sunderOff", ns.RefreshDebuffs, TrackerOff)
    OnOff("Track Demoralizing Shout", "demoOff", ns.RefreshDebuffs, TrackerOff)
    OnOff("Track Rend", "rendOff", ns.RefreshDebuffs, TrackerOff)

    Heading("Countdown")
    Choice("Position", "debuffTextPos", ns.RefreshDebuffs, TrackerOff)
    Choice("Font", "debuffFont", ns.RefreshDebuffs, TrackerOff)
    ColorSwatch("Color", "debuffTextColor", ns.RefreshDebuffs, TrackerOff, true)

    Begin(right)
    Heading("Audio alerts")
    Bullets({
      "In combat, says the debuff's name when it is about to fall off your target.",
      "Read from the target (or its nameplate) when the game allows; otherwise timed from your casts.",
      "A Sunder or Rend that is dodged, parried or misses is taken back when you're solo.",
      "Rend says " .. Key("Rend") .. " in your voice, or plays " .. Key("Do You Bleed?") .. " when ticked.",
    })
    OnOff("Sunder Armor alert", "sunderAlertOff", Nothing)
    Stepper("Seconds left", "sunderAlertSec", 0, 10, 1, Nothing, function() return db.sunderAlertOff end)
    OnOff("Demoralizing Shout alert", "demoAlertOff", Nothing)
    Stepper("Seconds left", "demoAlertSec", 0, 10, 1, Nothing, function() return db.demoAlertOff end)
    local function RendAlertOff() return db.rendAlertOff end
    OnOff("Rend alert", "rendAlertOff", Nothing)
    Stepper("Seconds left", "rendAlertSec", 0, 10, 1, Nothing, RendAlertOff)
    OnOff("Play \"Do You Bleed?\" for Rend", "rendBleedOff", Nothing, RendAlertOff)
    local rendTest = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    rendTest:SetSize(80, 22)
    rendTest:SetText("Test")
    rendTest:SetScript("OnClick", ns.PlayRendAlert)
    Place(rendTest, 8, 4)

    -- Execute sub-tab: the Execute alert (see Execute.lua), its switch and
    -- effects on the left, their look, the sound and Test on the right. Test
    -- hides this window for a few seconds to show the effects on the screen.
    left, right = Columns(sub.execute)
    local function ExecuteOff() return db.execOff end
    Begin(left)
    Heading("Execute alert")
    Bullets({
      "Shows while your target is in " .. Key("Execute") .. " range: 20% health or less.",
      "The axes swing in, and the sound plays, when Execute is ready.",
      "In combat the game hides the target's health, so that also takes the right stance and enough rage.",
      "Move it in " .. Key("Edit Mode") .. " (" .. Key("WU Execute") .. ").",
    })
    OnOff("Show Execute alert", "execOff", ns.RefreshExecute)
    Heading("Effects")
    OnOff("Crossed axes", "execAxesOff", ns.RefreshExecute, ExecuteOff)
    OnOff("Blade slashes", "execSlashOff", ns.RefreshExecute, ExecuteOff)
    OnOff("Bloody screen edges", "execEdgeOff", ns.RefreshExecute, ExecuteOff)

    Begin(right)
    Heading("Look")
    ColorSwatch("Color", "execColor", ns.RefreshExecute, ExecuteOff, true)
    Stepper("Strength (%)", "execStrength", 20, 100, 10, ns.RefreshExecute, ExecuteOff)
    Stepper("Size of axes and slashes (%)", "execSize", 50, 200, 10, ns.RefreshExecute, ExecuteOff)
    Heading("Sound")
    OnOff("Play a sound", "execSoundOff", Nothing, ExecuteOff)
    Choice("Sound", "execSound", Nothing, function() return db.execOff or db.execSoundOff end)
    Bullets({
      "Plays once per enemy each fight, on the sound channel set on the " .. Key("General") .. " tab.",
      Key("My own clip") .. " plays " .. Key("my_finish_him.mp3") .. " from the addon's " .. Key("Assets\\Voices")
        .. " folder. Add the file yourself, then restart the game.",
    })
    Heading("Test")
    Text("Hides this window and shows the effects for a few seconds, with the sound.")
    local execTest = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    execTest:SetSize(80, 22)
    execTest:SetText("Test")
    execTest:SetScript("OnClick", ns.TestExecute)
    Place(execTest, 8, 4)

    -- Custom sub-tab: the custom bar (see CustomBar.lua). On the left the bar
    -- switch and a box to add a spell or item by ID; on the right one row per
    -- entry, in bar order, with Up, Down and Remove. Like the stance rows,
    -- row i shows whichever entry is i-th, and rows past the end hide (the
    -- first one says the list is empty instead).
    left, right = Columns(sub.custom)
    Begin(left)
    Heading("Custom cooldowns")
    Bullets({
      "Tracks the cooldowns you add here, in the order you set.",
      "Type a " .. Key("spell ID") .. " or an " .. Key("item ID") .. " (for trinkets) and press " .. Key("Add") .. ".",
      "An ID that is both counts as an item you carry, then a spell you know.",
      "Find IDs on Wowhead: the number in the page's address.",
      "Move it and set its size in " .. Key("Edit Mode") .. " (" .. Key("WU Custom Bar") .. ").",
    })
    Heading("Settings")
    OnOff("Show custom bar", "customOff", ns.RefreshCustom)

    Heading("Add")
    local picked = 1 -- the selected entry on the right; a new entry is selected
    local box = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
    box:SetSize(90, 20)
    box:SetAutoFocus(false)
    box:SetNumeric(true)
    Place(box, 10, 10)
    local status = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    status:SetJustifyH("LEFT")
    -- Works out what an ID means, since a number can be both a spell and an
    -- item: an item the player has (equipped or in the bags), then a spell
    -- the player knows, then any item, then any spell. Returns "item",
    -- "spell" or nil.
    local function KindOf(id)
      if C_Item.GetItemCount(id) > 0 then return "item" end
      if IsPlayerSpell(id) then return "spell" end
      if C_Item.DoesItemExistByID(id) then return "item" end
      if C_Spell.DoesSpellExist(id) then return "spell" end
    end
    -- Adds the ID in the box as whatever KindOf finds.
    local add = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    add:SetSize(80, 22)
    add:SetText("Add")
    add:SetPoint("LEFT", box, "RIGHT", 8, 0)
    add:SetScript("OnClick", function()
      local id = tonumber(box:GetText())
      local kind = id and KindOf(id)
      if #db.customList >= ns.CUSTOM_MAX then
        status:SetText("The bar holds " .. ns.CUSTOM_MAX .. " at most.")
      elseif not kind then
        status:SetText("No spell or item with that ID.")
      else
        if kind == "item" then C_Item.RequestLoadItemDataByID(id) end
        table.insert(db.customList, { kind = kind, id = id })
        picked = #db.customList
        box:SetText("")
        status:SetText("Added " .. kind .. " " .. id .. ".")
        ns.RefreshCustom()
        RefreshControls()
      end
    end)
    status:SetPoint("TOPLEFT", box, "BOTTOMLEFT", -6, -6)
    status:SetPoint("RIGHT", page, "RIGHT", -4, 0)

    Begin(right)
    Heading("Tracked")
    Text(Key("Click") .. " an icon to set it up below. " .. Key("Drag") .. " it onto another to move it"
      .. " (top left is leftmost on the bar).")
    -- The selected entry, or nil while the list is empty.
    local function Entry()
      picked = math.max(1, math.min(picked, #db.customList))
      return db.customList[picked]
    end
    SlotGrid(ns.CUSTOM_MAX, 6, {
      list = function() return db.customList end,
      look = function(e)
        local name, tex = ns.CustomInfo(e)
        return tex or 134400, name or (e.kind == "item" and "Item " or "Spell ") .. e.id, e.off,
          e.kind == "spell" and not e.noGlow
      end,
      selected = function() return picked end,
      select = function(i) picked = i end,
      move = function(from, to)
        Move(db.customList, from, to)
        if picked == from then picked = to end
        ns.RefreshCustom()
      end,
      empty = "Nothing added yet.",
    })

    -- The selected entry's own settings. Items can't glow (see
    -- CooldownLook.lua), so their glow settings stay greyed out.
    local info = CreateFrame("Frame", nil, page)
    info:SetSize(26, 26)
    function info:Draw()
      local e = Entry()
      if not e then
        self.label:SetText("")
        return
      end
      local name, tex = ns.CustomInfo(e)
      self.label:SetText("|T" .. (tex or 134400) .. ":18|t  " .. Key(name or "") .. " (" .. e.kind .. " " .. e.id .. ")")
    end
    function info:SetEnabled() end
    AddControl(info, "", -4)
    local function None() return not Entry() end
    local function NotSpell() return not Entry() or Entry().kind ~= "spell" end
    Check("Show on bar", function() return Entry() and not Entry().off end, function(on)
      Entry().off = not on or nil
      ns.RefreshCustom()
    end, None)
    Check("Glow when ready", function() return Entry() and Entry().kind == "spell" and not Entry().noGlow end,
      function(on)
        Entry().noGlow = not on or nil
        ns.RefreshCustom()
      end, NotSpell)
    Pick("Glow type", function() return ns.GLOW_TYPES end,
      function() return Entry() and Entry().glowStyle or "default" end, function(v)
        Entry().glowStyle = v ~= "default" and v or nil
        ns.RefreshCustom()
      end, function() return NotSpell() or Entry().noGlow end)
    local remove = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    remove:SetSize(80, 22)
    remove:SetText("Remove")
    remove:SetScript("OnClick", function()
      if not Entry() then return end
      table.remove(db.customList, picked)
      ns.RefreshCustom()
      RefreshControls()
    end)
    Place(remove, 8, 4)

    -- Appearance sub-tab: the look every cooldown bar's icons share (see
    -- CooldownLook.lua): the ready glow on the left, the on-cooldown look and
    -- a preview of both on the right. The preview icons always show, ready
    -- and on cooldown, whatever the player's cooldowns are doing.
    left, right = Columns(sub.look)
    local function Look()
      ns.RefreshLook()
      RefreshControls()
    end
    Begin(left)
    Heading("When an ability is ready")
    Choice("Glow", "glowStyle", Look)
    ColorSwatch("Glow color", "glowColor", Look, nil, true)
    Choice("Speed", "glowSpeed", Look, function() return db.glowStyle == "static" end)
    Stepper("Thickness", "glowSize", 1, 4, 1, Look)
    OnOff("Glow out of combat", "glowOocOff", Look)

    Heading("While on cooldown")
    Choice("Icon", "cdLook", Look)
    Bullets({
      "An icon still greys out while you can't use it (no rage, or its trigger hasn't happened).",
      Key("Hidden") .. " icons keep their place on the bar.",
      "This is for every cooldown bar: each stance's and the custom bar.",
      "Items on the custom bar only show their cooldown.",
    })

    Begin(right)
    Heading("Preview")
    local preview = CreateFrame("Frame", nil, page)
    preview:SetSize(140, 64)
    local readyIcon, coolIcon = ns.NewCooldownIcon(preview), ns.NewCooldownIcon(preview)
    for i, f in ipairs({ readyIcon, coolIcon }) do
      f.preview = true
      f:SetSize(44, 44)
      f:SetPoint("TOPLEFT", 8 + (i - 1) * 72, -6)
      local tex = C_Spell.GetSpellTexture(ns.STANCES[1].spells[i + 1])
      f.tex:SetTexture(tex)
      f.cdGrey.tex:SetTexture(tex)
      ns.SetIconGlow(f, true)
      local label = preview:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      label:SetPoint("TOP", f, "BOTTOM", 0, -4)
      label:SetText(i == 1 and "Ready" or "On cooldown")
    end
    function preview:Draw()
      ns.PreviewIcon(readyIcon, true)
      ns.PreviewIcon(coolIcon, false)
    end
    function preview:SetEnabled() end
    preview.label = preview:CreateFontString()
    preview:SetScript("OnShow", RefreshControls)
    Place(preview, 8, 0)
    controls[#controls + 1] = preview

    ShowSub(list[1][1])
  end

  ------------------------------------------------------------------------------
  -- Trinket tab (see Trinkets.lua and TrinketAuto.lua), in two sub-tabs:
  -- General (the bars and credits) and Auto (the mount and Argent Dawn swaps
  -- on the left; each trinket slot's rotation on the right, as icon slots in
  -- priority order: click to select, drag to move). Warriors only (see Tabs).
  ------------------------------------------------------------------------------
  if pages.trinket then
    local list = { { "general", "General" }, { "auto", "Auto" } }
    local sub, ShowSub = Tabs(pages.trinket, list, 0, 0, 0, 0)
    subs.trinket = { list = list, show = ShowSub }
    local left, right = Columns(sub.general)
    Begin(left)
    Heading("Trinket bar")
    Bullets({
      Key("Click") .. " a trinket, or its key (" .. Key("Key Bindings") .. "), to use it.",
      "Hover a slot to swap in an item from your bags; a pick made in combat goes on when it ends.",
      Key("Alt+click") .. " a trinket in that list to add it to the slot's rotation (on " .. Key("Auto") .. ").",
      "Move the bars in " .. Key("Edit Mode") .. ", or " .. Key("right-click") .. " the minimap icon to unlock and drag them.",
    })
    OnOff("Show trinket bar", "trinketOff", ns.RefreshTrinkets)
    OnOff("Show the list on hover", "trinketMenuOff", ns.RefreshTrinkets)
    Choice("List opens", "trinketMenuSide", Nothing, function() return db.trinketMenuOff end)
    OnOff("Show tooltips", "trinketTipOff", Nothing)
    OnOff("Show usable gear bar", "gearOff", ns.RefreshTrinkets)
    Choice("Bar border", "trinketBorder", ns.RefreshTrinkets)
    Begin(right)
    Heading("Credits")
    Text("Adapted from " .. Key("Forever Trinket Menu") .. " by " .. Key("sk0lu") .. " (MIT license).")

    left, right = Columns(sub.auto)
    Begin(left)
    Heading("Mount")
    Text("Carrot on a Stick or Riding Crop, or The Desert Rose in Tanaris and Silithus.")
    OnOff("Mount Trinket", "mountSwapOff", ns.RefreshTrinkets)
    Choice("Put it in", "mountSlot", ns.RefreshTrinkets, function() return db.mountSwapOff end)
    OnOff("Hyjal Postal Clasp while swimming", "swimSwapOff", Nothing, function() return db.mountSwapOff end)

    Heading("Argent Dawn")
    Text("Seal of the Dawn, then Rune of the Dawn, then Argent Dawn Commission, in the Plaguelands, Stratholme,"
      .. " Scholomance and Naxxramas. Your own trinket goes back when you leave.")
    OnOff("Argent Dawn Trinket", "dawnSwapOff", Nothing)
    Choice("Put it in", "dawnSlot", Nothing, function() return db.dawnSwapOff end)

    Begin(right)
    Heading("Rotation")
    Text("When your trinket is on cooldown, the first ready one on the list goes on (in combat, when combat ends)."
      .. " " .. Key("Drag") .. " to change the order.")
    for i, slot in ipairs({ 13, 14 }) do
      local picked = 1
      local function Rotation() return db.trinketQueue[slot] end
      local function Off() return db["rotate" .. slot .. "Off"] end
      OnOff("Rotate Trinket " .. i, "rotate" .. slot .. "Off", Nothing)
      SlotGrid(6, 6, {
        list = Rotation,
        look = function(id)
          return C_Item.GetItemIconByID(id), C_Item.GetItemNameByID(id) or ("Item " .. id), false, false
        end,
        selected = function() return picked end,
        select = function(n) picked = n end,
        move = function(from, to)
          Move(Rotation(), from, to)
          if picked == from then picked = to end
        end,
        empty = "Alt+click trinkets in the swap list to add them.",
      }).disabled = Off
      local remove = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
      remove:SetSize(130, 22)
      remove:SetText("Remove selected")
      remove:SetScript("OnClick", function()
        if Rotation()[picked] then table.remove(Rotation(), picked) end
        RefreshControls()
      end)
      Place(remove, 4, 4)
    end
    ShowSub("general")
  end

  ------------------------------------------------------------------------------
  -- Combat tab, with a Text Mover sub-tab (see CombatText.lua): target text
  -- on the left, self text on the right. The self text controls are greyed out while self text is
  -- off in the game's options. A Cursor sub-tab (see Cursor.lua): when the
  -- ring shows on the left, its look on the right; off until turned on, and
  -- everything but the switch is greyed out while it is off. The ring shows
  -- while the sub-tab is open, so changes can be seen. A Threat sub-tab (see
  -- Threat.lua, TargetHighlight.lua and NameplateBar.lua) with three tabs of
  -- its own: General (the switch, role, threat list, colors and credits),
  -- Nameplates (health bar style and size, and threat on the nameplates) and
  -- Target (the target highlight and the target's bar color). Off until
  -- turned on, and everything but the switch and the nameplate size (a game
  -- setting) is greyed out while it is off. Warriors only (see Tabs).
  ------------------------------------------------------------------------------
  if pages.combat then
    local list = { { "mover", "Text Mover" }, { "cursor", "Cursor" }, { "threat", "Threat" } }
    local sub, ShowSub = Tabs(pages.combat, list, 0, 0, 0, 0)
    subs.combat = { list = list, show = ShowSub }
    local left, right = Columns(sub.mover)
    Begin(left)
    Heading("Target text")
    if ns.HasTargetText() then
      Text("The numbers above your target: damage you deal, heals, misses. Lift them when nameplates hide them."
        .. " This is a game setting, so it stays even with WU off.")
      Slider("Target height", { get = ns.GetTargetHeight, set = ns.SetTargetHeight }, -100, 200, Nothing)
      local reset = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
      reset:SetSize(120, 22)
      reset:SetText("Reset height")
      reset:SetScript("OnClick", function()
        ns.SetTargetHeight(0)
        RefreshControls()
      end)
      Place(reset, 8, 4)
    else
      Text("This game client doesn't have the settings that move target text.")
    end

    Heading("Credits")
    Text("Adapted from " .. Key("SCT Mover") .. " by " .. Key("KidMoxie") .. " (MIT license).")

    Begin(right)
    local function Off() return not ns.SelfTextOn() end
    Heading("Self text")
    Text("The numbers near your character: damage you take, heals you get.")
    local note = Text("Self text is off in the game's options.")
    note:SetTextColor(1, 0.25, 0.25)
    local watch = CreateFrame("Frame", nil, page) -- shows the note only while self text is off
    function watch:Draw() note:SetShown(Off()) end
    function watch:SetEnabled() end
    watch.label = watch:CreateFontString()
    controls[#controls + 1] = watch
    Check("Show above other UI elements", function() return db.ctRaised end, function(on)
      db.ctRaised = on
      ns.RefreshCombatText()
    end, Off)
    Slider("Horizontal", "ctX", -ns.CT_MAX_X, ns.CT_MAX_X, ns.RefreshCombatText, Off)
    Slider("Vertical", "ctY", -ns.CT_MAX_Y, ns.CT_MAX_Y, ns.RefreshCombatText, Off)
    local move = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    move:SetSize(80, 22)
    move:SetText("Move")
    move:SetScript("OnClick", ns.MoveSelfText)
    Place(move, 8, 4)
    local resetPos = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    resetPos:SetSize(120, 22)
    resetPos:SetText("Reset position")
    resetPos:SetPoint("LEFT", move, "RIGHT", 8, 0)
    resetPos:SetScript("OnClick", function()
      db.ctX, db.ctY = 0, 0
      ns.RefreshCombatText()
      RefreshControls()
    end)
    Text(Key("Move") .. " shows a box with sample text where self text starts: drag it, then click "
      .. Key("Done") .. ". Not in combat.")

    sub.cursor:SetScript("OnShow", function() ns.cursorPreview = true end)
    sub.cursor:SetScript("OnHide", function() ns.cursorPreview = false end)
    local function CursorOff() return db.cursorOff end
    left, right = Columns(sub.cursor)
    Begin(left)
    Heading("Cursor ring")
    Text("A ring around your mouse cursor, so you can find it in a busy fight. It shows while this page is open.")
    OnOff("Turn on Cursor", "cursorOff", ns.RefreshCursor)
    Choice("Show ring", "cursorShow", Nothing, CursorOff)
    Check("Hide in the open world", function() return db.cursorHideWorld end,
      function(on) db.cursorHideWorld = on end, CursorOff)
    Choice("Hide inside", "cursorHideIn", Nothing, CursorOff)
    Check("Hide while game menus are open", function() return db.cursorHideMenus end,
      function(on) db.cursorHideMenus = on end, CursorOff)
    Choice("Mouselook", "cursorMouselook", Nothing, CursorOff)
    Bullets({
      Key("Always, force in combat") .. " also shows it in combat where it is hidden.",
      Key("Mouselook") .. " is while you hold the right mouse button to turn the camera: the ring stays"
        .. " where the cursor was, and can show even where it is hidden and shrink.",
    })

    Begin(right)
    Heading("Look")
    Choice("Style", "cursorStyle", ns.RefreshCursor, CursorOff)
    Choice("Size", "cursorSize", ns.RefreshCursor, CursorOff)
    OnOff("Global cooldown", "cursorGcdOff", Nothing, CursorOff)
    Choice("Color", "cursorColorMode", ns.RefreshCursor, CursorOff)
    ColorSwatch("Picked color", "cursorColor", ns.RefreshCursor,
      function() return db.cursorOff or db.cursorColorMode ~= "custom" end, true)
    Choice("Aggro", "cursorAggro", ns.RefreshCursor, CursorOff)
    Bullets({
      Key("Global cooldown") .. ": the Classic ring sweeps and the Modern ring pulses, and both pop when it ends.",
      Key("Aggro") .. " turns the ring red on a hostile target, or while you have threat on it.",
    })
    Heading("Credits")
    Text("Adapted from " .. Key("Hello Cursor") .. " by " .. Key("Daniel Peters") .. " (MIT license).")

    -- The switch also turns the target highlight and health bar style on or off.
    local Apply, Mark, Bar = ns.RefreshThreat, ns.RefreshTargetHighlight, ns.RefreshNameplateBar
    local function All()
      Apply()
      Mark()
      Bar()
    end
    local function ThreatOff() return db.threatOff end
    local function MarkOff() return db.threatOff or db.targetOff end
    local SIZES = { { 1, "Small" }, { 2, "Medium" }, { 3, "Large" } }
    local tab = InnerTabs(sub.threat, { { "general", "General" }, { "plates", "Nameplates" }, { "target", "Target" } })

    left, right = Columns(tab.general)
    Begin(left)
    Heading("Threat")
    Text("Who has each enemy, and who is about to take it.")
    OnOff("Turn on Threat", "threatOff", All)
    Choice("Role", "threatRole", Apply, ThreatOff)
    Text(Key("Automatic") .. ": Tank with the tank role, Damage otherwise.")
    Heading("Threat list")
    Text("Everyone on your target, highest first. Move it and set its rows and width in " .. Key("Edit Mode")
      .. " (" .. Key("WU Threat List") .. ").")
    OnOff("Show threat list", "threatListOff", Apply, ThreatOff)
    Stepper("Warn at (%)", "threatWarnPct", 50, 100, 5, Apply, ThreatOff)
    Stepper("Warn seconds before", "threatWarnSec", 0, 10, 1, Apply, ThreatOff)
    Text("A climber's row shows the seconds until they take it at their pace, and flashes at the warn percent"
      .. " or seconds.")
    Begin(right)
    Heading("Colors")
    ColorSwatch("Safe", "threatColorSafe", Apply, ThreatOff, true)
    ColorSwatch("Warning", "threatColorWarn", Apply, ThreatOff, true)
    ColorSwatch("Danger", "threatColorDanger", Apply, ThreatOff, true)
    ColorSwatch("Other tank", "threatColorOther", Apply, ThreatOff, true)
    Bullets({
      Key("Tank") .. ": safe while you hold it, warning while it is slipping, danger once it is lost, other tank"
        .. " while a tank or main tank in your group has it.",
      Key("Damage") .. ": safe below 100%, warning at 100%, danger once it is on you.",
    })
    Heading("Credits")
    Text("Ideas from " .. Key("Threat Plates") .. ", " .. Key("Threat Box") .. " (jonlipin) and "
      .. Key("ThreatClassic2") .. " (dfherr). The code and art are WU's own.")

    left, right = Columns(tab.plates)
    Begin(left)
    Heading("Health bar")
    Choice("Style", "plateBar", function()
      Bar()
      Mark() -- the Bar color takes the new fill
    end, ThreatOff)
    Pick("Nameplate size", function() return SIZES end, ns.GetNameplateSize, ns.SetNameplateSize)
    OnOff("Show level", "plateLevelOff", Bar, ThreatOff)
    Bullets({
      Key("Modern") .. " looks like Threat Plates: a shaded bar with a thin dark outline, no gold border, and the"
        .. " level inside the bar.",
      Key("Classic") .. " is the glossy fill of the Classic rage bar.",
      "Back to " .. Key("Game default") .. " bars after a " .. Key("/reload") .. ".",
      Key("Nameplate size") .. " is the game's own setting, so it works with Threat off and stays with WU off."
        .. " Picked in combat, it changes when combat ends.",
    })
    Begin(right)
    Heading("Threat on nameplates")
    OnOff("Color nameplates", "threatPlateOff", Apply, ThreatOff)
    OnOff("Threat number", "threatNumberOff", Apply, ThreatOff)
    OnOff("Name on your target's nameplate", "threatNameOff", Apply, ThreatOff)
    Bullets({
      "In combat, the health bar and its outline are in your threat color (see " .. Key("General") .. ")."
        .. " Your target's own bar color, if on, covers it.",
      "The number is your threat, where 100% takes the enemy. While you hold it, it is the next highest"
        .. " player's instead.",
      "The name is who holds your target, or who is next while you do.",
    })

    left, right = Columns(tab.target)
    Begin(left)
    Heading("Target highlight")
    OnOff("Highlight your target", "targetOff", Mark, ThreatOff)
    Choice("Style", "targetStyle", Mark, MarkOff)
    ColorSwatch("Style color", "targetColor", Mark, MarkOff)
    Stepper("Arrow size", "targetSize", 16, 64, 4, Mark, function()
      return MarkOff() or db.targetStyle == "border" or db.targetStyle == "glow"
    end)
    Bullets({
      Key("Border") .. " is a line around the health bar and " .. Key("Glow") .. " a soft fade around it. "
        .. Key("Arrow") .. " and " .. Key("Amazing Arrow") .. " point down onto it; " .. Key("Curved Arrow")
        .. " arcs in onto its left or right end.",
      "The style color tints the arrows; white keeps the Amazing Arrow's steel.",
      "Border and Glow sit just outside the threat outline, so both show.",
    })
    Begin(right)
    Heading("Target health bar")
    OnOff("Color your target's bar", "targetBarOff", Mark, ThreatOff)
    ColorSwatch("Bar color", "targetBarColor", Mark, function() return db.threatOff or db.targetBarOff end, true)
    Bullets({
      "Paints your target's health bar in the bar color, so threat colors only show on its outline.",
      "The threat or game color comes back when you change target.",
    })
    ShowSub("mover")
  end

  ------------------------------------------------------------------------------
  -- Fun tab (see Fun.lua), with one sub-tab, Extra Attack: on the left the
  -- switch for all of Fun, the sword sound settings with a test and the RP
  -- emote settings; on the right a row per source (its icon, which shows its
  -- emotes when hovered, its Sound and Emote boxes and how many times it has
  -- procced) and how it works. Off until the player turns it on; everything
  -- but the switch and Test is greyed out while it is off. Settings are read
  -- when a proc comes, so nothing needs applying. Warriors only (see Tabs).
  ------------------------------------------------------------------------------
  if pages.fun then
    local list = { { "extra", "Extra Attack" } }
    local sub, ShowSub = Tabs(pages.fun, list, 0, 0, 0, 0)
    subs.fun = { list = list, show = ShowSub }
    local function Off() return db.funOff end

    local left, right = Columns(sub.extra)
    Begin(left)
    Heading("Fun")
    Text("When you get an extra attack, from the Weaponmaster talent, Hand of Justice, Windfury and more: a lightsaber"
      .. " sound, an RP emote in your chat and a count. Each source is set on the right.")
    OnOff("Turn on Fun", "funOff", Nothing)
    Heading("Lightsaber sounds")
    Choice("Sound", "funSound", Nothing, Off)
    Choice("Sound channel", "funChannel", Nothing, Off)
    Slider("Quiet time between sounds (seconds)", "funQuiet", 0, 5, Nothing, Off)
    local test = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    test:SetSize(80, 22)
    test:SetText("Test")
    test:SetScript("OnClick", ns.PlayFun)
    Place(test, 8, 4)
    Heading("RP emotes")
    local note = Text("Only you see the RP emotes. The game doesn't let addons send chat on their own, so WU shows"
      .. " them in your chat instead of as an /emote.")
    Paint(function(t) note:SetTextColor(RGB(t.accent)) end) -- after Text's own paint, so it stands out
    local function EmoteOff() return db.funOff or db.funEmoteOff end
    OnOff("Show RP emotes", "funEmoteOff", Nothing, Off)
    Slider("At most one emote every (seconds)", "funEmoteSec", 0, 120, Nothing, EmoteOff)

    -- Sources: a heading row, then one row per source. The Sound and Emote
    -- boxes are columns, so their labels are the headings; each box gets an
    -- empty label for RefreshControls to grey.
    Begin(right)
    Heading("Sources")
    local SOUND_X, EMOTE_X, COUNT_X = 176, 226, 280
    local function Row()
      local row = CreateFrame("Frame", nil, page)
      row:SetHeight(26)
      Place(row, 2, 0, true)
      return row
    end
    local function Cell(row, x, text, font)
      local fs = row:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
      fs:SetPoint("LEFT", x, 0)
      fs:SetText(text)
      return fs
    end
    local headings = Row()
    for _, h in ipairs({ { SOUND_X - 4, "Sound" }, { EMOTE_X - 4, "Emote" }, { COUNT_X, "Procs" } }) do
      local fs = Cell(headings, h[1], h[2], "GameFontNormal")
      Paint(function(t) fs:SetTextColor(RGB(t.accent)) end)
    end
    local function Box(row, x, key)
      local cb = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
      cb:SetSize(26, 26)
      cb:SetPoint("LEFT", x, 0)
      cb.label, cb.disabled = cb:CreateFontString(), Off
      function cb:Draw() self:SetChecked(not db[key]) end
      cb:SetScript("OnClick", function(self)
        db[key] = not self:GetChecked()
        RefreshControls()
      end)
      cb:SetScript("OnShow", RefreshControls)
      controls[#controls + 1] = cb
    end
    local counts = {}
    for _, s in ipairs(ns.FUN_SOURCES) do
      local key, name, emotes, icon = s[1], s[2], s[3], s[4]
      local row = Row()
      -- The source's icon, in front of its name: hovering it lists the
      -- source's emotes as they would show in chat.
      local hover = CreateFrame("Button", nil, row)
      hover:SetSize(22, 22)
      hover:SetPoint("LEFT", 4, 0)
      hover:SetNormalTexture(type(icon) == "number" and C_Item.GetItemIconByID(icon) or icon)
      hover:GetNormalTexture():SetTexCoord(0.08, 0.92, 0.08, 0.92)
      hover:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
      hover:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(name .. " emotes")
        for _, e in ipairs(emotes) do GameTooltip:AddLine(UnitName("player") .. " " .. e, 1, 0.5, 0.25, true) end
        GameTooltip:AddLine("One is picked at random each time.", 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
      end)
      hover:SetScript("OnLeave", GameTooltip_Hide)
      Cell(row, 32, name)
      Box(row, SOUND_X, "fun" .. key .. "SoundOff")
      Box(row, EMOTE_X, "fun" .. key .. "EmoteOff")
      counts[key] = Cell(row, COUNT_X, "")
    end
    local total = Text("")
    -- Draws the counts and the total; also called by Fun.lua on each proc.
    local watch = CreateFrame("Frame", nil, page)
    function watch:Draw()
      local sum = 0
      for key, fs in pairs(counts) do
        local n = db.funCounts[key] or 0
        fs:SetText(n)
        sum = sum + n
      end
      total:SetText("Total procs: " .. Key(sum))
    end
    function watch:SetEnabled() end
    watch.label = watch:CreateFontString()
    controls[#controls + 1] = watch
    ns.RefreshFunCounts = function() if total:IsVisible() then watch:Draw() end end
    local reset = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    reset:SetSize(110, 22)
    reset:SetText("Reset counts")
    reset:SetScript("OnClick", function()
      wipe(db.funCounts)
      RefreshControls()
    end)
    Place(reset, 8, 4)
    Heading("How it works")
    Bullets({
      "Hover a source's icon to read its emotes.",
      "WU listens for the proc spells (the game keeps the combat log from addons). One proc gives one sound,"
        .. " one count and at most one emote.",
      Key("Sound channel") .. " picks which volume slider (Esc > Options > Audio) sets how loud. The sounds are"
        .. " from LightsaberCrit. Nothing is cast or used for you.",
    })
    ShowSub("extra")
  end

  ------------------------------------------------------------------------------
  -- Change log: the Change Log button at the top right shows every version's
  -- changes (ns.CHANGELOG, see Changelog.lua) in a scrolling page in place of
  -- the tabs, filtered by the Version dropdown. Clicking a sidebar row goes
  -- back.
  ------------------------------------------------------------------------------
  local log = CreateFrame("Frame", nil, opt)
  log:SetPoint("TOPLEFT", NAV_W + 18, -HEAD_H - 14)
  log:SetPoint("BOTTOMRIGHT", -18, 16)
  log:Hide()
  pages.changelog = log
  local logButton = CreateFrame("Button", nil, opt, "UIPanelButtonTemplate")
  logButton:SetSize(100, 22)
  logButton:SetText("Change Log")
  logButton:SetPoint("RIGHT", head, "RIGHT", -40, 0)

  local shown = "all" -- the version picked in the dropdown
  local SECTIONS = { { "added", "New" }, { "changed", "Changed" }, { "removed", "Removed" }, { "fixed", "Fixed" } }
  local scroll = CreateFrame("ScrollFrame", nil, log, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 0, -36)
  scroll:SetPoint("BOTTOMRIGHT", -26, 0)
  local body = CreateFrame("Frame", nil, scroll)
  scroll:SetScrollChild(body)
  local text = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  text:SetPoint("TOPLEFT", 4, -4)
  text:SetJustifyH("LEFT")
  text:SetSpacing(4)

  -- Writes the picked version (or every version) into the page and sizes
  -- the scrolling area to fit it.
  local function DrawLog()
    local accent = "|cff" .. Theme().accent
    local gold, bullet, lines = accent, accent .. "\226\128\162|r  ", {}
    for _, v in ipairs(ns.CHANGELOG) do
      if shown == "all" or shown == v.version then
        lines[#lines + 1] = gold .. "Version " .. v.version .. "|r  |cff9d9d9d" .. v.date .. "|r"
        for _, sec in ipairs(SECTIONS) do
          if v[sec[1]] then
            lines[#lines + 1] = "|cffffffff" .. sec[2] .. "|r"
            for _, item in ipairs(v[sec[1]]) do lines[#lines + 1] = bullet .. item end
          end
        end
        lines[#lines + 1] = " "
      end
    end
    local w = scroll:GetWidth()
    body:SetWidth(w)
    text:SetWidth(w - 8)
    text:SetText(table.concat(lines, "\n"))
    body:SetHeight(text:GetStringHeight() + 8)
    scroll:SetVerticalScroll(0)
  end
  log:SetScript("OnShow", DrawLog)
  scroll:SetScript("OnSizeChanged", DrawLog)

  local versionLabel = log:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  versionLabel:SetPoint("TOPLEFT", 4, -8)
  versionLabel:SetText("Version")
  local versions = CreateFrame("DropdownButton", nil, log, "WowStyle1DropdownTemplate")
  versions:SetWidth(150)
  versions:SetPoint("LEFT", versionLabel, "RIGHT", 12, 0)
  versions:SetupMenu(function(_, root)
    local function Radio(value, name)
      root:CreateRadio(name, function() return shown == value end, function()
        shown = value
        DrawLog()
      end)
    end
    Radio("all", "All versions")
    for _, v in ipairs(ns.CHANGELOG) do Radio(v.version, v.version) end
  end)

  ------------------------------------------------------------------------------
  -- Sidebar: a row per tab, with its sub-tabs as smaller rows under it. The
  -- selected row has the theme's selected background and an accent bar on its
  -- left; for a tab with sub-tabs that is the sub-tab, and the tab's own
  -- label turns white. Clicking a tab shows its first sub-tab.
  ------------------------------------------------------------------------------
  local nav = opt:CreateTexture(nil, "BACKGROUND", nil, 1)
  local navLine = opt:CreateTexture(nil, "BORDER")
  navLine:SetPoint("TOPLEFT", nav, "TOPRIGHT")
  navLine:SetPoint("BOTTOMLEFT", nav, "BOTTOMRIGHT")
  navLine:SetWidth(1)
  Paint(function(t)
    local inset = t.inset or 4
    nav:ClearAllPoints()
    nav:SetPoint("TOPLEFT", inset, -HEAD_H)
    nav:SetPoint("BOTTOMLEFT", inset, inset)
    nav:SetWidth(NAV_W - inset)
    nav:SetColorTexture(RGB(t.nav))
    navLine:SetColorTexture(RGB(t.border))
  end)

  local rows, tab, subTab = {}, nil, nil

  -- Places and colors every row for the theme and the tab and sub-tab shown.
  local function DrawNav(t)
    local inset = t.inset or 4
    for _, r in ipairs(rows) do
      r:ClearAllPoints()
      r:SetPoint("TOPLEFT", inset, r.top)
      r:SetWidth(NAV_W - inset)
      local on = r.tab == tab and r.sub == subTab
      r.bg:SetShown(on)
      r.bar:SetShown(on)
      r.bg:SetColorTexture(RGB(t.active))
      r.bar:SetColorTexture(RGB(t.accent))
      r:GetHighlightTexture():SetVertexColor(RGB(t.active, 0.6))
      if on or (not r.sub and r.tab == tab) then
        r.label:SetTextColor(1, 1, 1)
      else
        r.label:SetTextColor(RGB(t.muted))
      end
    end
  end

  -- Shows tab key (and sub-tab subKey on it), or the change log.
  local function Select(key, subKey)
    ShowTab(key)
    if subKey then subs[key].show(subKey) end
    tab, subTab = key, subKey
    DrawNav(Theme())
  end
  logButton:SetScript("OnClick", function() Select("changelog") end)

  -- Adds a sidebar row under the last one: a tab (larger and heavier), or
  -- with subKey one of its sub-tabs (smaller and further in).
  local function Row(key, subKey, name)
    local r = CreateFrame("Button", nil, opt)
    r:SetHeight(subKey and 22 or 28)
    r.top = -HEAD_H - 8 - (rows.y or 0) -- placed by DrawNav, as the inset depends on the theme
    rows.y = (rows.y or 0) + r:GetHeight()
    r.tab, r.sub = key, subKey
    r.bg = r:CreateTexture(nil, "BACKGROUND", nil, 2)
    r.bg:SetAllPoints()
    r.bar = r:CreateTexture(nil, "ARTWORK")
    r.bar:SetPoint("TOPLEFT")
    r.bar:SetPoint("BOTTOMLEFT")
    r.bar:SetWidth(3)
    r:SetHighlightTexture(WHITE)
    r.label = r:CreateFontString(nil, "OVERLAY", subKey and "GameFontHighlightSmall" or "GameFontHighlight")
    r.label:SetPoint("LEFT", subKey and 30 or 16, 0)
    r.label:SetText(name)
    if not subKey then
      -- The game's fonts have no bold weight, so a tab's label is 2 points
      -- larger with a thin outline to stand out from its sub-tabs.
      local file, size = r.label:GetFont()
      r.label:SetFont(file, size + 2, "OUTLINE")
    end
    r:SetScript("OnClick", function()
      Select(key, subKey or (subs[key] and subs[key].list[1][1]))
    end)
    rows[#rows + 1] = r
  end

  for _, info in ipairs(TABS) do
    Row(info[1], nil, info[2])
    for _, s in ipairs(subs[info[1]] and subs[info[1]].list or {}) do Row(info[1], s[1], s[2]) end
  end
  Paint(DrawNav)

  Select("general", ns.isWarrior and "setup" or nil)
end

--------------------------------------------------------------------------------
-- Slash commands: /wu
--   /wu            open or close options
--   /wu 30 60 [90] set marks (the third is optional; 0 = off)
--   /wu reset
--   /wu range list | stats | clear   range debug output (warriors, see Range.lua)
-- SLASH_WU1 and SlashCmdList.WU are globals the game requires.
--------------------------------------------------------------------------------
SLASH_WU1 = "/wu"
SlashCmdList.WU = function(msg)
  if not ns.built then return end -- not a warrior or druid
  msg = strtrim(msg:lower())
  local a, b, c = msg:match("^(%d+)%s+(%d+)%s*(%d*)$")
  if msg == "" then
    ns.ToggleOptions()
  elseif ns.isWarrior and msg:match("^range") then
    ns.RangeCommand(strtrim(msg:sub(6)))
  elseif msg == "reset" then
    wipe(db)
    ns.LoadDB()
    ns.RefreshBar()
    ns.RefreshMinimap()
    if ns.isWarrior then
      ns.RefreshRange()
      ns.RefreshOutOfRange()
      ns.RefreshShout()
      ns.RefreshDebuffs()
      ns.RefreshLook()
      ns.RefreshCooldowns()
      ns.RefreshExecute()
      ns.RefreshCustom()
      ns.RefreshTrinkets()
      ns.RefreshCombatText()
      ns.RefreshCursor()
      ns.RefreshThreat()
      ns.RefreshTargetHighlight()
      ns.RefreshNameplateBar()
      ns.RefreshSwingTimer()
    end
    print("WU - Warrior Utilities reset")
  elseif a then
    ns.SetMarks(a, b, c ~= "" and c or nil)
    local shown = {}
    for i = 1, 3 do
      local m = db["mark" .. i]
      shown[i] = m > 0 and m or "off"
    end
    print("WU - Warrior Utilities marks set to " .. table.concat(shown, " / "))
  else
    print("WU - Warrior Utilities: /wu, /wu 30 60 90, /wu reset" .. (ns.isWarrior and ", /wu range" or ""))
  end
end
