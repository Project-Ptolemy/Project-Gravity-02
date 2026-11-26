-- The place's server offers one formation slot per vehicle. Shapes operate on
-- a local sampling part. Only the server installs forces on the real vehicle.
return function(context, engine, filters, folder, control)
	local state, settings, player = context.x6, context.x1, context.v8
	local active, pending, released = {}, {}, setmetatable({}, { __mode = "k" })
	-- Keep sampling parts outside Workspace so ride or plugin collision
	-- settings can never put an invisible solid inside the chassis.
	local samples = Instance.new("Folder")
	local slots = { folder = folder }
	local pickupRadius, maxSpeed = control:GetAttribute("PickupRadius"), control:GetAttribute("MaxSpeed")
	local moved = folder.DescendantAdded:Connect(function(part)
		if state.a[part] and filters.e(part) then engine.f2(part, false) end
	end)
	local elapsed, scanElapsed = 0, 1
	local function hasRoom()
		local cap = settings.TargetParts or 0
		return cap <= 0 or state.n < cap
	end
	local function send(model, action, velocity)
		if control.Parent == folder then control:FireServer(model, action, velocity) end
	end
	local function makeSlot(model, chassis)
		local proxy = Instance.new("Part")
		proxy.Name, proxy.Size, proxy.CFrame = chassis.Name, chassis.Size, chassis.CFrame
		proxy.CanCollide, proxy.CanTouch, proxy.CanQuery, proxy.Transparency = false, false, false, 1
		proxy.Parent = samples
		if not engine.f1(proxy) then proxy:Destroy(); return end
		local data = state.a[proxy]
		proxy.Anchored, data.original_anchored = true, true
		data.vehicle_model = model
		active[model] = { proxy = proxy, chassis = chassis, data = data }
		return true
	end

	-- The ordinary part-cap, rule, unclaim and cleanup paths all release the
	-- slot through f2. A released vehicle stays released until the next run.
	function slots.drop(proxy, model)
		active[model], released[model] = nil, true
		send(model, "release")
		proxy:Destroy()
	end
	function slots.clear()
		for _, model in ipairs(folder:GetChildren()) do
			if model:IsA("Model") then released[model] = true end
		end
		for model in pairs(pending) do
			send(model, "release")
		end
		table.clear(pending)
	end
	function slots.stop()
		moved:Disconnect()
		slots.clear()
		for _, item in pairs(active) do engine.f2(item.proxy, false) end
		samples:Destroy()
	end

	function slots.sample(dt)
		for model, item in pairs(active) do
			if item.proxy.Parent ~= samples or model.Parent ~= folder or model.PrimaryPart ~= item.chassis or control.Parent ~= folder
				or model:GetAttribute("GravityCollector") ~= player.UserId then
				engine.f2(item.proxy, false)
				released[model] = nil -- the server can offer it again
			else
				item.proxy.CFrame = item.chassis.CFrame
			end
		end
		scanElapsed += dt
		if scanElapsed < 0.5 or control.Parent ~= folder then return end
		scanElapsed = 0
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		for _, model in ipairs(folder:GetChildren()) do
			if not model:IsA("Model") or active[model] or released[model] then continue end
			local chassis = model.PrimaryPart
			local eligible = chassis and root and hasRoom() and not filters.e(chassis, model)
				and (root.Position - chassis.Position).Magnitude <= pickupRadius
			local owner = model:GetAttribute("GravityCollector")
			if eligible and owner == player.UserId and pending[model] then
				pending[model] = nil
				if not makeSlot(model, chassis) then send(model, "release") end
			elseif eligible and owner == nil then
				pending[model] = true
				send(model, "claim")
			elseif pending[model] then
				pending[model] = nil
				send(model, "release")
			end
		end
		for model in pairs(pending) do
			if model.Parent ~= folder then pending[model] = nil end
		end
	end
	function slots.drive(dt)
		elapsed += dt
		if elapsed < 0.05 then return end
		elapsed = 0
		for model, item in pairs(active) do
			local d = item.data
			local velocity
			if not settings.Disabled and not d.free_physics then
				velocity = context.shape_physics.clamp_velocity(d.lv.VectorVelocity, maxSpeed)
			end
			send(model, "drive", velocity)
		end
	end
	-- Optional place integration runs beside the loose-part queue. If its
	-- server objects disappear mid-update, keep the ordinary sweep running.
	local function guarded(step)
		return function(dt)
			local ok, reason = pcall(step, dt)
			if not ok and state.vehicle_slots == slots then
				pcall(slots.stop)
				state.vehicle_slots = nil
				filters.n("Vehicle physics", tostring(reason), 4)
			end
		end
	end
	slots.sample, slots.drive = guarded(slots.sample), guarded(slots.drive)
	return slots
end
