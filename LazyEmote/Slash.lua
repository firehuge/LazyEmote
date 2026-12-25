local _, ns = ...

local function PrintHelp()
    ns.Print("Commands:")
    ns.Print("/le  /lazyemote  /emotes  — show the emote bar and toggle the full list")
    ns.Print("/le show | hide | toggle  — show, hide, or toggle the compact bar")
    ns.Print("/le lock | unlock  — freeze or free dragging")
    ns.Print("/le minimap  — show or hide the minimap button")
    ns.Print("/le minimap reset  — restore the default minimap rim position")
    ns.Print("/le snap  — snap the bar right above the LazyChat bar")
    ns.Print("/le reset  — reset position, lock, and the 10 favorite slots")
    ns.Print("/le help  — show this help")
    ns.Print("Left-click a favorite to fire it. Right-click a favorite to assign a new emote.")
end

local function HandleSlash(msg)
    msg = string.lower(strtrim(msg or ""))
    if msg == "" then
        ns.ShowBar()
        ns.ToggleBrowser()
    elseif msg == "show" or msg == "on" then
        ns.ShowBar()
        ns.ShowBrowser()
    elseif msg == "hide" or msg == "off" then
        ns.HideBar()
    elseif msg == "toggle" then
        ns.ToggleBar()
    elseif msg == "lock" then
        LazyEmoteDB.locked = true
        ns.ApplyLock()
        ns.Print("Bar locked.")
    elseif msg == "unlock" then
        LazyEmoteDB.locked = false
        ns.ApplyLock()
        ns.Print("Bar unlocked.")
    elseif msg == "minimap" or string.match(msg, "^minimap%s") then
        ns.HandleMinimapCommand(string.match(msg, "^minimap%s+(.+)$") or "")
    elseif msg == "snap" then
        ns.SnapToLazyChat()
    elseif msg == "reset" then
        ns.ResetDB()
    elseif msg == "help" then
        PrintHelp()
    else
        PrintHelp()
    end
end

function ns.RegisterSlash()
    SLASH_LAZYEMOTE1 = "/le"
    SLASH_LAZYEMOTE2 = "/lazyemote"
    SLASH_LAZYEMOTE3 = "/emotes"
    SlashCmdList.LAZYEMOTE = HandleSlash
end
