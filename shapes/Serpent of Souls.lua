-- A single enormous serpent threads its body through every player.
local M = { ServerWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Serpent of Souls"
local TAU, PHI, PSI = math.pi * 2, 0.6180339887498949, 0.7548776662466927
local floor, sin, cos, sqrt, clamp = math.floor, math.sin, math.cos, math.sqrt, math.clamp
local function fract(s) return s - floor(s) end
local function smooth(s) s = clamp(s, 0, 1); return s * s * (3 - 2 * s) end

function M.px(t, c, x6, x9)
    x6.pre = x6.pre or {}
    local st = x6.pre[NAME]
    if not st then
        st = { phase = 0, t = t }
        x6.pre[NAME] = st
    end
    local phase = st.phase + (t - st.t) * (c.k13 or 40) * x9.c2
    if phase == phase and math.abs(phase) < math.huge then st.phase = phase end
    st.t = t
    -- Travel is a share of the loop, and the loop changes length as people move.
    st.route = nil
    st.travel = fract((st.travel or 0) + (st.phase - (st.moved or 0)) * 20 / math.max(st.total or 400, 60))
    st.moved = st.phase
end

-- x6.crowd is the engine's list of players in reach. Slots are dealt to them in
-- turn, so every player keeps an even share however many parts are held.
local function crowd_of(x6, cen)
    local crowd = x6.crowd
    if crowd and crowd.n and crowd.n > 0 then return crowd end
    return { cen, n = 1, center = cen, radius = 0, path = { 1 } }
end

-- A closed loop through every player in bearing order. One or two players do not
-- make a loop, so each contributes three waypoints around themselves instead.
local function route(st, crowd, around)
    if st.route then return st.route end
    local nodes = {}
    for i = 1, crowd.n do
        local base = crowd[crowd.path[i] or i] or crowd[i]
        if crowd.n > 2 then nodes[i] = base
        else
            for k = 0, 2 do
                local a = (k / 3 + (i - 1) / 2) * TAU
                nodes[#nodes + 1] = base + Vector3.new(cos(a) * around, 0, sin(a) * around)
            end
        end
    end
    local lengths, total = {}, 0
    for i = 1, #nodes do
        local gap = nodes[i % #nodes + 1] - nodes[i]
        lengths[i] = math.max(gap.Magnitude, 1)
        total = total + lengths[i]
    end
    st.route = { nodes = nodes, lengths = lengths, total = total }
    st.total = total
    return st.route
end

local function along(r, s)
    local distance = fract(s) * r.total
    local count = #r.nodes
    local i = 1
    while i < count and distance > r.lengths[i] do
        distance = distance - r.lengths[i]
        i = i + 1
    end
    return i, clamp(distance / r.lengths[i], 0, 1)
end

function M.f2(p, cen, d, t, c, x1, x6, x9)
    local slot = d.slot or d.id or 1
    local crowd = crowd_of(x6, cen)
    local st = x6.pre and x6.pre[NAME] or { phase = 0 }
    local phase = st.phase
    local i = slot
    local u, v, w = fract(i * PHI), fract(i * PSI), fract(i * 0.5698402909980532)
    local thick = clamp(c.k11 or 14, 3, 60)
    local length = clamp(c.k12 or 72, 20, 95) / 100
    local sway = clamp(c.k14 or 28, 0, 120)
    local coils = clamp(floor(c.k15 or 5), 1, 16)
    local r = route(st, crowd, 70)
    local s = (st.travel or 0) - u * length
    local at, f = along(r, s)
    local count = #r.nodes
    local p0, p1 = r.nodes[(at - 2) % count + 1], r.nodes[at]
    local p2, p3 = r.nodes[at % count + 1], r.nodes[(at + 1) % count + 1]
    local f2, f3 = f * f, f * f * f
    local spine = (p1 * 2 + (p2 - p0) * f + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * f2
        + (p1 * 3 - p0 - p2 * 3 + p3) * f3) * 0.5
    local flat = Vector3.new(p2.X - p1.X, 0, p2.Z - p1.Z)
    flat = flat.Magnitude > 1 and flat.Unit or Vector3.new(1, 0, 0)
    local side = Vector3.new(-flat.Z, 0, flat.X)
    local bend = fract(s) * coils * TAU
    -- Wide head, thin neck, long taper.
    local girth = 1 - 0.85 * u
    if u < 0.06 then girth = 0.55 + (clamp(c.k17 or 220, 100, 400) / 100 - 0.55) * sin(u / 0.06 * math.pi) end
    local around = v * TAU
    local tube = thick * girth * (w < 0.8 and 1 or 0.5)
    local target = spine + side * (sin(bend) * sway + cos(around) * tube)
        + Vector3.new(0, clamp(c.k16 or 14, -20, 200) + (0.5 + 0.5 * cos(bend)) * sway * 0.6 + sin(around) * tube, 0)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Body Thickness", Min = 3, Max = 60, Key = "k11", Default = 14 },
    { Type = "Slider", Name = "Body Length %", Min = 20, Max = 95, Key = "k12", Default = 72 },
    { Type = "Slider", Name = "Slither Speed", Min = -120, Max = 120, Key = "k13", Default = 40, ExactMax = true },
    { Type = "Slider", Name = "Undulation", Min = 0, Max = 120, Key = "k14", Default = 28 },
    { Type = "Slider", Name = "Coils", Min = 1, Max = 16, Key = "k15", Default = 5, IntOnly = true },
    { Type = "Slider", Name = "Height", Min = -20, Max = 200, Key = "k16", Default = 14 },
    { Type = "Slider", Name = "Head Size %", Min = 100, Max = 400, Key = "k17", Default = 220 },
}

return M
