-- Screenshot mode for the tour (dev only: the TOC loads this file in a #@do-not-package@ block, and the
-- release zip leaves it out). /assu demo shots hides the DEMO label and the tour panel; step with
-- /assu demo next, back or a step's name (route, alt, shopping). AltStable hides the chat while it's open, so
-- /assu demo shots route goes straight to that shot; Escape closes it, then type the next one.
local _, ns = ...

function ns.DemoShots(n)
    if n then
        ns.DemoGo(n)
        if not ns.demo then return end
        ns.demo.shots = true
        return ns.DemoShow()
    end
    if not ns.demo then ns.DemoGo(1) end
    if not ns.demo then return end
    ns.demo.shots = not ns.demo.shots
    ns.DemoShow()
    ns.Print("Screenshot mode " .. (ns.demo.shots and "on: no DEMO label, no panel. Step with /assu demo next." or "off."))
end
