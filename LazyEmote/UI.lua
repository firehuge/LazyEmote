local _, ns = ...

local NAVY = { 0.043, 0.102, 0.169, 0.96 }
local NAVY_SOFT = { 0.06, 0.13, 0.20, 0.96 }
local GOLD = { 0.78, 0.62, 0.28, 1 }
local GOLD_SOFT = { 0.93, 0.82, 0.55, 1 }
local TEAL = { 0.10, 0.22, 0.28, 0.96 }
local TEXT = { 0.86, 0.89, 0.92 }
local MUTED = { 0.62, 0.68, 0.74 }

local BAR_WIDTH = 452 -- matches LazyChatBar (452x40) by default
local GRIP_WIDTH = 22
local ALL_WIDTH = 30
local BAR_GAP = 2
local BAR_EDGE = 4
local BAR_HEIGHT = 40
local BROWSER_WIDTH = 528
local BROWSER_HEIGHT = 420
local TILE_WIDTH = 158
local TILE_HEIGHT = 28
local TILE_COLS = 3
local TILE_GAP = 6

local ui = {}
ns.ui = ui
local AnchorBrowser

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
    -- Save relative to UIParent's bottom-left so the bar stays exactly where it was dropped.
    local left, bottom = ui.bar:GetLeft(), ui.bar:GetBottom()
    if left and bottom then
        local s = ui.bar:GetEffectiveScale() or 1
        local us = UIParent:GetEffectiveScale() or 1
        LazyEmoteDB.point = { "BOTTOMLEFT", nil, "BOTTOMLEFT", left * s / us, bottom * s / us }
        return
    end
    local point, _, relPoint, x, y = ui.bar:GetPoint(1)
    LazyEmoteDB.point = { point, nil, relPoint, x, y }
end

local function GetLazyChatBar()
    local lc = _G.LazyChatBar
    if lc and lc.GetWidth then
        return lc
    end
    return nil
end

local function RestoreBarPosition()
    local bar = ui.bar
    local db = LazyEmoteDB
    bar:ClearAllPoints()
    if db.snapToLazyChat then
        local lc = GetLazyChatBar()
        if lc then
            bar:SetPoint("BOTTOMLEFT", lc, "TOPLEFT", 0, 2)
            return
        end
        if ChatFrame1Tab then
            bar:SetPoint("BOTTOMLEFT", ChatFrame1Tab, "TOPLEFT", 0, 4)
            return
        end
    end
    local point = db.point
    if point and point[1] then
        bar:SetPoint(point[1], UIParent, point[3] or point[1], point[4] or 0, point[5] or -180)
    else
        bar:SetPoint("CENTER", UIParent, "CENTER", 0, -180)
    end
end

local LayoutBar

local function HookLazyChatBar()
    local lc = GetLazyChatBar()
    if not lc or ui.lazyChatHooked or not lc.HookScript then
        return
    end
    ui.lazyChatHooked = true
    local function Refresh()
        if ui.bar and LazyEmoteDB then
            pcall(LayoutBar)
        end
    end
    pcall(lc.HookScript, lc, "OnSizeChanged", Refresh)
    pcall(lc.HookScript, lc, "OnDragStop", Refresh)
    pcall(lc.HookScript, lc, "OnShow", Refresh)
    pcall(lc.HookScript, lc, "OnHide", Refresh)
end

-- Width: match LazyChatBar when it is shown, otherwise 452. Then lay out grip + 10 slots + All.
LayoutBar = function()
    local bar = ui.bar
    if not bar then
        return
    end
    HookLazyChatBar()
    local width = BAR_WIDTH
    local lc = GetLazyChatBar()
    if lc and lc.IsShown and lc:IsShown() then
        local lcWidth = lc:GetWidth()
        if lcWidth and lcWidth > 100 then
            width = math.max(452, math.floor(lcWidth + 0.5))
        end
    end
    bar:SetSize(width, BAR_HEIGHT)

    local n = ns.MAX_FAVORITES or 10
    local left = BAR_EDGE + GRIP_WIDTH + BAR_GAP
    local right = BAR_EDGE + ALL_WIDTH + BAR_GAP
    local avail = width - left - right - (n - 1) * BAR_GAP
    local bw = math.floor(avail / n)
    local extra = avail - bw * n
    local x = left
    for i = 1, n do
        local button = ui.favoriteButtons and ui.favoriteButtons[i]
        if button then
            local w = bw + ((i <= extra) and 1 or 0)
            button:SetSize(w, 26)
            button:ClearAllPoints()
            button:SetPoint("LEFT", bar, "LEFT", x, 0)
            button:SetFrameLevel(bar:GetFrameLevel() + 2)
            if button.label then
                button.label:ClearAllPoints()
                button.label:SetPoint("LEFT", button, "LEFT", 2, 0)
                button.label:SetPoint("RIGHT", button, "RIGHT", -2, 0)
            end
            x = x + w + BAR_GAP
        end
    end
    if ui.expandButton then
        ui.expandButton:SetSize(ALL_WIDTH, 26)
        ui.expandButton:ClearAllPoints()
        ui.expandButton:SetPoint("RIGHT", bar, "RIGHT", -BAR_EDGE, 0)
        ui.expandButton:SetFrameLevel(bar:GetFrameLevel() + 2)
    end
    RestoreBarPosition()
    if ui.browser and ui.browser:IsShown() then
        AnchorBrowser()
    end
