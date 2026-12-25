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
    favorites = { "WAVE", "DANCE", "CHEER", "KISS" },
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

function ns.NormalizeFavorites()
    local db = LazyEmoteDB
    db.favorites = db.favorites or {}
    local used = {}
    local cleaned = {}
    for i = 1, 4 do
        local token = db.favorites[i]
        if token and ns.GetEmote(token) and ns.IsTokenAvailable(token) and not used[token] then
            cleaned[i] = token
            used[token] = true
        end
    end
    local defaults = ns.DEFAULT_FAVORITES
    local fallbackIndex = 1
    for i = 1, 4 do
        if not cleaned[i] then
            while fallbackIndex <= #defaults and (used[defaults[fallbackIndex]] or not ns.IsTokenAvailable(defaults[fallbackIndex])) do
                fallbackIndex = fallbackIndex + 1
            end
            local token = defaults[fallbackIndex] or defaults[1]
            cleaned[i] = token
            used[token] = true
            fallbackIndex = fallbackIndex + 1
        end
    end
    db.favorites = cleaned
    if not db.replaceIndex or db.replaceIndex < 1 or db.replaceIndex > 4 then
        db.replaceIndex = 1
    end
end

function ns.FavoriteSlot(token)
    local favorites = LazyEmoteDB and LazyEmoteDB.favorites
    if not favorites then
        return nil
    end
    for i = 1, 4 do
        if favorites[i] == token then
            return i
        end
    end
    return nil
end

function ns.IsFavorite(token)
    return ns.FavoriteSlot(token) ~= nil
end

function ns.SetFavoriteSlot(slot, token)
    if not token or not ns.IsTokenAvailable(token) then
        return
    end
    ns.NormalizeFavorites()
    local current = ns.FavoriteSlot(token)
    if current and current ~= slot then
        LazyEmoteDB.favorites[current] = LazyEmoteDB.favorites[slot]
    end
    LazyEmoteDB.favorites[slot] = token
    ns.RefreshUI()
end

function ns.ToggleFavorite(token)
    if not token or not ns.IsTokenAvailable(token) then
        return
    end
    ns.NormalizeFavorites()
    local slot = ns.FavoriteSlot(token)
    if slot then
        local replacement
        for i = 1, #ns.DEFAULT_FAVORITES do
            local candidate = ns.DEFAULT_FAVORITES[i]
            if ns.IsTokenAvailable(candidate) and not ns.IsFavorite(candidate) then
                replacement = candidate
                break
            end
        end
        if not replacement then
            local available = ns.GetAvailableEmotes()
            for i = 1, #available do
                if not ns.IsFavorite(available[i].token) then
                    replacement = available[i].token
                    break
                end
            end
        end
        LazyEmoteDB.favorites[slot] = replacement or ns.DEFAULT_FAVORITES[slot]
        ns.Print(ns.GetEmote(token).name .. " removed from favorites.")
    else
        local empty
        for i = 1, 4 do
            if not LazyEmoteDB.favorites[i] then
                empty = i
                break
            end
        end
        -- Favorites always stay filled, so a new star cycles through slots 1-4.
        local target = empty or LazyEmoteDB.replaceIndex or 1
        local previous = LazyEmoteDB.favorites[target]
        LazyEmoteDB.favorites[target] = token
        LazyEmoteDB.replaceIndex = (target % 4) + 1
        local emote = ns.GetEmote(token)
        if previous and previous ~= token then
            ns.Print((emote and emote.name or token) .. " pinned to favorite slot " .. target .. ".")
        end
    end
    ns.RefreshUI()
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
    LazyEmoteDB.favorites = { "WAVE", "DANCE", "CHEER", "KISS" }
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
    end
end)

eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
