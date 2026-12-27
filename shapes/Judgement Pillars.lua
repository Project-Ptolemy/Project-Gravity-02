-- Columns hang over every player, slam down in turn, then rise again.
local M = { ServerWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Judgement Pillars"
local TAU, PHI, PSI = math.pi * 2, 0.6180339887498949, 0.7548776662466927
local floor, sin, cos, sqrt, clamp = math.floor, math.sin, math.cos, math.sqrt, math.clamp
local function fract(s) return s - floor(s) end
local function smooth(s) s = clamp(s, 0, 1); return s * s * (3 - 2 * s) end

function M.px(t, c, x6, x9)
    x6.pre = x6.pre or {}
    local st = x6.pre[NAME]
    if not st then
        st = { phase = 0, t = t }
        x6.pre[NAME] = st
    end
    local phase = st.phase + (t - st.t) * (c.k13 or 9) * x9.c2
    if phase == phase and math.abs(phase) < math.huge then st.phase = phase end
    st.t = t
end

-- x6.crowd is the engine's list of players in reach. Slots are dealt to them in
-- turn, so every player keeps an even share however many parts are held.
local function crowd_of(x6, cen)
    local crowd = x6.crowd
    if crowd and crowd.n and crowd.n > 0 then return crowd end
    return { cen, n = 1, center = cen, radius = 0, path = { 1 } }
end

function M.f2(p, cen, d, t, c, x1, x6, x9)
    local slot = d.slot or d.id or 1
    local crowd = crowd_of(x6, cen)
    local st = x6.pre and x6.pre[NAME] or { phase = 0 }
    local phase = st.phase
    local j = (slot - 1) % crowd.n
    local base = crowd[j + 1]
    local i = floor((slot - 1) / crowd.n) + 1
    local u, v, w = fract(i * PHI), fract(i * PSI), fract(i * 0.5698402909980532)
    local radius = clamp(c.k11 or 12, 3, 60)
    local length = clamp(c.k12 or 130, 20, 400)
    local sky = clamp(c.k14 or 240, 40, 600)
    local stagger = clamp(c.k15 or 100, 0, 100) / 100
    local q = fract(phase * 0.26 + j * PHI * stagger)
    local lift
    if q < 0.3 then lift = 1
    elseif q < 0.42 then lift = 1 - smooth((q - 0.3) / 0.12)
    elseif q < 0.6 then lift = 0
    else lift = smooth((q - 0.6) / 0.4) end
    local around = v * TAU + phase * 0.6 + w * clamp(c.k16 or 3, -12, 12)
    -- Parts sit in the skin and four inner flutes, so the column reads as solid.
    local r = radius * (u < 0.75 and 1 or sqrt(u))
    local target = base + Vector3.new(cos(around) * r, w * length + lift * sky - 3, sin(around) * r)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Pillar Radius", Min = 3, Max = 60, Key = "k11", Default = 12 },
    { Type = "Slider", Name = "Pillar Length", Min = 20, Max = 400, Key = "k12", Default = 130 },
    { Type = "Slider", Name = "Strike Speed", Min = 0, Max = 40, Key = "k13", Default = 9, ExactMax = true },
    { Type = "Slider", Name = "Sky Height", Min = 40, Max = 600, Key = "k14", Default = 240 },
    { Type = "Slider", Name = "Stagger %", Min = 0, Max = 100, Key = "k15", Default = 100 },
    { Type = "Slider", Name = "Twist", Min = -12, Max = 12, Key = "k16", Default = 3 },
}

return M
