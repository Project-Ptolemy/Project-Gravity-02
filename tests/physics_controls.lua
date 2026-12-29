-- Exercise the actual desktop/mobile constraint loop. The fixture integrates
-- commanded velocities; Roblox contact solving and network ownership need a live
-- client, but bypassed controls, feedback instability and target lag are observable.
package.path = "tests/?.lua;" .. package.path
local fixture = require("runtime_fixture")
local Physics = assert(loadfile("ShapePhysics.lua"))()
local checks, clock = 0, 10
local function check(value, message) checks = checks + 1; assert(value, message) end
local function finite(v)
	return v and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e6
end
local function near(a, b, tolerance) return (a - b).Magnitude < (tolerance or 1e-6) end
time = function() return clock end
game.HttpGet = function(_, url)
	local path = assert(url:match("/main/(.-)%?cb="), url)
	local file = assert(io.open(path), path)
	local source = file:read("a"); file:close(); return source
end
local function tick(dt)
	clock = clock + dt
	fixture.run.Heartbeat:Fire(dt)
end

local origin = Vector3.new(0, 8, 0)
check(near(Physics.predict_position(origin, Vector3.new(300, -900, 400), 200), Vector3.new(30, 8, 40)),
	"horizontal lead is bounded independently of falling speed and keeps actual height")
check(near(Physics.predict_position(origin, Vector3.new(0/0, 0, 0), 200), origin), "invalid velocity leaves the core on its target")
local far = Vector3.new(3e30, 0, 4e30)
check(near(Physics.target_velocity(-far, far, 0.001, 50), Vector3.new(30, 0, 40)), "large target jump retains direction at the speed cap")
check(near(Physics.tracking_velocity(-far, far, Vector3.zero, 1/360, 0.5, 50), Vector3.new(30, 0, 40)),
	"frame tracking clamps large finite displacements before writing a Vector3")
check(near(Physics.limit_approach(Vector3.new(120, 7, 0), Vector3.new(10, 0, 0), Vector3.zero, Vector3.xAxis, 0.1),
	Vector3.new(20, 7, 0)), "closing speed preserves tangential and target motion")

-- Preservation is a user policy: shape-specific noclip must not erase it, and
-- neither preserving nor releasing may create collisions on a noncollidable part.
for _, original in ipairs({ false, true }) do
	for _, disabled in ipairs({ false, true }) do
		for _, free in ipairs({ false, true }) do
			local part, data = { CanCollide = not original }, {
				original_can_collide = original, free_physics = free, collisions = false,
			}
			Physics.apply_collisions(part, data, { Disabled = disabled, PreserveCollisions = true })
			check(part.CanCollide == original, "preservation wins shape noclip and retains the original flag")
			data.collisions = nil
			Physics.apply_collisions(part, data, { Disabled = disabled, PreserveCollisions = false })
			check(part.CanCollide == (original and (disabled or free)), "ordinary held/released/disabled collision policy")
		end
	end
end

