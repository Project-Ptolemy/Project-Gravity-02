-- Two long dragons coil around each other in a ring over the map, guarding a burning pearl.
local M = { ServerWide = true, MapWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Dragon Dance"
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
    local pearl = clamp(c.k17 or 7, 0, 20) / 100
    local coil = span * 0.15 * clamp(c.k15 or 100, 0, 200) / 100
    local deck = world.top + clamp(c.k12 or 70, 0, 500) + coil + span * 0.1
    if u < pearl then
        local r = span * 0.11 * (1 + 0.08 * sin(phase * 2))
        if w < 0.6 then
            local fore, side, up = ball(v, fract(w / 0.6 + phase * 0.1), r, r, r)
            x, y, z = side, deck + up, fore
        else
            -- Flames lick around it in two crossed hoops.
            local a, tip = v * TAU + phase * 0.8, (i % 2 * 2 - 1) * 0.6
            local far = r * (1.7 + 0.25 * sin(a * 5 - phase * 3))
            x, y, z = cos(a) * far, deck + sin(a) * far * sin(tip), sin(a) * far * cos(tip)
        end
    else
        local part = (u - pearl) / (1 - pearl)
        local who = i % 2
        local coils = clamp(floor(c.k14 or 3), 1, 8)
        local girth = span * 0.043 * clamp(c.k16 or 100, 40, 200) / 100
        local s, side, up = 0, 0, 0
        if part < 0.62 then
            s = 0.03 + 0.97 * floor(v * 48) / 48
            local r = girth * math.min(1, 0.55 + s * 5) * (1 - 0.85 * s ^ 2.2)
            side, up = cos(w * TAU) * r, sin(w * TAU) * r
        elseif part < 0.75 then
            -- A crest of flame-shaped spines down the back.
            s = 0.04 + 0.94 * v
            up = girth * (1 - 0.85 * s ^ 2.2) + girth * 1.3 * fract(s * 22) * (1 - 0.6 * s)
        elseif part < 0.83 then
            -- Four clawed legs, paddling.
            local leg = floor(w * 4)
            local hand = leg % 2 == 0 and 1 or -1
            s = (leg < 2 and 0.22 or 0.6) + 0.035 * v + 0.02 * v * sin(phase * 1.6 + leg * 1.7)
            side, up = hand * girth * (0.9 + 1.5 * v), -girth * (0.3 + 2 * v ^ 1.5)
        elseif part < 0.93 then
            -- Head, longer than it is wide, with an opening jaw.
            local fore
            fore, side, up = ball(v, w, girth * 2.1, girth * 1.2, girth * 1.05)
            if up < 0 and fore > 0 then up = up - fore * (0.25 + 0.2 * sin(phase * 0.9 + who)) end
            s = -fore / (span * 1.55)
        else
            local hand = i % 4 < 2 and 1 or -1
            if w < 0.45 then
                -- Antlers sweep back from the brow.
                s = 0.005 + 0.05 * v
                side, up = hand * girth * (0.6 + 1.1 * v), girth * (0.9 + 2.2 * v ^ 0.8)
            else
                -- Whiskers stream from the muzzle.
                s = -0.02 + 0.17 * v
                side = hand * girth * (0.8 + 3 * v ^ 0.7 + 0.7 * v * sin(v * 7 - phase * 2.4))
                up = girth * (v * 1.6 * cos(v * 6 - phase * 2 + hand))
            end
        end
        -- Both ride one track of coils, so each body follows exactly where its head went.
        local a = phase * 0.2 + who * math.pi - s * 2.5
        local turn = a * coils + who * math.pi
        local r = span * 0.62 + cos(turn) * coil + side
        x, z = cos(a) * r, sin(a) * r
        y = deck + sin(turn) * coil + up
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
    { Type = "Slider", Name = "Sky Height", Min = 0, Max = 500, Key = "k12", Default = 70 },
    { Type = "Slider", Name = "Flight Speed", Min = 0, Max = 60, Key = "k13", Default = 16, ExactMax = true },
    { Type = "Slider", Name = "Coils", Min = 1, Max = 8, Key = "k14", Default = 3, IntOnly = true },
    { Type = "Slider", Name = "Coil Width %", Min = 0, Max = 200, Key = "k15", Default = 100 },
    { Type = "Slider", Name = "Body Girth %", Min = 40, Max = 200, Key = "k16", Default = 100 },
    { Type = "Slider", Name = "Pearl %", Min = 0, Max = 20, Key = "k17", Default = 7 },
}

return M
