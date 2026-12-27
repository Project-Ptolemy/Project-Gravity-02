-- An upside-down city hangs from the sky, copies the towers below it and sinks towards their roofs.
local M = { ServerWide = true, MapWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Mirror City"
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
    local phase = st.phase + (t - st.t) * (c.k13 or 14) * x9.c2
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
    local towers = clamp(floor(c.k14 or 9), 6, 48)
    local stretch = clamp(c.k15 or 100, 20, 200) / 100
    local gap = clamp(c.k12 or 190, 20, 600)
    local sink = clamp(c.k16 or 70, 0, 100) / 100 * (0.5 - 0.5 * cos(phase * 0.3))
    local ceiling = world.top + span * 0.5 * stretch + gap * (1 - sink)
    if u < 0.2 then
        -- Avenues: ring roads around the inverted streets.
        local ring = i % 3 + 1
        local r = span * (0.12 + 0.32 * ring)
        local a = v * TAU + phase * 0.12 * (ring % 2 == 0 and 1 or -1)
        x, y, z = cos(a) * r, ceiling + 3, sin(a) * r
    else
        local j = floor((u - 0.2) / 0.8 * towers)
        local r = span * 0.98 * sqrt((j + 0.35) / towers)
        local a = j * PHI * TAU
        local tx, tz = cos(a) * r, sin(a) * r
        local real = math.max(0, height(mid.X + tx, mid.Z + tz) - world.ground)
        local tall = span * (0.16 + 0.34 * fract(j * PSI + 0.3)) * (1.1 - 0.5 * r / span)
        tall = math.min(math.max(tall, real), span * 0.5) * stretch
        -- Most parts ride up and down the corners, the rest circle three floors.
        local lift = i % 3 > 0
        local level = lift and math.abs(fract(w + phase * 0.04) * 2 - 1) or floor(w * 3) / 2
        local half = span * (0.085 + 0.03 * fract(j * 0.37)) * (1 - 0.68 * level)
        local q = lift and floor(v * 4) or fract(v + phase * 0.05 * (j % 2 == 0 and 1 or -1)) * 4
        local edge = floor(q)
        local s = (q - edge) * 2 - 1
        local ex, ez
        if edge == 0 then ex, ez = s, -1
        elseif edge == 1 then ex, ez = 1, s
        elseif edge == 2 then ex, ez = -s, 1
        else ex, ez = -1, -s end
        x, z = tx + ex * half, tz + ez * half
        y = ceiling - level * tall
    end
    local target = Vector3.new(mid.X + x, y, mid.Z + z)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Map Coverage %", Min = 30, Max = 200, Key = "k11", Default = 100 },
    { Type = "Slider", Name = "Sky Height", Min = 20, Max = 600, Key = "k12", Default = 190 },
    { Type = "Slider", Name = "Traffic Speed", Min = 0, Max = 60, Key = "k13", Default = 14, ExactMax = true },
    { Type = "Slider", Name = "Towers", Min = 6, Max = 48, Key = "k14", Default = 9, IntOnly = true },
    { Type = "Slider", Name = "Tower Height %", Min = 20, Max = 200, Key = "k15", Default = 100 },
    { Type = "Slider", Name = "Descent %", Min = 0, Max = 100, Key = "k16", Default = 70 },
}

return M
