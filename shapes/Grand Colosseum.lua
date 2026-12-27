-- A tiered arena rises around the whole crowd and slowly tightens.
local M = { ServerWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Grand Colosseum"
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
    local phase = st.phase + (t - st.t) * (c.k13 or 8) * x9.c2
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
    local i = slot
    local u, v, w = fract(i * PHI), fract(i * PSI), fract(i * 0.5698402909980532)
    local tiers = clamp(floor(c.k14 or 3), 1, 6)
    local arches = clamp(floor(c.k15 or 20), 6, 48)
    local rise = clamp(c.k12 or 34, 8, 120)
    local radius = math.max(clamp(c.k11 or 120, 30, 500), crowd.radius + clamp(c.k17 or 45, 0, 300))
    radius = radius * (1 - clamp(c.k16 or 15, 0, 60) / 100 * (0.5 - 0.5 * cos(phase * 0.3)))
    local tier = floor(u * tiers)
    local part = fract(u * tiers)
    local around, y
    if part < 0.55 then
        -- Pillars: every part of this share stands in one of the columns.
        around, y = (floor(v * arches) + (w - 0.5) * 0.22) / arches * TAU, fract(part / 0.55 * 13) * rise * 0.72
    else
        -- A round arch between each pair of pillars, with a flat walkway on top.
        around = v * TAU
        local bay = fract(v * arches) * 2 - 1
        y = part < 0.8 and rise * (0.6 + 0.3 * sqrt(math.max(0, 1 - bay * bay))) or rise * 0.97
    end
    local out = radius + tier * rise * 0.45 + (part >= 0.8 and w * rise * 0.4 or 0)
    around = around + phase * 0.05 * (tier % 2 == 0 and 1 or -1)
    local target = Vector3.new(crowd.center.X + cos(around) * out, crowd.center.Y + tier * rise + y - 4, crowd.center.Z + sin(around) * out)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Minimum Radius", Min = 30, Max = 500, Key = "k11", Default = 120 },
    { Type = "Slider", Name = "Tier Height", Min = 8, Max = 120, Key = "k12", Default = 34 },
    { Type = "Slider", Name = "March Speed", Min = 0, Max = 60, Key = "k13", Default = 8, ExactMax = true },
    { Type = "Slider", Name = "Tiers", Min = 1, Max = 6, Key = "k14", Default = 3, IntOnly = true },
    { Type = "Slider", Name = "Arches", Min = 6, Max = 48, Key = "k15", Default = 20, IntOnly = true },
    { Type = "Slider", Name = "Tighten %", Min = 0, Max = 60, Key = "k16", Default = 15 },
    { Type = "Slider", Name = "Crowd Margin", Min = 0, Max = 300, Key = "k17", Default = 45 },
}

return M
