-- Prints server-wide shape targets around a synthetic crowd: lune run tools/sample_server.luau
-- One line per frame: shape, frame, then x,y,z,player for each part.
package = { path = "" }
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local function load(path, env)
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local loaded = {}
local env = setmetatable({ require = function(n) return loaded[n] end }, { __index = getfenv() })
local rm = load("tests/robloxmath.lua", env)
env.Vector3, env.CFrame = rm.Vector3, rm.CFrame
env.Color3 = { fromRGB = function() return {} end }
local V = rm.Vector3.new
local config = load("config.lua", env)
local categories = load("ShapeCategories.lua", env)
local base = { V(-150, 3, -70), V(130, 3, -110), V(170, 3, 90), V(10, 3, 130), V(-160, 3, 100) }
local FRAMES, PARTS, FPS = 64, 640, 12
for _, name in categories.order[1].shapes do
	local mod, c = load("shapes/" .. name .. ".lua", env), config.x2[name]
	local ctx, x9 = {}, { c1 = 0.15, c2 = 0.05 }
	for frame = 0, FRAMES - 1 do
		local crowd, center = { n = #base, path = { 1, 2, 3, 4, 5 } }, V(0, 0, 0)
		for i, p in base do
			local a = frame / FPS * 0.35 + i
			crowd[i] = p + V(math.cos(a) * 22, 0, math.sin(a) * 22)
			center += crowd[i]
		end
		crowd.center, crowd.radius = center / #base, 0
		for i = 1, #base do crowd.radius = math.max(crowd.radius, (crowd[i] - crowd.center).Magnitude) end
		ctx.crowd = crowd
		mod.px(frame / FPS, c, ctx, x9, config.x1)
		local out = {}
		for id = 1, PARTS do
			local _, p = mod.f2({ Position = V(0, 50, 0) }, V(0, 50, 0), { id = id }, frame / FPS, c, config.x1, ctx, x9)
			out[id] = string.format("%.1f,%.1f,%.1f", p.X, p.Y, p.Z)
		end
		for i = 1, #base do out[#out + 1] = string.format("%.1f,%.1f,%.1f", crowd[i].X, crowd[i].Y, crowd[i].Z) end
		print(name .. "|" .. frame .. "|" .. table.concat(out, ";"))
	end
end
