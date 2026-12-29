-- Saved setups through the actual loader and both panels.
package.path = "tests/?.lua;" .. package.path
local fixture = require("runtime_fixture")
local checks = 0
local function check(value, message) checks = checks + 1; assert(value, message) end
warn = function() end

local module = assert(loadfile("Setups.lua"))()
check(module.pack("hello") == "aGVsbG8" and module.unpack("aGVsbG8") == "hello", "codes are base64 without padding")
local bytes = {}
for i = 0, 255 do bytes[#bytes + 1] = string.char(i) end
for cut = 0, 3 do
	local text = table.concat(bytes):sub(1, 256 - cut)
	check(module.unpack(module.pack(text)) == text, "every byte and length survives")
end
check(module.unpack("a*b_") == nil and module.unpack("abcde") == nil, "damaged codes are refused")

-- JSON stands in as a table copy kept under a printable key.
local function copy(v)
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in pairs(v) do out[k] = copy(x) end
	return out
end
local texts, files = {}, {}
local http = fixture.env.svc("HttpService")
http.JSONEncode = function(_, value) texts[#texts + 1] = copy(value); return "json" .. #texts end
http.JSONDecode = function(_, text) return copy(assert(texts[tonumber(text:match("^json(%d+)$"))], "bad json")) end
isfile = function(path) return files[path] ~= nil end
readfile = function(path) return files[path] end
writefile = function(path, text) files[path] = text end
task.delay = function(_, callback) callback() end
game.HttpGet = function(_, url)
	local file = assert(io.open((assert(url:match("/main/(.-)%?cb=")))))
	local source = file:read("a"); file:close()
	return source
end
local function code(value) texts[#texts + 1] = value; return "GRAVITY1:" .. module.pack("json" .. #texts) end

for _, mobile in ipairs({ false, true }) do
	fixture.input.TouchEnabled, fixture.input.KeyboardEnabled = mobile, not mobile
	files = {}
	assert(loadfile("main.lua"))()
	local ctx = assert(getgenv()._GRAVITY_CONTEXT)
	local x1, x2, setups = ctx.x1, ctx.x2, assert(ctx.setups, "the session has setups")
	local defaults = copy(x2.Tsunami)

	-- Save through the panel, change everything, load it back.
	ctx.x4.switch_shape("Tsunami")
	x2.Tsunami.k11, x1.Damping, x1.TimeScale, x1.SlotMode = 260, 2, -1, "Distance"
	x1.BlendEnabled, x1.BlendShape, x1.BlendWeight, x2["Black Hole"].k11 = true, "Black Hole", 40, 55
	ctx.x5.show("setups")
	assert(fixture.find("SetupName")).Text = "  My wave \n"
	assert(fixture.find("SaveSetup")).MouseButton1Click:Fire()
	check(#setups.list() == 1 and setups.list()[1].name == "My wave", "the typed name is trimmed")
	check(files["GravitySetups.json"], "setups are written to their own file")
	ctx.x4.switch_shape("Torus Knot")
	x2.Tsunami.k11, x2.Tsunami.k12, x1.Damping, x1.TimeScale, x1.SlotMode = 100, 1, 0, 1, "Claim"
	x1.BlendEnabled, x1.BlendShape, x2["Black Hole"].k11 = false, "Tesseract", 20
	local someone = { Name = "someone", DisplayName = "Someone" }
	x1.Targets[1], x1.RuleName = someone, "brick"
	local block = x2.Tsunami
	assert(fixture.find("LoadSetup")).MouseButton1Click:Fire()
	check(x1.k6 == "Tsunami" and x2.Tsunami.k11 == 260 and x2.Tsunami.k12 == defaults.k12, "the shape and its settings return")
	check(x2.Tsunami == block, "settings change in place, so Part Control keeps its reference")
	check(x1.Damping == 2 and x1.TimeScale == -1 and x1.SlotMode == "Distance", "so does the way parts follow")
	check(x1.BlendEnabled and x1.BlendShape == "Black Hole" and x1.BlendWeight == 40 and x2["Black Hole"].k11 == 55, "and the blend")
	check(x1.Targets[1] == someone and x1.RuleName == "brick", "targets and claim rules are left alone")
	table.clear(x1.Targets)

	-- Names.
	check(setups.save("my WAVE") and #setups.list() == 1, "saving under an existing name updates it")
	check(setups.save("").name == "Tsunami" and setups.save(nil).name == "Tsunami 2", "without a name the shape's is numbered")
	local long = setups.save(("é"):rep(40)).name
	check(utf8.len(long) == 20, "a long name is cut between characters")

	-- Codes, ours and hostile ones.
	local shared = setups.export("My wave")
	check(shared:match("^GRAVITY1:[%w_%-]+$"), "a code is one unbroken word")
	assert(fixture.find("SetupName")).Text = " " .. shared:sub(1, 12) .. "\n" .. shared:sub(13)
	assert(fixture.find("SaveSetup")).MouseButton1Click:Fire()
	check(setups.find("My wave 2") and x1.k6 == "Tsunami", "a pasted code joins the list under a free name")
	for _, bad in ipairs({ "", "GRAVITY1:", "GRAVITY1:!!", shared:sub(1, 13), code({ shape = 4 }), code({ shape = "Not a shape" }) }) do
		local before = #setups.list()
		check(not setups.import(bad) and #setups.list() == before, "refused: " .. bad)
	end
	local odd = assert(setups.import(code({ name = "Odd", shape = "Tsunami", settings = { k11 = 1e9, k12 = "x", k13 = 0 / 0, evil = 1 },
		physics = { Damping = 99, MaxSpeed = 0 / 0, SlotMode = "Nope", AggressiveClaim = true, k6 = "Killer" } })))
	x1.MaxSpeed = 700
	check(setups.apply(odd.name), "a code with bad values still loads")
	check(x2.Tsunami.k11 < 1e6 and x2.Tsunami.k12 == defaults.k12 and x2.Tsunami.k13 == defaults.k13 and x2.Tsunami.evil == nil,
		"out of range is limited, wrong types fall back, unknown keys are dropped")
	check(x1.Damping == 5 and x1.MaxSpeed == 700 and x1.SlotMode == "Distance" and x1.AggressiveClaim == false and x1.k6 == "Tsunami",
		"a code cannot reach settings outside a setup")
	local lost = assert(setups.import(code({ name = "Lost blend", shape = "Tsunami", blend = "Gone", physics = { BlendEnabled = true } })))
	local ok, note = setups.apply(lost.name)
	check(ok and note:find("Gone") and x1.BlendEnabled == false, "a missing blend shape is reported and left out")

	-- One shape back to its defaults.
	x2.Tsunami.k11, x2["Black Hole"].k11 = 111, 77
	ctx.x5.show("shapes")
	ctx.x5.up()
	local reset
	for _, inst in ipairs(fixture.instances) do
		if inst.Text == "Reset This Shape" and inst.Parent then reset = inst end
	end
	reset.MouseButton1Click:Fire()
	check(x2.Tsunami.k11 == defaults.k11 and x2["Black Hole"].k11 == 77, "Reset This Shape leaves the others alone")

	-- Deleting asks once, and the list survives a restart.
	local count = #setups.list()
	task.delay = function() end
	ctx.x5.show("setups")
	local close = assert(fixture.find("DeleteSetup"))
	close.MouseButton1Click:Fire()
	check(#setups.list() == count and close.Text == "Sure?", "the first press only asks")
	close.MouseButton1Click:Fire()
	check(#setups.list() == count - 1, "the second deletes")
	task.delay = function(_, callback) callback() end
	ctx.destroy()
	assert(loadfile("main.lua"))()
	ctx = assert(getgenv()._GRAVITY_CONTEXT)
	check(#ctx.setups.list() == count - 1 and ctx.setups.apply("My wave") and ctx.x2.Tsunami.k11 == 260, "setups survive a restart")
	ctx.destroy()
	texts[#texts + 1] = { version = 1, setups = { 5, { shape = false }, { name = "ok", shape = "Tsunami" }, { name = "OK", shape = "Tsunami" } } }
	files["GravitySetups.json"] = "json" .. #texts
	assert(loadfile("main.lua"))()
	ctx = assert(getgenv()._GRAVITY_CONTEXT)
	check(#ctx.setups.list() == 1, "damaged entries are skipped")
	ctx.x1.SimpleMode = true
	ctx.x5.up()
	ctx.x5.show("setups")
	check(fixture.find("SaveSetup") == nil, "the simplified panel stays simple")
	ctx.destroy()
end
print(checks .. " saved setup checks passed")
