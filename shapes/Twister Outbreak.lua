-- A swaying tornado drops onto every player.
local M = { ServerWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Twister Outbreak"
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
    local phase = st.phase + (t - st.t) * (c.k13 or 42) * x9.c2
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
    local low = clamp(c.k11 or 9, 2, 60)
    local height = clamp(c.k12 or 170, 30, 500)
    local high = clamp(c.k14 or 75, 10, 250)
    local sway = clamp(c.k15 or 28, 0, 150)
    local h = v
    local r = low + (high - low) * h ^ clamp(c.k16 or 2, 1, 4)
    r = r * (0.86 + 0.14 * sin(u * TAU * 5 + phase))
    -- The narrow foot turns faster than the crown.
    local around = u * TAU + phase * (0.35 + 0.65 * (1 - h)) + h * 5
    local lean = phase * 0.25 + j * PHI * TAU
    local target = base + Vector3.new(cos(around) * r + cos(lean + h * 2) * sway * h,
        h * height - 3, sin(around) * r + sin(lean * 1.3 + h * 2) * sway * h)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Base Radius", Min = 2, Max = 60, Key = "k11", Default = 9 },
    { Type = "Slider", Name = "Twister Height", Min = 30, Max = 500, Key = "k12", Default = 170 },
    { Type = "Slider", Name = "Wind Speed", Min = 0, Max = 100, Key = "k13", Default = 42, ExactMax = true },
    { Type = "Slider", Name = "Top Radius", Min = 10, Max = 250, Key = "k14", Default = 75 },
    { Type = "Slider", Name = "Sway", Min = 0, Max = 150, Key = "k15", Default = 28 },
    { Type = "Slider", Name = "Funnel Curve", Min = 1, Max = 4, Key = "k16", Default = 2 },
}

return M