end
ns.LayoutBar = function()
    LayoutBar()
end

function ns.SnapToLazyChat()
    LazyEmoteDB.snapToLazyChat = true
    LayoutBar()
    if GetLazyChatBar() then
        ns.Print("Snapped right above the LazyChat bar.")
    elseif ChatFrame1Tab then
        ns.Print("LazyChat bar not found; snapped above the General and Combat Log tabs.")
    end
end

local function MakeButton(parent, text, width, height)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetSize(width or 90, height or 22)
    ApplyBackdrop(button, TEAL, GOLD, 1)
    local label = MakeLabel(button, "GameFontHighlightSmall", "CENTER")
    label:SetPoint("LEFT", button, "LEFT", 2, 0)
    label:SetPoint("RIGHT", button, "RIGHT", -2, 0)
    if label.SetWordWrap then label:SetWordWrap(false) end
    if label.SetNonSpaceWrap then label:SetNonSpaceWrap(false) end
    if label.SetMaxLines then label:SetMaxLines(1) end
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

AnchorBrowser = function()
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
    for i = 1, (ns.MAX_FAVORITES or 10) do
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
        button.slot = i
        button.tooltip = function(self)
            local info = ns.GetEmote(self.token)
            local slash = info and info.slash or ("/" .. string.lower(tostring(self.token)))
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("Slot " .. self.slot .. ": " .. ((info and info.name) or tostring(self.token)) .. " (" .. slash .. ")", GOLD_SOFT[1], GOLD_SOFT[2], GOLD_SOFT[3])
            GameTooltip:AddLine("Left-click to fire this emote.", 0.85, 0.88, 0.90, true)
            GameTooltip:AddLine("Right-click to pick a new emote for this slot.", 0.70, 0.74, 0.78, true)
            GameTooltip:Show()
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
    name:SetPoint("RIGHT", -34, 0)
    if name.SetWordWrap then name:SetWordWrap(false) end
    tile.name = name

    tile:SetScript("OnEnter", function(self)
        ApplyBackdrop(self, { 0.10, 0.18, 0.24, 1 }, GOLD_SOFT, 1)
        local extra = "Type 1-10 in the box on the right to pin this emote to that bar slot."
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
    -- Numbered slot box (1-10) on the right side of the tile.
    local slotBox = CreateFrame("EditBox", nil, tile, "BackdropTemplate")
    slotBox:SetSize(26, 20)
    slotBox:SetPoint("RIGHT", -4, 0)
    slotBox:SetAutoFocus(false)
    slotBox:SetFontObject(GameFontHighlightSmall)
    slotBox:SetJustifyH("CENTER")
    slotBox:SetMaxLetters(2)
    if slotBox.SetNumeric then slotBox:SetNumeric(true) end
    slotBox:SetTextInsets(1, 1, 0, 0)
    ApplyBackdrop(slotBox, { 0.02, 0.05, 0.08, 1 }, { 0.22, 0.28, 0.34, 1 }, 1)
    tile.slotBox = slotBox

    local placeholder = MakeLabel(slotBox, "GameFontDisableSmall", "CENTER")
    placeholder:SetPoint("CENTER")
    placeholder:SetText("#")
    placeholder:SetTextColor(0.40, 0.45, 0.50)
    slotBox.placeholder = placeholder

    local function CommitSlotBox(self)
        if self.committing then
            return
        end
        self.committing = true
        local parent = self:GetParent()
        local emote = parent.emote
        local text = strtrim(self:GetText() or "")
        self:ClearFocus()
        self:HighlightText(0, 0)
        if emote then
            if text == "" then
                ns.AssignSlotFromBox(emote.token, nil)
            else
                ns.AssignSlotFromBox(emote.token, tonumber(text))
            end
        end
        self.committing = false
    end

    slotBox:SetScript("OnEnterPressed", CommitSlotBox)
    slotBox:SetScript("OnEditFocusLost", function(self)
        if self.escape then
            self.escape = false
            return
        end
        CommitSlotBox(self)
    end)
    slotBox:SetScript("OnEscapePressed", function(self)
        self.escape = true
        self:ClearFocus()
        ns.RefreshBrowser()
    end)
    slotBox:SetScript("OnEditFocusGained", function(self)
        self.escape = false
        self:HighlightText()
        placeholder:Hide()
    end)
    slotBox:SetScript("OnMouseUp", function(self)
        self:SetFocus()
        self:HighlightText()
    end)
    slotBox:SetScript("OnEnter", function(self)
        local parent = self:GetParent()
        local slot = parent.emote and ns.FavoriteSlot(parent.emote.token)
        local extra = slot and ("Currently in slot " .. slot .. ". Type 1-10 to move it, or clear the box to unpin.")
            or "Type 1-10 and press Enter to pin this emote to that bar slot."
        ShowEmoteTooltip(self, parent.emote, extra)
    end)
    slotBox:SetScript("OnLeave", function()
        GameTooltip:Hide()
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
            if ui.hintText then ui.hintText:Hide() end
        else
            ui.assignText:Hide()
            if ui.hintText then ui.hintText:Show() end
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
        local slot = ns.FavoriteSlot(emote.token)
        local box = tile.slotBox
        if not box:HasFocus() then
            box:SetText(slot and tostring(slot) or "")
        end
        if slot then
            box:SetTextColor(GOLD_SOFT[1], GOLD_SOFT[2], GOLD_SOFT[3])
            ApplyBackdrop(box, { 0.02, 0.05, 0.08, 1 }, GOLD, 1)
            box.placeholder:Hide()
            tile.name:SetTextColor(GOLD_SOFT[1], GOLD_SOFT[2], GOLD_SOFT[3])
            ApplyBackdrop(tile, { 0.12, 0.18, 0.12, 1 }, GOLD, 1)
        else
            ApplyBackdrop(box, { 0.02, 0.05, 0.08, 1 }, { 0.22, 0.28, 0.34, 1 }, 1)
            if box:HasFocus() then box.placeholder:Hide() else box.placeholder:Show() end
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
    LayoutBar()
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
    -- Never pass nil: WoW 12.x rejects RegisterForDrag(nil). No arguments clears dragging.
    if unlocked then
        ui.bar:RegisterForDrag("LeftButton")
    else
        ui.bar:RegisterForDrag()
    end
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
    ns.ApplyLock()
    LayoutBar()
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
            -- Dragging detaches from LazyChat.
            if LazyEmoteDB.snapToLazyChat then
                LazyEmoteDB.snapToLazyChat = false
                local left, bottom = self:GetLeft(), self:GetBottom()
                self:ClearAllPoints()
                if left and bottom then
                    local s = self:GetEffectiveScale() or 1
                    local us = UIParent:GetEffectiveScale() or 1
                    self:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left * s / us, bottom * s / us)
                end
            end
            self:StartMoving()
            self.isMoving = true
        end
    end)
    bar:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        self.isMoving = false
        if not LazyEmoteDB.snapToLazyChat then
            SaveBarPosition()
        end
        AnchorBrowser()
    end)
    ui.bar = bar

    local grip = MakeLabel(bar, "GameFontNormalSmall", "CENTER")
    grip:SetPoint("LEFT", 8, 0)
    grip:SetText("LE")
    grip:SetTextColor(GOLD_SOFT[1], GOLD_SOFT[2], GOLD_SOFT[3])

    ui.favoriteButtons = {}
    for i = 1, (ns.MAX_FAVORITES or 10) do
        local button = MakeButton(bar, "Emote", 36, 26)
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

    local expand = MakeButton(bar, "All", ALL_WIDTH, 26)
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

    local hintText = MakeLabel(browser, "GameFontHighlightSmall", "LEFT")
    hintText:SetPoint("TOPLEFT", 12, -60)
    hintText:SetText("Type 1-10 in a box to pin to that bar slot.")
    hintText:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
    ui.hintText = hintText

    local snapButton = MakeButton(browser, "Snap to LC", 78, 18)
    snapButton:SetPoint("TOPRIGHT", -36, -9)
    snapButton:SetScript("OnClick", function()
        ns.SnapToLazyChat()
    end)
    snapButton.tooltip = function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Snap to LC", GOLD_SOFT[1], GOLD_SOFT[2], GOLD_SOFT[3])
        GameTooltip:AddLine("Snap this bar right above the LazyChat bar. Same as /le snap.", 0.85, 0.88, 0.90, true)
        GameTooltip:Show()
    end
    ui.snapButton = snapButton
    countText:ClearAllPoints()
    countText:SetPoint("RIGHT", snapButton, "LEFT", -8, 0)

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
    LayoutBar()
end
