-- The panel driven through the real loader and engine, with a mouse and with touch.
package.path = "tests/?.lua;" .. package.path
local fixture = require("runtime_fixture")
local env = fixture.env
local checks = 0
local function check(value, message) checks = checks + 1; assert(value, message) end

local delayed = {}
rawset(task, "delay", function(_, callback) delayed[#delayed + 1] = callback end)
game = setmetatable({}, { __index = function(_, key)
	if key == "GetService" then return function(_, name) return env.svc(name) end end
	if key == "HttpGet" then return function(_, url)
		local file = assert(io.open((assert(url:match("/main/(.-)%?cb=")))))
		local source = file:read("a"); file:close()
		return source
	end end
end })
request, isfile, writefile, listfiles = nil, nil, nil, nil
env.svc("StarterGui").SetCore = function() end
local session = {}
getgenv = function() return session end

local other = Instance.new("Player")
other.Name, other.DisplayName, other.UserId = "other", "<b>Other</b>", 2
env.svc("Players").GetPlayers = function() return { env.LocalPlayer, other } end

for _, touch in ipairs({ false, true }) do
	local on = touch and "touch: " or "mouse: "
	fixture.input.TouchEnabled, fixture.input.KeyboardEnabled = touch, not touch
	assert(loadfile("main.lua"))()
	local ctx = assert(session._GRAVITY_CONTEXT, on .. "the script did not start")
	local x1, x5, x6 = ctx.x1, ctx.x5, ctx.x6
	local function press(name) assert(fixture.find(name), on .. "no " .. name).MouseButton1Click:Fire() end
	local function find_text(text)
		for i = #fixture.instances, 1, -1 do
			local inst = fixture.instances[i]
			if inst.Text == text and inst.Parent and inst._destroyed ~= true then return inst end
		end
	end
	-- A toggle's row holds its label and the button that covers it.
	local function toggle(text)
		for _, child in ipairs(assert(find_text(text), on .. "no " .. text).Parent:GetChildren()) do
			if child.ClassName == "TextButton" then child.MouseButton1Click:Fire() end
		end
	end

	-- Every link opens its page, and only that one.
	local links = { shapes = "NavShapes", targets = "NavTargets", motion = "NavMotion", claiming = "NavClaiming",
		partctl = "NavPartcontrol", setups = "NavSetups", settings = "NavSettings", help = "NavHelp" }
	if not touch then links.keybinds = "NavKeybinds" end
	for id, name in pairs(links) do
		press(name)
		for other_id, page in pairs(x5.pages) do check(page.frame.Visible == (other_id == id), on .. name .. " shows only its page") end
	end
	for id in pairs(x5.pages) do check(links[id], on .. id .. " has a link") end

	-- Clicking parts in the world is armed only while Part Control is on screen.
	press("NavShapes")
	check(not x6.pc_active, on .. "parts cannot be selected from another page")
	press("NavPartcontrol")
	check(x6.pc_active, on .. "Part Control arms selection")
	press("Minimise")
	check(not x6.pc_active, on .. "collapsing disarms it")
	local main = fixture.find("Main")
	for _, child in ipairs(main:GetChildren()) do
		if child.Name == "Navigation" or child.Name == "Content" then
			check(not child.Visible, on .. child.Name .. " is hidden behind the title bar")
		end
	end
	press("Minimise")
	check(x6.pc_active, on .. "and opening arms it again")
	check(fixture.find("Navigation").Visible and fixture.find("Content").Visible, on .. "and brings the pages back")
	press("Mode_shape")
	check(x1.PartCtlMode == "shape", on .. "an override is chosen by pressing it")
	press("Mode_normal")
	local count = find_text("0 selected")
	check(count, on .. "the page says how much is selected")
	local part = Instance.new("BasePart", workspace)
	part.Position, part.Size = Vector3.new(0, 20, 0), Vector3.new(4, 4, 4)
	ctx.x4.f4(Vector3.new(0, 30, 0))
	check(ctx.x4.f1(part), "a part is held")
	x6.pc_select(part, true)
	press("Mode_pin")
	check(count.Text == "1 selected, 1 overridden", on .. "and follows the selection: " .. count.Text)
	press("NavMotion")
	check(not x6.pc_active, on .. "leaving the page disarms it")

	-- Shapes.
	press("NavShapes")
	ctx.x4.switch_shape("Torus Knot")
	check(fixture.find("ShapeTitle").Text == "Torus Knot", on .. "a shape chosen elsewhere shows its settings")
	press("CategoryFilter")
	press("Category_favorites")
	check(x1.ShapeCategory == "favorites", on .. "a category is remembered")
	press("Category_all")

	-- Targets.
	press("NavTargets")
	press("Player")
	check(x1.Targets[1] == other and x1.TgtActive and not x1.PI_All, on .. "a player is chosen by pressing them")
	fixture.run.RenderStepped:Fire(1 / 60)
	local hud = fixture.find("StatusLine").Text
	check(hud:find("&lt;b&gt;Other", 1, true) and not hud:find("<b>", 1, true), on .. "a display name cannot style the HUD")
	toggle("Target Everyone")
	check(x1.PI_All and #x1.Targets == 0 and not x1.TgtActive, on .. "Target Everyone replaces the list")
	toggle("Anchor to Self")
	check(x1.AnchorSelf and not x1.PI_All, on .. "and Anchor to Self replaces that")
	toggle("Anchor to Self")

	-- The switch in the sidebar goes through the engine and follows it.
	toggle("Gravity")
	check(x1.Disabled, on .. "the Gravity switch turns the script off")
	fixture.run.RenderStepped:Fire(1 / 60)
	check(fixture.find("StatusLine").Text:find(">Off<", 1, true), on .. "and the HUD says so")
	ctx.x4.apply_disabled(false)
	x5.up()
	toggle("Gravity")
	check(x1.Disabled, on .. "a change made elsewhere reaches the switch")
	toggle("Gravity")

	-- Nothing is reset by one stray press.
	press("NavSettings")
	x1.Damping = 3
	local reset = find_text("Reset All Settings")
	reset.MouseButton1Click:Fire()
	check(x1.Damping == 3 and reset.Text == "Press again to reset", on .. "Reset All Settings asks first")
	delayed[#delayed]()
	check(reset.Text == "Reset All Settings", on .. "the question lapses")
	reset.MouseButton1Click:Fire()
	reset.MouseButton1Click:Fire()
	check(x1.Damping ~= 3, on .. "the second press resets")

	-- Keys.
	if not touch then
		press("NavHelp")
		x1.Keybinds.Recenter = "F7"
		x5.up()
		check(find_text("F7"), "Help names the keys in use")
	else
		x6.b.Position = Vector3.new(0, 30, 0)
		press("DockPause")
		check(x1.Paused, "the dock pauses")
		press("DockPause")
		press("DockOff")
		check(x1.Disabled, "the dock turns the script off")
		press("DockOff")
		press("DockHide")
		check(not fixture.find("DockPlace").Visible and fixture.find("DockHide").Visible, "the dock folds to one button")
		press("DockClear")
	end

	-- Simplified.
	x1.SimpleMode = true
	press("NavMotion")
	check(x5.pages.shapes.frame.Visible and not x5.pages.motion.frame.Visible, on .. "the simplified panel has no Motion page")
	check(not fixture.find("NavMotion").Visible and fixture.find("NavTargets").Visible, on .. "or link")
	x1.SimpleMode = false
	x1.Targets = {}
	ctx.destroy()
end
print(checks .. " panel checks passed")
