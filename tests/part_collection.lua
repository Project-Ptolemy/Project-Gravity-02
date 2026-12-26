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
	x4.f5()
	check(x6.claim_waiting == nil, "stop clears waiting")
	a:Destroy(); b:Destroy(); w:Destroy()
end
print(n .. " collection checks passed")
