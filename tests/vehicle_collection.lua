-- Run the real loader, desktop/mobile claim queues and vehicle server together.
-- The fixture transports events and exposes assembly membership and solver forces.
package.path = "tests/?.lua;" .. package.path
local fixture = require("runtime_fixture")
local player = fixture.env.svc("Players").LocalPlayer
local now, checks = 10, 0
time = function() return now end
local function check(condition, message)
	checks += 1
	assert(condition, message)
end
local function close(a, b) return (a - b).Magnitude < 0.001 end
local objects = {}
local oldType = typeof
typeof = function(value) return objects[value] and "Instance" or oldType(value) end
local function directChildren(parent)
	local result = {}
	for _, o in ipairs(fixture.instances) do if o.Parent == parent then table.insert(result, o) end end
	return result
end
rawset(workspace, "GetChildren", directChildren)
rawset(workspace, "FindFirstChild", function(parent, name)
	for _, child in ipairs(directChildren(parent)) do if child.Name == name then return child end end
end)
workspace.DescendantAdded = fixture.signal()
local factory = Instance.new
Instance.new = function(class, parent)
	local o = factory(class, parent)
	objects[o] = true
	local attrs = {}
	rawset(o, "SetAttribute", function(_, k, v) attrs[k] = v end)
	rawset(o, "GetAttribute", function(_, k) return attrs[k] end)
	rawset(o, "IsDescendantOf", function(self, ancestor)
		local p = self.Parent
		while p do
			if p == ancestor then return true end
			if p == workspace then return false end
			p = p.Parent
		end
		return false
	end)
	rawset(o, "GetDescendants", function(self)
		local result = {}
		for _, child in ipairs(self:GetChildren()) do
			table.insert(result, child)
			for _, desc in ipairs(child:GetDescendants()) do table.insert(result, desc) end
		end
		return result
	end)
	if class == "Model" or class == "Folder" then
		for _, event in ipairs({"ChildAdded", "ChildRemoved", "DescendantRemoving", "DescendantAdded"}) do
			o[event] = fixture.signal()
		end
	end
	if class == "Part" or class == "VehicleSeat" then
		rawset(o, "IsA", function(_, name) return name == class or name == "BasePart" end)
		rawset(o, "GetConnectedParts", function() return {} end)
		rawset(o, "GetJoints", function() return {} end)
		local mt = getmetatable(o)
		local write, read = mt.__newindex, mt.__index
		local occupant
		mt.__newindex = function(self, key, value)
			if key == "Occupant" then occupant = value; return end
			if key == "CFrame" then write(self, "Position", value.Position) end
			write(self, key, value)
		end
		mt.__index = function(self, key)
			if key == "Occupant" then return occupant end
			return read(self, key)
		end
		o.AssemblyRootPart, o.AssemblyMass = o, 10
		o.Size, o.CFrame = Vector3.one, CFrame.new(10, 15, 0)
	end
	if class == "RemoteEvent" then
		o.OnServerEvent = fixture.signal()
		rawset(o, "FireServer", function(self, ...) self.OnServerEvent:Fire(player, ...) end)
	end
	return o
end
game.HttpGet = function(_, url)
	local path = assert(url:match("/main/(.-)%?cb="), url)
	local file = assert(io.open(path), path)
	local source = file:read("a"); file:close(); return source
end
player.UserId = 42
player.Character:FindFirstChildOfClass("Humanoid").Health = 100
fixture.run.PreSimulation = fixture.signal()
script = Instance.new("Script")
assert(loadfile("studio/VehicleGravity.server.lua"))()
local folder = assert(workspace:FindFirstChild("GravityVehicles"))
local control = assert(folder:FindFirstChild("Control"))
local truck = Instance.new("Model", folder)
local chassis, panel, wheel = Instance.new("Part", truck), Instance.new("Part", truck), Instance.new("Part", truck)
local seat = Instance.new("VehicleSeat", truck)
truck.Name, truck.PrimaryPart = "Hauler", chassis
chassis.Name, chassis.AssemblyMass, wheel.AssemblyMass = "Chassis", 100000, 2000
panel.AssemblyRootPart, seat.AssemblyRootPart = chassis, chassis
local rigid = {panel, seat}
rawset(chassis, "GetConnectedParts", function() return rigid end)
local weld = Instance.new("WeldConstraint", truck)
weld.Part0, weld.Part1 = chassis, panel
local hinge = Instance.new("HingeConstraint", truck)
rawset(hinge, "IsA", function(_, kind) return kind == "Constraint" or kind == "HingeConstraint" end)
hinge.Attachment0, hinge.Attachment1 = Instance.new("Attachment", chassis), Instance.new("Attachment", wheel)
rawset(wheel, "GetJoints", function() return {hinge} end)
local function force(part)
	for _, child in ipairs(part:GetChildren()) do if child.ClassName == "VectorForce" then return child end end
