-- A sheet of debris flows over streets and rooftops, with rings of waves spreading from every player.
local M = { ServerWide = true, MapWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Living Tide"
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
    local phase = st.phase + (t - st.t) * (c.k13 or 20) * x9.c2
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
    -- Fourteen rings, each holding parts in step with its length, so a wave lifts whole circles.
    local ring = math.min(floor(sqrt(u) * 14) + 1, 14)
    local r = span * ring / 14
    local around = v * TAU + phase * 0.3 * clamp(c.k16 or 30, 0, 100) / 100 * (ring % 2 == 0 and 1 or -1)
    x, z = cos(around) * r, sin(around) * r
    local tall, long = clamp(c.k14 or 62, 0, 160), clamp(c.k15 or 190, 20, 400)
    local px, pz = mid.X + x, mid.Z + z
    local function crest(cx, cz, reach, shift)
        local gap = sqrt((px - cx) ^ 2 + (pz - cz) ^ 2)
        return (0.5 + 0.5 * cos(gap / long * TAU - phase * 1.6 + shift)) ^ 3 * math.exp(-gap / reach)
    end
    local lift = crest(mid.X, mid.Z, span * 1.4, 0)
    local crowd = x6.crowd
    if crowd and not crowd.empty then
        -- Eight sources keep the cost flat on a full server.
        for j = 1, math.min(crowd.n, 8) do
            lift = lift + 0.6 * crest(crowd[j].X, crowd[j].Z, long * 0.35, j * 0.7)
        end
    end
    y = height(px, pz) + clamp(c.k12 or 7, 1, 80) + tall * math.min(lift, 2.2)
    local target = Vector3.new(mid.X + x, y, mid.Z + z)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Map Coverage %", Min = 30, Max = 200, Key = "k11", Default = 100 },
    { Type = "Slider", Name = "Hover Height", Min = 1, Max = 80, Key = "k12", Default = 7 },
    { Type = "Slider", Name = "Wave Speed", Min = 0, Max = 60, Key = "k13", Default = 20, ExactMax = true },
    { Type = "Slider", Name = "Wave Height", Min = 0, Max = 160, Key = "k14", Default = 62 },
    { Type = "Slider", Name = "Wave Length", Min = 20, Max = 400, Key = "k15", Default = 190 },
    { Type = "Slider", Name = "Drift %", Min = 0, Max = 100, Key = "k16", Default = 30 },
}

return M
