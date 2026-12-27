-- A giant fox bounds across the sky, its nine tails streaming over the whole map.
local M = { ServerWide = true, MapWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Nine-Tailed Fox"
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

-- Puts a creature on a track fixed in space: fore runs along it, side points outward
-- and up is height above it. The body bends round the turn, leans into it by bank, and
-- every section climbs and dives where the head did (rise studs, twice a lap).
local function ride(fore, side, up, path, around, bank, rise)
    local a = around + fore / path
    side, up = side * cos(bank) - up * sin(bank), side * sin(bank) + up * cos(bank)
    return cos(a) * (path + side), up + rise * sin(a * 2), sin(a) * (path + side)
end

-- A point on an ellipsoid shell, as fore, side and up.
local function ball(v, w, long, wide, tall)
    local s = 1 - 2 * v
    local flat = sqrt(math.max(0, 1 - s * s))
    return s * long, cos(w * TAU) * flat * wide, sin(w * TAU) * flat * tall
end

function M.f2(p, cen, d, t, c, x1, x6, x9)
    local i = d.slot or d.id or 1
    local world = world_of(x6, cen)
    local phase = (x6.pre and x6.pre[NAME] or { phase = 0 }).phase
    local u, v, w = fract(i * PHI), fract(i * PSI), fract(i * 0.5698402909980532)
    local mid, height = world.center, world.height
    local span = world.radius * clamp(c.k11 or 100, 30, 200) / 100
    local x, y, z
    local tails = clamp(floor(c.k14 or 9), 1, 15)
    local fore, side, up
    local stride = phase * 1.5
    if u < 0.52 then
        -- Plumes: thin at the root, full in the middle, a flicking point at the end.
        local k = floor(w * tails)
        local lean = tails > 1 and k / (tails - 1) * 2 - 1 or 0
        local long = span * 1.05 * clamp(c.k15 or 100, 40, 180) / 100
        local wide = clamp(c.k16 or 100, 10, 150) / 100
        local s = floor(v * 18) / 18
        local r = span * 0.034 * sin(math.pi * (0.06 + 0.93 * s) ^ 1.3) ^ 0.8
        local a = fract(i * 0.8191725133961645) * TAU
        local wave = s * 5 - phase * 1.5 + k * 0.9
        fore = -span * 0.27 - long * s * (1 - 0.22 * math.abs(lean))
        side = lean * span * 0.52 * wide * s ^ 0.8 + span * 0.065 * s * sin(wave) + cos(a) * r
        up = span * 0.1 + span * 0.42 * wide * (1 - lean * lean) * sin(s * 1.9) + span * 0.06 * s * cos(wave) + sin(a) * r
    else
        local part = (u - 0.52) / 0.48
        if part < 0.4 then
            -- Torso: deep chest, narrow waist.
            local s = floor(v * 11) / 10
            local r = span * (0.088 - 0.036 * sin(math.pi * s * 0.9) + 0.012 * (1 - s))
            fore, side, up = span * (0.24 - 0.5 * s), cos(w * TAU) * r * 0.85, sin(w * TAU) * r * 1.1
            up = up + span * 0.03 * sin(stride - s * 2)
        elseif part < 0.64 then
            -- Legs reach forward together and gather under the body.
            local leg = floor(w * 4)
            local front, hand = leg < 2, leg % 2 == 0 and 1 or -1
            local swing = sin(stride + (front and 0 or 2.2) + hand * 0.25)
            local bend = sin(v * math.pi) * span * 0.045 * (front and 1 or -1)
            local thick = span * 0.02 * (1 - 0.6 * v)
            local a = (i % 3) / 3 * TAU
            fore = span * (front and 0.2 or -0.22) + swing * span * 0.24 * v - bend + cos(a) * thick
            side = hand * span * 0.055 + sin(a) * thick
            -- Folded while it swings forward, straight while it pushes back.
            local fold = math.max(0, cos(stride + (front and 0 or 2.2) + hand * 0.25)) ^ 2
            up = -span * 0.05 - span * 0.25 * v * (1 - 0.4 * fold)
        elseif part < 0.74 then
            local a, r = w * TAU, span * (0.07 - 0.02 * v)
            fore, side, up = span * (0.23 + 0.12 * v) + cos(a) * r * 0.5, sin(a) * r, span * (0.04 + 0.14 * v) + cos(a) * r * 0.7
        elseif part < 0.88 then
            -- Skull and muzzle narrow to the nose.
            local s, a = floor(v * 7) / 6, w * TAU
            local r = span * (0.066 * (1 - s) ^ 0.7 + 0.012)
            fore, side, up = span * (0.34 + 0.2 * s), cos(a) * r, span * (0.21 - 0.045 * s) + sin(a) * r * 0.85
        else
            -- Two tall ears, drawn as triangles.
            local hand = i % 2 == 0 and 1 or -1
            local edge = w < 0.5 and -1 or 1
            fore = span * (0.35 - 0.03 * v)
            side = hand * span * (0.045 + 0.015 * v) + edge * span * 0.028 * (1 - v)
            up = span * (0.255 + 0.13 * v)
        end
    end
    local jump = clamp(c.k17 or 100, 0, 200) / 100
    x, up, z = ride(fore, side, up, span * 0.6, phase * 0.24, 0.2, span * 0.06)
    y = world.top + clamp(c.k12 or 45, 0, 500) + span * 0.42 + up + span * 0.05 * jump * sin(stride + 0.8)
    local target = Vector3.new(mid.X + x, y, mid.Z + z)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Map Coverage %", Min = 30, Max = 200, Key = "k11", Default = 100 },
    { Type = "Slider", Name = "Sky Height", Min = 0, Max = 500, Key = "k12", Default = 45 },
    { Type = "Slider", Name = "Run Speed", Min = 0, Max = 60, Key = "k13", Default = 16, ExactMax = true },
    { Type = "Slider", Name = "Tails", Min = 1, Max = 15, Key = "k14", Default = 9, IntOnly = true },
    { Type = "Slider", Name = "Tail Length %", Min = 40, Max = 180, Key = "k15", Default = 100 },
    { Type = "Slider", Name = "Tail Spread %", Min = 10, Max = 150, Key = "k16", Default = 100 },
    { Type = "Slider", Name = "Bound Height %", Min = 0, Max = 200, Key = "k17", Default = 100 },
}

return M
