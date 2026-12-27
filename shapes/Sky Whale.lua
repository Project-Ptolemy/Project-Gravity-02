-- A whale the size of the map swims overhead with its calf, beating its flukes and blowing a fountain.
local M = { ServerWide = true, MapWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Sky Whale"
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
    local s2 = fract(i * 0.8191725133961645)
    local calf = s2 < clamp(c.k16 or 16, 0, 30) / 100
    local size = span * (calf and 0.36 or 1)
    local fat = clamp(c.k14 or 100, 40, 200) / 100
    local girth = size * 0.17 * fat
    local tempo = phase * (calf and 1.9 or 1.1) + (calf and 1 or 0)
    local fore, side, up, s
    local spout = clamp(c.k17 or 8, 0, 20) / 100
    if u < spout then
        -- Each drop rides up its own arc and back down it.
        local q = 0.5 - 0.5 * cos(v * TAU + phase * 0.8)
        s = 0.14
        fore = size * (0.36 + 0.09 * cos(w * TAU) * q)
        side = size * 0.17 * sin(w * TAU) * q
        up = girth * 0.8 + size * 0.3 * (1.55 * q - 0.8 * q * q)
    else
        local part = (u - spout) / (1 - spout)
        if part < 0.68 then
            s = floor(v * 26) / 26
            local plump = sin(math.pi * (0.1 + 0.88 * s) ^ 0.72)
            local a = w * TAU
            fore, side = size * (0.5 - s), cos(a) * girth * plump
            up = sin(a) * girth * plump * (sin(a) < 0 and 1 or 0.78)
        elseif part < 0.83 then
            -- Flukes: two swept lobes with a notch between them.
            local lobe = 2 * w - 1
            local reach = math.abs(lobe)
            s = 0.97 + 0.13 * reach ^ 1.4 + 0.12 * v * (1 - reach) ^ 0.6 * (0.55 + reach)
            fore, side, up = size * (0.5 - s), lobe * size * 0.24, 0
        elseif part < 0.97 then
            -- Long flippers with a bent leading edge.
            local hand = i % 2 == 0 and 1 or -1
            s = 0.3 + 0.2 * v ^ 1.3 + 0.075 * w * (1 - v ^ 2)
            fore, side = size * (0.5 - s), hand * (girth * 0.85 + v * size * 0.3)
            up = -girth * 0.35 + size * 0.1 * v * sin(phase * 0.9 - v * 1.4) - size * 0.05 * v
        else
            s = 0.66 + 0.08 * v
            fore, side, up = size * (0.5 - s), 0, girth * (0.55 + 0.4 * v)
        end
    end
    up = up + size * 0.11 * clamp(c.k15 or 70, 0, 150) / 100 * s ^ 2 * sin(tempo - s * 2.4)
    if calf then
        fore, side, up = fore - span * 0.05, side + span * 0.36, up - span * 0.05
    end
    local path, around = span * 0.58, phase * 0.24
    local deck = world.top + clamp(c.k12 or 60, 0, 500) + span * 0.3 * fat
    x, up, z = ride(fore, side, up, path, around, 0.16, span * 0.07)
    y = deck + up
    local target = Vector3.new(mid.X + x, y, mid.Z + z)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Map Coverage %", Min = 30, Max = 200, Key = "k11", Default = 100 },
    { Type = "Slider", Name = "Sky Height", Min = 0, Max = 500, Key = "k12", Default = 60 },
    { Type = "Slider", Name = "Swim Speed", Min = 0, Max = 60, Key = "k13", Default = 14, ExactMax = true },
    { Type = "Slider", Name = "Body Girth %", Min = 40, Max = 200, Key = "k14", Default = 100 },
    { Type = "Slider", Name = "Fluke Beat %", Min = 0, Max = 150, Key = "k15", Default = 70 },
    { Type = "Slider", Name = "Calf %", Min = 0, Max = 30, Key = "k16", Default = 16 },
    { Type = "Slider", Name = "Fountain %", Min = 0, Max = 20, Key = "k17", Default = 8 },
}

return M
