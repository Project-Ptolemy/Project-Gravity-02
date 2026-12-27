-- One meteor per player: it falls, bursts on them and climbs back.
local M = { ServerWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Meteor Census"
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
    local j = (slot - 1) % crowd.n
    local base = crowd[j + 1]
    local i = floor((slot - 1) / crowd.n) + 1
    local u, v, w = fract(i * PHI), fract(i * PSI), fract(i * 0.5698402909980532)
    local radius = clamp(c.k11 or 13, 3, 60)
    local height = clamp(c.k12 or 320, 60, 700)
    local blast = clamp(c.k14 or 80, 10, 250)
    local heading = j * PHI * TAU
    local slant = clamp(c.k16 or 130, 0, 300)
    local sky = Vector3.new(cos(heading) * slant, height, sin(heading) * slant)
    local q = fract(phase * 0.3 + j * PSI)
    local latitude, around = 1 - 2 * v, w * TAU + phase
    local ring = sqrt(math.max(0, 1 - latitude * latitude))
    local rock = Vector3.new(cos(around) * ring, latitude, sin(around) * ring) * radius
    if u > 0.55 then
        local back = (u - 0.55) / 0.45
        rock = rock * (1 - 0.75 * back) + sky.Unit * (back * clamp(c.k15 or 120, 0, 300))
    end
    local splash = Vector3.new(cos(around) * blast * sqrt(u), 4 + 26 * v * (1 - u), sin(around) * blast * sqrt(u))
    local target
    if q < 0.45 then target = base + sky * (1 - (q / 0.45) ^ 2) + rock
    elseif q < 0.62 then target = base + rock:Lerp(splash, smooth((q - 0.45) / 0.17))
    else target = base + splash:Lerp(sky + rock, smooth((q - 0.62) / 0.38)) end
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Meteor Radius", Min = 3, Max = 60, Key = "k11", Default = 13 },
    { Type = "Slider", Name = "Fall Height", Min = 60, Max = 700, Key = "k12", Default = 320 },
    { Type = "Slider", Name = "Fall Speed", Min = 0, Max = 40, Key = "k13", Default = 10, ExactMax = true },
    { Type = "Slider", Name = "Blast Radius", Min = 10, Max = 250, Key = "k14", Default = 80 },
    { Type = "Slider", Name = "Tail Length", Min = 0, Max = 300, Key = "k15", Default = 120 },
    { Type = "Slider", Name = "Slant", Min = 0, Max = 300, Key = "k16", Default = 130 },
}

return M