end
local function tick(n)
	for _ = 1, n do
		now += 0.05
		fixture.run.Heartbeat:Fire(0.05)
		fixture.run.PreSimulation:Fire(0.05)
	end
end
local function owner() return truck:GetAttribute("GravityCollector") end
local function claim() now += 0.6; control:FireServer(truck, "claim") end
local stranger = { UserId = 17, Character = player.Character }

seat.Occupant = {}
claim(); check(not owner(), "occupied vehicle stays with its driver")
seat.Occupant, panel.Anchored = nil, true
claim(); check(not owner(), "an anchored member rejects the whole vehicle")
panel.Anchored = false
local outside = Instance.new("Part", workspace)
table.insert(rigid, outside)
claim(); check(not owner(), "an external welded member rejects the whole vehicle")
table.remove(rigid)
hinge.Attachment1.Parent = outside
claim(); check(not owner(), "an external articulated connection rejects the whole vehicle")
hinge.Attachment1.Parent = wheel
chassis.CFrame = CFrame.new(500, 15, 0)
claim(); check(not owner(), "pickup radius is enforced on the server")
chassis.CFrame = CFrame.new(10, 15, 0)
claim(); check(owner() == player.UserId and force(chassis) and force(wheel), "server grants a complete vehicle")
control.OnServerEvent:Fire(stranger, truck, "release")
control.OnServerEvent:Fire(stranger, truck, "drive", Vector3.xAxis)
control:FireServer(truck, "drive", Vector3.new(1e8, 0, 0))
control:FireServer(truck, "drive", Vector3.new(0/0, 0, 0))
fixture.run.PreSimulation:Fire(0.05)
check(owner() and not force(chassis).Enabled, "foreign commands and invalid speeds do not arm actuators")
control:FireServer(truck, "drive", Vector3.new(120, 0, 0))
fixture.run.PreSimulation:Fire(0.05)
local acceleration = Vector3.new(240, workspace.Gravity, 0)
check(close(force(chassis).Force / chassis.AssemblyMass, acceleration)
	and close(force(wheel).Force / wheel.AssemblyMass, acceleration), "mass-scaled lift and acceleration on each rigid body")
check(not force(panel) and not force(seat), "welded members do not receive duplicate force")
check(force(wheel).ApplyAtCenterOfMass and force(chassis).ApplyAtCenterOfMass, "lift produces no off-center torque")
local wheelOffset, command = Vector3.new(4, -2, 3), Vector3.new(40, 20, 0)
for _, fps in ipairs({30, 144}) do
	chassis.Position = Vector3.new(10, 15, 0)
	wheel.Position = chassis.Position + wheelOffset
	chassis.AssemblyLinearVelocity, wheel.AssemblyLinearVelocity = Vector3.zero, Vector3.zero
	local dt = 1 / fps
	for _ = 1, fps do
		now += dt
		control:FireServer(truck, "drive", command)
		fixture.run.PreSimulation:Fire(dt)
		for _, body in ipairs({chassis, wheel}) do
			local net = force(body).Force / body.AssemblyMass - Vector3.new(0, workspace.Gravity, 0)
			body.AssemblyLinearVelocity += net * dt
			body.Position += body.AssemblyLinearVelocity * dt
		end
	end
	check((chassis.AssemblyLinearVelocity - command).Magnitude < 0.1 and chassis.Position.Y > 30,
		"heavy chassis lifts and converges on commanded velocity at " .. fps .. " Hz")
	check(close(wheel.Position - chassis.Position, wheelOffset), "unequal rigid body masses keep their relative positions")
