-- Three immense cranes glide in formation over the map with slow, rolling wingbeats.
local M = { ServerWide = true, MapWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Crane Flight"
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
    local cranes = clamp(floor(c.k14 or 3), 1, 6)
    local who = i % cranes
    local size = span * (cranes > 2 and 0.66 or cranes > 1 and 0.8 or 1)
    local reach = size * 0.72 * clamp(c.k16 or 100, 50, 170) / 100
    local neck = size * 0.4 * clamp(c.k17 or 100, 40, 180) / 100
    local tempo = phase * 1.15 - who * 0.9
    local fore, side, up
    if u < 0.66 then
        local hand = fract(i * 0.8191725133961645) < 0.5 and 1 or -1
        local s, back
        if u < 0.22 then
            -- Leading edge.
            s, back = v, 0
        elseif u < 0.34 then
            s, back = v * 0.72, 0.4
        else
            -- Flight feathers: broad near the body, spread like fingers at the tip.
            s, back = (floor(w * 13) + 0.5) / 13, v
        end
        local chord = size * (0.2 + 0.08 * sin(s * math.pi) - 0.02 * s)
        fore = size * (0.09 + 0.09 * sin(s * 2.4) - 0.2 * s * s) - back * chord
        local out = reach * s + back * chord * 0.75 * s ^ 2
        -- The outer half of the wing follows the inner half.
        local lift = clamp(c.k15 or 75, 0, 150) / 100
        local inner, outer = lift * 0.62 * sin(tempo) + 0.1, lift * 0.75 * sin(tempo - 0.95) - 0.02
        local root = math.min(out, reach * 0.45)
        local tip = out - root
        side = hand * (size * 0.045 + cos(inner) * root + cos(inner + outer) * tip)
        up = sin(inner) * root + sin(inner + outer) * tip - back * chord * 0.12 * sin(tempo - 1.4)
    elseif u < 0.78 then
        fore, side, up = ball(v, w, size * 0.19, size * 0.068, size * 0.07)
    elseif u < 0.88 then
        local r = size * (0.03 - 0.016 * v)
        fore, side = size * 0.16 + neck * v, cos(w * TAU) * r + size * 0.012 * sin(v * 4 - tempo)
        up = sin(w * TAU) * r + size * 0.045 * sin(v * math.pi * 1.6)
    elseif u < 0.92 then
        local tip = size * 0.16 + neck
        if w < 0.6 then
            fore, side, up = ball(v, w / 0.6, size * 0.038, size * 0.024, size * 0.024)
            fore = fore + tip + size * 0.02
        else
            fore, side, up = tip + size * (0.05 + 0.11 * v), 0, -size * 0.008 * v
        end
        up = up - size * 0.043
    else
        -- Legs trail straight behind, feet together.
        local hand = i % 2 == 0 and 1 or -1
        fore = -size * (0.16 + 0.38 * v)
        side, up = hand * size * 0.02, -size * 0.03 + size * 0.03 * v * sin(tempo - 1.6 - v)
    end
    local gap = TAU / cranes
    local path = span * (cranes > 1 and 0.62 or 0.5)
    -- They circle evenly spaced on one rising and falling track.
    x, up, z = ride(fore, side, up, path, phase * 0.24 + who * gap, 0.26, span * 0.09)
    -- The body rises on each downstroke and settles as the wings lift.
    y = world.top + clamp(c.k12 or 70, 0, 500) + size * 0.4 + span * 0.09 + up - size * 0.05 * sin(tempo - 0.3)
    local target = Vector3.new(mid.X + x, y, mid.Z + z)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Map Coverage %", Min = 30, Max = 200, Key = "k11", Default = 100 },
    { Type = "Slider", Name = "Sky Height", Min = 0, Max = 500, Key = "k12", Default = 70 },
    { Type = "Slider", Name = "Flight Speed", Min = 0, Max = 60, Key = "k13", Default = 16, ExactMax = true },
    { Type = "Slider", Name = "Cranes", Min = 1, Max = 6, Key = "k14", Default = 3, IntOnly = true },
    { Type = "Slider", Name = "Wingbeat %", Min = 0, Max = 150, Key = "k15", Default = 75 },
    { Type = "Slider", Name = "Wing Reach %", Min = 50, Max = 170, Key = "k16", Default = 100 },
    { Type = "Slider", Name = "Neck Length %", Min = 40, Max = 180, Key = "k17", Default = 100 },
}

return M
