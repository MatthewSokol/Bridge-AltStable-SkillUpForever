-- A waypoint for the character being played: Shortest Path Forever, TomTom or the client's own pin.
local ADDON_NAME, ns = ...

-- x and y are 0-1. True when one was set.
function ns.Waypoint(map, x, y, title)
    if ns.demo then ns.Print("Off in the tour: this sets a waypoint to " .. title .. ".") return false end
    if not (map and x and y) then ns.Print("No known spot for " .. title .. ".") return false end
    local path = ShortestPathForever and ShortestPathForever.API
    if path and type(path.Navigate) == "function" then
        local ok, done = pcall(path.Navigate, ADDON_NAME, map, x, y, title)
        if ok and done then ns.Log("basic", "Route set to " .. title .. ".") return true end
    end
    if TomTom and TomTom.AddWaypoint then
        local uid = TomTom:AddWaypoint(map, x, y, { title = title, from = ns.SHORT })
        -- One it already has keeps the arrow on the last one: point it here, if the player lets TomTom do that.
        local arrow = type(TomTom.profile) == "table" and TomTom.profile.arrow
        if uid and TomTom.SetCrazyArrow and arrow and arrow.autoqueue then TomTom:SetCrazyArrow(uid, arrow.arrival, title) end
    elseif C_Map.CanSetUserWaypointOnMap(map) then
        C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map, x, y))
        C_SuperTrack.SetSuperTrackedUserWaypoint(true)
    else
        ns.Print("The map can't take a waypoint there.")
        return false
    end
    ns.Print("Waypoint set for " .. title .. ".")
    return true
end
