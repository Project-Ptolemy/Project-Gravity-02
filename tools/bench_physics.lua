-- Measures how closely parts follow their shapes, through the real engine loop:
--   lune run tools/test_luau.luau tools/bench_physics.lua [fps] [stride] [parts] [shape...]
-- The fixture moves each part at exactly the commanded velocity. That leaves out
-- contacts and network ownership, so read the numbers as a comparison between two
-- versions of the engine, not as what a live server will show.
package.path = "tests/?.lua;" .. package.path
local fixture = require("runtime_fixture")
local clock = 10
time = function() return clock end
warn = function() end
game.HttpGet = function(_, url)
	local file = assert(io.open((url:match("/main/(.-)%?cb="))))
	local source = file:read("a"); file:close()
	return source
end
fixture.input.TouchEnabled, fixture.input.KeyboardEnabled = false, true
assert(loadfile("main.lua"))()
local ctx = assert(getgenv()._GRAVITY_CONTEXT)
local x1, x6 = ctx.x1, ctx.x6
-- Optional arguments: fps, stride, part count, then shape names to run alone.
local BENCH = { fps = tonumber(arg[1]), stride = tonumber(arg[2]), parts = tonumber(arg[3]) }
for i = 4, #arg do BENCH.only = BENCH.only or {}; BENCH.only[arg[i]] = true end
x1.k7 = BENCH.stride or x1.k7
local COUNT, FPS, SECONDS = BENCH.parts or 48, BENCH.fps or 60, BENCH.seconds or 14
local SKIP = { Sculptor = true, ["Point Impact"] = true, Slingshot = true, ["Mech Suit"] = true, Platform = true }

ctx.x4.f4(Vector3.new(0, 40, 0))
local parts = {}
for i = 1, COUNT do
	local part = Instance.new("BasePart", workspace)
	part.Size = Vector3.new(4, 2, 2)
	assert(ctx.x4.f1(part))
	parts[i] = part
end

local names, only = {}, BENCH.only
for name in pairs(ctx.x2) do if (only and only[name]) or (not only and not SKIP[name]) then names[#names + 1] = name end end
table.sort(names)
local rows, totals = {}, { rms = 0, peak = 0, jerk = 0, settle = 0, n = 0 }
for _, name in ipairs(names) do
	local mod = ctx.get_shape(name)
	local original, targets = mod.f2, {}
	mod.f2 = function(p, ...)
		local velocity, target = original(p, ...)
		targets[p] = target
		return velocity, target
	end
	for i, part in ipairs(parts) do
		part.Position = Vector3.new(math.cos(i * 2.4) * (20 + i), 4, math.sin(i * 2.4) * (20 + i))
	end
	ctx.x4.switch_shape(name, false)
	local sum, samples, peak, jerk, steps, settle = 0, 0, 0, 0, 0, SECONDS
	local last, frames = {}, math.floor(SECONDS * FPS)
	for frame = 1, frames do
		-- Real frames are never the same length twice.
		local dt = (1 + 0.15 * math.sin(frame * 2.1)) / FPS
		clock = clock + dt
		fixture.run.Heartbeat:Fire(dt)
		local worst, seen = 0, 0
		for _, part in ipairs(parts) do
			local d = x6.a[part]
			if d and d.lv and typeof(d.lv.VectorVelocity) == "Vector3" then
				local target, velocity = targets[part], d.lv.VectorVelocity
				if target then
					local gap = (part.Position - target).Magnitude
					worst, seen = worst + gap, seen + 1
					if frame > frames * 0.7 then sum, samples, peak = sum + gap * gap, samples + 1, math.max(peak, gap) end
				end
				if last[part] and frame > frames * 0.7 then
					jerk, steps = jerk + (velocity - last[part]).Magnitude, steps + 1
				end
				last[part] = velocity
				part.AssemblyLinearVelocity = velocity
				part.Position = part.Position + velocity * dt
				targets[part] = nil
			end
		end
		if seen > 0 and worst / seen > 5 then settle = nil elseif seen > 0 and not settle then settle = frame / FPS end
	end
	mod.f2 = original
	if samples > 0 then
		local row = { name = name, rms = math.sqrt(sum / samples), peak = peak, jerk = jerk / math.max(1, steps), settle = settle or SECONDS }
		rows[#rows + 1] = row
		for key in pairs(totals) do if key ~= "n" then totals[key] = totals[key] + row[key] end end
		totals.n = totals.n + 1
	end
end
table.sort(rows, function(a, b) return a.rms > b.rms end)
print(("%-32s %8s %8s %8s %8s"):format("shape (studs)", "rms", "peak", "dv/frame", "settled"))
for i, row in ipairs(rows) do
	if i <= (BENCH.show or 25) then print(("%-32s %8.2f %8.2f %8.2f %7.1fs"):format(row.name, row.rms, row.peak, row.jerk, row.settle)) end
end
local median = rows[math.ceil(#rows / 2)]
print(("MEAN of %d: rms %.3f  peak %.3f  dv/frame %.3f  settled %.2fs   median rms %.3f"):format(totals.n, totals.rms / totals.n,
	totals.peak / totals.n, totals.jerk / totals.n, totals.settle / totals.n, median.rms))
