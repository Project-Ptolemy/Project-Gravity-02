-- A black disc covers the whole crowd inside a burning corona, then sinks.
local M = { ServerWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Server Eclipse"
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
    local phase = st.phase + (t - st.t) * (c.k13 or 10) * x9.c2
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
    local radius = math.max(clamp(c.k11 or 150, 30, 500), crowd.radius + clamp(c.k17 or 60, 0, 300))
    local reach = clamp(c.k14 or 90, 0, 300)
    local flares = clamp(floor(c.k15 or 14), 3, 40)
    local sink = clamp(c.k16 or 55, 0, 95) / 100 * (0.5 - 0.5 * cos(phase * 0.35))
    local height = clamp(c.k12 or 220, 30, 600) * (1 - sink)
    local r, around, y
    if u < 0.6 then
        r, around, y = radius * sqrt(v), w * TAU + phase * 0.15, 0
    else
        around = w * TAU
        local flare = (0.5 + 0.5 * cos(around * flares + phase * 1.5)) ^ 2
        r = radius + reach * v * (0.15 + 0.85 * flare)
        y = 8 * sin(around * 3 + phase * 2)
        around = around - phase * 0.25
    end
    local target = crowd.center + Vector3.new(cos(around) * r, height + y, sin(around) * r)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Minimum Radius", Min = 30, Max = 500, Key = "k11", Default = 150 },
    { Type = "Slider", Name = "Hang Height", Min = 30, Max = 600, Key = "k12", Default = 220 },
    { Type = "Slider", Name = "Turn Speed", Min = 0, Max = 60, Key = "k13", Default = 10, ExactMax = true },
    { Type = "Slider", Name = "Corona Reach", Min = 0, Max = 300, Key = "k14", Default = 90 },
    { Type = "Slider", Name = "Corona Flares", Min = 3, Max = 40, Key = "k15", Default = 14, IntOnly = true },
    { Type = "Slider", Name = "Descent %", Min = 0, Max = 95, Key = "k16", Default = 55 },
    { Type = "Slider", Name = "Crowd Margin", Min = 0, Max = 300, Key = "k17", Default = 60 },
}

return M
