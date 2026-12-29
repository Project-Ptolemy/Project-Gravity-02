-- Optional per-part plugin requests, applied by the engine after f2.
-- Keeping the record while constraints are disabled makes a natural release
-- reversible without claiming a second copy of the part or cancelling gravity.
local M = {}
local LIGHT = PhysicalProperties.new(0.001, 0, 0, 0, 0)
local RIDE = PhysicalProperties.new(0.7, 0.5, 0.3, 1, 1)

function M.finite_vector(value)
	return typeof(value) == "Vector3"
		and value.X == value.X and value.Y == value.Y and value.Z == value.Z
		and math.abs(value.X) < math.huge and math.abs(value.Y) < math.huge and math.abs(value.Z) < math.huge
end

-- Coordinates past this are a corrupted or flung-away assembly. Multiplying one
-- by a pull gain can overflow Vector3 and make a healthy shape look broken.
function M.valid_position(value)
	return M.finite_vector(value)
		and math.abs(value.X) < 1e7 and math.abs(value.Y) < 1e7 and math.abs(value.Z) < 1e7
end

-- Vector3 arithmetic rounds to float. Do the subtraction, squared length
-- and division as Lua numbers (doubles) before constructing the result.
local function bounded_rate(x, y, z, seconds, limit)
	local distance = math.sqrt(x*x + y*y + z*z)
	local scale = distance > limit * seconds and limit / distance or 1 / seconds
	return Vector3.new(x * scale, y * scale, z * scale)
end

function M.speed_limit(limit, fallback)
	if type(limit) ~= "number" or limit ~= limit or limit < 0 or limit == math.huge then return fallback or 3300 end
	return limit
end

function M.clamp_velocity(value, limit)
	if not M.finite_vector(value) then return nil end
	limit = M.speed_limit(limit)
	local x, y, z = value.X, value.Y, value.Z
	if x*x + y*y + z*z <= limit*limit then return value end
	return bounded_rate(x, y, z, 1, limit)
end

function M.target_velocity(previous, target, seconds, limit)
	return bounded_rate(target.X - previous.X, target.Y - previous.Y, target.Z - previous.Z, seconds, limit)
end

function M.tracking_velocity(position, target, feedforward, seconds, response, limit)
	local drift = (1 - response) * seconds
	return bounded_rate(
		(target.X - position.X) * response + feedforward.X * drift,
		(target.Y - position.Y) * response + feedforward.Y * drift,
		(target.Z - position.Z) * response + feedforward.Z * drift,
		seconds, limit
	)
end

-- The velocity a part should hold until its next update so that it stays on a
-- moving target. The difference between two samples is the target's velocity half
-- a sample ago, while the command covers the time still to come. On a curve that
-- gap is a constant outward drift, so carry the measured turn forward to the
-- middle of the hold. History lives on d and is dropped by clear_tracking.
function M.lead_velocity(d, target, seconds, hold, limit)
	local last, previous = d.last_target_pos, d.target_vel
	if not last then return Vector3.zero end
	local x, y, z = target.X - last.X, target.Y - last.Y, target.Z - last.Z
	if x*x + y*y + z*z > (2 * limit * seconds) ^ 2 and not d.target_jumped then
		-- Far faster than any part can move: the target wrapped round or was moved,
		-- so keep the motion it had. Twice in a row means it really is that fast.
		d.target_jumped = true
		return previous or Vector3.zero
	end
	d.target_jumped = nil
	local velocity = bounded_rate(x, y, z, seconds, limit)
	local before = d.target_dt or seconds
	d.target_vel, d.target_dt = velocity, seconds
	if not previous then return velocity end
	local turn = (velocity - previous) * ((seconds + hold) / (seconds + before))
	-- A steady curve changes direction a little each sample. A change as large as
	-- the motion itself is a corner or noise, and must not be continued.
	local size, speed = turn.Magnitude, velocity.Magnitude
	if size >= speed then return velocity end
	return velocity + turn * math.min(1, 2 * (1 - size / speed))
