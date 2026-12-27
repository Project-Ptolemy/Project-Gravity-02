-- A peacock opens a fan of eyed feathers as wide as the map and slowly turns to face everyone.
local M = { ServerWide = true, MapWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Peacock Throne"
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
    local loose = clamp(c.k17 or 10, 0, 30) / 100
    local deck = world.top + clamp(c.k12 or 30, 0, 500)
    if u < loose then
        -- Shed feathers circle the roofs.
        local a = v * TAU + phase * 0.16
        local r = span * (0.55 + 0.5 * w)
        x, z = cos(a) * r, sin(a) * r
        y = height(mid.X + x, mid.Z + z) + 10 + 7 * sin(a * 5 + phase + w * TAU)
    else
        local part = (u - loose) / (1 - loose)
        local fore, side, up
        local open = 0.72 + 0.28 * sin(phase * 0.35)
        if part < 0.76 then
            local plumes = clamp(floor(c.k14 or 15), 7, 31)
            local k = floor(w * plumes)
            local lean = (k / (plumes - 1) * 2 - 1) * math.rad(98) * clamp(c.k15 or 100, 30, 120) / 100 * open
            local long = span * (0.93 - 0.07 * (k % 2))
            local shiver = clamp(c.k16 or 45, 0, 100) / 100 * 0.035 * sin(phase * 3.2 + k * 1.3)
            local out, off
            if part < 0.36 then
                out, off = 0.1 + 0.74 * v, 0
            elseif part < 0.64 then
                -- The eye: a teardrop loop, with a smaller one inside.
                local inner = part > 0.56 and 0.42 or 1
                local a = v * TAU + phase * 0.5
                out, off = 0.89 + 0.085 * cos(a) * inner, 0.062 * sin(a) * inner * (1 - 0.3 * cos(a))
            else
                -- Barbs feather the upper half of the quill.
                out = 0.36 + 0.44 * v
                off = (i % 2 * 2 - 1) * 0.034 * (0.4 + v)
            end
            lean = lean + shiver * out
            side = long * (sin(lean) * out + cos(lean) * off)
            up = long * (cos(lean) * out - sin(lean) * off) + span * 0.06
            -- The fan cups forward at the rim.
            fore = -span * (0.13 - 0.16 * out * out) + span * 0.02 * sin(phase * 1.4 - out * 5 + k * 0.4)
        elseif part < 0.88 then
            fore, side, up = ball(v, w, span * 0.17, span * 0.1, span * 0.11)
            up = up + fore * 0.35
        elseif part < 0.95 then
            -- The neck rises in an S and sways.
            local a = i % 8 / 8 * TAU
            local r = span * (0.052 - 0.026 * v)
            fore = span * (0.13 + 0.07 * sin(v * math.pi * 1.1)) + cos(a) * r
            side = sin(a) * r + span * 0.025 * v * sin(phase * 0.8)
            up = span * (0.07 + 0.27 * v)
        elseif part < 0.98 then
            fore, side, up = ball(v, w, span * 0.055, span * 0.034, span * 0.034)
            fore, up = fore + span * 0.17, up + span * 0.36
            side = side + span * 0.025 * sin(phase * 0.8)
        else
            local k = i % 5 - 2
            fore, side, up = span * (0.16 - 0.03 * v), span * 0.028 * k * v + span * 0.025 * sin(phase * 0.8), span * (0.39 + 0.09 * v)
        end
        local face = phase * 0.14
        x = cos(face) * fore - sin(face) * side
        z = sin(face) * fore + cos(face) * side
        y = deck + span * 0.12 + up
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
    { Type = "Slider", Name = "Sky Height", Min = 0, Max = 500, Key = "k12", Default = 30 },
    { Type = "Slider", Name = "Display Speed", Min = 0, Max = 60, Key = "k13", Default = 14, ExactMax = true },
    { Type = "Slider", Name = "Feathers", Min = 7, Max = 31, Key = "k14", Default = 15, IntOnly = true },
    { Type = "Slider", Name = "Fan Spread %", Min = 30, Max = 120, Key = "k15", Default = 100 },
    { Type = "Slider", Name = "Shimmer %", Min = 0, Max = 100, Key = "k16", Default = 45 },
    { Type = "Slider", Name = "Loose Feathers %", Min = 0, Max = 30, Key = "k17", Default = 10 },
}

return M
