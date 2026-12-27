-- A pulsing brain floats over the crowd with a tendril on every player.
local M = { ServerWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Hive Mind"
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
    local phase = st.phase + (t - st.t) * (c.k13 or 18) * x9.c2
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
    local j = (slot - 1) % crowd.n
    local base = crowd[j + 1]
    local i = floor((slot - 1) / crowd.n) + 1
    local u, v, w = fract(i * PHI), fract(i * PSI), fract(i * 0.5698402909980532)
    local radius = clamp(c.k11 or 48, 10, 200)
    local share = clamp(c.k15 or 38, 10, 80) / 100
    local hive = crowd.center + Vector3.new(0, clamp(c.k12 or 170, 30, 600), 0)
    local target
    if u < share then
        local latitude, around = 1 - 2 * v, w * TAU + phase * 0.3
        local flat = sqrt(math.max(0, 1 - latitude * latitude))
        -- Folded, not round: ridges run between the two lobes.
        local fold = 1 + 0.13 * sin(around * 6 + latitude * 9) + 0.07 * sin(phase * 1.5)
        local lobe = cos(around) >= 0 and 0.12 or -0.12
        target = hive + Vector3.new((cos(around) * flat + lobe) * radius * fold, latitude * radius * 0.78 * fold, sin(around) * flat * radius * fold)
    else
        local s = (u - share) / (1 - share)
        s = clamp(s + 0.02 * sin(phase * 2 + v * TAU), 0, 1)
        local slack = clamp(c.k16 or 70, 0, 300)
        local lean = j * PHI * TAU + phase * 0.15
        local middle = (hive + base) * 0.5 + Vector3.new(cos(lean) * slack, -slack * 0.35, sin(lean) * slack)
        local a = hive:Lerp(middle, s)
        local thick = clamp(c.k14 or 6, 0, 30) * (1.25 - s) * (1 + 0.45 * sin(s * 18 - phase * 3))
        local grip = smooth((s - 0.82) / 0.18) * clamp(c.k17 or 14, 0, 60)
        local around = v * TAU + phase * 0.8 * smooth((s - 0.82) / 0.18)
        target = a:Lerp(middle:Lerp(base, s), s)
            + Vector3.new(cos(around) * (thick + grip), 0, sin(around) * (thick + grip))
    end
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Brain Radius", Min = 10, Max = 200, Key = "k11", Default = 48 },
    { Type = "Slider", Name = "Brain Height", Min = 30, Max = 600, Key = "k12", Default = 170 },
    { Type = "Slider", Name = "Pulse Speed", Min = 0, Max = 60, Key = "k13", Default = 18, ExactMax = true },
    { Type = "Slider", Name = "Tendril Thickness", Min = 0, Max = 30, Key = "k14", Default = 6 },
    { Type = "Slider", Name = "Brain Share %", Min = 10, Max = 80, Key = "k15", Default = 38 },
    { Type = "Slider", Name = "Tendril Slack", Min = 0, Max = 300, Key = "k16", Default = 70 },
    { Type = "Slider", Name = "Grip Radius", Min = 0, Max = 60, Key = "k17", Default = 14 },
}

return M
