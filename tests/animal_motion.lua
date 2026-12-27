-- lune run tools/test_luau.luau tests/animal_motion.lua
package.path = "tests/?.lua;" .. package.path
local rm = require("robloxmath")
Vector3, CFrame = rm.Vector3, rm.CFrame
Color3 = { fromRGB = function() return {} end }
-- How the animals move, on a flat map so only their own motion is measured.
local config = assert(loadfile("config.lua"))()
local x9, core = { c1 = 0.15, c2 = 0.05 }, Vector3.new(0, 50, 0)
local world = { center = Vector3.new(0, 0, 0), radius = 300, ground = 0, top = 60, peaks = {}, height = function() return 0 end }
local FRAMES, PARTS = 600, 240
local function film(name, frames)
	local mod, ctx, shots = assert(loadfile("shapes/" .. name .. ".lua"))(), { world = world }, {}
	for frame = 0, frames do
		mod.px(frame / 60, config.x2[name], ctx, x9, config.x1)
		local shot = {}
		for id = 1, PARTS do
			local _, pos = mod.f2({ Position = core }, core, { id = id }, 0, config.x2[name], config.x1, ctx, x9)
			shot[id] = pos
		end
		shots[frame] = shot
	end
	return shots
end
local checks = 0
local function check(ok, message) checks = checks + 1; assert(ok, message) end
for _, name in ipairs({ "Koi Heaven", "Sky Whale", "Dragon Dance", "Peacock Throne", "World Turtle", "Nine-Tailed Fox",
	"Spirit Stag", "Crane Flight", "Monarch Migration" }) do
	local shots = film(name, FRAMES)
	local jolt, swept = 0, 0
	for frame = 1, FRAMES - 1 do
		for id = 1, PARTS do
			local a, b, c = shots[frame - 1][id], shots[frame][id], shots[frame + 1][id]
			jolt = math.max(jolt, (c - b - (b - a)).Magnitude * 60)
			local r2 = b.X * b.X + b.Z * b.Z
			if r2 > 1 then swept = swept + (b.X * (c.Z - b.Z) - b.Z * (c.X - b.X)) / r2 end
		end
	end
	-- Heads are built on the leading side, so a creature must circle that way round.
	check(swept > 0, name .. ": travels head first")
	check(jolt < 25, name .. ": no snapping, sharpest change " .. math.floor(jolt) .. " studs/s in a frame")
end
-- Hooves: a foot that is down, so not rising or falling, stays where it was set.
local shots, planted, slip = film("Spirit Stag", FRAMES), 0, 0
for frame = 1, FRAMES do
	for id = 1, PARTS do
		local a, b = shots[frame - 1][id], shots[frame][id]
		if a.Y < 6 and math.abs(b.Y - a.Y) < 1e-4 then
			planted = planted + 1
			slip = math.max(slip, Vector3.new(b.X - a.X, 0, b.Z - a.Z).Magnitude * 60)
		end
	end
end
check(planted > FRAMES * 0.5, "the stag keeps its hooves on the ground")
check(slip < 4, "planted hooves do not slide, worst " .. slip .. " studs/s")
print(checks .. " animal motion checks passed")
