-- Server-wide shapes: every player gets a share, wherever they stand, and the
-- category list files every shipped shape exactly once.
-- lune run tools/test_luau.luau tests/server_shapes.lua
package.path = "tests/?.lua;" .. package.path
local rm = require("robloxmath")
Vector3, CFrame = rm.Vector3, rm.CFrame
Color3 = { fromRGB = function() return {} end }
local config = assert(loadfile("config.lua"))()
local categories = assert(loadfile("ShapeCategories.lua"))()
local validator = assert(loadfile("CustomShapes.lua"))()
local checks = 0
local function check(ok, message) checks = checks + 1; assert(ok, message) end

local filed = {}
for _, group in ipairs(categories.order) do
	for _, name in ipairs(group.shapes) do
		check(config.x2[name], name .. " is filed but does not ship")
		check(not filed[name], name .. " is filed twice")
		filed[name] = true
	end
end
for name in pairs(config.x2) do check(filed[name], name .. " has no category") end
check(categories.category("Something of mine") == "custom", "unknown shapes are custom")
local groups = categories.group({ Megalodon = {}, Tsunami = {}, Mine = {} }, { Tsunami = true }, "", "all")
check(#groups == 3 and groups[1].id == "favorites" and groups[2].id == "creatures" and groups[3].id == "custom",
	"favourites lead, then categories, then custom")
check(#categories.group(config.x2, {}, "(", "all") == 0, "a typed bracket is text, not a pattern")
check(#categories.group(config.x2, {}, "creature")[1].names > 5, "a category name finds its shapes")

local x9 = { c1 = 0.15, c2 = 0.05 }
local core = Vector3.new(0, 50, 0)
local function crowd_from(points)
	local crowd, center = { n = #points, path = {} }, Vector3.new(0, 0, 0)
	for i, p in ipairs(points) do crowd[i] = p; crowd.path[i] = i; center = center + p end
	crowd.center, crowd.radius = center / #points, 0
	for _, p in ipairs(points) do crowd.radius = math.max(crowd.radius, (p - crowd.center).Magnitude) end
	return crowd
end
local function finite(v) return v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e5 end
local scattered = { Vector3.new(0, 5, 0), Vector3.new(320, 12, 40), Vector3.new(260, 60, 330), Vector3.new(-80, 5, 300), Vector3.new(-250, 90, 20) }
-- These enclose or hang over the crowd as a whole instead of touching each member.
local town = { { -200, 90, 60 }, { 40, -170, 110 }, { 180, 60, 35 }, { -40, 150, 80 } }
local function surface(x, z)
	-- Sloped like the engine's 48-stud grid, which never has a sheer wall.
	local y = 0
	for _, b in ipairs(town) do
		local out = math.max(math.abs(x - b[1]), math.abs(z - b[2])) - 24
		y = math.max(y, b[3] * math.clamp(1 - out / 48, 0, 1))
	end
	return y
end
local peaks = {}
for _, b in ipairs(town) do peaks[#peaks + 1] = Vector3.new(b[1], b[3], b[2]) end
local function world_from(height, points)
	return { center = Vector3.new(0, 0, 0), radius = 300, ground = 0, top = 110, height = height, peaks = points }
end
local worlds = { world_from(surface, peaks), world_from(function() return 0 end, {}), false }
local animals = { ["Koi Heaven"] = true, ["Sky Whale"] = true, ["Dragon Dance"] = true, ["Peacock Throne"] = true,
	["World Turtle"] = true, ["Nine-Tailed Fox"] = true, ["Spirit Stag"] = true, ["Crane Flight"] = true, ["Monarch Migration"] = true }
local drapes = { ["Falling Galaxy"] = true, ["Living Tide"] = true }
local shared = { ["Server Eclipse"] = true, ["Grand Colosseum"] = true, ["Roll Call"] = true }
for _, name in ipairs(categories.order[1].shapes) do
	local mod = assert(loadfile("shapes/" .. name .. ".lua"))()
	-- map_shapes.lua and map_animals.lua run the map-wide ones, side by side with this.
	if (mod.MapWide and (animals[name] and "animals" or "scenes") or nil) ~= MAP_SHAPES then continue end
	check(validator.validate_module(mod) and mod.ServerWide and mod.AlwaysProcess, name .. " declares its reach")
	local defaults, low, high = config.x2[name], {}, {}
	for _, ctl in ipairs(mod.Controls) do
		check(defaults[ctl.Key] == ctl.Default, name .. ": saved default matches " .. ctl.Name)
		low[ctl.Key], high[ctl.Key] = ctl.Min / (ctl.Div or 1), ctl.Max / (ctl.Div or 1)
	end
	local function target(c, ctx, id)
		local _, pos = mod.f2({ Position = core }, core, { id = id }, 0, c, config.x1, ctx, x9)
		return pos
	end
	for _, c in ipairs({ defaults, low, high }) do
		for _, points in ipairs({ {}, { scattered[2] }, { scattered[1], scattered[1] }, scattered }) do
			local world = worlds[1 + (#points + (c == low and 1 or 0)) % 3]
			if #points == 0 then world = worlds[3] elseif #points == 2 then world = worlds[2] end
			local ctx = { crowd = #points > 0 and crowd_from(points) or nil, world = mod.MapWide and world or nil }
			for _, t in ipairs({ 0, 0.4, 17, -6 }) do
				mod.px(t, c, ctx, x9, config.x1)
				for id = 1, 60 do check(finite(target(c, ctx, id)), name .. ": finite at every limit and crowd size") end
			end
		end
	end
	local ctx, nearest = { crowd = crowd_from(scattered), world = mod.MapWide and worlds[1] or nil }, {}
	local sectors, low_y = {}, math.huge
	local previous, step, moved = {}, 0, 0
	for frame = 0, 1500 do
		mod.px(frame / 60, defaults, ctx, x9, config.x1)
		for id = 1, 150 do
			if frame % 10 == 0 or id <= 25 then
				local pos = target(defaults, ctx, id)
				if mod.MapWide then
					if math.sqrt(pos.X ^ 2 + pos.Z ^ 2) > 110 then
						sectors[math.floor((math.atan2(pos.Z, pos.X) + math.pi) / (math.pi / 4)) % 8] = true
					end
					low_y = math.min(low_y, pos.Y)
					if drapes[name] then check(pos.Y > surface(pos.X, pos.Z), name .. ": stays above the roofs") end
				end
				for i, player in ipairs(scattered) do
					local gap = (pos - player).Magnitude
					if not nearest[i] or gap < nearest[i] then nearest[i] = gap end
				end
				if id <= 25 then
					if previous[id] then
						local distance = (pos - previous[id]).Magnitude
						step = math.max(step, distance); moved = moved + distance
					end
					previous[id] = pos
				end
			end
		end
	end
	check(moved / 25 > 30, name .. ": parts move")
	check(step * 60 < 900 or name == "Soul Chain" or name == "Serpent of Souls", name .. ": no teleporting, peak " .. math.floor(step * 60) .. " studs/s")
	if mod.MapWide then
		local covered = 0
		for _ in pairs(sectors) do covered = covered + 1 end
		-- An animal gets round the map over time; this film is shorter than a lap.
		check(covered >= (animals[name] and 6 or 8), name .. ": spans the map in every direction, not " .. covered .. " of 8")
		check(low_y > -1, name .. ": stays above the ground")
	elseif not shared[name] or name == "Roll Call" then
		for i = 1, #scattered do check(nearest[i] < 60, name .. ": reaches player " .. i .. ", nearest " .. math.floor(nearest[i])) end
	end
end
print(checks .. " server-wide shape and category checks passed")
