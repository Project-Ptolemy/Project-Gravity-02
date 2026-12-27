-- A cherry tree as big as the map sheds petals that settle on the roofs and flow back to its roots.
local M = { ServerWide = true, MapWide = true, ContinuousMotion = true, AlwaysProcess = true }
local NAME = "Eternal Sakura"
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
    local tall = span * clamp(c.k12 or 95, 30, 200) / 100
    local base = height(mid.X, mid.Z)
    local fall = clamp(c.k14 or 20, 0, 60) / 100
    local trunk = span * 0.06
    local s = fract(i * 0.8191725133961645)
    local function bough(k)
        -- Seven clouds of blossom: one crown, six around it at two heights.
        if k == 0 then return 0, 0, 1 end
        return (0.44 + 0.12 * (k % 2)) * span, k / 6 * TAU, k % 2 == 0 and 0.84 or 0.62
    end
    if u < fall then
        local q = fract(v + phase * 0.05)
        local drift = 0.5 + clamp(c.k15 or 55, 0, 100) / 100 * 0.9
        local near, far = span * (0.15 + 0.4 * w), span * (0.3 + w * 0.7) * drift
        local crown = base + tall * 0.78
        local r, land, lift
        if q < 0.7 then
            local k = q / 0.7
            r, land, lift = near + (far - near) * k + sin(k * TAU * 3 + s * 9) * span * 0.04 * sin(k * math.pi), k, 0
        elseif q < 0.85 then
            local k = (q - 0.7) / 0.15
            r, land, lift = far + (trunk - far) * k, 1, 0
        elseif q < 0.94 then
            r, land, lift = trunk, 1, (q - 0.85) / 0.09
        else
            r, land, lift = trunk + (near - trunk) * (q - 0.94) / 0.06, 1, 1
        end
        local around = s * TAU + q * TAU
        x, z = cos(around) * r, sin(around) * r
        local floor_y = height(mid.X + x, mid.Z + z) + 3
        y = crown + (floor_y - crown) * land * (1 - lift)
    else
        local part = (u - fall) / (1 - fall)
        local sway = sin(phase * 0.5) * span * 0.025
        if part < 0.15 then
            -- Bark spirals upward from flared roots.
            local a = (i % 5) / 5 * TAU + v * 4 + phase * 0.12
            local r = trunk * (0.75 + 2.6 * (1 - v) ^ 5)
            x, y, z = cos(a) * r, base + v * tall * 0.62, sin(a) * r
            x = x + sway * v * v
        else
            local k = i % 7
            local out, a, level = bough(k)
            a = a + sin(phase * 0.3 + k) * 0.05
            local cx, cy, cz = cos(a) * out, level * tall, sin(a) * out
            if part < 0.27 then
                local q = v
                local root = tall * 0.42
                x, z = cx * q, cz * q
                y = base + root + (cy - root) * (q * (1.5 - 0.5 * q))
                local thick = trunk * 0.5 * (1 - 0.7 * q)
                x, z = x + cos(w * TAU) * thick, z + sin(w * TAU) * thick
            else
                local size = span * 0.21 * clamp(c.k16 or 100, 40, 180) / 100 * (k == 0 and 1.25 or 1)
                size = size * (1 + 0.04 * sin(phase * 0.8 + k * 2))
                local up = 1 - 1.45 * v
                local flat = sqrt(math.max(0, 1 - up * up)) * size * (1 + 0.1 * sin(w * TAU * 5))
                local b = w * TAU + phase * 0.1
                x, y, z = cx + cos(b) * flat, base + cy + up * size * 0.7, cz + sin(b) * flat
            end
            x = x + sway
        end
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
    { Type = "Slider", Name = "Tree Height %", Min = 30, Max = 200, Key = "k12", Default = 95 },
    { Type = "Slider", Name = "Wind Speed", Min = 0, Max = 60, Key = "k13", Default = 16, ExactMax = true },
    { Type = "Slider", Name = "Petal Share %", Min = 0, Max = 60, Key = "k14", Default = 20 },
    { Type = "Slider", Name = "Petal Drift %", Min = 0, Max = 100, Key = "k15", Default = 55 },
    { Type = "Slider", Name = "Blossom Size %", Min = 40, Max = 180, Key = "k16", Default = 100 },
}

return M