end

-- A position command persists until this slot's next update. Limit its
-- closing speed along the remaining displacement while preserving motion
-- across the path and the target's own velocity.
function M.limit_approach(velocity, targetVelocity, position, target, seconds)
	local x, y, z = target.X - position.X, target.Y - position.Y, target.Z - position.Z
	local squared = x*x + y*y + z*z
	local closing = x*(velocity.X - targetVelocity.X) + y*(velocity.Y - targetVelocity.Y) + z*(velocity.Z - targetVelocity.Z)
	if squared == 0 or closing * seconds <= squared then return velocity end
	local excess = closing / squared - 1 / seconds
	return Vector3.new(velocity.X - x*excess, velocity.Y - y*excess, velocity.Z - z*excess)
end

-- Convert a fraction applied once at 60 Hz to the fraction applied over
-- this sample's elapsed time. Successive updates compose under subdivision.
function M.response(fraction, seconds)
	return 1 - (1 - fraction) ^ (60 * seconds)
end

-- Exponentially weighted position error with a one-second time constant.
-- The integral has a finite equilibrium for a blocked part and decays when
-- the error clears. A velocity-only field has no positional error to store.
function M.integrate_error(previous, errorVector, seconds)
	local retained = math.exp(-seconds)
	return M.clamp_velocity((previous or Vector3.zero) * retained + errorVector * (1 - retained), 100) or Vector3.zero
end

function M.predict_position(position, velocity, milliseconds)
	if not M.finite_vector(velocity) then return position end
	if type(milliseconds) ~= "number" or milliseconds ~= milliseconds or math.abs(milliseconds) == math.huge then milliseconds = 150 end
	local horizontal = M.clamp_velocity(Vector3.new(velocity.X, 0, velocity.Z), 250)
	return position + horizontal * (math.clamp(milliseconds, 0, 500) / 1000)
end

local function describe(value, part)
	local kind = typeof(value)
	return " (got " .. (kind == "Vector3" and "NaN or infinity" or kind) .. " for part " .. tostring(part.Name) .. ")"
end

-- A callback can fail only for a particular part or return invalid arithmetic.
-- Guard every invocation so one imported module cannot abort the whole sweep.
function M.evaluate(callback, part, center, data, clock, config, settings, state, constants)
	local running = state and state.physics_running
	if running then
		local owner = state.a[part]
		running.part, running.record = part, owner
		running.mode, running.module, running.config = owner.pc_mode, owner.pc_mod, owner.pc_cfg
	end
	local ok, velocity, target = pcall(callback, part, center, data, clock, config, settings, state, constants)
	if running then running.part, running.record, running.mode, running.module, running.config = nil, nil, nil, nil, nil end
	if not ok then return false, tostring(velocity) end
	if velocity == nil and (data.unclaim or data.free_physics) then velocity = Vector3.zero end
	if not M.finite_vector(velocity) then return false, "f2 must return a finite Vector3 velocity" .. describe(velocity, part) end
	if target ~= nil and not M.finite_vector(target) then return false, "f2 target must be a finite Vector3" .. describe(target, part) end
	return true, velocity, target
end

-- Also used when a setting changes while physics is paused/stopped. Keep shape,
-- free-physics and ride priorities identical to the normal per-frame path.
function M.apply_collisions(p, d, x1)
	local free = d.free_physics == true
	local keep = free or x1.Disabled or x1.PreserveCollisions
	-- Preserve means restore the captured value, even when a shape requests
	-- noclip. In particular, originally noncolliding parts must stay that way.
	if d.collisions ~= nil and not x1.Disabled and not x1.PreserveCollisions then keep = d.collisions end
	local want = keep and d.original_can_collide or false
	if d.collisions == nil and not free and not x1.Disabled and not x1.PreserveCollisions and d.pc_ride then want = true end
	if p.CanCollide ~= want then p.CanCollide = want end
	d.collision_active = d.collisions ~= nil or nil
