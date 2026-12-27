-- A barred, domed cage closes in around every player.
local M = { ServerWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Server Siege"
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
    local phase = st.phase + (t - st.t) * (c.k13 or 14) * x9.c2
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
    local radius = clamp(c.k11 or 28, 8, 120)
    local height = clamp(c.k12 or 46, 10, 200)
    local bars = clamp(floor(c.k14 or 10), 4, 24)
    local roof = clamp(c.k15 or 30, 0, 70) / 100
    local squeeze = clamp(c.k16 or 35, 0, 80) / 100
    radius = radius * (1 - squeeze * (0.5 + 0.5 * sin(phase * 0.8 + j * PHI * TAU)))
    local spin = phase * (j % 2 == 0 and 0.5 or -0.5)
    local x, y, z
    if u < roof then
        local around, rise = v * TAU + spin, sqrt(w)
        x, z = cos(around) * radius * rise, sin(around) * radius * rise
        y = height + radius * 0.45 * sqrt(math.max(0, 1 - rise * rise))
    else
        local around = floor(v * bars) / bars * TAU + spin
        x, z, y = cos(around) * radius, sin(around) * radius, w * height
    end
    local target = base + Vector3.new(x, y - 3, z)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Cage Radius", Min = 8, Max = 120, Key = "k11", Default = 28 },
    { Type = "Slider", Name = "Cage Height", Min = 10, Max = 200, Key = "k12", Default = 46 },
    { Type = "Slider", Name = "Turn Speed", Min = 0, Max = 60, Key = "k13", Default = 14, ExactMax = true },
    { Type = "Slider", Name = "Bars", Min = 4, Max = 24, Key = "k14", Default = 10, IntOnly = true },
    { Type = "Slider", Name = "Roof Share %", Min = 0, Max = 70, Key = "k15", Default = 30 },
    { Type = "Slider", Name = "Squeeze %", Min = 0, Max = 80, Key = "k16", Default = 35 },
}

return M
