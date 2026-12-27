-- One moving chain of heavy links runs through every player.
local M = { ServerWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Soul Chain"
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
    local phase = st.phase + (t - st.t) * (c.k13 or 20) * x9.c2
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
    local link = clamp(c.k11 or 16, 4, 60)
    local width = clamp(c.k12 or 8, 2, 40)
    local thick = clamp(c.k15 or 1.5, 0, 12)
    local r = route(st, crowd, 55)
    local links = math.max(3, floor(r.total / (link * 0.75)))
    local id = floor(u * links)
    local at, f = along(r, (id + 0.5) / links + (st.travel or 0))
    local a, b = r.nodes[at], r.nodes[at % #r.nodes + 1]
    local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
    flat = flat.Magnitude > 1 and flat.Unit or Vector3.new(1, 0, 0)
    -- Alternate links lie flat and stand upright, as a real chain does.
    local side = id % 2 == 0 and Vector3.new(-flat.Z, 0, flat.X) or Vector3.new(0, 1, 0)
    local around = v * TAU
    local arch = clamp(c.k14 or 45, -60, 300) * 4 * f * (1 - f)
    local target = a + (b - a) * f + flat * (cos(around) * link * 0.5)
        + side * (sin(around) * width * 0.5 + (w - 0.5) * thick)
        + Vector3.new(0, arch + clamp(c.k16 or 4, -20, 150), 0)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Link Length", Min = 4, Max = 60, Key = "k11", Default = 16 },
    { Type = "Slider", Name = "Link Width", Min = 2, Max = 40, Key = "k12", Default = 8 },
    { Type = "Slider", Name = "Chain Speed", Min = -80, Max = 80, Key = "k13", Default = 20, ExactMax = true },
    { Type = "Slider", Name = "Arch Height", Min = -60, Max = 300, Key = "k14", Default = 45 },
    { Type = "Slider", Name = "Link Thickness", Min = 0, Max = 120, Key = "k15", Default = 1.5, Div = 10 },
    { Type = "Slider", Name = "Height", Min = -20, Max = 150, Key = "k16", Default = 4 },
}

return M