end

local function clear_tracking(d)
	d.vl, d.trans_vl, d.last_target_pos, d.sys_last_t = nil, nil, nil, nil
	d.parked, d.correction = nil, nil
	d.target_vel, d.target_dt, d.target_jumped = nil, nil, nil
	d.integral = Vector3.zero
end
M.clear_tracking = clear_tracking

function M.park(d)
	clear_tracking(d)
	if d.lv then d.lv.VectorVelocity = Vector3.zero end
	if d.av then d.av.AngularVelocity = Vector3.zero end
end

-- Switch the actuators off while another client simulates the part, or while the
-- root of its welded assembly is already driven. A stale command must not be left
-- armed: it would fire the moment ownership arrives or the weld breaks.
function M.suspend(d, reason, now)
	if d.suspended then d.suspended = reason; return end
	M.park(d)
	d.suspended, d.suspend_t, d.ease_t = reason, now, nil
	if d.lv then d.lv.Enabled = false end
	if d.av then d.av.Enabled = false end
end

function M.resume(d, now)
	if not d.suspended then return end
	-- A real handover eases in. A brief ownership flicker should not slow a part.
	if d.suspended == "owner" and now - d.suspend_t > 0.5 then d.ease_t = now end
	d.suspended, d.suspend_t = nil, nil
	clear_tracking(d)
	if d.free_active then return end
	if d.lv then d.lv.Enabled = true end
	if d.av then d.av.Enabled = true end
end

-- Speed ceiling during the first second after ownership arrives, so hundreds of
-- parts handed over together lift off instead of slamming into the formation.
function M.ease_limit(d, now, limit)
	local age = now - d.ease_t
	if age >= 1 then d.ease_t = nil; return limit end
	return math.min(limit, 8 + math.max(0, limit - 8) * age * age)
end

function M.apply(p, d, x1)
	local free = d.free_physics == true
	local resumed = false
	if free and not d.free_active then
		d.free_active = true
		if d.lv then d.lv.Enabled, d.lv.MaxForce = false, 0 end
		if d.av then d.av.Enabled, d.av.MaxTorque = false, 0 end
		p.Anchored = d.original_anchored
		p.CustomPhysicalProperties = d.original_properties
		clear_tracking(d)
	elseif not free and d.free_active then
		d.free_active = nil
		resumed = true
		if x1.Disabled then p.CustomPhysicalProperties = d.original_properties
		elseif d.pc_ride then p.CustomPhysicalProperties = d.original_properties or RIDE
		else p.CustomPhysicalProperties = LIGHT end
		if d.lv then
			d.lv.VectorVelocity = Vector3.zero
			d.lv.MaxForce = x1.Disabled and 0 or x1.k4
			d.lv.Enabled = not d.suspended
		end
		if d.av then
			d.av.AngularVelocity = Vector3.zero
			d.av.MaxTorque = x1.Disabled and 0 or math.huge
			d.av.Enabled = not d.suspended
		end
		clear_tracking(d)
	end

	if free and d.launch_velocity then
		if M.finite_vector(d.launch_velocity) then p.AssemblyLinearVelocity = d.launch_velocity end
		d.launch_velocity = nil -- an impulse once, never a per-frame thrust
	end
	if d.av and (d.angular_velocity ~= nil or d.angular_active) then
		if not M.finite_vector(d.angular_velocity) then d.angular_velocity = nil end
		d.av.AngularVelocity = (not free and not x1.Disabled and d.angular_velocity) or Vector3.zero
		d.angular_active = d.angular_velocity ~= nil or nil
	end
	if free or resumed or d.collisions ~= nil or d.collision_active then
		M.apply_collisions(p, d, x1)
	end
	return free
end

return M
