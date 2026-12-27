-- A slow, jewelled crown floats over every head.
local M = { ServerWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Coronation"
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
    local radius = clamp(c.k11 or 9, 3, 60)
    local spike = clamp(c.k12 or 11, 2, 80)
    local points = clamp(floor(c.k14 or 6), 3, 16)
    local x, y, z
    if u < 0.12 then
        local latitude, around = 1 - 2 * v, w * TAU + phase
        local flat = sqrt(math.max(0, 1 - latitude * latitude))
        local jewel = clamp(c.k16 or 2.5, 0, 20)
        x, y, z = cos(around) * flat * jewel, spike * 1.25 + latitude * jewel * 1.4, sin(around) * flat * jewel
    else
        local around = v * TAU
        -- Triangle wave: straight edges up to each point, flared outwards.
        local tip = 1 - math.abs(fract(v * points) * 2 - 1)
        local h = u < 0.4 and 0 or w * tip
        local r = radius * (1 + 0.22 * h)
        around = around + phase * 0.3
        x, y, z = cos(around) * r, h * spike + (u < 0.4 and w * spike * 0.18 or 0), sin(around) * r
    end
    local bob = sin(phase * 0.5 + j * PHI * TAU) * 1.5
    local target = base + Vector3.new(x, y + clamp(c.k15 or 12, 2, 120) + bob, z)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Crown Radius", Min = 3, Max = 60, Key = "k11", Default = 9 },
    { Type = "Slider", Name = "Spike Height", Min = 2, Max = 80, Key = "k12", Default = 11 },
    { Type = "Slider", Name = "Turn Speed", Min = 0, Max = 60, Key = "k13", Default = 12, ExactMax = true },
    { Type = "Slider", Name = "Points", Min = 3, Max = 16, Key = "k14", Default = 6, IntOnly = true },
    { Type = "Slider", Name = "Float Height", Min = 2, Max = 120, Key = "k15", Default = 12 },
    { Type = "Slider", Name = "Jewel Size", Min = 0, Max = 200, Key = "k16", Default = 2.5, Div = 10 },
}

return M
