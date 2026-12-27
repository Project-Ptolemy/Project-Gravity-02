-- A spiral galaxy turns over the map and sinks until its arms drape across the rooftops.
local M = { ServerWide = true, MapWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Falling Galaxy"
local TAU, PHI, PSI = math.pi * 2, 0.6180339887498949, 0.7548776662466927
local floor, sin, cos, sqrt, clamp = math.floor, math.sin, math.cos, math.sqrt, math.clamp
local function fract(s) return s - floor(s) end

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

-- x6.world is the engine's scan of the map: its middle, reach, street level, highest
-- roof and surface height at any point. Without one, a flat field at the core.
local function world_of(x6, cen)
    local world = x6.world
    if world then return world end
    local ground = cen.Y - 4
    return { center = Vector3.new(cen.X, ground, cen.Z), radius = 240, ground = ground, top = ground + 40,
        peaks = {}, height = function() return ground end }
end

function M.f2(p, cen, d, t, c, x1, x6, x9)
    local i = d.slot or d.id or 1
    local world = world_of(x6, cen)
    local phase = (x6.pre and x6.pre[NAME] or { phase = 0 }).phase
    local u, v, w = fract(i * PHI), fract(i * PSI), fract(i * 0.5698402909980532)
    local mid, height = world.center, world.height
    local span = world.radius * clamp(c.k11 or 100, 30, 200) / 100
    local x, y, z
    local arms = clamp(floor(c.k14 or 4), 2, 8)
    local s = fract(i * 0.8191725133961645)
    if u < 0.16 then
        local r = span * 0.17 * v ^ (1 / 3)
        local up = 1 - 2 * w
        local flat = sqrt(math.max(0, 1 - up * up)) * r
        local around = s * TAU + phase * 0.7
        x, y, z = cos(around) * flat, up * r * 0.75, sin(around) * flat
    else
        local q = v ^ 0.75
        local r = span * (0.14 + 0.86 * q)
        local scatter = (w - 0.5) * (s + 0.2)
        local around = (i % arms) / arms * TAU + q * 4.2 + scatter * (0.75 - 0.35 * q) + phase * 0.3
        x, y, z = cos(around) * r, (s - 0.5) * span * 0.07 * (1 - q) + sin(around * 2 - phase) * span * 0.015, sin(around) * r
    end
    -- The tilt itself wanders, so the disc rolls like a dropped coin.
    local tilt, lean = math.rad(clamp(c.k15 or 16, 0, 60)), phase * 0.11
    local side = x * cos(lean) + z * sin(lean)
    local fore = z * cos(lean) - x * sin(lean)
    y, fore = y * cos(tilt) + fore * sin(tilt), fore * cos(tilt) - y * sin(tilt)
    x, z = side * cos(lean) - fore * sin(lean), side * sin(lean) + fore * cos(lean)
    local high = world.top + clamp(c.k12 or 130, 10, 500)
    local sink = clamp(c.k16 or 85, 0, 100) / 100 * (0.5 - 0.5 * cos(phase * 0.22))
    y = y + high + (world.ground - high) * sink
    y = math.max(y, height(mid.X + x, mid.Z + z) + clamp(c.k17 or 8, 0, 60))
    local target = Vector3.new(mid.X + x, y, mid.Z + z)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Map Coverage %", Min = 30, Max = 200, Key = "k11", Default = 100 },
    { Type = "Slider", Name = "Sky Height", Min = 10, Max = 500, Key = "k12", Default = 130 },
    { Type = "Slider", Name = "Spin Speed", Min = 0, Max = 60, Key = "k13", Default = 12, ExactMax = true },
    { Type = "Slider", Name = "Spiral Arms", Min = 2, Max = 8, Key = "k14", Default = 4, IntOnly = true },
    { Type = "Slider", Name = "Tilt", Min = 0, Max = 60, Key = "k15", Default = 16 },
    { Type = "Slider", Name = "Descent %", Min = 0, Max = 100, Key = "k16", Default = 85 },
    { Type = "Slider", Name = "Rooftop Clearance", Min = 0, Max = 60, Key = "k17", Default = 8 },
}

return M
