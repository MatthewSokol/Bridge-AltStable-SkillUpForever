-- The hover text of a profession's rank in AltStable's window (Skills, and any profession column on Account Summary):
-- the next step of that character's route, or how many recipes a trainer teaches it now.
local _, ns = ...

-- The line for one character and profession, or nil.
function ns.NextLine(guid, line)
    local p = ns.Profession(guid, line)
    if not p then return nil end
    local plan, live, at = ns.Plan(guid, line)
    local first = plan and ns.StepsLeft(plan, p.rank)[1]
    if first then
        local s = first.step
        return "|cff99ccffSkillUp:|r " .. (s.text or "?") .. (s.detail and " (" .. s.detail .. ")" or ""),
            not live and "|cff999999Route from " .. ns.Ago(at) .. ", made at " .. plan.rank .. "|r" or nil
    end
    local train = ns.Trainable(guid, p)
    if train and #train > 0 then
        return ("|cff99ccffSkillUp:|r a trainer teaches it %d recipe%s now"):format(#train, #train == 1 and "" or "s")
    end
end

-- Runs on every hover, while AltStable fills cdLines only when it draws the row: always from its own lines, kept at
-- the draw, so nothing piles up.
local function OnHover(tip)
    if not tip.suLine then return end
    local ok, text, note = pcall(ns.NextLine, tip.suGuid, tip.suLine)
    if not ok then return ns.Log("verbose", "Profession tooltip: " .. tostring(text)) end
    local lines = {}
    for i, l in ipairs(tip.suOwn or {}) do lines[i] = l end
    lines[#lines + 1], lines[#lines + 2] = text, text and note
    tip.cdLines = #lines > 0 and lines or nil
end

local function MarkRow(row, char, _, columns)
    for i, col in ipairs(columns or {}) do
        local tip = col.type == "profSkill" and row.cellTips and row.cellTips[i]
        if tip then
            -- Another add-on's profession column says whose profession it is through profOf.
            local name = col.label
            if type(col.profOf) == "function" then name = col.profOf(char) end
            tip.suLine, tip.suGuid, tip.suOwn = name and ns.LineOf(name), char.guid, tip.cdLines
            if not tip.suHooked then
                tip.suHooked = true
                local before = tip.refresh
                tip.refresh = function(t) if before then before(t) end OnHover(t) end
            end
        end
    end
end

ns.installers[#ns.installers + 1] = function()
    if type(AltStable.RenderRow) ~= "function" then
        return ns.Problem("AltStable's rows have changed: no next step on the profession tooltips.")
    end
    hooksecurefunc(AltStable, "RenderRow", MarkRow)
end
