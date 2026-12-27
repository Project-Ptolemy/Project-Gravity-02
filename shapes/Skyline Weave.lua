-- Braided bridges leap between the highest points of the map and climb to a crown of light.
local M = { ServerWide = true, MapWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Skyline Weave"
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
    local phase = st.phase + (t - st.t) * (c.k13 or 16) * x9.c2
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
    local peaks = world.peaks
    local n = #peaks
    local real = n >= 3
    if not real then n = 6 end
    local function peak(k)
        k = k % n
        if real then return peaks[k + 1] - mid end
        local a = k / n * TAU
        return Vector3.new(cos(a) * span * 0.8, height(mid.X + cos(a) * span * 0.8, mid.Z + sin(a) * span * 0.8) - mid.Y, sin(a) * span * 0.8)
    end
    local scale = real and clamp(c.k11 or 100, 30, 200) / 100 or 1
    local width = clamp(c.k15 or 11, 0, 40)
    local top = world.top - mid.Y + clamp(c.k12 or 150, 20, 500)
    local crown = span * 0.2
    local braid = (i % 3) / 3 * TAU
    if u < clamp(c.k16 or 42, 0, 60) / 100 then
        if w < 0.45 then
            -- The crown: three hoops turning through each other.
            local around, tip = v * TAU + phase * 0.5, braid / 2 + phase * 0.2
            local a, b = cos(around) * crown, sin(around) * crown
            x, y, z = a * cos(tip), top + b, a * sin(tip)
        else
            local from = peak(i)
            local q = 0.5 - 0.5 * cos(v * TAU + phase * 0.35)
            local out = (1 - q) ^ 1.7
            local twist = braid + q * TAU * 2 + phase * 0.4
            local r = width * sin(q * math.pi)
            x = from.X * scale * out + cos(twist) * r
            z = from.Z * scale * out + sin(twist) * r
            y = from.Y + (top - crown - from.Y) * q + 5
        end
    else
        local g = fract(v + phase * 0.022) * n
        local k = floor(g)
        local s = g - k
        local a, b = peak(k), peak(k + 1)
        local dx, dz = (b.X - a.X) * scale, (b.Z - a.Z) * scale
        local gap = math.max(sqrt(dx * dx + dz * dz), 1)
        local r = width * sin(s * math.pi)
        local twist = braid + s * TAU * 2 + phase * 0.6
        local aside = cos(twist) * r
        x = a.X * scale + dx * s - dz / gap * aside
        z = a.Z * scale + dz * s + dx / gap * aside
        y = a.Y + (b.Y - a.Y) * s + 4 * s * (1 - s) * gap * clamp(c.k14 or 42, 0, 120) / 100 + sin(twist) * r + 5
    end
    y = y + mid.Y
    local target = Vector3.new(mid.X + x, y, mid.Z + z)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Map Coverage %", Min = 30, Max = 200, Key = "k11", Default = 100 },
    { Type = "Slider", Name = "Crown Height", Min = 20, Max = 500, Key = "k12", Default = 150 },
    { Type = "Slider", Name = "Stream Speed", Min = 0, Max = 60, Key = "k13", Default = 16, ExactMax = true },
    { Type = "Slider", Name = "Arch Height %", Min = 0, Max = 120, Key = "k14", Default = 42 },
    { Type = "Slider", Name = "Braid Width", Min = 0, Max = 40, Key = "k15", Default = 11 },
    { Type = "Slider", Name = "Crown Share %", Min = 0, Max = 60, Key = "k16", Default = 42 },
}

return M