end
chassis.Position, chassis.AssemblyLinearVelocity = Vector3.new(10, 15, 0), Vector3.zero
wheel.Position, wheel.AssemblyLinearVelocity = chassis.Position + wheelOffset, Vector3.zero
now += 2.1
fixture.run.PreSimulation:Fire(0.05)
check(not owner() and not force(chassis) and not force(wheel), "abandoned commands expire and clean up")
outside:Destroy()

for _, mobile in ipairs({false, true}) do
	fixture.input.TouchEnabled, fixture.input.KeyboardEnabled = mobile, not mobile
	assert(loadfile("main.lua"))()
	local context = assert(getgenv()._GRAVITY_CONTEXT)
	local engine, state, settings = context.x4, context.x6, context.x1
	local debris = Instance.new("Part", workspace)
	debris.Name = "Loose debris"
	settings.k6, settings.k7, settings.k8 = "Vehicle Test", 1, 1
	settings.Damping, settings.AngularDamping, settings.MaxSpeed = 0, 0, 300
	context.loaded_shapes[settings.k6] = {AlwaysProcess = true, f2 = function() return Vector3.new(260, 0, 0) end}
	context.x2[settings.k6] = {}
	local function start()
		local spawn = task.spawn
		task.spawn = function(fn) fn() end
		engine.f4(Vector3.new(0, 30, 0))
		task.spawn = spawn
		tick(25)
	end
	settings.TargetParts = 1
	start()
	check(state.n == 1 and state.a[debris] and not owner(), "loose debris is collected through the normal budget at cap one")
	settings.TargetParts = 2
	tick(25)
	check(state.n == 2 and state.a[debris] and owner() == player.UserId, "a whole vehicle adds one slot alongside debris")
	check(not state.a[chassis] and not state.a[panel] and not state.a[wheel] and not state.a[seat], "vehicle components never occupy their own slots")
	local sample
	for p, d in pairs(state.a) do if d.vehicle_model == truck then sample = p end end
	check(sample and sample.Anchored and not sample:IsDescendantOf(workspace), "vehicle sampling cannot collide with the world")
	check(force(chassis).Enabled and force(wheel).Enabled and force(chassis).Force.X > 0, "normal shape commands reach the server")
	settings.TargetParts = 3
	local late = Instance.new("Part", workspace)
	workspace.DescendantAdded:Fire(late)
	tick(3)
	check(state.n == 3 and state.a[late], "new loose debris joins during a whole-vehicle hold")
	late.Parent, late.AssemblyRootPart = truck, chassis
	folder.DescendantAdded:Fire(late)
	truck.DescendantAdded:Fire(late)
	check(not state.a[late] and not force(wheel), "adding held debris to the vehicle releases the old controls")
	tick(30)
	check(owner() and state.n == 2 and not force(late), "modified welded vehicle is reacquired as a single slot")
	settings.TargetParts = 2
	engine.apply_disabled(true)
	tick(2)
	check(not force(chassis).Enabled and not force(wheel).Enabled, "disable returns every body to gravity")
	engine.apply_disabled(false)
	tick(2)
	check(force(chassis).Enabled, "re-enabling resumes the slot")
	engine.clean_physics()
	tick(25)
	check(state.n == 0 and not owner() and not force(chassis), "release all stays released")
	engine.f5()
	start()
	check(state.n == 2 and force(wheel), "restart reacquires loose parts and vehicle")
	seat.Occupant = {}
	tick(2)
	check(state.a[debris] and state.n == 1 and not force(wheel), "occupying a seat releases only the vehicle")
	seat.Occupant = nil
	tick(30)
	check(owner() and state.n == 2, "vacated vehicle becomes collectible again")
	context.destroy()
	check(not owner() and not force(chassis) and not force(wheel), "unload immediately restores the whole vehicle")
	check(weld.Part0 == chassis and hinge.Attachment1.Parent == wheel and panel.CanCollide, "author joints and collisions survive the session")
	late:Destroy()
	debris:Destroy()
end
print(checks .. " vehicle collection checks passed")
