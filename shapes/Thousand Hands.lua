-- A giant hand rises under every player and closes its fingers.
local M = { ServerWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Thousand Hands"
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
    local phase = st.phase + (t - st.t) * (c.k13 or 14) * x9.c2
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
    local palm = clamp(c.k11 or 18, 6, 80)
    local length = clamp(c.k12 or 52, 10, 200)
    local thick = clamp(c.k14 or 4, 1, 20)
    local grip = clamp(c.k15 or 85, 10, 100) / 100
    local facing = j * PHI * TAU + phase * 0.08
    local x, y, z
    if u < 0.3 then
        local around, r = v * TAU, sqrt(w) * palm
        x, y, z = cos(around) * r, -thick * (0.5 + v), sin(around) * r
    else
        local s = fract((u - 0.3) / 0.7 * 5)
        local finger = floor((u - 0.3) / 0.7 * 5)
        -- Four fingers on one side, the thumb across from them.
        local heading = finger == 4 and math.pi or (finger - 1.5) * 0.52
        local reach = finger == 4 and length * 0.72 or length * (1 - 0.09 * math.abs(finger - 1.5))
        local close = 0.5 - 0.5 * cos(phase * 0.6 - finger * 0.35 + j * PHI * TAU)
        -- Constant curvature: straight when open, past half a circle when shut.
        local curl = 0.35 + 2.5 * grip * close
        local out = palm - reach / curl * (1 - cos(curl * s))
        local up = reach / curl * sin(curl * s)
        local a = v * TAU
        local knuckle = thick * (1 - 0.35 * s) * (1 + 0.2 * cos(s * TAU * 3))
        out, up = out + cos(a) * knuckle, up + sin(a) * knuckle * 0.5
        local aside = sin(a) * knuckle
        x = cos(heading) * out - sin(heading) * aside
        z = sin(heading) * out + cos(heading) * aside
        y = up
    end
    x, z = x * cos(facing) - z * sin(facing), x * sin(facing) + z * cos(facing)
    local target = base + Vector3.new(x, y + clamp(c.k16 or -4, -40, 60), z)
    if x6.motion_offset then target = target + x6.motion_offset end
    return (target - p.Position) * (x1.k10 * x9.c1), target
end

function M.cleanup(x6)
    if x6.pre then x6.pre[NAME] = nil end
end

M.Controls = {
    { Type = "Slider", Name = "Palm Radius", Min = 6, Max = 80, Key = "k11", Default = 18 },
    { Type = "Slider", Name = "Finger Length", Min = 10, Max = 200, Key = "k12", Default = 52 },
    { Type = "Slider", Name = "Grip Speed", Min = 0, Max = 60, Key = "k13", Default = 14, ExactMax = true },
    { Type = "Slider", Name = "Finger Thickness", Min = 1, Max = 20, Key = "k14", Default = 4 },
    { Type = "Slider", Name = "Grip %", Min = 10, Max = 100, Key = "k15", Default = 85 },
    { Type = "Slider", Name = "Height", Min = -40, Max = 60, Key = "k16", Default = -4 },
}

return M
