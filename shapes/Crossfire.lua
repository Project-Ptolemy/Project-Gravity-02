-- Streams of debris race back and forth between every pair of players.
local M = { ServerWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Crossfire"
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
    local phase = st.phase + (t - st.t) * (c.k13 or 12) * x9.c2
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
    local partners = math.min(clamp(floor(c.k15 or 3), 1, 8), math.max(1, crowd.n - 1))
    local lane = (i - 1) % partners
    local to
    if crowd.n > 1 then to = crowd[(j + 1 + lane) % crowd.n + 1]
    else
        local a = lane / partners * TAU
        to = base + Vector3.new(cos(a) * 120, 0, sin(a) * 120)
    end
    -- Out on one side of the line and back on the other: no part ever teleports.
    local loop = (fract(i * PSI) + phase * 0.3) * TAU
    local f = 0.5 - 0.5 * cos(loop)
    local flat = Vector3.new(to.X - base.X, 0, to.Z - base.Z)
    flat = flat.Magnitude > 1 and flat.Unit or Vector3.new(1, 0, 0)
    local width = clamp(c.k11 or 6, 0, 40) * sqrt(u)
    local around = w * TAU + phase
    local side = sin(loop) * clamp(c.k14 or 35, 0, 200) + cos(around) * width
    local target = base:Lerp(to, f) + Vector3.new(-flat.Z * side,
        4 * f * (1 - f) * clamp(c.k12 or 60, 0, 400) + sin(around) * width + clamp(c.k16 or 2, -20, 100), flat.X * side)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Stream Width", Min = 0, Max = 40, Key = "k11", Default = 6 },
    { Type = "Slider", Name = "Arc Height", Min = 0, Max = 400, Key = "k12", Default = 60 },
    { Type = "Slider", Name = "Fire Speed", Min = 0, Max = 60, Key = "k13", Default = 12, ExactMax = true },
    { Type = "Slider", Name = "Bow", Min = 0, Max = 200, Key = "k14", Default = 35 },
    { Type = "Slider", Name = "Partners", Min = 1, Max = 8, Key = "k15", Default = 3, IntOnly = true },
    { Type = "Slider", Name = "Height", Min = -20, Max = 100, Key = "k16", Default = 2 },
}

return M
