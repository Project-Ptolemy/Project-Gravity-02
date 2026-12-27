-- A cratered moon hangs over the map, cracks open around a spinning core and pulls the ground up to it.
local M = { ServerWide = true, MapWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Moonfall"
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

-- Unit direction and angular size of each crater.
local CRATERS = {
    { 0.80, 0.27, 0.53, 0.42 }, { -0.36, 0.48, 0.80, 0.34 }, { 0.10, -0.50, 0.86, 0.30 },
    { -0.91, -0.18, 0.36, 0.40 }, { -0.27, 0.36, -0.89, 0.44 }, { 0.62, -0.31, -0.72, 0.32 }, { 0.12, 0.96, 0.24, 0.30 },
}

function M.f2(p, cen, d, t, c, x1, x6, x9)
    local i = d.slot or d.id or 1
    local world = world_of(x6, cen)
    local phase = (x6.pre and x6.pre[NAME] or { phase = 0 }).phase
    local u, v, w = fract(i * PHI), fract(i * PSI), fract(i * 0.5698402909980532)
    local mid, height = world.center, world.height
    local span = world.radius * clamp(c.k11 or 100, 30, 200) / 100
    local x, y, z
    local size = span * 0.36 * clamp(c.k14 or 100, 40, 180) / 100
    local crack = clamp(c.k15 or 55, 0, 100) / 100 * (0.5 - 0.5 * cos(phase * 0.35)) ^ 2
    local hang = clamp(c.k12 or 60, 0, 400) + size * 0.9 * (1 - clamp(c.k17 or 60, 0, 100) / 100 * (0.5 - 0.5 * cos(phase * 0.35)))
    local my = world.top + size + hang
    local tide = clamp(c.k16 or 30, 0, 60) / 100
    if u < tide then
        local q = 0.5 - 0.5 * cos(v * TAU + phase * 0.35)
        local a = (i % 9) / 9 * TAU + q * 2.6 + phase * 0.16 + (w - 0.5) * 0.16
        local r = span * (0.98 * (1 - q) ^ 1.5 + 0.05)
        x, z = cos(a) * r, sin(a) * r
        local ground = height(mid.X + x, mid.Z + z) + 4
        y = ground + (my - size * 0.9 - ground) * q ^ 1.8
    elseif (u - tide) / (1 - tide) < 0.13 then
        local up = 1 - 2 * v
        local flat = sqrt(math.max(0, 1 - up * up)) * size * 0.34
        local a = w * TAU + phase * 1.5
        x, y, z = cos(a) * flat, my + up * size * 0.34, sin(a) * flat
    else
        local up = 1 - 2 * v
        local flat = sqrt(math.max(0, 1 - up * up))
        local a = w * TAU
        local nx, ny, nz = cos(a) * flat, up, sin(a) * flat
        local r = size
        for _, hole in ipairs(CRATERS) do
            local angle = math.acos(clamp(nx * hole[1] + ny * hole[2] + nz * hole[3], -1, 1)) / hole[4]
            if angle < 1 then r = size * (0.86 + 0.16 * angle ^ 4)
            elseif angle < 1.25 then r = size * (1.02 + 0.03 * (1.25 - angle) / 0.25) end
        end
        -- Eight shards part along three great circles.
        local push = size * crack * 0.75
        x = nx * r + (nx < 0 and -push or push) * 0.577
        y = ny * r + (ny < 0 and -push or push) * 0.577
        z = nz * r + (nz < 0 and -push or push) * 0.577
        local spin = phase * 0.2
        x, y = x * 0.94 - y * 0.34, x * 0.34 + y * 0.94
        x, z = x * cos(spin) - z * sin(spin), x * sin(spin) + z * cos(spin)
        y = y + my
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
    { Type = "Slider", Name = "Hang Height", Min = 0, Max = 400, Key = "k12", Default = 60 },
    { Type = "Slider", Name = "Turn Speed", Min = 0, Max = 60, Key = "k13", Default = 14, ExactMax = true },
    { Type = "Slider", Name = "Moon Size %", Min = 40, Max = 180, Key = "k14", Default = 100 },
    { Type = "Slider", Name = "Crack %", Min = 0, Max = 100, Key = "k15", Default = 55 },
    { Type = "Slider", Name = "Tide Share %", Min = 0, Max = 60, Key = "k16", Default = 30 },
    { Type = "Slider", Name = "Fall %", Min = 0, Max = 100, Key = "k17", Default = 60 },
}

return M
