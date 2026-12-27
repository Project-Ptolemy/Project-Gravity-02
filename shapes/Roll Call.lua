-- The entire swarm visits one player after another, leaping between them.
local M = { ServerWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Roll Call"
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
    local phase = st.phase + (t - st.t) * (c.k13 or 7) * x9.c2
    if phase == phase and math.abs(phase) < math.huge then st.phase = phase end
    st.t = t
end

-- x6.crowd is the engine's list of players in reach. Slots are dealt to them in
-- turn, so every player keeps an even share however many parts are held.
local function crowd_of(x6, cen)
    local crowd = x6.crowd
    if crowd and crowd.n and crowd.n > 0 then return crowd end
    return { cen, n = 1, center = cen, radius = 0, path = { 1 } }
end

function M.f2(p, cen, d, t, c, x1, x6, x9)
    local slot = d.slot or d.id or 1
    local crowd = crowd_of(x6, cen)
    local st = x6.pre and x6.pre[NAME] or { phase = 0 }
    local phase = st.phase
    local i = slot
    local u, v, w = fract(i * PHI), fract(i * PSI), fract(i * 0.5698402909980532)
    local radius = clamp(c.k11 or 34, 8, 150)
    local leap = clamp(c.k16 or 35, 15, 70) / 100
    -- Parts leave in a stream rather than as one block.
    local clock = phase * 0.5 - u * 0.12
    local visit = floor(clock)
    local q = clock - visit
    local from = crowd[crowd.path[visit % crowd.n + 1] or 1] or crowd[1]
    local to = crowd[crowd.path[(visit + 1) % crowd.n + 1] or 1] or crowd[1]
    local stay = q < 1 - leap
    local hop = stay and 0 or smooth((q - 1 + leap) / leap)
    local crush = stay and sin(q / (1 - leap) * math.pi) or 0
    local r = radius * (1 - clamp(c.k15 or 60, 0, 95) / 100 * crush) * (0.55 + 0.45 * fract(u * 7))
    local latitude = 1 - 2 * v
    local flat = sqrt(math.max(0, 1 - latitude * latitude))
    local around = w * TAU + phase * clamp(c.k14 or 22, 0, 60) * 0.12 * (i % 2 == 0 and 1 or -1)
    local target = from:Lerp(to, hop) + Vector3.new(cos(around) * flat * r,
        latitude * r + 4 * hop * (1 - hop) * clamp(c.k12 or 140, 0, 500), sin(around) * flat * r)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Swarm Radius", Min = 8, Max = 150, Key = "k11", Default = 34 },
    { Type = "Slider", Name = "Leap Height", Min = 0, Max = 500, Key = "k12", Default = 140 },
    { Type = "Slider", Name = "Visit Speed", Min = 0, Max = 40, Key = "k13", Default = 7, ExactMax = true },
    { Type = "Slider", Name = "Spin Speed", Min = 0, Max = 60, Key = "k14", Default = 22, ExactMax = true },
    { Type = "Slider", Name = "Crush %", Min = 0, Max = 95, Key = "k15", Default = 60 },
    { Type = "Slider", Name = "Leap Share %", Min = 15, Max = 70, Key = "k16", Default = 35 },
}

return M
