-- Collection, ownership hand-over and welded assemblies on the real Heartbeat.
package.path = "tests/?.lua;" .. package.path
local fixture = require("runtime_fixture")
local clock, n, branch = 10, 0, "main"
local function check(v, m) n = n + 1; assert(v, m) end
time = function() return clock end
game.HttpGet = function(_, url)
	local path = assert(url:match("/" .. branch .. "/(.-)%?cb="), url)
	local f = assert(io.open(path), path); local s = f:read("a"); f:close(); return s
end
local function tick() clock = clock + 1/60; fixture.run.Heartbeat:Fire(1/60) end
for _, mobile in ipairs({ false, true }) do
	fixture.input.TouchEnabled, fixture.input.KeyboardEnabled = mobile, not mobile
	local owner = {}
	gethiddenproperty = function(o, k) if k == "NetworkOwnerV3" then return owner[o] or 0 end return o[k] end
	getgenv().gethiddenproperty = gethiddenproperty
	-- The desktop pass loads as a beta tester; the mobile pass proves the opt-in is one-shot.
	if not mobile then branch = "beta"; getgenv()._GRAVITY_BRANCH = "beta" else branch = "main" end
	assert(loadfile("main.lua"))()
	check(getgenv()._GRAVITY_BRANCH == nil, "branch choice applies to one run")
	local ctx = getgenv()._GRAVITY_CONTEXT
	local x1, x4, x6 = ctx.x1, ctx.x4, ctx.x6
	x1.k6, x1.k7 = "Killer", 1
	x4.f4(Vector3.new(0, 120, 0))
	local function part(name, pos, anchored)
		local p = Instance.new("BasePart", workspace)
		p.Name, p.Position, p.Size, p.Anchored = name, pos, Vector3.new(4, 2, 2), anchored
		rawset(p, "IsDescendantOf", function() return true end)
		table.insert(x6.claim_queue, p)
		return p
	end
	local a = part("A", Vector3.new(30, 120, 0), true)
	local b = part("B", Vector3.new(60, 120, 0), false)
	local w = part("W", Vector3.new(64, 120, 0), false)
	for _ = 1, 20 do tick() end
	check(not x6.a[a] and x6.a[b] and x6.a[w], "anchored waits, loose claimed")
	a.Anchored = false; tick(); tick()
	check(x6.a[a], "unanchored part claimed")
	owner[b] = 2; for _ = 1, 20 do tick() end
	check(not x6.a[b].lv.Enabled and x6.a[b].lv.VectorVelocity.Magnitude == 0, "unowned suspended")
	local others = x4.part_status()
	check(others == 1, "status counts parts owned by others")
	fixture.run.RenderStepped:Fire(1/60)
	check(fixture.find("StatusDetail").Visible and fixture.find("StatusDetail").Text == "1 owned by others", "HUD says why a part is not moving")
	check(fixture.find("StatusLine").Text:find("Active", 1, true), "HUD shows the state")
	for _ = 1, 30 do tick() end
	x1.MaxSpeed = 500
	owner[b] = 0; for _ = 1, 12 do tick() end
	check(x6.a[b].ease_t and x6.a[b].lv.VectorVelocity.Magnitude < 60, "handover eases in")
	for _ = 1, 70 do tick() end
	check(x6.a[b].ease_t == nil and x6.a[b].lv.Enabled and x6.a[b].lv.VectorVelocity.Magnitude > 0, "owned resumes")
	w.AssemblyRootPart = b; for _ = 1, 40 do tick() end
	check(not x6.a[w].lv.Enabled and x6.a[b].lv.Enabled, "weld follower suspended")
	check(x6.a[w].slot == nil and x6.a[a].slot_n == 2 and x6.a[a].slot + x6.a[b].slot == 3, "welded pieces leave no slot gaps")
	local slot_a, slot_b = x6.a[a].slot, x6.a[b].slot
	clock = clock + 1; local _, welded = x4.part_status()
	check(welded == 1, "status counts welded pieces")
	w.AssemblyRootPart = w; for _ = 1, 40 do tick() end
	check(x6.a[w].lv.Enabled, "broken weld resumes")
	check(x6.a[w].slot == 3 and x6.a[a].slot == slot_a and x6.a[b].slot == slot_b, "a broken weld joins at the end")
	local errs = x6.physics_error_count or 0
	b.Position = Vector3.new(0/0, 0, 0); tick()
	check(not x6.a[b], "corrupt part released")
	x6.b.Position = Vector3.new(0/0, 0, 0); tick(); tick()
	check(x6.b.Position.X == x6.b.Position.X, "core recovered")
	check((x6.physics_error_count or 0) == errs, "no shape error")
	-- Server-wide shapes read the crowd; ordinary shapes leave it alone.
	local players = fixture.env.svc("Players")
	local get_players, me = players.GetPlayers, players.LocalPlayer
	local function player(id, pos)
		local root = { Position = pos, AssemblyLinearVelocity = Vector3.new(0, 0, 0), Parent = {} }
		local character = { FindFirstChild = function(_, k) return k == "HumanoidRootPart" and root or nil end,
			FindFirstChildOfClass = function() return nil end, Parent = {}, PrimaryPart = root }
		return { UserId = id, Parent = players, Character = character, DisplayName = "P" .. id }, root
	end
	local p1, r1 = player(9, Vector3.new(300, 100, 0))
	local p2 = player(4, Vector3.new(-300, 100, 0))
	me.IsFriendsWith = function(_, id) return id == 4 end
	players.GetPlayers = function() return { me, p1, p2 } end
	check(x6.crowd == nil, "ordinary shapes do not track the server")
	check(x4.switch_shape("Coronation"), "server-wide shape selects")
	tick(); tick()
	check(x6.crowd and x6.crowd.n == 2 and x6.crowd[1].X == -300, "everyone but the user, in a stable order")
	r1.Position = Vector3.new(420, 100, 0); tick()
	check(x6.crowd[2].X == 420 and math.abs(x6.crowd.center.X - 60) < 1e-6, "positions refresh every frame")
	x1.Targets = { p1 }; for _ = 1, 62 do tick() end
	check(x6.crowd.n == 1 and x6.crowd[1].X == 420, "chosen targets narrow the crowd")
	local spawn_task = task.spawn
	task.spawn = function(fn, ...) fn(...) end
	x1.Targets = {}; x1.SpareFriends = true; for _ = 1, 124 do tick() end
	check(x6.crowd.n == 1 and x6.crowd[1].X == 420, "friends can be left out")
	task.spawn = spawn_task
	x1.SpareFriends = false
	players.GetPlayers = function() return { me } end; for _ = 1, 62 do tick() end
	check(x6.crowd.empty and x6.crowd.n == 1, "an empty server falls back to the core")
	check((x6.physics_error_count or 0) == errs, "server-wide shapes run without errors")
	-- Map-wide shapes read the ground too: one tower on a plate, seen through loose
	-- debris and invisible walls, with a sea floor far below that does not count.
	check(x6.world == nil, "player shapes do not scan the map")
	local raycast, casts, tower = rawget(ctx.v4, "Raycast"), 0, 90
	local function solid(props)
		return { Anchored = props ~= "loose", CanCollide = true, Transparency = props == "hidden" and 1 or 0,
			IsA = function() return false end }
	end
	local function cast(_, origin, dir)
		casts = casts + 1
		local x, z = origin.X, origin.Z
		local floor_y = (math.abs(x) < 60 and math.abs(z) < 60) and tower or math.abs(x) > 400 and -300 or 10
		for _, layer in ipairs({ { 200, "loose" }, { 150, "hidden" }, { floor_y, "solid" } }) do
			if origin.Y > layer[1] and origin.Y + dir.Y < layer[1] then
				return { Instance = solid(layer[2]), Position = Vector3.new(x, layer[1], z) }
			end
		end
	end
	rawset(ctx.v4, "Raycast", cast)
	check(x4.switch_shape("Living Tide"), "map-wide shape selects")
	tick()
	check(casts > 0 and casts <= 120, "the scan is spread over frames, casts " .. casts)
	for _ = 1, 20 do tick() end
	local world = x6.world
	check(world and world.ready and math.abs(world.ground - 10) < 1e-6 and world.top == 90, "street level and highest roof")
	check(math.abs(world.height(world.center.X, world.center.Z) - 90) < 1e-6 and world.height(300, 0) == 10
		and world.height(9000, 0) == world.ground, "surface height, and flat ground off the map")
	check(world.radius > 130 and world.radius <= 480 and #world.peaks >= 3, "reach and peaks")
	fixture.run.RenderStepped:Fire(1/60)
	check(fixture.find("StatusLine").Text:find("Whole map", 1, true), "HUD names the map")
	tower = 10; for _ = 1, 700 do tick() end
	check(math.abs(world.height(world.center.X, world.center.Z) - 10) < 1e-6 and world.top < 12, "a fallen tower is noticed")
	rawset(ctx.v4, "Raycast", function() end); for _ = 1, 400 do tick() end
	check(world.radius == world.radius and (x6.physics_error_count or 0) == errs, "a map with no ground is safe")
	rawset(ctx.v4, "Raycast", raycast)
	check(x4.switch_shape("Coronation"), "back to a player shape"); tick(); tick()
	check(x6.world == nil, "the scan stops with the shape")
	players.GetPlayers = get_players
	x1.ShapeCategory = "creatures"
	check(x4.shuffle_shape(false) and ctx.shape_categories.category(x1.k6) == "creatures", "shuffle stays in the open tab")
	local before = x1.k6
	spawn_task, task.spawn = task.spawn, function(fn, ...) fn(...) end
	x1.AutoCycle = 5; for _ = 1, 290 do x4.cycle_step(1/60) end
	check(x1.k6 == before, "auto cycle waits its turn")
	for _ = 1, 20 do x4.cycle_step(1/60) end
	check(x1.k6 ~= before, "auto cycle changes shape")
	x1.AutoCycle, task.spawn = 0, spawn_task
	x4.f5()
	check(x6.claim_waiting == nil, "stop clears waiting")
	a:Destroy(); b:Destroy(); w:Destroy()
end
print(n .. " collection checks passed")
