-- Saved setups: a shape, its settings and the way parts follow it, under one name.
-- They are kept in GravitySetups.json and can be shared as a line of text.
--
-- Targets, claim rules, keybinds and performance switches stay out on purpose. A
-- setup describes a formation, and loading somebody else's must not change who it
-- follows or which parts of the map it may take.
local M = {}
local FILE, PREFIX = "GravitySetups.json", "GRAVITY1:"
local MAX_SETUPS, MAX_NAME, MAX_CODE = 100, 40, 200000

-- What a setup carries besides the shape's own settings, with the Advanced panel's limits.
local NUMBERS = {
	Damping = { 0, 5 }, Ki = { 0, 10 }, MaxSpeed = { 50, 2000 }, AngularDamping = { 0, 1 },
	VerticalStiffness = { 0.1, 5 }, TimeScale = { -3, 3 }, BlendWeight = { 0, 100 },
	BlendStagger = { 0, 100 }, SlotSeed = { 0, 2 ^ 31 },
}
local SLOT_MODES = { Claim = true, ["Size Desc"] = true, ["Size Asc"] = true, Distance = true, Shuffle = true }

local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local VALUES = {}
for i = 1, 64 do VALUES[ALPHABET:byte(i)] = i - 1 end

-- Chat apps eat the underscores and quotes of plain JSON, so codes are base64.
function M.pack(text)
	local out = {}
	for i = 1, #text, 3 do
		local a, b, c = text:byte(i, i + 2)
		local n = a * 65536 + (b or 0) * 256 + (c or 0)
		for place = 0, c and 3 or b and 2 or 1 do
			local index = math.floor(n / 64 ^ (3 - place)) % 64 + 1
			out[#out + 1] = ALPHABET:sub(index, index)
		end
	end
	return table.concat(out)
end

function M.unpack(text)
	local out = {}
	for i = 1, #text, 4 do
		local n, count = 0, 0
		for place = 0, 3 do
			local byte = text:byte(i + place)
			if byte then
				local value = VALUES[byte]
				if not value then return nil end
				n, count = n + value * 64 ^ (3 - place), count + 1
			end
		end
		if count == 1 then return nil end
		for place = 1, count - 1 do out[#out + 1] = string.char(math.floor(n / 256 ^ (3 - place)) % 256) end
	end
	return table.concat(out)
end

local function clean_name(value)
	if type(value) ~= "string" then return nil end
	local name = value:gsub("%c", " "):match("^%s*(.-)%s*$"):sub(1, MAX_NAME)
	-- Cutting a character in half leaves text that cannot be saved.
	while not utf8.len(name) do name = name:sub(1, -2) end
	return name ~= "" and name or nil
end

function M.create(context)
	local x1, x2 = context.x1, context.x2
	local Controls, store = context.plugin_controls, context.storage
	local S, list = {}, {}

	-- A shape's block with only the keys it declares, each one in range.
	local function shape_values(name, saved)
		local mod, values = context.loaded_shapes[name], {}
		if type(saved) ~= "table" then return values end
		for _, control in ipairs(mod and mod.Controls or {}) do
			if control.Key then values[control.Key] = Controls.fit(control, saved[control.Key]) end
		end
		return values
	end

	local function global_values(saved)
		local values = {}
		if type(saved) ~= "table" then return values end
		for key, range in pairs(NUMBERS) do
			local value = saved[key]
			if type(value) == "number" and value == value then values[key] = math.clamp(value, range[1], range[2]) end
		end
		if type(saved.BlendEnabled) == "boolean" then values.BlendEnabled = saved.BlendEnabled end
		if SLOT_MODES[saved.SlotMode] then values.SlotMode = saved.SlotMode end
		return values
	end

	-- Anything read from a file or a code. Values are checked again when it is
	-- applied, because the shape may not be loaded yet.
	local function accept(entry)
		if type(entry) ~= "table" or type(entry.shape) ~= "string" then return nil end
		local name = clean_name(entry.name) or clean_name(entry.shape)
		if not name then return nil end
		return {
			name = name, shape = entry.shape,
			settings = type(entry.settings) == "table" and entry.settings or {},
			physics = type(entry.physics) == "table" and entry.physics or {},
			blend = type(entry.blend) == "string" and entry.blend or nil,
			blend_settings = type(entry.blend_settings) == "table" and entry.blend_settings or nil,
		}
	end

	local function find(name)
		for i, entry in ipairs(list) do
			if entry.name:lower() == name:lower() then return i, entry end
		end
	end
	function S.find(name)
		local _, entry = find(name)
		return entry
	end

	local function free_name(name)
		if not find(name) then return name end
		local n = 2
		while find(clean_name(name:sub(1, MAX_NAME - 4)) .. " " .. n) do n = n + 1 end
		return clean_name(name:sub(1, MAX_NAME - 4)) .. " " .. n
	end

	local function persist()
		return store.write(FILE, { version = 1, setups = list })
	end

	function S.list() return list end

	function S.capture(name)
		local shape = x1.k6
		if not context.get_shape(shape) then return nil, "This shape has not loaded yet." end
		local entry = { name = name or shape, shape = shape, settings = shape_values(shape, x2[shape]), physics = global_values(x1) }
		if x1.BlendEnabled and x2[x1.BlendShape] and x1.BlendShape ~= shape and context.get_shape(x1.BlendShape) then
			entry.blend, entry.blend_settings = x1.BlendShape, shape_values(x1.BlendShape, x2[x1.BlendShape])
		else
			entry.physics.BlendEnabled = false
		end
		return entry
	end

	-- Saves the current formation. A name that exists is updated; without a name the
	-- shape's own is used, numbered if needed. Returns the entry, or nil and why not,
	-- then whether it replaced one and whether it reached the disk.
	function S.save(name)
		local typed = clean_name(name)
		local entry, reason = S.capture(typed or free_name(x1.k6))
		if not entry then return nil, reason end
		local index = find(entry.name)
		if not index and #list >= MAX_SETUPS then return nil, "You have " .. MAX_SETUPS .. " setups. Delete one first." end
		list[index or #list + 1] = entry
		return entry, nil, index ~= nil, persist()
	end

	function S.remove(name)
		local index = find(name)
		if not index then return false end
		table.remove(list, index)
		persist()
		return true
	end

	function S.apply(name)
		local entry = S.find(name)
		if not entry then return false, "That setup no longer exists." end
		if not x2[entry.shape] then return false, "It needs the shape \"" .. entry.shape .. "\", which is not installed." end
		if not context.get_shape(entry.shape, true) then return false, "Could not load " .. entry.shape .. "." end
		local blend = entry.blend
		if blend and not (x2[blend] and context.get_shape(blend, true)) then blend = nil end
		-- From the defaults up, so the result does not depend on what was set before.
		local function fill(shape, saved)
			context.reset_shape(shape)
			for key, value in pairs(shape_values(shape, saved)) do x2[shape][key] = value end
		end
		fill(entry.shape, entry.settings)
		for key, value in pairs(global_values(entry.physics)) do x1[key] = value end
		if blend then
			x1.BlendShape = blend
			fill(blend, entry.blend_settings)
		else
			x1.BlendEnabled = false
		end
		context.x6.bl_failed = nil
		if not context.x4.switch_shape(entry.shape) then return false, "Could not switch to " .. entry.shape .. "." end
		if context.x5 and context.x5.refresh_advanced then pcall(context.x5.refresh_advanced) end
		return true, entry.blend and not blend and "Without its blend shape \"" .. entry.blend .. "\", which is not installed." or nil
	end

	function S.export(name)
		local entry = S.find(name)
		local text = entry and store.encode(entry)
		return text and PREFIX .. M.pack(text) or nil
	end

	function S.is_code(text)
		return type(text) == "string" and text:match("^%s*" .. PREFIX) ~= nil
	end

	-- Adds a shared setup to the list without touching the current formation.
	function S.import(text)
		if not S.is_code(text) then return nil, "That is not a setup code." end
		if #text > MAX_CODE then return nil, "That code is too long." end
		local packed = text:gsub("%s", ""):sub(#PREFIX + 1)
		local source = M.unpack(packed)
		local entry = source and accept(store.decode(source))
		if not entry then return nil, "That code is incomplete. Copy all of it and try again." end
		if not x2[entry.shape] then return nil, "It needs the shape \"" .. entry.shape:sub(1, 60) .. "\", which is not installed." end
		if #list >= MAX_SETUPS then return nil, "You have " .. MAX_SETUPS .. " setups. Delete one first." end
		entry.name = free_name(entry.name)
		list[#list + 1] = entry
		persist()
		return entry
	end

	-- The rows of the panel's Saved Setups section. E is the calling tree's own
	-- UI_elements, so rows match the rest of that panel.
	function S.build(parent, E, touch)
		local height, text = touch and 24 or 34, touch and 9 or 12
		local function say(message, seconds)
			if context.x8 and context.x8.notify then context.x8.notify("Setups", message, seconds or 3) end
		end
		local function rebuild() if context.x5 and context.x5.up then context.x5.up() end end
		local typed = ""
		local box = E.tb(parent, "Name, or a code from someone else", "", function(value) typed = value end)
		box.Name = "SetupName"
		box.PlaceholderText = x1.k6
		local save = E.b(parent, "Save This Setup", function()
			-- FocusLost and the click can arrive in either order.
			local value = box.Text ~= "" and box.Text or typed
			if S.is_code(value) then
				local entry, reason = S.import(value)
				if not entry then say(reason, 5) return end
				say("Added \"" .. entry.name .. "\". Select it to load it.")
			else
				local entry, reason, updated, stored = S.save(value)
				if not entry then say(reason, 5) return end
				say((updated and "Updated \"" or "Saved \"") .. entry.name .. "\"" .. (stored and "" or " for this session only"))
			end
			rebuild()
		end)
		save.Name = "SaveSetup"
		for _, entry in ipairs(list) do
			local name = entry.name
			local row = Instance.new("Frame", parent)
			row.Name = "SetupRow"
			row.BackgroundTransparency = 1
			row.Size = UDim2.new(1, 0, 0, height)
			local copy_w, close_w = touch and 34 or 54, touch and 28 or 42
			local load = E.b(row, "  " .. name, function()
				local ok, note = S.apply(name)
				if ok then say("Loaded \"" .. name .. "\"" .. (note and ". " .. note or ""), note and 6 or 2) else say(note, 5) end
			end)
			load.Name = "LoadSetup"
			load.Size = UDim2.new(1, -(copy_w + close_w + 12), 1, 0)
			load.TextXAlignment = Enum.TextXAlignment.Left
			load.TextTruncate = Enum.TextTruncate.AtEnd
			load.TextSize = text
			local copy = E.b(row, "Copy", function()
				local code = S.export(name)
				local clip = setclipboard or toclipboard
				if not code then say("Could not make a code for that setup.", 4)
				elseif clip and pcall(clip, code) then say("Code copied. Paste it into the box above to add it elsewhere.")
				else
					box.Text = code
					say("Copy the code from the box above.", 4)
				end
			end)
			copy.Name = "CopySetup"
			copy.Position = UDim2.new(1, -(copy_w + close_w + 6), 0, 0)
			copy.Size = UDim2.new(0, copy_w, 1, 0)
			copy.TextSize = text - 1
			local armed = false
			local close = E.b(row, "×", function(button)
				if armed then S.remove(name) rebuild() return end
				-- There is no undo, so the first press only asks.
				armed, button.Text = true, "Sure?"
				task.delay(3, function()
					if button.Parent then armed, button.Text = false, "×" end
				end)
			end)
			close.Name = "DeleteSetup"
			close.Position = UDim2.new(1, -close_w, 0, 0)
			close.Size = UDim2.new(0, close_w, 1, 0)
			close.TextSize = text - 1
		end
	end

	local saved = store.read(FILE)
	for _, entry in ipairs(saved and type(saved.setups) == "table" and saved.setups or {}) do
		local clean = #list < MAX_SETUPS and accept(entry)
		if clean and not find(clean.name) then list[#list + 1] = clean end
	end
	return S
end

return M
