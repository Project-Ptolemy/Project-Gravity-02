-- A turtle rows through the sky with a living miniature of the whole map on its shell.
local M = { ServerWide = true, MapWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "World Turtle"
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
    local phase = st.phase + (t - st.t) * (c.k13 or 13) * x9.c2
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
    local mini = clamp(c.k16 or 24, 0, 45) / 100
    local dome = span * 0.2 * clamp(c.k14 or 100, 30, 200) / 100
    local long, wide = span * 0.43, span * 0.35
    local fore, side, up
    if u < mini then
        -- Read the real map and stand it on the shell, buildings and all.
        local r, a = sqrt(v), w * TAU + phase * 0.03
        local mx, mz = cos(a) * r, sin(a) * r
        local relief = height(mid.X + mx * world.radius, mid.Z + mz * world.radius) - world.ground
        fore, side = mx * long * 0.62, mz * wide * 0.62
        up = dome * 1.04 + clamp(relief, -40, 200) * 0.36 * clamp(c.k17 or 130, 0, 300) / 100 * span / 300
    else
        local part = (u - mini) / (1 - mini)
        if part < 0.5 then
            local r, a
            if part < 0.3 then
                -- Seams between the plates: rings, then spokes that join them.
                r, a = ({ 0.62, 0.82, 1 })[floor(w * 3) + 1], v * TAU
            else
                r, a = 0.62 + 0.38 * v, floor(w * 12) / 12 * TAU
            end
            fore, side = cos(a) * r * long, sin(a) * r * wide
            up = dome * sqrt(math.max(0, 1 - r * r * 0.98))
            if r > 0.99 then up = up + span * 0.014 * sin(a * 12) end
        elseif part < 0.58 then
            local r, a = sqrt(v) * 0.92, w * TAU
            fore, side, up = cos(a) * r * long, sin(a) * r * wide, -span * 0.055 * sqrt(1 - r * r)
        elseif part < 0.88 then
            -- Front flippers fly like wings; the back pair steer.
            local hand = i % 2 == 0 and 1 or -1
            local front = part < 0.8
            local reach = span * (front and 0.52 or 0.22) * clamp(c.k15 or 100, 40, 180) / 100
            local beat = phase * 1.1 - v * 1.1 + (front and 0 or 1.6)
            local chord = span * (front and 0.13 or 0.1) * sin(math.pi * (0.16 + 0.8 * v)) ^ 0.7
            local edge = (floor(w * 4) / 3 - 0.5) * chord
            side = hand * (wide * (front and 0.72 or 0.6) + reach * v * 0.86)
            fore = long * (front and 0.66 or -0.74) - reach * (front and 0.55 or 0.5) * v ^ 1.5 + edge
            up = reach * 0.42 * v * sin(beat) + edge * 0.35 * cos(beat)
        elseif part < 0.97 then
            fore, side, up = ball(v, w, span * 0.115, span * 0.07, span * 0.068)
            fore = fore + long + span * 0.08
            up = up + span * 0.03 + span * 0.018 * sin(phase * 0.7)
            side = side + span * 0.03 * sin(phase * 0.45)
        else
            fore, side, up = -long - span * 0.13 * v, (w - 0.5) * span * 0.05 * (1 - v), 0
        end
    end
    x, up, z = ride(fore, side, up, span * 0.75, phase * 0.2, 0.16, span * 0.06)
    -- Each downstroke of the flippers lifts the shell a little.
    y = world.top + clamp(c.k12 or 55, 0, 500) + span * 0.32 + up - span * 0.02 * sin(phase * 1.1)
    local target = Vector3.new(mid.X + x, y, mid.Z + z)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Map Coverage %", Min = 30, Max = 200, Key = "k11", Default = 100 },
    { Type = "Slider", Name = "Sky Height", Min = 0, Max = 500, Key = "k12", Default = 55 },
    { Type = "Slider", Name = "Swim Speed", Min = 0, Max = 60, Key = "k13", Default = 13, ExactMax = true },
    { Type = "Slider", Name = "Shell Height %", Min = 30, Max = 200, Key = "k14", Default = 100 },
    { Type = "Slider", Name = "Flipper Reach %", Min = 40, Max = 180, Key = "k15", Default = 100 },
    { Type = "Slider", Name = "Miniature %", Min = 0, Max = 45, Key = "k16", Default = 24 },
    { Type = "Slider", Name = "Miniature Relief %", Min = 0, Max = 300, Key = "k17", Default = 130 },
}

return M
