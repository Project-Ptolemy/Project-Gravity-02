-- A stag taller than the skyline walks across the map, setting its hooves down between and on the buildings.
local M = { ServerWide = true, MapWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Spirit Stag"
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
    local deck = world.top + clamp(c.k12 or 40, 0, 500) + span * 0.3
    local fat = clamp(c.k17 or 100, 50, 180) / 100
    local path, around = span * 0.6, phase * 0.2
    local fore, side, up
    -- The gait is driven by distance walked, so a planted hoof stays exactly where it is.
    local step = span * 0.15 * clamp(c.k16 or 100, 50, 150) / 100
    local cycle = path * around * 0.75 / (2 * step)
    local nod = span * 0.014 * sin(cycle * TAU * 2)
    if u < 0.27 then
        -- A four-beat walk: one hoof in the air at a time, the others planted.
        local leg = floor(w * 4)
        local front, hand = leg < 2, leg % 2 == 0 and 1 or -1
        local beat = fract(cycle + ({ 0.25, 0.75, 0, 0.5 })[leg + 1])
        local hoof, raise
        if beat < 0.75 then
            hoof, raise = step * (1 - 2 * beat / 0.75), 0
        else
            local k = (beat - 0.75) / 0.25
            -- Leaves and meets the ground at walking speed, so there is no kick or stamp.
            hoof = step * (2 * k * k * (3 - 2 * k) - 1 - 2 / 3 * k * (1 - k) * (1 - 2 * k))
            raise = sin(k * math.pi) ^ 2 * span * 0.08
        end
        local hip = span * (front and 0.19 or -0.22)
        local thick = span * (0.036 - 0.02 * math.min(1, v * 1.6)) * fat
        local a = fract(i * 0.8191725133961645) * TAU
        fore = hip + hoof * v + sin(v * math.pi) * (span * 0.02 + raise * 0.7) * (front and 1 or -1) + cos(a) * thick
        side = hand * span * 0.07 * fat + sin(a) * thick
        x, up, z = ride(hip + hoof, hand * span * 0.07 * fat, 0, path, around, 0, 0)
        local floor_y = math.min(height(mid.X + x, mid.Z + z) + 3 + raise, deck - span * 0.1)
        x, up, z = ride(fore, side, 0, path, around, 0, 0)
        y = deck - span * 0.04 + (floor_y - deck + span * 0.04) * v
    else
        local part = (u - 0.27) / 0.73
        if part < 0.36 then
            local s = floor(v * 13) / 12
            local r = span * (0.1 - 0.028 * sin(math.pi * s) + 0.014 * (1 - s)) * fat * (0.62 + 0.38 * sin(math.pi * (0.08 + 0.84 * s)))
            fore, side, up = span * (0.27 - 0.56 * s), cos(w * TAU) * r * 0.85, sin(w * TAU) * r * 1.15
        elseif part < 0.52 then
            -- Neck with a heavy mane at its base.
            local s, a = floor(v * 9) / 8, w * TAU
            local r = span * (0.082 - 0.044 * s) * fat
            fore, side = span * (0.22 + 0.15 * s) + cos(a) * r * 0.8, sin(a) * r * 0.8
            up = span * (0.04 + 0.27 * s) + cos(a) * r * -0.45 + nod * s
        elseif part < 0.62 then
            local s, a = floor(v * 7) / 6, w * TAU
            local r = span * (0.044 - 0.024 * s)
            fore, side, up = span * (0.36 + 0.17 * s), cos(a) * r, span * (0.335 - 0.055 * s) + sin(a) * r + nod
        elseif part < 0.65 then
            local hand = i % 2 == 0 and 1 or -1
            fore, side, up = span * (0.35 - 0.02 * v), hand * span * (0.045 + 0.075 * v), span * (0.35 + 0.02 * v) + nod
        elseif part < 0.67 then
            fore, side, up = -span * (0.29 + 0.05 * v), (w - 0.5) * span * 0.03, span * (0.05 - 0.05 * v)
        else
            -- One long beam a side, curving out and in again, with tines rising from it.
            local hand = i % 2 == 0 and 1 or -1
            local size = span * 0.42 * clamp(c.k14 or 100, 40, 200) / 100
            local points = clamp(floor(c.k15 or 6), 3, 9)
            local along, tine = v, 0
            if w > 0.42 then
                along, tine = (floor((w - 0.42) / 0.58 * points) + 0.6) / points, v
            end
            local reach = size * (0.12 + 0.62 * sin(along * 2.2))
            fore = span * 0.35 - size * 0.42 * sin(along * 2.6) + tine * size * 0.2 * (1 - 0.3 * along)
            side = hand * (reach - tine * size * 0.05)
            up = span * 0.37 + size * 0.86 * along ^ 1.25 + tine * size * 0.3 * (1 - 0.35 * along) + nod
        end
        x, up, z = ride(fore, side, up, path, around, 0.04, 0)
        y = deck + up + span * 0.01 * sin(cycle * TAU * 2 + 1)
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
    { Type = "Slider", Name = "Body Height", Min = 0, Max = 500, Key = "k12", Default = 40 },
    { Type = "Slider", Name = "Walk Speed", Min = 0, Max = 60, Key = "k13", Default = 14, ExactMax = true },
    { Type = "Slider", Name = "Antler Size %", Min = 40, Max = 200, Key = "k14", Default = 100 },
    { Type = "Slider", Name = "Antler Points", Min = 3, Max = 9, Key = "k15", Default = 6, IntOnly = true },
    { Type = "Slider", Name = "Stride %", Min = 50, Max = 150, Key = "k16", Default = 100 },
    { Type = "Slider", Name = "Body Girth %", Min = 50, Max = 180, Key = "k17", Default = 100 },
}

return M
