-- Context for LagLens (optional; its API.md), so a hitch can be read after logoff: how often the tab redraws, and how
-- long the slowest save of the routes took. Without LagLens this file does nothing. No names go to it.
local ADDON, ns = ...
local LL = LagLens

if LL and LL.Provide then
    LL.Provide(ADDON, function()
        return {
            tabOpen = ns.Page.active and true or false,
            demo = ns.demo ~= nil,
            slowestSaveMs = math.floor(ns.SlowestSave() * 10 + 0.5) / 10,
            problems = #ns.problems,
        }
    end)
end
if LL and LL.Count then
    hooksecurefunc(ns.Page, "Refresh", function() if ns.Page.active then LL.Count(ADDON, "tab_redraw") end end)
end
