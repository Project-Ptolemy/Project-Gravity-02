-- A butterfly wide enough to shade the map glides overhead while its flock skims the rooftops.
local M = { ServerWide = true, MapWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Monarch Migration"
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
    local flock = clamp(floor(c.k15 or 6), 0, 12)
    local share = flock > 0 and clamp(c.k16 or 34, 0, 70) / 100 or 0
    local beat = clamp(c.k14 or 60, 0, 100) / 100
    local small = u < share
    local kind = small and u / share or (u - share) / (1 - share)
    local who = small and i % flock or 0
    local size, heading, bx, by, bz, pulse
    if small then
        local a = who / flock * TAU + phase * 0.22
        local r = span * (0.72 + 0.1 * sin(a * 3 + who))
        size, pulse = span * 0.17, phase * 3 + who * 1.7
        bx, bz = cos(a) * r, sin(a) * r
        -- Face along the path, which swings in and out as it circles.
        heading = a - math.atan2(span * 0.3 * cos(a * 3 + who), r)
        by = height(mid.X + bx, mid.Z + bz) + size * 0.8 + 12 + 8 * sin(phase + who)
    else
        local a = phase * 0.13
        size, pulse = span * 0.8, phase * 1.15
        bx, bz, heading = cos(a) * span * 0.16, sin(a) * span * 0.16, a
        by = world.top + clamp(c.k12 or 110, 10, 500) + size * 0.3 - size * 0.05 * sin(pulse - 0.3)
    end
    local side, fore, lift = 0, 0, 0
    local hand = i % 2 == 0 and 1 or -1
    if kind > 0.93 then
        -- Body first, then a pair of curling antennae.
        if v < 0.6 then
            local s = v / 0.6
            local r = size * 0.035 * sin(math.pi * (0.1 + 0.85 * s))
            side, lift, fore = cos(w * TAU) * r, sin(w * TAU) * r, size * (0.3 - 0.62 * s)
        else
            local s = (v - 0.6) / 0.4
            side, fore, lift = hand * size * 0.17 * s ^ 1.5, size * (0.3 + 0.27 * s - 0.05 * s ^ 4), size * 0.05 * s
        end
    else
        local hind = kind > 0.56
        local pick = floor(w * 10)
        local s, q = v, 1
        if pick < 4 then q = 1
        elseif pick < 6 then q = 0.86
        else
            -- Veins fan out from the shoulder.
            s, q = (pick - 5.5) / 4, 0.12 + 0.74 * v
        end
        local angle, reach
        if hind then
            angle = math.rad(-8 - 72 * s)
            reach = 0.72 * (0.34 + 0.66 * sin(math.pi * s) ^ 0.6) * (1 + 0.05 * cos(s * TAU * 4))
        else
            angle = math.rad(62 - 66 * s)
            reach = 0.52 + 0.55 * sin(math.pi * (0.1 + 0.8 * s) ^ 0.75) ^ 1.3 - 0.13 * sin(math.pi * s) ^ 6
        end
        local r = reach * q * size
        local out = cos(angle) * r
        fore = sin(angle) * r
        -- The tips trail the shoulder, so the wing bends instead of hinging.
        local flap = 0.18 + beat * 0.95 * sin(pulse - q * 0.55)
        side, lift = hand * (out * cos(flap) + size * 0.025), out * sin(flap)
    end
    -- Local axes: side points out from the circle, fore along it.
    local ox, oz = cos(heading), sin(heading)
    x = bx + ox * side - oz * fore
    z = bz + oz * side + ox * fore
    y = by + lift + side * 0.12
    local target = Vector3.new(mid.X + x, y, mid.Z + z)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Map Coverage %", Min = 30, Max = 200, Key = "k11", Default = 100 },
    { Type = "Slider", Name = "Sky Height", Min = 10, Max = 500, Key = "k12", Default = 110 },
    { Type = "Slider", Name = "Glide Speed", Min = 0, Max = 60, Key = "k13", Default = 16, ExactMax = true },
    { Type = "Slider", Name = "Wing Beat %", Min = 0, Max = 100, Key = "k14", Default = 60 },
    { Type = "Slider", Name = "Flock Size", Min = 0, Max = 12, Key = "k15", Default = 6, IntOnly = true },
    { Type = "Slider", Name = "Flock Share %", Min = 0, Max = 70, Key = "k16", Default = 34 },
}

return M
