-- Every player becomes the core of a ringed planet.
local M = { ServerWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Living Planets"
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
    local phase = st.phase + (t - st.t) * (c.k13 or 20) * x9.c2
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
    local radius = clamp(c.k11 or 24, 6, 120)
    local reach = clamp(c.k12 or 220, 130, 400) / 100
    local share = clamp(c.k14 or 42, 0, 80) / 100
    local x, y, z
    if u < share then
        -- Inner lanes overtake the outer ones.
        local lane = 1.3 + (reach - 1.3) * v
        local around = w * TAU + phase * 1.4 / lane
        x, y, z = cos(around) * radius * lane, 0, sin(around) * radius * lane
    else
        local latitude = 1 - 2 * v
        local around = w * TAU + phase * 0.6
        local flat = sqrt(math.max(0, 1 - latitude * latitude)) * radius
        x, y, z = cos(around) * flat, latitude * radius, sin(around) * flat
    end
    local tilt = math.rad(clamp(c.k15 or 28, 0, 90))
    local turn = j * PHI * TAU
    y, z = y * cos(tilt) - z * sin(tilt), y * sin(tilt) + z * cos(tilt)
    x, z = x * cos(turn) + z * sin(turn), z * cos(turn) - x * sin(turn)
    local target = base + Vector3.new(x, y + clamp(c.k16 or 0, -20, 150), z)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Planet Radius", Min = 6, Max = 120, Key = "k11", Default = 24 },
    { Type = "Slider", Name = "Ring Reach %", Min = 130, Max = 400, Key = "k12", Default = 220 },
    { Type = "Slider", Name = "Spin Speed", Min = 0, Max = 80, Key = "k13", Default = 20, ExactMax = true },
    { Type = "Slider", Name = "Ring Share %", Min = 0, Max = 80, Key = "k14", Default = 42 },
    { Type = "Slider", Name = "Ring Tilt", Min = 0, Max = 90, Key = "k15", Default = 28 },
    { Type = "Slider", Name = "Height", Min = -20, Max = 150, Key = "k16", Default = 0 },
}

return M
