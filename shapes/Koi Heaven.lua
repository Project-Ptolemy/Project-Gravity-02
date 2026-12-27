-- Two colossal koi chase each other through the sky above rings of rippling light.
local M = { ServerWide = true, MapWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Koi Heaven"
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
    local ripple = clamp(c.k17 or 16, 0, 40) / 100
    if u < ripple then
        local ring = i % 3
        local r = span * (0.45 + 0.27 * ring)
        local around = v * TAU + phase * 0.1 * (ring % 2 == 0 and 1 or -1)
        x, z = cos(around) * r, sin(around) * r
        y = height(mid.X + x, mid.Z + z) + 6 + 5 * sin(around * 9 + phase * 2 + ring)
    else
        local part = fract((u - ripple) / (1 - ripple) * 7)
        local fish = i % 2
        local girth = span * 0.17 * clamp(c.k14 or 100, 40, 200) / 100
        local fin = span * 0.25 * clamp(c.k15 or 100, 0, 200) / 100
        local s, aside, up
        if part < 0.6 then
            -- Scales sit on hoops, so the body reads as a surface.
            s = floor(v * 22) / 22
            local plump = sin(math.pi * (0.06 + 0.92 * s) ^ 0.62)
            local a = w * TAU
            aside, up = cos(a) * girth * plump, sin(a) * girth * plump * 0.85
        elseif part < 0.82 then
            -- Two long lobes, trailing behind the body.
            local lobe = 2 * w - 1
            s = 0.94 + v * (0.16 + 0.3 * math.abs(lobe)) * fin / (span * 0.25)
            aside, up = lobe * fin * (0.12 + 0.88 * v), sin(v * 5 - phase * 2 + lobe * 2) * fin * 0.16 * v
        elseif part < 0.94 then
            local flap = sin(phase * 1.3) * 0.35
            local side = i % 4 < 2 and 1 or -1
            s = 0.27 + v * 0.13 + w * 0.09
            aside, up = side * (girth * 0.85 + v * fin * 0.8), -v * fin * (0.25 + flap)
        else
            s = 0.28 + w * 0.36
            aside, up = 0, girth * 0.82 + v * fin * 0.35 * sin(w * math.pi)
        end
        aside = aside + girth * 0.95 * s ^ 1.6 * sin(s * 6.5 - phase * 1.9)
        local around = phase * 0.28 + fish * math.pi - s * 1.95
        aside, up = aside * 0.985 - up * 0.17, aside * 0.17 + up * 0.985
        local r = span * 0.66 + aside
        x, z = cos(around) * r, sin(around) * r
        y = world.top + clamp(c.k12 or 70, 10, 500) + girth + up
            + span * 0.3 * clamp(c.k16 or 45, 0, 100) / 100 * sin(around * 2 + phase * 0.15)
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
    { Type = "Slider", Name = "Sky Height", Min = 10, Max = 500, Key = "k12", Default = 70 },
    { Type = "Slider", Name = "Swim Speed", Min = 0, Max = 60, Key = "k13", Default = 16, ExactMax = true },
    { Type = "Slider", Name = "Body Girth %", Min = 40, Max = 200, Key = "k14", Default = 100 },
    { Type = "Slider", Name = "Fin Length %", Min = 0, Max = 200, Key = "k15", Default = 100 },
    { Type = "Slider", Name = "Swell %", Min = 0, Max = 100, Key = "k16", Default = 45 },
    { Type = "Slider", Name = "Ripple Share %", Min = 0, Max = 40, Key = "k17", Default = 16 },
}

return M
