-- Dropped connections, error pages and slow downloads, through the actual loader.
package.path = "tests/?.lua;" .. package.path
local fixture = require("runtime_fixture")
local checks = 0
local function check(value, message) checks = checks + 1; assert(value, message) end

warn = function() end
local notices = {}
rawset(fixture.env.svc("StarterGui"), "SetCore", function(_, _, info) if info.Title:find("could not start") then notices[#notices + 1] = info end end)
local clock = 0
os.clock = function() return clock end
local waits = 0
task.wait = function() waits = waits + 1; return 0 end
task.defer = function(callback) callback() end

local requests, respond = {}, nil
local function read(path)
	local file = assert(io.open(path), path)
	local source = file:read("a"); file:close()
	return source
end
game.HttpGet = function(_, url)
	local path = assert(url:match("/main/(.-)%?cb="), url)
	requests[path] = (requests[path] or 0) + 1
	return respond(path, requests[path])
end
local function start(handler)
	requests, respond, notices, waits = {}, handler, {}, 0
	assert(loadfile("main.lua"))()
	return getgenv()._GRAVITY_CONTEXT
end
local shape = "shapes/Celestial Ribbon.lua"

-- One bad answer of each kind must not cost the session.
local first_answers = {
	["config.lua"] = function() error("HttpError: ConnectFail") end,
	["CustomShapes.lua"] = function() return "429: Too Many Requests" end,
	["System.lua"] = function() return "" end,
	["UI.lua"] = function() return "500: Internal Server Error" end,
	[shape] = function() error("HTTP 503") end,
}
local ctx = start(function(path, attempt)
	if attempt == 1 and first_answers[path] then return first_answers[path]() end
	return read(path)
end)
check(ctx, "a session survives one failed download of any kind")
for path in pairs(first_answers) do check(requests[path] == 2, path .. " is asked for again once") end
check(waits > 0 and #notices == 0, "retries wait, and a recovered start is silent")
local count = 0
for path, times in pairs(requests) do
	if path:match("^shapes/") then
		count = count + 1
		check(times == (path == shape and 2 or 1), path .. " is downloaded once")
	end
end
check(count == 148, "every shape is preloaded, got " .. count)
ctx.destroy()

-- A shape that will not download: the physics loop asks sixty times a second.
local online = false
ctx = start(function(path)
	if path == shape and not online then error("ConnectFail") end
	return read(path)
end)
check(ctx and ctx.loaded_shapes["Celestial Ribbon"] == nil, "the session starts without its saved shape")
local before = requests[shape]
for _ = 1, 600 do ctx.get_shape("Celestial Ribbon") end
check(requests[shape] == before, "a failed shape is not requested every frame")
clock = clock + 6
ctx.get_shape("Celestial Ribbon")
check(requests[shape] == before + 3, "it is tried again after its wait")
clock = clock + 6
ctx.get_shape("Celestial Ribbon")
check(requests[shape] == before + 3, "the wait grows")
check(not ctx.x4.switch_shape("Celestial Ribbon"), "a failed click reports failure")
check(requests[shape] == before + 6, "a click does not wait")
online, clock = true, clock + 120
local rebuilt, up = 0, ctx.x5.up
ctx.x5.up = function() rebuilt = rebuilt + 1; return up() end
check(ctx.get_shape("Celestial Ribbon") and rebuilt == 1, "the panel gains the settings once the shape arrives")
ctx.destroy()

-- Two callers during one slow download share its result.
local held
ctx = start(function(path)
	if path == "shapes/Tsunami.lua" then
		if not held then held = coroutine.running(); coroutine.yield() end
	end
	return read(path)
end)
check(ctx and held and not ctx.loaded_shapes.Tsunami, "the preloader is waiting for a slow shape")
local loader = held
task.wait = function() if loader then local resume = loader; loader = nil; assert(coroutine.resume(resume)) end return 0 end
local module = ctx.get_shape("Tsunami")
check(module and module == ctx.loaded_shapes.Tsunami and requests["shapes/Tsunami.lua"] == 1,
	"a second caller waits for the download in progress")
ctx.destroy()

-- A missing file is final, and the player is told.
task.wait = function() return 0 end
check(start(function(path)
	if path == "UI.lua" then return "404: Not Found" end
	return read(path)
end) == nil, "a session without its interface does not start")
check(requests["UI.lua"] == 1, "a missing file is not retried")
check(#notices == 1 and notices[1].Text:find("Check your connection"), "the player sees why nothing opened")
check(start(function(path)
	if path == "config.lua" then error("ConnectFail") end
	return read(path)
end) == nil and requests["config.lua"] == 3 and #notices == 1, "an offline start gives up after three tries and says so")
check(fixture.find("GravityLoading") == nil, "no loading screen is left behind")
print(checks .. " loader download checks passed")
