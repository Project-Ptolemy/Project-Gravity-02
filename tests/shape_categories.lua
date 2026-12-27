-- Every shipped shape is filed under exactly one category, and both shape lists draw
-- each heading directly above its own shapes.
package.path = "tests/?.lua;" .. package.path
local fixture = require("runtime_fixture")
local env, svc = fixture.env, fixture.env.svc
local checks = 0
local function check(ok, message)
	checks = checks + 1
	assert(ok, message)
end

local categories = assert(loadfile("ShapeCategories.lua"))()
local config = assert(loadfile("config.lua"))()
local filed = {}
for _, group in ipairs(categories.order) do
	check(#group.shapes > 0, group.id .. " is empty")
	for _, name in ipairs(group.shapes) do
		check(not filed[name], name .. " is filed twice")
		filed[name] = group.id
		check(loadfile("shapes/" .. name .. ".lua"), name .. " has no module")
	end
end
for name in pairs(config.x2) do check(filed[name], name .. " has no category") end

for _, dir in ipairs({ "", "mobilever/" }) do
	fixture.instances = {}
	local anim = setmetatable({}, { __index = function() return TweenInfo.new(0) end })
	local x1, x2 = config.x1, config.x2
	x1.S, x1.k6, x1.ShapeCategory = x2, "Tsunami", "all"
	local ctx = {
		v1 = svc("UserInputService"), v2 = svc("Players"), v3 = svc("RunService"), v4 = svc("Workspace"), v5 = svc("StarterGui"),
		v6 = svc("TweenService"), v7 = svc("ContextActionService"), v8 = env.LocalPlayer, v9 = env.newInstance("Mouse", nil),
		x1 = x1, x2 = x2, x9 = {}, favorites = { Tsunami = true }, save_favs = function() end, save_settings = function() end,
		x6 = { c = {}, a = {}, n = 0, claim_queue = {}, active_array = {}, pre = {}, sculptor_selected = {}, sculptor_highlights = {}, f1_connections = {} },
		get_shape = function() end, local_shapes = {}, loaded_shapes = {}, custom_shapes = {}, shape_categories = categories,
		load_module = function(p) return assert(loadfile(p))() end, is_mobile = dir ~= "", SUB_DIR = dir, reset_config = function() end, ANIM = anim,
	}
	local ui = assert(loadfile(dir .. "UI.lua"))()(ctx)
	ctx.x5 = ui
	ui.st()
	local list
	for _, inst in ipairs(fixture.instances) do
		if inst.Name == "CategoryHeading" and inst.Parent then list = inst.Parent end
	end
	check(list, dir .. " has no category headings")
	local rows, layout = {}, nil
	for _, child in ipairs(list:GetChildren()) do
		if child.ClassName == "UIListLayout" then layout = child else rows[#rows + 1] = child end
	end
	check(layout.SortOrder == Enum.SortOrder.LayoutOrder, dir .. " list still sorts by name")
	table.sort(rows, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
	local headings, since = 0, 1
	for i, row in ipairs(rows) do
		check(row.LayoutOrder == i, dir .. " rows share a place")
		if row.Name == "CategoryHeading" then
			check(since > 0, dir .. " two headings touch")
			headings, since = headings + 1, 0
		else since = since + 1 end
	end
	check(headings == #categories.order + 1, dir .. " headings: " .. headings)
	ui.g:Destroy()
end
print(checks .. " shape category checks passed")
