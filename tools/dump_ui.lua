-- Builds the real desktop and mobile panels against the test fixture and prints
-- one instance tree per page as JSON. tools/preview_ui.py turns that into a page.
package.path = "tests/?.lua;" .. package.path
local fixture = require("runtime_fixture")
local env, svc = fixture.env, fixture.env.svc

-- Tweens land on their goal at once, so a preview shows the settled state.
svc("TweenService").Create = function(_, inst, _, goal)
	return { Play = function() for k, v in pairs(goal) do inst[k] = v end end, Cancel = function() end, Completed = env.newEvent() }
end

local KEYS = { "Name", "ClassName", "Visible", "Position", "Size", "AnchorPoint", "BackgroundColor3", "BackgroundTransparency",
	"Text", "PlaceholderText", "TextColor3", "TextSize", "Font", "TextXAlignment", "TextYAlignment", "TextWrapped", "TextTransparency", "RichText",
	"AutomaticSize", "ClipsDescendants", "ZIndex", "LayoutOrder", "SortOrder", "Padding", "FillDirection", "HorizontalAlignment",
	"VerticalAlignment", "CellSize", "CellPadding", "CornerRadius", "Color", "Thickness", "PaddingLeft", "PaddingRight", "PaddingTop",
	"PaddingBottom", "Scale", "Rotation", "BorderSizePixel", "Enabled", "ScrollBarThickness", "TextScaled", "TextTruncate" }
local function json(v)
	local t = type(v)
	if t == "string" then
		return '"' .. v:gsub('[%c"\\]', function(c) return string.format("\\u%04x", string.byte(c)) end) .. '"'
	elseif t == "number" or t == "boolean" then return tostring(v)
	elseif t ~= "table" then return "null" end
	if rawget(v, "__c3") then return string.format("[%.4f,%.4f,%.4f]", v.R, v.G, v.B) end
	if rawget(v, "__v2") then return string.format("[%g,%g]", v.X, v.Y) end
	if rawget(v, "__udim2") then return string.format("[%g,%g,%g,%g]", v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset) end
	if rawget(v, "__udim") then return string.format("[%g,%g]", v.Scale, v.Offset) end
	if rawget(v, "__enum") then return json(v.Name) end
	return "null"
end
local born = {}
local function dump(inst)
	local out = {}
	for _, key in ipairs(KEYS) do
		local ok, value = pcall(function() return inst[key] end)
		local text = ok and value ~= nil and json(value) or "null"
		if text ~= "null" then out[#out + 1] = json(key) .. ":" .. text end
	end
	local children = inst:GetChildren()
	table.sort(children, function(a, b) return (born[a] or 0) < (born[b] or 0) end)
	local kids = {}
	for i, child in ipairs(children) do kids[i] = dump(child) end
	return "{" .. table.concat(out, ",") .. ',"children":[' .. table.concat(kids, ",") .. "]}"
end

local trees = {}
for _, dir in ipairs({ "", "mobilever/" }) do
	fixture.instances = {}
	local config = assert(loadfile("config.lua"))()
	local x1, x2 = config.x1, config.x2
	x1.S = x2
	local anim = {}
	for _, k in ipairs({ "HOVER", "PRESS", "RELEASE", "TOGGLE", "TINT", "SLIDE", "OPEN", "OPEN_POP", "CLOSE", "CLOSE_POP", "ROLL", "FOLD", "UNFOLD", "RESCALE" }) do anim[k] = TweenInfo.new(0) end
	local shapes = {}
	local function load_module(p) return assert(loadfile(p))() end
	local ctx = {
		v1 = svc("UserInputService"), v2 = svc("Players"), v3 = svc("RunService"), v4 = svc("Workspace"), v5 = svc("StarterGui"),
		v6 = svc("TweenService"), v7 = svc("ContextActionService"), v8 = env.LocalPlayer, v9 = env.newInstance("Mouse", nil),
		x1 = x1, x2 = x2, x9 = { c1 = 0.15, c2 = 0.05, c3 = 0.01, c4 = 0.2, c5 = 0.6, c6 = 0.8, c7 = 0.1, c8 = 0.25 },
		x6 = { c = {}, a = {}, n = 214, f = 0, claim_queue = {}, active_array = {}, run_connections = {}, pre = {}, pre_buffer = {}, pi_targets = {}, ex_nodes = {},
			sculptor_selected = {}, sculptor_highlights = {}, f1_connections = {}, transition_time = 0, transition_dur = 2,
			crowd = { n = 5 } },
		x4 = { part_status = function() return 12, 3, 0 end },
		favorites = { ["Black Hole v2"] = true, ["Server Eclipse"] = true }, save_favs = function() end, save_settings = function() end,
		get_shape = function(n)
			if shapes[n] == nil then local f = loadfile("shapes/" .. n .. ".lua"); shapes[n] = f and f() or false end
			return shapes[n] or nil
		end,
		local_shapes = {}, loaded_shapes = shapes, load_module = load_module, custom_shapes = {}, shape_categories = load_module("ShapeCategories.lua"),
		is_mobile = dir ~= "", SUB_DIR = dir, reset_config = function() end, ANIM = anim,
	}
	x1.k6 = "Server Eclipse"
	ctx.plugin_controls = load_module("PluginControls.lua")
	ctx.reset_shape = function() end
	ctx.storage = { read = function() return { setups = { { name = "Slow eclipse", shape = "Server Eclipse" }, { name = "Tight black hole", shape = "Black Hole v2" } } } end }
	ctx.setups = load_module("Setups.lua").create(ctx)
	local x5 = load_module("UI.lua")(ctx)
	ctx.x5 = x5
	ctx.x8 = { core_actions = { { id = "Recenter", label = "Move Core Here" }, { id = "Reset", label = "Stop and Release" } } }
	x5.st()
	fixture.run.RenderStepped:Fire(1 / 60)
	local gui, views = x5.g, {}
	local function shot(name)
		for i, inst in ipairs(fixture.instances) do born[inst] = i end
		views[#views + 1] = json(name) .. ":" .. dump(gui)
	end
	for _, id in ipairs({ "shapes", "targets", "motion", "claiming", "partctl", "setups", "keybinds", "settings", "help" }) do
		if x5.pages[id] then
			x5.show(id)
			shot(id)
		end
	end
	x5.show("shapes")
	fixture.find("Minimise").MouseButton1Click:Fire()
	shot("minimised")
	fixture.find("Minimise").MouseButton1Click:Fire()
	fixture.find("CustomShapeEntry").MouseButton1Click:Fire()
	shot("custom shape")
	trees[#trees + 1] = json(dir == "" and "desktop" or "mobile") .. ":{" .. table.concat(views, ",") .. "}"
end
print("UITREE{" .. table.concat(trees, ",") .. "}")
