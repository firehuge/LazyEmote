local _, ns = ...

local NAVY = { 0.043, 0.102, 0.169, 0.96 }
local NAVY_SOFT = { 0.06, 0.13, 0.20, 0.96 }
local GOLD = { 0.78, 0.62, 0.28, 1 }
local GOLD_SOFT = { 0.93, 0.82, 0.55, 1 }
local TEAL = { 0.10, 0.22, 0.28, 0.96 }
local TEXT = { 0.86, 0.89, 0.92 }
local MUTED = { 0.62, 0.68, 0.74 }

local BAR_WIDTH = 316
local BAR_HEIGHT = 40
local BROWSER_WIDTH = 528
local BROWSER_HEIGHT = 420
local TILE_WIDTH = 158
local TILE_HEIGHT = 28
local TILE_COLS = 3
local TILE_GAP = 6

local ui = {}
ns.ui = ui

local function ApplyBackdrop(frame, bg, border, edgeSize)
    if not frame.SetBackdrop then
        return
    end
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = edgeSize or 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
    frame:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1)
end

local function MakeLabel(parent, fontObject, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", fontObject or "GameFontHighlightSmall")
    fs:SetJustifyH(justify or "LEFT")
    fs:SetJustifyV("MIDDLE")
    return fs
end

local function SaveBarPosition()
    if not ui.bar then
        return
    end
    local point, _, relPoint, x, y = ui.bar:GetPoint(1)
    LazyEmoteDB.point = { point, nil, relPoint, x, y }
end

local function RestoreBarPosition()
    local point = LazyEmoteDB.point
    ui.bar:ClearAllPoints()
    if point and point[1] then
        ui.bar:SetPoint(point[1], UIParent, point[3] or point[1], point[4] or 0, point[5] or -180)
    else
        ui.bar:SetPoint("CENTER", UIParent, "CENTER", 0, -180)
    end
end

local function MakeButton(parent, text, width, height)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetSize(width or 90, height or 22)
    ApplyBackdrop(button, TEAL, GOLD, 1)
    local label = MakeLabel(button, "GameFontHighlightSmall", "CENTER")
    label:SetPoint("CENTER")
    label:SetText(text)
    button.label = label
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetScript("OnEnter", function(self)
        ApplyBackdrop(self, { 0.14, 0.28, 0.34, 1 }, GOLD_SOFT, 1)
        if self.tooltip then
            self.tooltip(self)
        end
    end)
    button:SetScript("OnLeave", function(self)
        ApplyBackdrop(self, self.idleBg or TEAL, self.idleBorder or GOLD, 1)
        GameTooltip:Hide()
    end)
    return button
end

local function ShowEmoteTooltip(owner, emote, extra)
    GameTooltip:SetOwner(owner, "ANCHOR_TOP")
    GameTooltip:SetText(emote and emote.name or "Emote", GOLD_SOFT[1], GOLD_SOFT[2], GOLD_SOFT[3])
    if emote then
        GameTooltip:AddLine(emote.slash or ("/" .. string.lower(emote.token)), 0.85, 0.88, 0.90)
        GameTooltip:AddLine("Left-click to fire " .. emote.token .. " immediately.", 0.75, 0.80, 0.84, true)
    end
    if extra then
        GameTooltip:AddLine(extra, 0.70, 0.74, 0.78, true)
    end
    GameTooltip:Show()
end

local function AnchorBrowser()
    if not ui.browser or not ui.bar then
        return
    end
    ui.browser:ClearAllPoints()
    local barTop = ui.bar:GetTop() or 0
    local barBottom = ui.bar:GetBottom() or 0
    local screenHeight = UIParent:GetHeight() or 768
    local spaceAbove = screenHeight - barTop
    if spaceAbove >= (BROWSER_HEIGHT + 12) or barBottom < (BROWSER_HEIGHT + 12) then
        ui.browser:SetPoint("BOTTOM", ui.bar, "TOP", 0, 6)
    else
        ui.browser:SetPoint("TOP", ui.bar, "BOTTOM", 0, -6)
    end
    ui.browser:SetClampedToScreen(true)
end

local function RefreshFavoriteButtons()
    if not ui.favoriteButtons then
        return
    end
    ns.NormalizeFavorites()
    for i = 1, 4 do
        local button = ui.favoriteButtons[i]
        local token = LazyEmoteDB.favorites[i]
        local emote = ns.GetEmote(token)
        button.token = token
        button.label:SetText(emote and emote.name or token or "?")
        if ui.assignSlot == i then
            button.idleBg = { 0.18, 0.28, 0.16, 1 }
            button.idleBorder = GOLD_SOFT
        else
            button.idleBg = TEAL
            button.idleBorder = GOLD
        end
        ApplyBackdrop(button, button.idleBg, button.idleBorder, 1)
        button.tooltip = function(self)
            local info = ns.GetEmote(self.token)
            ShowEmoteTooltip(self, info, "Right-click to pick a different emote for this slot.")
        end
    end
    if ui.expandButton then
        ui.expandButton.label:SetText(LazyEmoteDB.expanded and "Hide" or "All")
    end
end

local function HideUnusedTiles(fromIndex)
    if not ui.tiles then
        return
    end
    for i = fromIndex, #ui.tiles do
        ui.tiles[i]:Hide()
    end
end

local function GetTile(index)
    ui.tiles = ui.tiles or {}
    if ui.tiles[index] then
        return ui.tiles[index]
    end

    local tile = CreateFrame("Button", nil, ui.content, "BackdropTemplate")
    tile:SetSize(TILE_WIDTH, TILE_HEIGHT)
    ApplyBackdrop(tile, NAVY_SOFT, { 0.22, 0.28, 0.34, 1 }, 1)
    tile:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    local name = MakeLabel(tile, "GameFontHighlightSmall", "LEFT")
    name:SetPoint("LEFT", 8, 0)
    name:SetPoint("RIGHT", -26, 0)
    tile.name = name

    local star = CreateFrame("Button", nil, tile)
    star:SetSize(20, 20)
    star:SetPoint("RIGHT", -4, 0)
    star:RegisterForClicks("LeftButtonUp")
    local starText = MakeLabel(star, "GameFontNormal", "CENTER")
    starText:SetPoint("CENTER")
    star.label = starText
    tile.star = star

    tile:SetScript("OnEnter", function(self)
        ApplyBackdrop(self, { 0.10, 0.18, 0.24, 1 }, GOLD_SOFT, 1)
        local extra = "Click the star to pin this emote to the compact bar."
        if ui.assignSlot then
            extra = "Click to assign this emote to favorite slot " .. ui.assignSlot .. "."
        end
        ShowEmoteTooltip(self, self.emote, extra)
    end)
    tile:SetScript("OnLeave", function(self)
        local starred = self.emote and ns.IsFavorite(self.emote.token)
        ApplyBackdrop(self, starred and { 0.12, 0.18, 0.12, 1 } or NAVY_SOFT, starred and GOLD or { 0.22, 0.28, 0.34, 1 }, 1)
        GameTooltip:Hide()
    end)
    tile:SetScript("OnClick", function(self)
        if not self.emote then
            return
        end
        if ui.assignSlot then
            ns.SetFavoriteSlot(ui.assignSlot, self.emote.token)
            ui.assignSlot = nil
            ns.RefreshUI()
            return
        end
        ns.FireEmote(self.emote.token)
    end)
    star:SetScript("OnClick", function(self)
        local parent = self:GetParent()
        if parent.emote then
            ns.ToggleFavorite(parent.emote.token)
        end
    end)
    star:SetScript("OnEnter", function(self)
        local parent = self:GetParent()
        ShowEmoteTooltip(self, parent.emote, "Click the star to add or remove this favorite.")
    end)
    star:SetScript("OnLeave", function()
        GameTooltip:Hide()
        local parent = star:GetParent()
        if parent:IsMouseOver() then
            return
        end
    end)

    ui.tiles[index] = tile
    return tile
end

function ns.RefreshBrowser()
    if not ui.browser or not ui.content then
        return
    end
    local query = ""
    if ui.search then
        query = ui.search:GetText() or ""
    end
    local category = LazyEmoteDB.category or "all"
    local emotes = ns.GetFilteredEmotes(category, query)
    ui.filtered = emotes

    if ui.countText then
        ui.countText:SetText(#emotes .. " emotes")
    end
    if ui.assignText then
        if ui.assignSlot then
            ui.assignText:SetText("Pick an emote for favorite slot " .. ui.assignSlot)
            ui.assignText:Show()
        else
            ui.assignText:Hide()
        end
    end

    for key, button in pairs(ui.tabs or {}) do
        if key == category then
            ApplyBackdrop(button, { 0.16, 0.28, 0.22, 1 }, GOLD_SOFT, 1)
        else
            ApplyBackdrop(button, TEAL, GOLD, 1)
        end
    end

    for i = 1, #emotes do
        local emote = emotes[i]
        local tile = GetTile(i)
        local col = (i - 1) % TILE_COLS
        local row = math.floor((i - 1) / TILE_COLS)
        tile:ClearAllPoints()
        tile:SetPoint("TOPLEFT", ui.content, "TOPLEFT", 4 + col * (TILE_WIDTH + TILE_GAP), -4 - row * (TILE_HEIGHT + 4))
        tile.emote = emote
        tile.name:SetText(emote.name)
        local starred = ns.IsFavorite(emote.token)
        tile.star.label:SetText(starred and "★" or "☆")
        if starred then
            tile.star.label:SetTextColor(GOLD_SOFT[1], GOLD_SOFT[2], GOLD_SOFT[3])
            tile.name:SetTextColor(GOLD_SOFT[1], GOLD_SOFT[2], GOLD_SOFT[3])
            ApplyBackdrop(tile, { 0.12, 0.18, 0.12, 1 }, GOLD, 1)
        else
            tile.star.label:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
            tile.name:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
            ApplyBackdrop(tile, NAVY_SOFT, { 0.22, 0.28, 0.34, 1 }, 1)
        end
        tile:Show()
    end
    HideUnusedTiles(#emotes + 1)

    local rows = math.max(1, math.ceil(#emotes / TILE_COLS))
    ui.content:SetHeight(math.max(ui.scroll:GetHeight() or 260, rows * (TILE_HEIGHT + 4) + 8))
    ui.content:SetWidth((ui.scroll:GetWidth() or 420))
end

function ns.RefreshUI()
    if not ui.bar then
        return
    end
    RefreshFavoriteButtons()
    if ui.browser and ui.browser:IsShown() then
        AnchorBrowser()
        ns.RefreshBrowser()
    end
end

function ns.ApplyLock()
    if not ui.bar then
        return
    end
    local unlocked = not LazyEmoteDB.locked
    ui.bar:SetMovable(unlocked)
    ui.bar:RegisterForDrag(unlocked and "LeftButton" or nil)
end

function ns.ShowBar()
    if not ui.bar then
        return
    end
    LazyEmoteDB.shown = true
    ui.bar:Show()
end

function ns.HideBar()
    if not ui.bar then
        return
    end
    LazyEmoteDB.shown = false
    LazyEmoteDB.expanded = false
    ui.bar:Hide()
    if ui.browser then
        ui.browser:Hide()
    end
end

function ns.ToggleBar()
    if LazyEmoteDB.shown then
        ns.HideBar()
    else
        ns.ShowBar()
    end
end

function ns.ShowBrowser()
    if not ui.browser then
        return
    end
    ns.ShowBar()
    LazyEmoteDB.expanded = true
    AnchorBrowser()
    ui.browser:Show()
    ns.RefreshBrowser()
    RefreshFavoriteButtons()
    if ui.search then
        ui.search:SetFocus()
    end
end

function ns.HideBrowser()
    if not ui.browser then
        return
    end
    LazyEmoteDB.expanded = false
    ui.assignSlot = nil
    ui.browser:Hide()
    if ui.search then
        ui.search:ClearFocus()
    end
    RefreshFavoriteButtons()
end

function ns.ToggleBrowser()
    if LazyEmoteDB.expanded and ui.browser and ui.browser:IsShown() then
        ns.HideBrowser()
    else
        ns.ShowBrowser()
    end
end

function ns.ResetUI()
    if not ui.bar then
        return
    end
    RestoreBarPosition()
    ns.ApplyLock()
    if ui.search then
        ui.search:SetText("")
    end
    ns.ShowBar()
    ns.HideBrowser()
    ns.RefreshUI()
end

function ns.CreateUI()
    if ui.bar then
        return
    end

    local bar = CreateFrame("Frame", "LazyEmoteBar", UIParent, "BackdropTemplate")
    bar:SetSize(BAR_WIDTH, BAR_HEIGHT)
    bar:SetFrameStrata("MEDIUM")
    bar:SetClampedToScreen(true)
    bar:SetMovable(true)
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    ApplyBackdrop(bar, NAVY, GOLD, 2)
    bar:SetScript("OnDragStart", function(self)
        if not LazyEmoteDB.locked then
            self:StartMoving()
        end
    end)
    bar:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SaveBarPosition()
        AnchorBrowser()
    end)
    ui.bar = bar
    RestoreBarPosition()

    local grip = MakeLabel(bar, "GameFontNormalSmall", "CENTER")
    grip:SetPoint("LEFT", 8, 0)
    grip:SetText("LE")
    grip:SetTextColor(GOLD_SOFT[1], GOLD_SOFT[2], GOLD_SOFT[3])

    ui.favoriteButtons = {}
    for i = 1, 4 do
        local button = MakeButton(bar, "Emote", 58, 26)
        button:SetPoint("LEFT", bar, "LEFT", 28 + (i - 1) * 60, 0)
        button:SetScript("OnClick", function(self, mouseButton)
            if mouseButton == "RightButton" then
                ui.assignSlot = i
                ns.ShowBrowser()
                ns.Print("Click an emote to assign favorite slot " .. i .. ".")
                return
            end
            ns.FireEmote(self.token)
        end)
        ui.favoriteButtons[i] = button
    end

    local expand = MakeButton(bar, "All", 36, 26)
    expand:SetPoint("RIGHT", bar, "RIGHT", -6, 0)
    expand.tooltip = function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("All emotes", GOLD_SOFT[1], GOLD_SOFT[2], GOLD_SOFT[3])
        GameTooltip:AddLine("Open or close the searchable emote browser.", 0.85, 0.88, 0.90, true)
        GameTooltip:AddLine("Drag the bar to move it. /le lock freezes the position.", 0.70, 0.74, 0.78, true)
        GameTooltip:Show()
    end
    expand:SetScript("OnClick", function()
        ns.ToggleBrowser()
    end)
    ui.expandButton = expand

    local browser = CreateFrame("Frame", "LazyEmoteBrowser", UIParent, "BackdropTemplate")
    browser:SetSize(BROWSER_WIDTH, BROWSER_HEIGHT)
    browser:SetFrameStrata("HIGH")
    browser:SetClampedToScreen(true)
    browser:EnableMouse(true)
    ApplyBackdrop(browser, NAVY, GOLD, 2)
    browser:Hide()
    ui.browser = browser

    local title = MakeLabel(browser, "GameFontNormal", "LEFT")
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetText("LazyEmote")
    title:SetTextColor(GOLD_SOFT[1], GOLD_SOFT[2], GOLD_SOFT[3])

    local countText = MakeLabel(browser, "GameFontHighlightSmall", "RIGHT")
    countText:SetPoint("TOPRIGHT", -36, -12)
    countText:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
    ui.countText = countText

    local close = MakeButton(browser, "X", 22, 20)
    close:SetPoint("TOPRIGHT", -8, -8)
    close:SetScript("OnClick", function()
        ns.HideBrowser()
    end)

    local search = CreateFrame("EditBox", "LazyEmoteSearchBox", browser, "BackdropTemplate")
    search:SetSize(BROWSER_WIDTH - 24, 24)
    search:SetPoint("TOPLEFT", 12, -34)
    search:SetAutoFocus(false)
    search:SetFontObject(GameFontHighlightSmall)
    search:SetTextInsets(8, 8, 0, 0)
    search:SetMaxLetters(40)
    ApplyBackdrop(search, { 0.03, 0.07, 0.11, 1 }, GOLD, 1)
    search:SetScript("OnTextChanged", function()
        ns.RefreshBrowser()
    end)
    search:SetScript("OnEscapePressed", function(self)
        if self:GetText() ~= "" then
            self:SetText("")
        else
            self:ClearFocus()
            ns.HideBrowser()
        end
    end)
    search:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
    end)
    ui.search = search

    local placeholder = MakeLabel(search, "GameFontDisableSmall", "LEFT")
    placeholder:SetPoint("LEFT", 8, 0)
    placeholder:SetText("Search emotes or slash commands")
    search:SetScript("OnEditFocusGained", function()
        placeholder:Hide()
    end)
    search:SetScript("OnEditFocusLost", function(self)
        if (self:GetText() or "") == "" then
            placeholder:Show()
        end
    end)
    search:HookScript("OnTextChanged", function(self)
        if (self:GetText() or "") == "" and not self:HasFocus() then
            placeholder:Show()
        else
            placeholder:Hide()
        end
    end)

    local assignText = MakeLabel(browser, "GameFontNormalSmall", "LEFT")
    assignText:SetPoint("TOPLEFT", 12, -60)
    assignText:SetTextColor(GOLD_SOFT[1], GOLD_SOFT[2], GOLD_SOFT[3])
    assignText:Hide()
    ui.assignText = assignText

    local tabBar = CreateFrame("Frame", nil, browser)
    tabBar:SetPoint("TOPLEFT", 10, -78)
    tabBar:SetPoint("TOPRIGHT", -10, -78)
    tabBar:SetHeight(46)
    ui.tabs = {}
    local tabX = 0
    local tabY = 0
    local rowLimit = BROWSER_WIDTH - 24
    for i = 1, #ns.CATEGORIES do
        local info = ns.CATEGORIES[i]
        local width = 70
        if info.key == "favorites" then
            width = 78
        elseif info.key == "fun" then
            width = 92
        elseif info.key == "attitude" then
            width = 74
        elseif info.key == "actions" then
            width = 98
        end
        if tabX > 0 and (tabX + width) > rowLimit then
            tabX = 0
            tabY = -24
        end
        local tab = MakeButton(tabBar, info.label, width, 20)
        tab:SetPoint("TOPLEFT", tabBar, "TOPLEFT", tabX, tabY)
        tab:SetScript("OnClick", function()
            LazyEmoteDB.category = info.key
            ns.RefreshBrowser()
        end)
        ui.tabs[info.key] = tab
        tabX = tabX + width + 4
    end

    local scroll = CreateFrame("ScrollFrame", "LazyEmoteScroll", browser, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 10, -128)
    scroll:SetPoint("BOTTOMRIGHT", -28, 12)
    ui.scroll = scroll

    local content = CreateFrame("Frame", "LazyEmoteScrollChild", scroll)
    content:SetSize(BROWSER_WIDTH - 42, 260)
    scroll:SetScrollChild(content)
    ui.content = content

    ns.ApplyLock()
    RefreshFavoriteButtons()
end