for _, mobile in ipairs({ false, true }) do
	fixture.input.TouchEnabled, fixture.input.KeyboardEnabled = mobile, not mobile
	assert(loadfile("main.lua"))()
	local context = assert(getgenv()._GRAVITY_CONTEXT)
	local x1, x6 = context.x1, context.x6
	local label = mobile and "mobile" or "desktop"
	local target = Vector3.new(20, 120, 0)
	local mod = { AlwaysProcess = true, f2 = function(p)
		return (target - p.Position) * 3, target
	end }
	context.loaded_shapes["Physics Control Probe"] = mod
	context.x2["Physics Control Probe"] = {}
	x1.k6, x1.k7, x1.k8, x1.Ki, x1.MaxSpeed = "Physics Control Probe", 1, 1, 0, 5000
	x1.AngularDamping, x1.VerticalStiffness = 0, 1
	context.x4.f4(Vector3.new(0, 120, 0))
	tick(1 / 60)
	local part = Instance.new("BasePart", workspace)
	part.Position, part.Size = Vector3.new(0, 120, 0), Vector3.new(4, 2, 2)
	check(context.x4.f1(part), label .. ": engine claims the physics probe")
	local data = x6.a[part]
	local function reset(damping, override)
		data.last_target_pos, data.sys_last_t, data.integral = nil, nil, Vector3.zero
		data.correction, data.target_vel, data.target_dt, data.target_jumped = nil, nil, nil, nil
		data.vl, data.trans_vl, data.pc_mode = nil, nil, nil
		data.pc_phys = override ~= nil and { Damping = override } or nil
		part.Position, part.AssemblyLinearVelocity = Vector3.new(0, 120, 0), Vector3.new(100, 0, 0)
		target = Vector3.new(20, 120, 0)
		x1.Damping = damping
	end
	for _, tracking in ipairs({ false, true }) do
		mod.FrameTracking = tracking
		local mode = tracking and "frame tracking" or "ordinary attraction"
		for _, fidelity in ipairs({ "default", "Force Smooth", "Max Fidelity" }) do
			x1["Force Smooth (Lags)"] = fidelity == "Force Smooth"
			x1.MaxFidelity = fidelity == "Max Fidelity"
			for _, fps in ipairs({ 30, 60, 144 }) do
				local dt = 1 / fps
				local message = label .. ", " .. mode .. ", " .. fidelity .. ", " .. fps .. " Hz: "
				reset(0)
				tick(dt)
				local undamped = data.lv.VectorVelocity
				reset(5)
				tick(dt)
				local damped = data.lv.VectorVelocity
				check(finite(damped) and damped.X > 0 and damped.X < undamped.X * 0.8,
					message .. "global damping visibly reduces recovery without reversing")
				reset(5, 0)
				tick(dt)
				check(near(data.lv.VectorVelocity, undamped), message .. "per-part damping zero overrides the global value")
				reset(0, 5)
				tick(dt)
				check(near(data.lv.VectorVelocity, damped), message .. "per-part damping applies independently of global damping")
				for _, damping in ipairs({ 0, 0.5, 1, 5 }) do
					reset(damping)
					local previous, stable = 20, true
					for _ = 1, fps do
						tick(dt)
						local velocity = data.lv.VectorVelocity
						part.AssemblyLinearVelocity = velocity
						part.Position = part.Position + velocity * dt
						local remaining = target.X - part.Position.X
						if not finite(velocity) or remaining < -1e-6 or remaining > previous + 1e-6 then stable = false end
						previous = remaining
					end
					check(stable and previous < 20, message .. "damping " .. damping .. " converges without oscillation")
				end

				-- Once acquired, damping must reduce error correction without slowing
				-- the target's own movement; this is essential for dense spinning cores.
				reset(5)
				part.Position, part.AssemblyLinearVelocity = target, Vector3.zero
				tick(dt)
				local follows = true
				for _ = 1, fps * 2 do
					target = target + Vector3.new(15 * dt, 0, 0)
					tick(dt)
					local velocity = data.lv.VectorVelocity
					part.AssemblyLinearVelocity = velocity
					part.Position = part.Position + velocity * dt
					if not finite(velocity) or (tracking and not near(part.Position, target, 1e-4)) then follows = false end
				end
				check(follows and math.abs(data.lv.VectorVelocity.X - 15) < 1,
					message .. "damping retains movement feedforward")
			end
		end
	end

	-- Exercise the shipped combination too: integral feedback and delayed sweeps
	-- can expose interactions hidden by a snap-smoothing, zero-integral probe.
	mod.FrameTracking = false
	x1.k7, x1.k8, x1.Ki = 4, 0.8, 0.1
	x1.MaxFidelity, x1["Force Smooth (Lags)"] = false, false
	for _, damping in ipairs({ 0, 5 }) do
		reset(damping)
		local stable = true
		for _ = 1, 60 * 12 do
			tick(1 / 60)
			local velocity = data.lv.VectorVelocity
			part.AssemblyLinearVelocity = velocity
			part.Position = part.Position + velocity / 60
			if not finite(velocity) or (part.Position - target).Magnitude > 40 then stable = false end
		end
		check(stable and (part.Position - target).Magnitude < 3,
			label .. ": damping " .. damping .. " settles with default integral, smoothing and buckets")
	end
	x1.k7, x1.k8, x1.Ki = 1, 1, 0

	-- One frame and one bucket must integrate the same amount of real time,
	-- including a sequence of unequal frame durations.
	local originalCallback = mod.f2
	local demand = Vector3.zero
	mod.f2 = function() return demand end
	for _, stride in ipairs({ 1, 4, 8 }) do
		for _, fps in ipairs({ 30, 60, 144 }) do
			reset(0)
			x1.k7, x1.k8, x1.Ki, x1.AngularDamping = stride, 0.04, 4, 0.02
			x6.f = 0
			demand = Vector3.zero
			tick(1 / fps)
			demand = Vector3.new(100, 0, 0)
			part.AssemblyAngularVelocity = Vector3.new(0, 10, 0)
			local elapsed = 0
			for i = 1, stride * 4 do
				local dt = (i % 2 == 0 and 1.5 or 0.5) / fps
				elapsed += dt
				tick(dt)
			end
			check(math.abs(data.lv.VectorVelocity.X - 100 * (1 - 0.96 ^ (60 * elapsed))) < 1e-5,
				label .. ": smoothing composes over uneven bucket intervals")
			check(math.abs(part.AssemblyAngularVelocity.Y - 10 * 0.98 ^ (60 * elapsed)) < 1e-5,
				label .. ": angular damping is independent of bucket frequency")
			check(near(data.integral, Vector3.zero), label .. ": velocity-only motion accumulates no position error")
		end
	end
	reset(0)
	x1.k7, x1.k8, x1.Ki, x1.AngularDamping = 4, 1, 0, 0
	x6.f = 0
	mod.f2 = function(p) return (target - p.Position) * 1000, target end
	tick(1/30)
	for _ = 1, 4 do
		part.Position += data.lv.VectorVelocity / 30
		check(part.Position.X <= target.X + 1e-5, label .. ": strong attraction cannot cross its target between updates")
		tick(1/30)
	end
	check(near(part.Position, target), label .. ": high-gain bucket reaches the requested position")
	-- An ordinary orbit at the shipped settings. Without the feedforward staying
	-- outside the smoothing filter and leading its turn, this trails by studs.
	local angle, jump = 0, 0
	mod.f2 = function(p)
		local goal = Vector3.new(math.cos(angle) * 40 + jump, 120, math.sin(angle) * 40)
		return (goal - p.Position) * 3, goal
	end
	for _, fps in ipairs({ 30, 60, 144 }) do
		reset(0.5)
		x1.k7, x1.k8, x1.Ki, x1.MaxSpeed = 4, 0.8, 0.1, 500
		local worst = 0
		for frame = 1, fps * 8 do
			angle = angle + 1.5 / fps
			tick(1 / fps)
			local velocity = data.lv.VectorVelocity
			if frame > fps * 6 then
				worst = math.max(worst, math.abs(Vector3.new(part.Position.X, 0, part.Position.Z).Magnitude - 40))
			end
			part.Position += velocity / fps
		end
		check(worst < 0.75, label .. ": parts hold an orbit's radius at " .. fps .. " Hz")
		-- A target that wraps round must not be mistaken for enormous motion.
		jump = 400
		for _ = 1, 4 do tick(1 / fps) end
		check(data.lv.VectorVelocity.Magnitude <= 500 + 1e-6, label .. ": a wrapped target respects the speed cap")
		check(math.abs((data.target_vel or Vector3.zero).Magnitude - 60) < 5, label .. ": a wrapped target keeps the motion it had")
		jump = 0
	end
	x1.k7, x1.k8, x1.Ki, x1.MaxSpeed = 4, 1, 0, 5000
	local center
	mod.f2 = function(_, c) center = c; return Vector3.zero end
	x1.k7, x1.AnchorSelf, x1.PredictiveTracking = 1, true, true
	local root = context.v8.Character:FindFirstChild("HumanoidRootPart")
	local previousPosition, previousVelocity = root.Position, root.AssemblyLinearVelocity
	root.Position, root.AssemblyLinearVelocity = origin, Vector3.new(50, -80, 0)
	tick(1/60)
	check(near(center, origin + Vector3.new(7.5, 0, 0)), label .. ": shapes see the tracked core on the current frame")
	root.Position, root.AssemblyLinearVelocity = previousPosition, previousVelocity
	x1.AnchorSelf, mod.f2 = false, originalCallback

	-- The public setting hook must work immediately while paused, then survive
	-- a running Black Hole update with either legacy value of its noclip setting.
	x1.k6, x1.MaxFidelity, x1["Force Smooth (Lags)"] = "Black Hole v2", false, false
	reset(0.5)
	tick(1 / 60)
	for _, noclip in ipairs({ false, true }) do
		context.x2["Black Hole v2"].rwNoclip = noclip
		for _, preserve in ipairs({ false, true }) do
			x1.Paused, x1.PreserveCollisions = true, preserve
			context.controls.apply_settings({ PreserveCollisions = preserve })
			check(part.CanCollide == preserve, label .. ": preservation changes immediately while Black Hole is paused")
			x1.Paused = false
			tick(1 / 60)
			check(part.CanCollide == preserve, label .. ": gathering respects preservation for either noclip setting")
		end
	end
	-- Ride assignment, toggling and release use the same policy immediately,
	-- including originally noncolliding pieces and disabled constraints.
	for _, original in ipairs({ false, true }) do
		local ride = Instance.new("BasePart", workspace)
		ride.Position, ride.Size, ride.CanCollide = Vector3.new(10, 125, 10), Vector3.new(4, 2, 2), original
		check(context.x4.f1(ride), label .. ": claims ride collision probe")
		local record = x6.a[ride]
		x6.pc_selected[ride] = true
		for _, preserve in ipairs({ false, true }) do
			for _, disabled in ipairs({ false, true }) do
				x1.PreserveCollisions = preserve
				context.x4.apply_disabled(disabled)
				local ride_collision = not (preserve or disabled) or original
				x6.pc_set_ride(true)
				check(ride.CanCollide == ride_collision, label .. ": ride toggle honors original preservation/disabled flag")
				x6.pc_set_ride(false)
				check(ride.CanCollide == (original and (preserve or disabled)), label .. ": clearing ride honors collision policy")
				x6.pc_assign("pin", { ride = true })
				check(ride.CanCollide == ride_collision, label .. ": ride assignment honors collision policy")
				x6.pc_release(ride)
				check(ride.CanCollide == (original and (preserve or disabled)), label .. ": release honors collision policy")
			end
		end
		context.x4.apply_disabled(false)
		x1.PreserveCollisions = false
		record.free_physics = true
		context.shape_physics.apply(ride, record, x1)
		x6.pc_set_ride(true)
		x6.pc_set_ride(false)
		check(ride.CanCollide == original and ride.CustomPhysicalProperties == record.original_properties,
			label .. ": ride toggling a free part retains original physics")
		x6.pc_selected[ride] = nil
		context.x4.f2(ride)
		ride:Destroy()
	end
	context.destroy()
	part:Destroy()
end
print(checks .. " physics control and damping integration checks passed")
