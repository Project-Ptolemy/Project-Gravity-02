-- Install as a Script in ServerScriptService. Each direct Model in
-- Workspace.GravityVehicles is one pickup. Its PrimaryPart is the chassis.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local folder = workspace:FindFirstChild("GravityVehicles") or Instance.new("Folder")
folder.Name = "GravityVehicles"
folder.Parent = workspace
assert(folder:IsA("Folder") and not folder:FindFirstChild("Control"), "GravityVehicles needs one server controller")
local control = Instance.new("RemoteEvent")
control.Name = "Control"

local PICKUP_RADIUS, HOLD_RADIUS = 160, 240
local MAX_SPEED, MAX_ACCELERATION = 160, 240
control:SetAttribute("GravityVehicleProtocol", 1)
control:SetAttribute("PickupRadius", PICKUP_RADIUS)
control:SetAttribute("MaxSpeed", MAX_SPEED)
local held, lastAttempt = {}, {}
local function clearCollector(model)
	if model:IsA("Model") then model:SetAttribute("GravityCollector", nil) end
end
for _, model in ipairs(folder:GetChildren()) do clearCollector(model) end
folder.ChildAdded:Connect(clearCollector)

local function nearby(player, chassis, radius)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return root and humanoid and humanoid.Health > 0 and (root.Position - chassis.Position).Magnitude <= radius
end

-- Snapshot the rigid bodies before installing any forces. A welded panel
-- shares its chassis' mass and a hinged wheel has its own assembly mass.
local function contained(model, parts, roots)
	for part, root in pairs(parts) do
		if part.Anchored or part.AssemblyRootPart ~= root then return false end
		for _, joint in ipairs(part:GetJoints()) do
			if joint:IsA("Constraint") then
				local a, b = joint.Attachment0, joint.Attachment1
				if (a and not a:IsDescendantOf(model)) or (b and not b:IsDescendantOf(model)) then return false end
			end
		end
	end
	for root in pairs(roots) do
		for _, joined in ipairs(root:GetConnectedParts(true)) do
			if not parts[joined] then return false end
		end
	end
	return true
end

local function assemblies(model)
	local roots, parts, seats = {}, {}, {}
	for _, member in ipairs(model:GetDescendants()) do
		if member:IsA("Humanoid") then return end
		if member:IsA("BasePart") then
			local root = member.AssemblyRootPart
			if member.Anchored or not root or root.Anchored or not root:IsDescendantOf(model) then return end
			if member:IsA("Seat") or member:IsA("VehicleSeat") then
				if member.Occupant then return end
				seats[#seats + 1] = member
			end
			roots[root], parts[member] = true, root
		end
	end
	if not contained(model, parts, roots) then return end
	return roots, parts, seats
end

local function release(model)
	local record = held[model]
	if not record then return end
	held[model] = nil
	for _, conn in ipairs(record.connections) do conn:Disconnect() end
	for root, force in pairs(record.forces) do
		force:Destroy()
		record.attachments[root]:Destroy()
	end
	model:SetAttribute("GravityCollector", nil)
end

local function claim(player, model, chassis)
	local roots, parts, seats = assemblies(model)
	if not roots then return end
	local record = {
		player = player, chassis = chassis, parts = parts, seats = seats,
		forces = {}, attachments = {}, connections = {}, updated = time(), nextAudit = time() + 0.5,
	}
	held[model] = record
	for root in pairs(roots) do
		local attachment = Instance.new("Attachment")
		attachment.Name, attachment.Parent = "GravityLift", root
		local force = Instance.new("VectorForce")
		force.Name, force.Attachment0 = "GravityLift", attachment
		force.RelativeTo = Enum.ActuatorRelativeTo.World
		force.ApplyAtCenterOfMass, force.Enabled = true, false
		force.Parent = root
		record.forces[root] = force
		record.attachments[root] = attachment
	end
	-- Rebuild from a complete snapshot on the next claim if the vehicle is
	-- modified. Gravity's own attachments and forces never change membership.
	local function topologyChanged(member)
		if member:IsA("BasePart") or member:IsA("JointInstance") or member:IsA("WeldConstraint")
			or member:IsA("Constraint") or member:IsA("Humanoid") then
			release(model)
		end
	end
	record.connections = {
		model.DescendantAdded:Connect(topologyChanged),
		model.DescendantRemoving:Connect(topologyChanged),
	}
	model:SetAttribute("GravityCollector", player.UserId)
end

control.OnServerEvent:Connect(function(player, model, action, velocity)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then return end
	local record = held[model]
	if record and record.player == player then
		if action == "release" then release(model); return end
		if action == "drive" and (velocity == nil or (typeof(velocity) == "Vector3" and velocity.Magnitude <= MAX_SPEED + 0.01)) then
			record.velocity, record.updated = velocity, time()
		end
	elseif action == "claim" and not record and model.Parent == folder then
		local chassis = model.PrimaryPart
		if not chassis or not chassis:IsDescendantOf(model) or not nearby(player, chassis, PICKUP_RADIUS) then return end
		local attempts = lastAttempt[player]
		if not attempts then attempts = {}; lastAttempt[player] = attempts end
		local now = time()
		if attempts[model] and now - attempts[model] < 0.5 then return end
		attempts[model] = now
		claim(player, model, chassis)
	end
end)
control.Parent = folder

local function valid(model, record)
	local chassis = record.chassis
	if model.Parent ~= folder or model.PrimaryPart ~= chassis or time() - record.updated > 2
		or not nearby(record.player, chassis, HOLD_RADIUS) then return false end
	for _, seat in ipairs(record.seats) do if seat.Occupant then return false end end
	for root, force in pairs(record.forces) do
		if root.Anchored or root.AssemblyRootPart ~= root or not (root.AssemblyMass > 0 and root.AssemblyMass < math.huge) then return false end
		if force.Parent ~= root or force.Attachment0 ~= record.attachments[root] then return false end
	end
	if time() >= record.nextAudit then
		record.nextAudit = time() + 0.5
		return contained(model, record.parts, record.forces)
	end
	return true
end

RunService.PreSimulation:Connect(function(dt)
	if dt <= 0 then return end
	local response = (1 - math.exp(-8 * dt)) / dt
	for model, record in pairs(held) do
		if not valid(model, record) then release(model); continue end
		local velocity = record.velocity
		local acceleration
		if velocity then
			acceleration = (velocity - record.chassis.AssemblyLinearVelocity) * response
			local magnitude = acceleration.Magnitude
			if magnitude ~= magnitude or magnitude == math.huge then release(model); continue end
			if magnitude > MAX_ACCELERATION then acceleration *= MAX_ACCELERATION / magnitude end
			acceleration += Vector3.new(0, workspace.Gravity, 0)
		end
		for root, force in pairs(record.forces) do
			if acceleration then force.Force = acceleration * root.AssemblyMass end
			force.Enabled = velocity ~= nil
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastAttempt[player] = nil
	for model, record in pairs(held) do
		if record.player == player then release(model) end
	end
end)
folder.ChildRemoved:Connect(function(model)
	release(model)
	for _, attempts in pairs(lastAttempt) do attempts[model] = nil end
end)
script.Destroying:Connect(function()
	for model in pairs(held) do release(model) end
	control:Destroy()
end)
