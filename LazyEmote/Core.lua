local ADDON_NAME, ns = ...

LazyEmote = ns
ns.ADDON_NAME = ADDON_NAME

local eventFrame = CreateFrame("Frame")
ns.eventFrame = eventFrame

ns.DEFAULTS = {
    shown = true,
    locked = false,
    expanded = false,
    minimap = true,
    minimapAngle = 250,
    favorites = { "WAVE", "DANCE", "CHEER", "KISS", "HELLO", "BOW", "LAUGH", "CLAP", "THANK", "SALUTE" },
    snapToLazyChat = true,
    point = { "CENTER", nil, "CENTER", 0, -180 },
    replaceIndex = 1,
    category = "all",
}

function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffc9a227LazyEmote|r: " .. tostring(msg))
end

function ns.CopyDefaults(dst, src)
    for key, value in pairs(src) do
        if dst[key] == nil then
            if type(value) == "table" then
                dst[key] = {}
                ns.CopyDefaults(dst[key], value)
            else
                dst[key] = value
            end
        elseif type(value) == "table" and type(dst[key]) == "table" then
            ns.CopyDefaults(dst[key], value)
        end
    end
end

function ns.CollectClientTokens()
    local tokens = {}
    local found = 0
    for i = 1, 600 do
        local token = _G["EMOTE" .. i .. "_TOKEN"]
        if type(token) == "string" and token ~= "" and token ~= "UNUSED" then
            tokens[token] = true
            found = found + 1
        end
    end
    ns.clientTokens = tokens
    ns.clientTokenCount = found
    return tokens
end

function ns.IsTokenAvailable(token)
    if not token then
        return false
    end
    if ns.clientTokenCount and ns.clientTokenCount > 0 then
        return ns.clientTokens[token] == true
    end
    local emote = ns.EMOTE_BY_TOKEN[token]
    return emote ~= nil and not emote.later
end

function ns.GetEmote(token)
    return ns.EMOTE_BY_TOKEN[token]
end

