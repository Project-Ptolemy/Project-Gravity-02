-- Three rings of woven petals bloom and close across the whole sky.
local M = { ServerWide = true, MapWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Heaven's Mandala"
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
    local petals = clamp(floor(c.k14 or 6), 3, 16)
    local open = clamp(c.k15 or 80, 0, 100) / 100
    local ring = u < 0.2 and 1 or u < 0.55 and 2 or 3
    local turn = ring % 2 == 0 and 1 or -1
    local count = ring == 3 and petals * 2 or petals
    local near, far = ring == 1 and 0.05 or ring == 2 and 0.25 or 0.56, ring == 1 and 0.42 or ring == 2 and 0.74 or 1
    local bloom = 1 - open * (0.5 + 0.5 * cos(phase * 0.45 - ring * 0.8))
    -- Every petal is a closed loop, and its parts stream around the edge.
    local q = v * TAU + turn * phase * 0.35
    local out = 0.5 - 0.5 * cos(q)
    local wide = sin(q) * (0.55 + 0.45 * out) * math.pi / count * (0.55 + 0.4 * bloom)
    -- Closing petals fold upwards and draw in, like a lotus at dusk.
    local reach = (far - near) * span
    local fold = (1 - bloom) * 1.15
    local r = near * span + reach * out * cos(fold)
    local around = (floor(w * count) + ring * 0.5) / count * TAU + wide + turn * phase * 0.1
    x, z = cos(around) * r, sin(around) * r
    local dome = clamp(c.k16 or 22, 0, 100) / 100 * span
    y = world.top + clamp(c.k12 or 90, 10, 500) + dome * (1 - ((near + far) / 2) ^ 2) + reach * out * sin(fold) + reach * 0.12 * out * out
    local target = Vector3.new(mid.X + x, y, mid.Z + z)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Map Coverage %", Min = 30, Max = 200, Key = "k11", Default = 100 },
    { Type = "Slider", Name = "Sky Height", Min = 10, Max = 500, Key = "k12", Default = 90 },
    { Type = "Slider", Name = "Bloom Speed", Min = 0, Max = 60, Key = "k13", Default = 14, ExactMax = true },
    { Type = "Slider", Name = "Petals", Min = 3, Max = 16, Key = "k14", Default = 6, IntOnly = true },
    { Type = "Slider", Name = "Bloom %", Min = 0, Max = 100, Key = "k15", Default = 80 },
    { Type = "Slider", Name = "Dome Depth %", Min = 0, Max = 100, Key = "k16", Default = 22 },
}

return M
