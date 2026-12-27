-- Waterfalls pour from a ring in the sky, run through the streets and spiral back up the middle.
local M = { ServerWide = true, MapWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Skyfall Cascade"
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
    local phase = st.phase + (t - st.t) * (c.k13 or 18) * x9.c2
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
    local falls = clamp(floor(c.k14 or 9), 4, 28)
    local column = span * clamp(c.k16 or 9, 4, 40) / 100
    local sky = world.top + clamp(c.k12 or 150, 20, 600)
    local swirl = clamp(c.k15 or 50, 0, 100) / 100
    if u < 0.12 then
        local a = v * TAU + phase * 0.15
        local r = span * (1.02 + 0.035 * cos(w * TAU))
        x, y, z = cos(a) * r, sky + span * 0.035 * sin(w * TAU), sin(a) * r
    else
        local s = fract(v + phase * 0.045)
        -- One closed circuit: down the falls, along the ground, up the column, across the dome.
        local a = (i % falls) / falls * TAU + (w - 0.5) * 0.09 + phase * 0.05
        local r, level, arch, wind = span, 1, 0, 0
        if s < 0.3 then
            local k = s / 0.3
            r, level = span * (1 + 0.1 * sin(k * math.pi)), 1 - k ^ 1.6
        elseif s < 0.58 then
            local k = (s - 0.3) / 0.28
            r, level, wind = span + (column - span) * k, 0, 0.5 * k * k
        elseif s < 0.8 then
            local k = (s - 0.58) / 0.22
            r, level, wind = column * (1 - 0.35 * sin(k * math.pi)), k, 0.5 + 0.5 * k
        else
            local k = (s - 0.8) / 0.2
            r, arch, wind = column + (span - column) * k, sin(k * math.pi), 1 - k * k * (3 - 2 * k)
        end
        a = a + swirl * TAU * wind
        x, z = cos(a) * r, sin(a) * r
        local ground = height(mid.X + x, mid.Z + z) + 4
        y = ground + (sky - ground) * level + arch * span * 0.16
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
    { Type = "Slider", Name = "Sky Height", Min = 20, Max = 600, Key = "k12", Default = 150 },
    { Type = "Slider", Name = "Flow Speed", Min = 0, Max = 60, Key = "k13", Default = 18, ExactMax = true },
    { Type = "Slider", Name = "Waterfalls", Min = 4, Max = 28, Key = "k14", Default = 9, IntOnly = true },
    { Type = "Slider", Name = "Swirl %", Min = 0, Max = 100, Key = "k15", Default = 50 },
    { Type = "Slider", Name = "Column Width %", Min = 4, Max = 40, Key = "k16", Default = 9 },
}

return M