function ns.GetAvailableEmotes()
    local list = {}
    for i = 1, #ns.EMOTES do
        local emote = ns.EMOTES[i]
        if ns.IsTokenAvailable(emote.token) then
            list[#list + 1] = emote
        end
    end
    return list
end

ns.MAX_FAVORITES = 10

function ns.NormalizeFavorites()
    local db = LazyEmoteDB
    local maxSlots = ns.MAX_FAVORITES
    db.favorites = db.favorites or {}
    local used = {}
    local cleaned = {}
    for i = 1, maxSlots do
        local token = db.favorites[i]
        if token and ns.GetEmote(token) and ns.IsTokenAvailable(token) and not used[token] then
            cleaned[i] = token
            used[token] = true
        end
    end
    local defaults = ns.DEFAULT_FAVORITES
    for i = 1, maxSlots do
        if not cleaned[i] then
            local pick
            -- Prefer this slot's own default, then any unused default, then any unused emote.
            local own = defaults[i]
            if own and not used[own] and ns.IsTokenAvailable(own) then
                pick = own
            end
            if not pick then
                for j = 1, #defaults do
                    if not used[defaults[j]] and ns.IsTokenAvailable(defaults[j]) then
                        pick = defaults[j]
                        break
                    end
                end
            end
            if not pick then
                local available = ns.GetAvailableEmotes()
                for j = 1, #available do
                    if not used[available[j].token] then
                        pick = available[j].token
                        break
                    end
                end
            end
            pick = pick or own or defaults[1]
            cleaned[i] = pick
            used[pick] = true
        end
    end
    for i = maxSlots + 1, #db.favorites do
        cleaned[i] = nil
    end
    db.favorites = cleaned
    if not db.replaceIndex or db.replaceIndex < 1 or db.replaceIndex > maxSlots then
        db.replaceIndex = 1
    end
end

function ns.FavoriteSlot(token)
    local favorites = LazyEmoteDB and LazyEmoteDB.favorites
    if not favorites or not token then
        return nil
    end
    for i = 1, ns.MAX_FAVORITES do
        if favorites[i] == token then
            return i
        end
    end
    return nil
end

function ns.IsFavorite(token)
    return ns.FavoriteSlot(token) ~= nil
end

local function EmoteName(token)
    local emote = token and ns.GetEmote(token)
    return (emote and emote.name) or tostring(token)
end

local function FindReplacement(slot, excludeToken)
    local defaults = ns.DEFAULT_FAVORITES
    local own = defaults[slot]
    if own and own ~= excludeToken and ns.IsTokenAvailable(own) and not ns.IsFavorite(own) then
        return own
    end
    for j = 1, #defaults do
        local candidate = defaults[j]
        if candidate ~= excludeToken and ns.IsTokenAvailable(candidate) and not ns.IsFavorite(candidate) then
            return candidate
        end
    end
    local available = ns.GetAvailableEmotes()
    for j = 1, #available do
        local candidate = available[j].token
        if candidate ~= excludeToken and not ns.IsFavorite(candidate) then
            return candidate
        end
    end
    return own or defaults[1]
end

-- Put token into slot (1-10). If token already sits in another slot, the two slots swap.
function ns.SetFavoriteSlot(slot, token)
    slot = tonumber(slot)
    if not slot or slot < 1 or slot > ns.MAX_FAVORITES or slot ~= math.floor(slot) then
        return false
    end
    if not token or not ns.IsTokenAvailable(token) then
        return false
    end
    ns.NormalizeFavorites()
    local favorites = LazyEmoteDB.favorites
    local current = ns.FavoriteSlot(token)
    if current == slot then
        ns.RefreshUI()
        return true
    end
    local displaced = favorites[slot]
    if current then
        favorites[current] = displaced
    end
    favorites[slot] = token
    ns.RefreshUI()
    return true
end

-- Remove token from the bar; its slot is refilled with an unused default/available emote.
function ns.ClearFavorite(token)
    ns.NormalizeFavorites()
    local slot = ns.FavoriteSlot(token)
    if not slot then
        return false
    end
    LazyEmoteDB.favorites[slot] = nil
    local replacement = FindReplacement(slot, token)
    LazyEmoteDB.favorites[slot] = replacement
    ns.Print(EmoteName(token) .. " unpinned from slot " .. slot .. "; slot " .. slot .. " now " .. EmoteName(replacement) .. ".")
    ns.RefreshUI()
    return true
end

-- Called from the numbered slot box on a browser tile.
-- slotNumber 1-10 assigns; nil/empty clears.
function ns.AssignSlotFromBox(token, slotNumber)
    if not token then
        return
    end
    if slotNumber == nil then
        if ns.FavoriteSlot(token) then
            ns.ClearFavorite(token)
        else
            ns.RefreshUI()
        end
        return
    end
    slotNumber = tonumber(slotNumber)
    if not slotNumber or slotNumber < 1 or slotNumber > ns.MAX_FAVORITES or slotNumber ~= math.floor(slotNumber) then
        ns.Print("Type a slot number from 1 to " .. ns.MAX_FAVORITES .. ".")
        ns.RefreshUI()
        return
    end
    local before = ns.FavoriteSlot(token)
    if before == slotNumber then
        ns.RefreshUI()
        return
    end
    ns.SetFavoriteSlot(slotNumber, token)
    ns.Print(EmoteName(token) .. " pinned to slot " .. slotNumber .. ".")
end

function ns.ToggleFavorite(token)
    if not token or not ns.IsTokenAvailable(token) then
        return
    end
    if ns.FavoriteSlot(token) then
        ns.ClearFavorite(token)
        return
    end
    ns.NormalizeFavorites()
    local target = LazyEmoteDB.replaceIndex or 1
    ns.SetFavoriteSlot(target, token)
    LazyEmoteDB.replaceIndex = (target % ns.MAX_FAVORITES) + 1
    ns.Print(EmoteName(token) .. " pinned to favorite slot " .. target .. ".")
end

function ns.FireEmote(token)
    if not token or token == "" then
        return
    end
    if not ns.IsTokenAvailable(token) then
        ns.Print("Emote " .. tostring(token) .. " is not available on this client.")
        return
    end
    if type(DoEmote) == "function" then
        DoEmote(token)
        return
    end
    if C_ChatInfo and type(C_ChatInfo.PerformEmote) == "function" then
        C_ChatInfo.PerformEmote(token)
        return
    end
    ns.Print("This client does not expose DoEmote.")
end

function ns.MatchesSearch(emote, query)
    if not query or query == "" then
        return true
    end
    query = string.lower(query)
    local haystack = string.lower((emote.name or "") .. " " .. (emote.slash or "") .. " " .. (emote.token or "") .. " " .. (emote.alias or ""))
    return string.find(haystack, query, 1, true) ~= nil
end

function ns.GetFilteredEmotes(category, query)
    local list = {}
    local available = ns.GetAvailableEmotes()
    for i = 1, #available do
        local emote = available[i]
        local categoryOk = true
        if category == "favorites" then
            categoryOk = ns.IsFavorite(emote.token)
        elseif category and category ~= "all" then
            categoryOk = emote.category == category
        end
        if categoryOk and ns.MatchesSearch(emote, query) then
            list[#list + 1] = emote
        end
    end
    return list
end

function ns.ResetDB()
    LazyEmoteDB.shown = true
    LazyEmoteDB.locked = false
    LazyEmoteDB.expanded = false
    LazyEmoteDB.favorites = { "WAVE", "DANCE", "CHEER", "KISS", "HELLO", "BOW", "LAUGH", "CLAP", "THANK", "SALUTE" }
    LazyEmoteDB.snapToLazyChat = true
    LazyEmoteDB.point = { "CENTER", nil, "CENTER", 0, -180 }
    LazyEmoteDB.replaceIndex = 1
    LazyEmoteDB.category = "all"
    ns.NormalizeFavorites()
    ns.ResetUI()
    ns.Print("Position, lock, and favorites reset.")
end

local function OnAddonLoaded(name)
    if name ~= ADDON_NAME then
        return
    end
    LazyEmoteDB = LazyEmoteDB or {}
    ns.CopyDefaults(LazyEmoteDB, ns.DEFAULTS)
    -- 0.2.2: expand to 10 favorite slots (keeping saved slots 1-4) and snap above LazyChat once.
    if not LazyEmoteDB.migratedV022 then
        LazyEmoteDB.snapToLazyChat = true
        LazyEmoteDB.migratedV022 = true
    end
    ns.CollectClientTokens()
    ns.NormalizeFavorites()
    ns.CreateUI()
    ns.RegisterSlash()
    if ns.UpdateMinimap then
        ns.UpdateMinimap()
    end
    ns.ApplyLock()
    if LazyEmoteDB.shown then
        ns.ShowBar()
    else
        ns.HideBar()
    end
    if LazyEmoteDB.expanded then
        ns.ShowBrowser()
    else
        ns.HideBrowser()
    end
    ns.RefreshUI()
end

local function OnLogin()
    if not LazyEmoteDB then
        return
    end
    ns.CollectClientTokens()
    ns.NormalizeFavorites()
    ns.RefreshUI()
    ns.Print("Ready. Click a favorite to emote, or type /le for the full list.")
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        OnAddonLoaded(...)
    elseif event == "PLAYER_LOGIN" then
        OnLogin()
    elseif event == "PLAYER_ENTERING_WORLD" then
        if LazyEmoteDB and ns.LayoutBar then
            pcall(ns.LayoutBar)
        end
    end
end)

eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
