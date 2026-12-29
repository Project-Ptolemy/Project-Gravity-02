-- The panel: one window with a page for each job, on desktop and touch alike.
-- Controls and colours live in UI_elements.lua.
return function(context)
	local v1, v2, v3, v4, v5, v6, v8 = context.v1, context.v2, context.v3, context.v4, context.v5, context.v6, context.v8
	local x1, x2, x6, x9 = context.x1, context.x2, context.x6, context.x9
	local favorites, save_favs, save_settings = context.favorites, context.save_favs, context.save_settings
	local get_shape, load_module = context.get_shape, context.load_module
	local touch = context.is_mobile and true or false
	local PluginControls = context.plugin_controls or load_module("PluginControls.lua")
	-- Category names for the shape lists. Without them every shape falls into one
	-- unlabelled group.
	local Categories = context.shape_categories
	if type(Categories) ~= "table" or type(Categories.group) ~= "function" then
		Categories = { order = {}, group = function(shapes, starred, filter)
			local first, rest = {}, {}
			for name in pairs(shapes) do
				if not filter or filter == "" or name:lower():find(filter:lower(), 1, true) then
					table.insert(starred[name] and first or rest, name)
				end
			end
			table.sort(first); table.sort(rest)
			local groups = {}
			if #first > 0 then groups[1] = { id = "favorites", name = "Favourites", names = first } end
			if #rest > 0 then groups[#groups + 1] = { id = "all", name = "Shapes", names = rest } end
			return groups
		end }
	end
	local MobileControls
	if touch or v1.TouchEnabled then MobileControls = load_module("MobileControls.lua") end
	local A = context.ANIM or {
		TINT = TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		ROLL = TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		RESCALE = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	}

	local Lighting = game:GetService("Lighting")

	-- Weak keys: these hold every part, effect and emitter in the map, and must not
	-- keep the ones the game destroys alive.
	local PerfOriginals = {
		Shadows = nil,
		FX = setmetatable({}, { __mode = "k" }),
		Materials = setmetatable({}, { __mode = "k" }),
		Particles = setmetatable({}, { __mode = "k" })
	}

	local function RestorePerfShadows()
		if PerfOriginals.Shadows ~= nil then
			Lighting.GlobalShadows = PerfOriginals.Shadows
			PerfOriginals.Shadows = nil
		end
	end

	local function ApplyPerfShadows(disable)
		if disable then
			if PerfOriginals.Shadows == nil then
				PerfOriginals.Shadows = Lighting.GlobalShadows
			end
			Lighting.GlobalShadows = false
		else
			RestorePerfShadows()
		end
	end

	local function RestorePerfPostFX()
		for fx, was_enabled in pairs(PerfOriginals.FX) do
			if fx.Parent then fx.Enabled = was_enabled end
		end
		table.clear(PerfOriginals.FX)
	end

	local function ApplyPerfPostFX(disable)
		if disable then
			for _, effect in pairs(Lighting:GetDescendants()) do
				if effect:IsA("PostEffect") then
					if PerfOriginals.FX[effect] == nil then
						PerfOriginals.FX[effect] = effect.Enabled
					end
					effect.Enabled = false
				end
			end
			local camera = workspace.CurrentCamera
			if camera then
				for _, effect in pairs(camera:GetDescendants()) do
					if effect:IsA("PostEffect") then
						if PerfOriginals.FX[effect] == nil then
							PerfOriginals.FX[effect] = effect.Enabled
						end
						effect.Enabled = false
					end
				end
			end
		else
			RestorePerfPostFX()
		end
	end

	local function RestorePerfMaterials()
		for part, mat in pairs(PerfOriginals.Materials) do
			if part.Parent then part.Material = mat end
		end
		table.clear(PerfOriginals.Materials)
	end

	local function ApplyPerfMaterials(disable)
		if disable then
			for _, part in pairs(workspace:GetDescendants()) do
				if part:IsA("BasePart") then
					if not PerfOriginals.Materials[part] then
						PerfOriginals.Materials[part] = part.Material
					end
					part.Material = Enum.Material.SmoothPlastic
				end
			end
		else
			RestorePerfMaterials()
		end
	end

	local function RestorePerfParticles()
		for p, enabled in pairs(PerfOriginals.Particles) do
			if p.Parent then p.Enabled = enabled end
		end
		table.clear(PerfOriginals.Particles)
	end

	local function ApplyPerfParticles(disable)
		if disable then
			for _, obj in pairs(workspace:GetDescendants()) do
				if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") then
					if PerfOriginals.Particles[obj] == nil then
						PerfOriginals.Particles[obj] = obj.Enabled
					end
					obj.Enabled = false
				end
			end
		else
			RestorePerfParticles()
		end
	end

	local function RestoreAllPerf()
		RestorePerfShadows()
		RestorePerfPostFX()
		RestorePerfMaterials()
		RestorePerfParticles()
	end

	-- A hard dependency, so say which module failed.
	local UI_elements_builder = load_module("UI_elements.lua")
	if not UI_elements_builder then error("Failed to load UI_elements", 0) end
	local E = UI_elements_builder(context)
	local T, make, round, label = E.theme, E.make, E.round, E.label
	local es, et, eb, eh, etb = E.s, E.t, E.b, E.h, E.tb

	local x5 = {}
	x5.g = nil
	x5.restore_perf = RestoreAllPerf
	x5.performance_effects = {
		Perf_DisableShadows = ApplyPerfShadows, Perf_DisablePostFX = ApplyPerfPostFX,
		Perf_PotatoMaterials = ApplyPerfMaterials, Perf_HideParticles = ApplyPerfParticles,
	}
	x5.s, x5.t, x5.b, x5.h = es, et, eb, eh

	-- context.x8 is read at call time: System publishes it after this module is built.
	local function notify(title, text, seconds)
		local x8 = context.x8
		if x8 and x8.notify then
			x8.notify(title, text, seconds or 3)
			return
		end
		pcall(function()
			v5:SetCore("SendNotification", { Title = title, Text = text, Duration = seconds or 3 })
		end)
	end

	-- UIListLayout sorts by Name unless told otherwise, which on a page of mixed
	-- classes gathers every heading in one block. Number the rows as they were built.
	local function order_children(container)
		local n = 0
		for _, child in ipairs(container:GetChildren()) do
			if child.ClassName:sub(1, 2) ~= "UI" then
				n = n + 1
				child.LayoutOrder = n
				-- The space above a heading separates it from the row before.
				if n == 1 and child.Name == "SectionHeader" then child.Size = UDim2.new(1, 0, 0, T.size + 4) end
			end
		end
	end

	-- A scrolling column with even margins.
	local function column(parent, props, gap)
		local frame = make("ScrollingFrame", parent, {
			BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0),
			ScrollBarThickness = 3, ScrollBarImageColor3 = T.off, ScrollingDirection = Enum.ScrollingDirection.Y,
			AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(0, 0, 0, 0),
		})
		for key, value in pairs(props or {}) do frame[key] = value end
		return frame, function()
			frame:ClearAllChildren()
			make("UIListLayout", frame, { Padding = UDim.new(0, gap or T.gap), SortOrder = Enum.SortOrder.LayoutOrder })
			local side = touch and 10 or 16
			make("UIPadding", frame, {
				PaddingLeft = UDim.new(0, side), PaddingRight = UDim.new(0, side),
				PaddingTop = UDim.new(0, touch and 8 or 12), PaddingBottom = UDim.new(0, touch and 12 or 16),
			})
		end
	end

	-- Resolves what was typed into a registered shape name: exact, then a prefix, then
	-- a substring, over a sorted list so a tie always resolves the same way.
	local function resolve_shape_name(typed)
		local want = tostring(typed or ""):gsub("^%s*(.-)%s*$", "%1"):lower()
		if want == "" then return nil end
		local names = {}
		for name in pairs(x2) do names[#names + 1] = name end
		table.sort(names)
		for _, name in ipairs(names) do if name:lower() == want then return name end end
		for _, name in ipairs(names) do if name:lower():sub(1, #want) == want then return name end end
		for _, name in ipairs(names) do if name:lower():find(want, 1, true) then return name end end
		return nil
	end

	local SLOT_MODES = { "Claim", "Size Desc", "Size Asc", "Distance", "Shuffle" }
	local SURPLUS_RULES = { "Farthest", "Nearest", "Newest", "Oldest", "Smallest", "Largest" }

	-- ── Pages ────────────────────────────────────────────────────────────────────
	-- Each takes an empty column and fills it. They are built when first opened and
	-- again after a change made elsewhere, because controls keep their own copy of
	-- the value they show.

	local function build_motion(p)
		et(p, "Preserve Collisions", x1.PreserveCollisions, function(v)
			x1.PreserveCollisions = v
			x6.refresh_collisions()
		end, "Held parts stay solid.")
		et(p, "Anti-Fling", x1.AntiFling, function(v) x1.AntiFling = v end)
		et(p, "Realistic Liftoff", x1["Realistic Liftoff"], function(v) x1["Realistic Liftoff"] = v end,
			"Parts rise slowly after they are taken.")
		et(p, "Force Smooth", x1["Force Smooth (Lags)"], function(v) x1["Force Smooth (Lags)"] = v end,
			"Updates every part on every frame. Costs performance.")
		et(p, "Max Fidelity", x1.MaxFidelity, function(v) x1.MaxFidelity = v end,
			"Force Smooth, and nothing is cached. The heaviest option.")

		eh(p, "Physics")
		es(p, "Pull Strength", 1, 100, x1.k10 or 20, function(v) x1.k10 = v end, true, "How hard parts are drawn to their place.")
		es(p, "Damping", 0, 5, x1.Damping, function(v) x1.Damping = v end, false, "Higher settles more gently.")
		es(p, "Integral Gain", 0, 10, x1.Ki, function(v) x1.Ki = v end, false, "Raise it if parts sag.")
		es(p, "Max Speed", 50, 2000, x1.MaxSpeed or 500, function(v) x1.MaxSpeed = v end)
		es(p, "Spin Damping", 0, 1, x1.AngularDamping or 0.5, function(v) x1.AngularDamping = v end)
		es(p, "Vertical Stiffness", 0.1, 5, x1.VerticalStiffness or 1.0, function(v) x1.VerticalStiffness = v end, false, "1 is normal.")

		eh(p, "Timing")
		es(p, "Time Scale", -3, 3, x1.TimeScale or 1.0, function(v) x1.TimeScale = v end, false,
			"0 freezes the pattern, below 0 reverses it.")
		es(p, "Auto Cycle", 0, 300, x1.AutoCycle or 0, function(v) x1.AutoCycle = v end, true,
			"Seconds between shapes, within the open category. 0 is off.")

		eh(p, "Arrangement")
		E.select(p, "Slot Order", SLOT_MODES, function() return x1.SlotMode or "Claim" end, function(v) x1.SlotMode = v end,
			"Which parts take the first places.")
		eb(E.grid(p, 2), "Re-roll Layout", function()
			local x4 = context.x4
			if not (x4 and x4.reroll_seeds) then return end
			local n = x4.reroll_seeds()
			save_settings()
			notify("Formation", n .. " parts re-seeded", 2)
		end)

		eh(p, "Blend")
		et(p, "Shape Blend", x1.BlendEnabled, function(v) x1.BlendEnabled = v end, "Mixes in a second shape.")
		local blend_box
		blend_box = etb(p, "Blend Shape", x1.BlendShape or "", function(v)
			local resolved = resolve_shape_name(v)
			if resolved then
				x1.BlendShape = resolved
				-- Lets the runtime fetch a module that failed to download again.
				x6.bl_failed = nil
			else
				notify("Blend", "No shape matches \"" .. tostring(v) .. "\"", 3)
			end
			blend_box.Text = x1.BlendShape or ""
		end)
		blend_box.PlaceholderText = "Part of a shape's name"
		es(p, "Blend Weight", 0, 100, x1.BlendWeight or 0, function(v) x1.BlendWeight = v end, true, "100 is all blend shape.")
		es(p, "Blend Stagger", 0, 100, x1.BlendStagger or 0, function(v) x1.BlendStagger = v end, true,
			"Converts part by part. Needs a Slot Order other than Claim.")
	end

	local function build_claiming(p)
		-- A rule change has to act on the parts already held, not only the next claim.
		local function rules_changed()
			local x4 = context.x4
			local n = x4 and x4.recheck_rules and x4.recheck_rules() or 0
			if n > 0 then notify("Claim Rules", n .. " parts released", 2) end
		end
		E.note(p, "Decides which loose parts are picked up.")
		es(p, "Target Parts", 0, 5000, x1.TargetParts or 0, function(v) x1.TargetParts = v end, true, "The most parts to hold. 0 is no limit.")
		E.select(p, "Surplus Rule", SURPLUS_RULES, function() return x1.SurplusRule or "Farthest" end, function(v) x1.SurplusRule = v end,
			"Which parts to let go over the limit.")
		et(p, "Aggressive Claiming", x1.AggressiveClaim, function(v) x1.AggressiveClaim = v end,
			"Moves your character rapidly to take parts from others.")

		eh(p, "Rules")
		es(p, "Min Part Size", 0, 200, x1.RuleMinSize or 0, function(v)
			x1.RuleMinSize = v
			rules_changed()
		end, false, "Longest side, in studs. 0 is off.")
		es(p, "Max Part Size", 0, 500, x1.RuleMaxSize or 0, function(v)
			x1.RuleMaxSize = v
			rules_changed()
		end, false, "Longest side, in studs. 0 is off.")
		es(p, "Claim Radius", 0, 2000, x1.RuleClaimRadius or 0, function(v) x1.RuleClaimRadius = v end, false,
			"Studs from the core. Held parts stay held. 0 is off.")
		etb(p, "Name Filter", x1.RuleName or "", function(v)
			x1.RuleName = tostring(v or "")
			rules_changed()
		end, "Separate names with commas. A plain word claims only parts whose name contains it. A word starting with - never claims a match.", 120)

		-- The list comes from the settings file, so it can hold anything.
		local tags = {}
		for _, tag in ipairs(type(x1.k5) == "table" and x1.k5 or {}) do
			if type(tag) == "string" then tags[#tags + 1] = tag end
		end
		etb(p, "Ignore Tags", table.concat(tags, ", "), function(v)
			local list = {}
			for entry in tostring(v or ""):gmatch("[^,]+") do
				local tag = entry:gsub("^%s*(.-)%s*$", "%1")
				if tag ~= "" then list[#list + 1] = tag end
			end
			x1.k5 = list
			rules_changed()
		end, "Never claims a part that has a child with one of these names, or whose parent does. Reset All Settings brings back the two defaults.", 120)
	end

	local function build_settings(p)
		eh(p, "Interface")
		et(p, "Simplified Interface", x1.SimpleMode, function(v)
			x1.SimpleMode = v
			if x5.up then x5.up() end
		end, "Leaves only shapes, targets and settings.")
		et(p, "Show Status HUD", x1.ShowHUD ~= false, function(v)
			x1.ShowHUD = v
			local hud = x5.g and x5.g:FindFirstChild("StatusHUD")
			if hud then hud.Visible = v end
		end)
		et(p, "Hide Core While Paused", x1.HideCoreOnPause == true, function(v)
			x1.HideCoreOnPause = v
			-- Usually flipped while already paused, so repaint now.
			if context.x4 and context.x4.refresh_core_visual then context.x4.refresh_core_visual() end
		end)
		es(p, "UI Scale", 0.5, 2.0, x1.UIScale or 1.0, function(v)
			x1.UIScale = v
			x5.apply_ui_scale()
		end)

		eh(p, "Preview")
		et(p, "Formation Preview", x1.PreviewEnabled, function(v)
			x1.PreviewEnabled = v
			-- The loop clears its own markers, but only while it is running.
			if not v and context.x4 and context.x4.preview_clear then context.x4.preview_clear() end
		end, "Shows the shape with markers, no parts needed.")
		es(p, "Ghost Count", 4, 1000, x1.PreviewCount or 40, function(v) x1.PreviewCount = v end, true)
		et(p, "Deviation Readout", x1.PreviewDeviation, function(v) x1.PreviewDeviation = v end,
			"Average and worst distance from target, on the HUD.")

		eh(p, "Performance")
		et(p, "Disable Shadows", x1.Perf_DisableShadows, function(v)
			x1.Perf_DisableShadows = v
			ApplyPerfShadows(v)
		end)
		et(p, "Disable Post Effects", x1.Perf_DisablePostFX, function(v)
			x1.Perf_DisablePostFX = v
			ApplyPerfPostFX(v)
		end)
		et(p, "Plain Materials", x1.Perf_PotatoMaterials, function(v)
			x1.Perf_PotatoMaterials = v
			ApplyPerfMaterials(v)
		end, "Makes every part smooth plastic.")
		et(p, "Hide Particles", x1.Perf_HideParticles, function(v)
			x1.Perf_HideParticles = v
			ApplyPerfParticles(v)
		end)
		if setfpscap then
			es(p, "FPS Cap", 0, 240, x1.FPSCap or 60, function(v)
				x1.FPSCap = v
				setfpscap(v)
			end, true, "0 is uncapped.")
		end

		eh(p, "Core Marker")
		-- The other two channels go back as the integers they came in as: v/255 does
		-- not survive the round trip, and the colour would drift with every drag.
		local function channel(value) return math.floor(value * 255 + 0.5) end
		local swatch
		local function recolour(r, g, b)
			x1.k3 = Color3.fromRGB(r or channel(x1.k3.R), g or channel(x1.k3.G), b or channel(x1.k3.B))
			swatch.BackgroundColor3 = x1.k3
			if x6.b then
				x6.b.Color = x1.k3
				local visual = x6.b:FindFirstChild("Visual")
				local image = visual and visual:FindFirstChildOfClass("ImageLabel")
				if image then image.ImageColor3 = x1.k3 end
			end
		end
		es(p, "Red", 0, 255, channel(x1.k3.R), function(v) recolour(v) end, true)
		es(p, "Green", 0, 255, channel(x1.k3.G), function(v) recolour(nil, v) end, true)
		es(p, "Blue", 0, 255, channel(x1.k3.B), function(v) recolour(nil, nil, v) end, true)
		swatch = round(make("Frame", p, { BackgroundColor3 = x1.k3, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 6) }), 3)

		eh(p, "Reset")
		E.confirm(E.grid(p, 2), "Reset All Settings", "Press again to reset", function()
			context.controls.reset()
			notify("Settings", "Everything is back to its defaults.", 3)
		end)
	end

	local function build_setups(p)
		E.note(p, "Keep a shape with its settings under a name, or copy it as a code for someone else.")
		context.setups.build(p, E, touch)
	end

	local function build_help(p)
		local keys = type(x1.Keybinds) == "table" and x1.Keybinds or {}
		local function key_label(id)
			local key = keys[id]
			return type(key) == "string" and key ~= "" and key or "Not set"
		end
		local function entry(name, text)
			local f = make("Frame", p, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
			local w = touch and 72 or 96
			label(f, name, { Font = T.medium, Size = UDim2.new(0, w, 0, T.size + 4) })
			E.note(f, text, { Position = UDim2.new(0, w + 10, 0, 0), Size = UDim2.new(1, -(w + 10), 0, 0), TextColor3 = T.muted, TextSize = T.size })
		end
		eh(p, touch and "Buttons" or "Keys")
		if touch then
			entry("Place", "Puts the core where you are looking.")
			entry("Clear", "Lets go of every part.")
			entry("Up, Down", "Hold to raise or lower the formation.")
			entry("Pause", "Freezes held parts where they are.")
			entry("Off", "Lets parts fall without giving up the claim.")
		else
			entry(key_label("Recenter"), "Moves the core to your cursor. You can also drag the core itself.")
			entry(key_label("Reset"), "Lets go of every part and removes the core.")
			entry(key_label("Pause"), "Freezes held parts where they are.")
			entry(key_label("Disable"), "Lets parts fall without giving up the claim.")
		end
		eh(p, "Pages")
		entry("Shapes", "Pick a shape on the left. Its settings are on the right. Server-wide shapes reach every player.")
		entry("Targets", "Send the formation to one player, several, or everyone.")
		entry("Part control", "Select a held part, then pin it, place it by hand or give it a shape of its own. Selecting alone changes nothing.")
		entry("Sculptor", "A shape for arranging parts by hand. Select with a box, then drag.")
		entry("Setups", "Save a shape with its settings and load it later.")
		eh(p, "Community")
		eb(E.grid(p, 2), "Copy Discord Invite", function()
			local clip = setclipboard or toclipboard
			local link = "https://discord.gg/9xYyyYuKap"
			notify("Discord", clip and pcall(clip, link) and "Invite link copied." or link, 4)
		end)
	end

	local function keybinds_table()
		if type(x1.Keybinds) ~= "table" then
			x1.Keybinds = { Recenter = "E", Reset = "Q", Pause = "P", Disable = "L", Shapes = {} }
		end
		if type(x1.Keybinds.Shapes) ~= "table" then x1.Keybinds.Shapes = {} end
		return x1.Keybinds
	end

	-- exclude_id keeps re-picking a row's own key from counting as a conflict.
	local function accept_key(key_name, exclude_id, assign)
		if key_name ~= "" then
			local x8 = context.x8
			local conflict = x8 and x8.find_conflict and x8.find_conflict(key_name, exclude_id)
			if conflict then
				notify("Keybinds", key_name .. " is already bound to " .. conflict .. ".", 3)
				return false
			end
		end
		assign(keybinds_table(), key_name)
		save_settings()
		return true
	end

	local function build_keybinds(p, filter)
		filter = (filter or ""):lower()
		if filter == "" then
			eh(p, "Controls")
			for _, entry in ipairs((context.x8 and context.x8.core_actions) or {}) do
				local id = entry.id
				E.kb(p, entry.label, function() return keybinds_table()[id] end, function(key_name)
					return accept_key(key_name, id, function(kb, v) kb[id] = v end)
				end, entry.desc)
			end
		end
		-- Shapes that already have a key come first in a list this long.
		local bound = {}
		for name, key_name in pairs(keybinds_table().Shapes) do
			if key_name ~= "" then bound[name] = true end
		end
		local groups = Categories.group(x2, bound, filter)
		if #groups == 0 then E.note(p, "No shapes match.") end
		for _, group in ipairs(groups) do
			eh(p, group.id == "favorites" and "Has a key" or group.name)
			for _, name in ipairs(group.names) do
				E.kb(p, name, function() return keybinds_table().Shapes[name] end, function(key_name)
					return accept_key(key_name, "shape:" .. name, function(kb, v)
						-- An unbound shape needs no entry in the settings file.
						kb.Shapes[name] = v ~= "" and v or nil
					end)
				end)
			end
		end
	end

	-- One shape list, used by the Shapes page and by Part Control's picker.
	-- opts: chosen() names the marked shape, pick(name) handles a click, category()
	-- limits the list, skip leaves a name out, headings counts each group.
	local function shape_list(list, opts)
		local paint, filter = {}, ""
		local M = {}
		function M.mark()
			local now = opts.chosen()
			for name, fn in pairs(paint) do fn(name == now) end
		end
		function M.fill(text)
			filter = text or filter
			list:ClearAllChildren()
			table.clear(paint)
			make("UIListLayout", list, { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 1) })
			local names = x2
			if opts.skip then
				names = {}
				for name, cfg in pairs(x2) do if name ~= opts.skip then names[name] = cfg end end
			end
			local groups = Categories.group(names, favorites, filter, opts.category and opts.category() or nil)
			local order = 0
			local function nth() order = order + 1; return order end
			if #groups == 0 then
				E.note(list, filter ~= "" and "Nothing matches \"" .. filter .. "\" here." or "Nothing here yet. Star a shape to keep it close.",
					{ Position = UDim2.new(0, 8, 0, 8) })
			end
			for _, group in ipairs(groups) do
				label(list, group.name, {
					Name = "CategoryHeading", LayoutOrder = nth(), TextColor3 = T.faint, Font = T.medium, TextSize = T.small,
					TextYAlignment = Enum.TextYAlignment.Bottom, Size = UDim2.new(1, 0, 0, touch and 20 or 24),
				})
				for _, name in ipairs(group.names) do
					local height = touch and 24 or 26
					local row = round(make("TextButton", list, {
						Name = "Shape", LayoutOrder = nth(), BackgroundColor3 = T.side, BorderSizePixel = 0, AutoButtonColor = false,
						Text = "", Size = UDim2.new(1, -6, 0, height),
					}))
					local text = label(row, name, {
						Position = UDim2.new(0, 8, 0, 0), Size = UDim2.new(1, -(height + 8), 1, 0), TextTruncate = Enum.TextTruncate.AtEnd,
					})
					local star = make("TextButton", row, {
						Name = "Star", BackgroundTransparency = 1, AutoButtonColor = false, Font = T.regular, TextSize = T.size,
						Position = UDim2.new(1, -height, 0, 0), Size = UDim2.new(0, height, 1, 0),
						Text = favorites[name] and "★" or "☆", TextColor3 = favorites[name] and T.muted or T.off,
					})
					local on, hot = false, false
					local function repaint()
						row.BackgroundColor3 = on and T.select or hot and T.field or (opts.back or T.side)
						text.Font = on and T.medium or T.regular
					end
					paint[name] = function(value) on = value; repaint() end
					if not touch then
						for _, target in ipairs({ row, star }) do
							target.MouseEnter:Connect(function() hot = true; repaint() end)
							target.MouseLeave:Connect(function() hot = false; repaint() end)
						end
						star.MouseEnter:Connect(function() star.TextColor3 = T.text end)
						star.MouseLeave:Connect(function() star.TextColor3 = favorites[name] and T.muted or T.off end)
					end
					row.MouseButton1Click:Connect(function() opts.pick(name) end)
					star.MouseButton1Click:Connect(function()
						favorites[name] = not favorites[name]
						save_favs()
						M.fill()
					end)
				end
			end
			M.mark()
		end
		return M
	end

	-- The selected shape's own settings.
	local function build_shape_controls(p, shape_name, mod, s)
		for _, ctrl in ipairs(mod.Controls or {}) do
			local value = s[ctrl.Key]
			if ctrl.Type == "Button" then
				local button = eb(p, ctrl.Name, function()
					if x6.torn_down or x1.k6 ~= shape_name then return end
					local ok, err = PluginControls.activate(ctrl, x2[shape_name] or s, x6, x1)
					if not ok then
						warn("Project Gravity: " .. tostring(err))
						notify("Shape action", tostring(err), 4)
					end
				end)
				button.Name = ctrl.Key or ctrl.Name
			elseif ctrl.Type == "Slider" then
				if ctrl.LegacyToggle and type(value) == "boolean" then value = value and 2 or 1 end
				if value == nil then value = ctrl.Default ~= nil and ctrl.Default or ctrl.Min end
				local max = ctrl.Max
				if string.find(ctrl.Name:lower(), "speed") and not ctrl.ExactMax then max = max + 300 end
				if ctrl.Div then value = value * ctrl.Div end
				value = math.clamp(value, ctrl.Min, max)
				s[ctrl.Key] = ctrl.Div and value / ctrl.Div or value
				es(p, ctrl.Name, ctrl.Min, max, value, function(v)
					s[ctrl.Key] = ctrl.Div and v / ctrl.Div or v
				end, ctrl.IntOnly, ctrl.Desc)
			elseif ctrl.Type == "Toggle" then
				if type(value) ~= "boolean" then value = ctrl.Default == true end
				-- Written back, or a key missing from config.lua would show On from its
				-- Default while the shape reads nil and behaves Off.
				s[ctrl.Key] = value
				et(p, ctrl.Name, value, function(v) s[ctrl.Key] = v end, ctrl.Desc)
			elseif ctrl.Type == "TextBox" then
				if type(value) ~= "string" then value = type(ctrl.Default) == "string" and ctrl.Default or "" end
				s[ctrl.Key] = value
				etb(p, ctrl.Name, value, function(v) s[ctrl.Key] = v end, ctrl.Desc, ctrl.MaxChars)
			end
		end
	end

	-- ── Part Control ─────────────────────────────────────────────────────────────
	-- Built once and refreshed in place, so a selection made in the world cannot
	-- destroy a control that is being used.
	local MODE_LABELS = {
		normal = "None", pin = "Pin in place", manual = "Place by hand", shape = "Follow a shape",
	}
	local MODE_ORDER = { "normal", "pin", "manual", "shape" }

	local function build_partctl(p, frame)
		local sync = {}
		local function pc_slider(key, ...)
			local _, set = es(...)
			sync[#sync + 1] = function() set(x1[key]) end
		end
		local function pc_toggle(key, ...)
			local _, set = et(...)
			sync[#sync + 1] = function() set(x1[key]) end
		end
		local function pc_selection() return (x6.pc_count and x6.pc_count()) or 0 end
		local function plural(n, text) return ("%d %s%s"):format(n, text, n == 1 and "" or "s") end

		local count_lbl = label(p, "", { Font = T.medium, Size = UDim2.new(1, 0, 0, T.size + 4) })
		local hint_lbl = E.note(p, "")
		local HINT_EMPTY = touch and "Tap a held part to select it. Turn on Multi-Select to add more."
			or "Click a held part to select it. Shift-click to add more, or drag a box over empty space."
		local HINT_SELECTED = "Choose what the selected parts do, or drag one to place it."

		local grid = E.grid(p, 2)
		eb(grid, "Select All", function()
			if not x6.pc_select_all then return end
			local n, capped = x6.pc_select_all()
			notify("Part Control", "Selected " .. plural(n, "part") .. (capped and " (the limit)" or ""), 2)
		end)
		eb(grid, "Select Overridden", function()
			if not x6.pc_select_overridden then return end
			local n, capped = x6.pc_select_overridden()
			notify("Part Control", n == 0 and "Nothing is overridden."
				or "Selected " .. plural(n, "overridden part") .. (capped and " (the limit)" or ""), 2)
		end)
		eb(grid, "Invert Selection", function() if x6.pc_invert then x6.pc_invert() end end)
		eb(grid, "Clear Selection", function() if x6.pc_clear then x6.pc_clear() end end)
		-- Deselecting leaves overrides in place, so there has to be a way to take them
		-- off again once the parts are no longer selected.
		eb(grid, "Release Overrides", function()
			if x6.pc_release_all then
				notify("Part Control", "Released " .. plural(x6.pc_release_all(), "part"), 2)
			end
		end)

		eh(p, "Override")
		local mode_paint = {}
		local function refresh_modes()
			for id, b in pairs(mode_paint) do
				local on = (x1.PartCtlMode or "normal") == id
				b.BackgroundColor3 = on and T.select or T.field
				b.Font = on and T.medium or T.regular
			end
		end
		local shape_body
		local function set_mode(id)
			x1.PartCtlMode = id
			local sel = pc_selection()
			if x6.pc_assign then
				if id == "normal" then
					x6.pc_assign(nil)
				elseif id == "shape" then
					local n = x6.pc_assign("shape", { shape = x1.PartCtlShape or "Black Hole", ride = x1.PartCtlRide })
					if n == 0 and sel > 0 then notify("Part Control", tostring(x1.PartCtlShape) .. " cannot drive parts.", 3) end
				else
					x6.pc_assign(id, { ride = x1.PartCtlRide })
				end
			end
			if sel == 0 then notify("Part Control", "\"" .. MODE_LABELS[id] .. "\" will apply to the next selection.", 2) end
			shape_body.Visible = id == "shape"
			refresh_modes()
			save_settings()
		end
		local modes = E.grid(p, 2)
		for _, id in ipairs(MODE_ORDER) do
			-- Not eb: its hover tint would wipe the marked colour.
			local b = round(make("TextButton", modes, {
				Name = "Mode_" .. id, AutoButtonColor = false, BorderSizePixel = 0,
				Text = MODE_LABELS[id], TextColor3 = T.text, TextSize = T.size,
			}))
			mode_paint[id] = b
			b.MouseButton1Click:Connect(function() set_mode(id) end)
		end

		shape_body = make("Frame", p, {
			BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, T.row * 6), Visible = x1.PartCtlMode == "shape",
		})
		local search = E.box(shape_body, { PlaceholderText = "Search shapes" })
		local holder = round(make("Frame", shape_body, {
			BackgroundColor3 = T.side, BorderSizePixel = 0, ClipsDescendants = true,
			Position = UDim2.new(0, 0, 0, T.row + T.gap), Size = UDim2.new(1, 0, 1, -(T.row + T.gap)),
		}))
		local scroller = column(holder, { Position = UDim2.new(0, 6, 0, 0), Size = UDim2.new(1, -8, 1, 0) })
		local picker
		picker = shape_list(scroller, {
			-- Sculptor is a tool, not a driver; pc_assign refuses it.
			skip = "Sculptor",
			chosen = function() return x1.PartCtlShape or "Black Hole" end,
			pick = function(name)
				x1.PartCtlShape = name
				if x1.PartCtlMode == "shape" and x6.pc_assign then
					local n = x6.pc_assign("shape", { shape = name, ride = x1.PartCtlRide })
					if n == 0 and pc_selection() > 0 then notify("Part Control", name .. " cannot drive parts.", 3) end
				end
				save_settings()
				picker.mark()
			end,
		})
		picker.fill("")
		search:GetPropertyChangedSignal("Text"):Connect(function() picker.fill(search.Text) end)

		eh(p, "Handling")
		pc_toggle("PartCtlRide", p, "Rideable", x1.PartCtlRide == true, function(v)
			x1.PartCtlRide = v
			-- Riding belongs to the part, so it must not reassign the override.
			if x6.pc_set_ride then x6.pc_set_ride(v) end
		end, "Makes selected parts solid.")
		pc_toggle("PartCtlSurfaceSnap", p, "Surface Snap", x1.PartCtlSurfaceSnap ~= false, function(v) x1.PartCtlSurfaceSnap = v end,
			"Drops dragged parts onto surfaces.")
		pc_slider("PartCtlGridSnap", p, "Grid Snap", 0, 16, tonumber(x1.PartCtlGridSnap) or 0, function(v) x1.PartCtlGridSnap = v end, false,
			"In studs. 0 is off.")
		pc_toggle("PartCtlMultiSelect", p, "Multi-Select", x1.PartCtlMultiSelect == true, function(v) x1.PartCtlMultiSelect = v end,
			touch and "Each tap adds to the selection." or "Adds to the selection without Shift.")
		pc_toggle("PartCtlEnabled", p, "Stay Armed", x1.PartCtlEnabled == true, function(v) x1.PartCtlEnabled = v end,
			"Parts can still be selected while this page is closed.")

		-- Negative means inherit: the settings file drops nils, and a slider needs a
		-- position to sit at.
		local function pc_phys_table()
			local function pick(v)
				v = tonumber(v)
				return v and v == v and v >= 0 and v or nil
			end
			return {
				k10 = pick(x1.PartCtlPull), Damping = pick(x1.PartCtlDamping),
				k8 = pick(x1.PartCtlSmoothing), MaxSpeed = pick(x1.PartCtlMaxSpeed),
			}
		end
		eh(p, "Physics for selected parts")
		E.note(p, "Below zero uses the setting from the Motion page.")
		for _, item in ipairs({
			{ "PartCtlPull", "Pull Strength", 200 }, { "PartCtlDamping", "Damping", 5 },
			{ "PartCtlSmoothing", "Smoothing", 1 }, { "PartCtlMaxSpeed", "Max Speed", 2000 },
		}) do
			local key = item[1]
			pc_slider(key, p, item[2], -1, item[3], tonumber(x1[key]) or -1, function(v)
				x1[key] = v
				if x6.pc_set_phys and pc_selection() > 0 then x6.pc_set_phys(pc_phys_table()) end
			end)
		end
		local phys = E.grid(p, 2)
		eb(phys, "Apply to Selection", function()
			if not x6.pc_set_phys then return end
			local n = x6.pc_set_phys(pc_phys_table())
			notify("Part Control", n == 0 and "Select a part first." or "Physics applied to " .. plural(n, "part"), 2)
			save_settings()
		end)
		eb(phys, "Remove From Selection", function() if x6.pc_set_phys then x6.pc_set_phys(nil) end end)

		-- System_partctl calls this on every selection change. It unhooks itself once
		-- the page is gone, because x6 outlives the panel.
		local function refresh_partctl()
			if not frame.Parent then
				if x6.pc_on_change == refresh_partctl then x6.pc_on_change = nil end
				return
			end
			for _, fn in ipairs(sync) do fn() end
			local sel, held, by = pc_selection(), 0, { pin = 0, manual = 0, shape = 0 }
			for _, d in pairs(x6.a or {}) do
				if d.pc_mode or d.pc_ride or d.pc_phys then
					held = held + 1
					if by[d.pc_mode] then by[d.pc_mode] = by[d.pc_mode] + 1 end
				end
			end
			count_lbl.Text = held == 0 and ("%d selected"):format(sel) or ("%d selected, %d overridden"):format(sel, held)
			hint_lbl.Text = (sel > 0 and HINT_SELECTED or HINT_EMPTY)
				.. (held > 0 and ("\n%d pinned, %d placed by hand, %d on a shape."):format(by.pin, by.manual, by.shape) or "")
			shape_body.Visible = x1.PartCtlMode == "shape"
			refresh_modes()
			picker.mark()
		end
		refresh_partctl()
		x5.refresh_partctl = refresh_partctl
		x6.pc_on_change = refresh_partctl
	end

	-- ── Window ───────────────────────────────────────────────────────────────────

	function x5.st()
		if x6.torn_down then return end
		if x5.g and x5.g.Parent and x5.up then
			x5.up()
			return
		end
		if x5.g then
			local old = x5.g
			x5.g, x6.sg = nil, nil
			old:Destroy()
		end
		local sg = Instance.new("ScreenGui")
		sg.Name = "G_" .. math.random(999)
		sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		-- Register ownership before WaitForChild can yield to a replacement session.
		x6.sg, x5.g = sg, sg
		if gethui then
			sg.Parent = gethui()
		elseif syn and syn.protect_gui then
			syn.protect_gui(sg)
			sg.Parent = game:GetService("CoreGui")
		else
			local parent = v8:WaitForChild("PlayerGui")
			if x6.torn_down then sg:Destroy(); return end
			sg.Parent = parent
		end
		x5.mw(sg)
	end

	-- Dragging by the title bar only, so a drag that starts on a slider or a list
	-- reaches it. The clamp keeps a piece of the bar on screen.
	local function make_draggable(win, handle)
		handle.Active = true
		local origin, start_pos, held
		table.insert(x6.c, handle.InputBegan:Connect(function(input)
			local kind = input.UserInputType
			if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then return end
			held, origin, start_pos = input, input.Position, win.Position
			-- Latched off the input itself: a release over another GUI still ends it.
			local conn
			conn = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					held = nil
					if conn then conn:Disconnect() end
				end
			end)
		end))
		table.insert(x6.c, v1.InputChanged:Connect(function(input)
			if not held or not win.Parent then return end
			if input ~= held and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
			local avail, size, delta = win.Parent.AbsoluteSize, win.AbsoluteSize, input.Position - origin
			local x = start_pos.X.Scale * avail.X + start_pos.X.Offset + delta.X
			local y = start_pos.Y.Scale * avail.Y + start_pos.Y.Offset + delta.Y
			win.Position = UDim2.new(0, math.clamp(x, math.min(60 - size.X, avail.X - 60), avail.X - 60),
				0, math.clamp(y, 0, math.max(0, avail.Y - 30)))
		end))
	end

	local function build_hud(sg)
		local hud = round(make("Frame", sg, {
			Name = "StatusHUD", BackgroundColor3 = T.side, BackgroundTransparency = 0.1, BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, touch and 6 or 12),
			Size = UDim2.new(0, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.XY, Visible = x1.ShowHUD ~= false,
		}))
		make("UIPadding", hud, {
			PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5),
		})
		make("UIListLayout", hud, {
			SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 2),
		})
		local fit = { Size = UDim2.new(0, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.XY, RichText = true, LayoutOrder = 1, Name = "StatusLine" }
		local line = label(hud, "", fit)
		fit.LayoutOrder, fit.Name, fit.RichText, fit.TextSize, fit.TextColor3 = 2, "StatusDetail", false, T.small, T.muted
		local detail = label(hud, "", fit)
		detail.Visible = false

		local function tag(colour, text)
			local c = function(v) return math.floor(v * 255 + 0.5) end
			return ('<font color="rgb(%d,%d,%d)">%s</font>'):format(c(colour.R), c(colour.G), c(colour.B), text)
		end
		local function caption(text) return tag(T.muted, text) .. " " end
		-- Display names are player text; RichText would read their markup.
		local function plain(text) return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end

		local shown = {}
		table.insert(x6.c, v3.RenderStepped:Connect(function()
			if not x5.g or not hud.Visible then return end
			local target = "None"
			local chosen, crowd = x1.Targets, x6.crowd
			if x6.world then target = "Whole map"
			elseif crowd then target = crowd.empty and "Nobody in reach" or crowd.n == 1 and "1 player" or crowd.n .. " players"
			elseif x1.PI_All then target = "Everyone"
			elseif chosen and #chosen == 1 then target = chosen[1].DisplayName or chosen[1].Name
			elseif chosen and #chosen > 1 then target = #chosen .. " players"
			elseif x1.AnchorSelf then target = "You" end
			local state = x1.Disabled and "Off" or x1.Paused and "Paused" or "Active"
			local parts = x6.n or 0
			-- Rounded, because the raw number never settles.
			local dev, worst = -1, 0
			if x1.PreviewDeviation and x6.dev_n and x6.dev_n > 0 then
				dev, worst = math.floor((x6.dev_mean or 0) * 10 + 0.5) / 10, math.floor((x6.dev_max or 0) * 10 + 0.5) / 10
			end
			-- A second line, only while something is holding parts back.
			local held, x4 = "", context.x4
			if x4 and x4.part_status then
				local others, welded, waiting = x4.part_status()
				local bits = {}
				if others > 0 then bits[#bits + 1] = others .. " owned by others" end
				if welded > 0 then bits[#bits + 1] = welded .. " welded" end
				if waiting > 0 then bits[#bits + 1] = waiting .. " waiting" end
				held = table.concat(bits, ", ")
			end
			-- Written on a change only, not once a frame.
			if shown.target == target and shown.state == state and shown.parts == parts and shown.dev == dev
				and shown.worst == worst and shown.held == held then return end
			shown = { target = target, state = state, parts = parts, dev = dev, worst = worst, held = held }
			line.Text = caption("Target") .. plain(target) .. "     " .. caption("Parts") .. parts .. "     "
				.. tag(x1.Disabled and T.danger or x1.Paused and T.warn or T.good, state)
				.. (dev >= 0 and "     " .. caption("Off target") .. ("%.1f, worst %.1f"):format(dev, worst) or "")
			detail.Text, detail.Visible = held, held ~= ""
		end))
		return hud
	end

	-- Touch players have no keys, so the four controls and the height sit on screen.
	local function build_dock(sg)
		local dock = make("Frame", sg, {
			Name = "Dock", BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 44), Size = UDim2.new(0, 52, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		})
		make("UIListLayout", dock, { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) })
		local buttons = {}
		local function add(text, order)
			local b = round(make("TextButton", dock, {
				Name = "Dock" .. text, LayoutOrder = order, BackgroundColor3 = T.window, BackgroundTransparency = 0.1, BorderSizePixel = 0,
				AutoButtonColor = true, Size = UDim2.new(1, 0, 0, 30), Text = text, TextColor3 = T.text, Font = T.medium, TextSize = 12,
			}))
			buttons[#buttons + 1] = b
			return b
		end
		local fold = add("Hide", 1)
		local place, clear, up, down = add("Place", 2), add("Clear", 3), add("Up", 4), add("Down", 5)
		local pause, off = add("Pause", 6), add("Off", 7)
		local open = true
		fold.MouseButton1Click:Connect(function()
			open = not open
			fold.Text = open and "Hide" or "Show"
			for i = 2, #buttons do buttons[i].Visible = open end
		end)
		place.MouseButton1Click:Connect(function()
			local cam = v4.CurrentCamera
			if not (cam and context.x4 and context.x4.f4) then return end
			local view = cam.ViewportSize
			local ray = cam:ViewportPointToRay(view.X / 2, view.Y / 2)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { v8.Character }
			local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
			context.x4.f4(hit and hit.Position or ray.Origin + ray.Direction * 20)
		end)
		clear.MouseButton1Click:Connect(function()
			if context.x4 and context.x4.clean_physics then context.x4.clean_physics() end
		end)
		for b, step in pairs({ [up] = 1, [down] = -1 }) do
			local holding = false
			local function press(i, on)
				if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
				if on and holding then return end
				holding = on
				if not on then return end
				task.spawn(function()
					while holding and x6.b and b.Parent do
						-- By time, so the height moves at one speed on any frame rate.
						x6.b.Position = x6.b.Position + Vector3.new(0, step * 60 * (task.wait() or 1 / 60), 0)
					end
				end)
			end
			b.InputBegan:Connect(function(i) press(i, true) end)
			b.InputEnded:Connect(function(i) press(i, false) end)
		end
		local function paint()
			pause.BackgroundColor3 = x1.Paused and T.warn or T.window
			pause.TextColor3 = x1.Paused and T.side or T.text
			off.BackgroundColor3 = x1.Disabled and T.danger or T.window
			off.TextColor3 = x1.Disabled and T.side or T.text
		end
		pause.MouseButton1Click:Connect(function()
			x1.Paused = not x1.Paused
			paint()
			if context.x4 and context.x4.refresh_core_visual then context.x4.refresh_core_visual() end
		end)
		off.MouseButton1Click:Connect(function()
			if context.x4 and context.x4.apply_disabled then context.x4.apply_disabled(not x1.Disabled) else x1.Disabled = not x1.Disabled end
			paint()
			save_settings()
			if x5.up then x5.up() end
		end)
		paint()
		return paint
	end

	function x5.mw(sg)
		if MobileControls then MobileControls(context, sg) end
		local W, H, HEAD, NAV = 660, 440, 36, 132
		if touch then W, H, HEAD, NAV = 500, 292, 28, 96 end
		local BAR_W = touch and 150 or 200

		local m = round(make("Frame", sg, {
			Name = "Main", BackgroundColor3 = T.window, BorderSizePixel = 0, Active = true, ClipsDescendants = true,
			Position = touch and UDim2.new(0.5, -W / 2 + 24, 0.5, -H / 2 + 14) or UDim2.new(0, 30, 0.5, -H / 2), Size = UDim2.new(0, W, 0, H),
		}), 6)
		make("UIStroke", m, { Color = T.line, Thickness = 1 })
		local hud = build_hud(sg)
		local paint_dock = touch and build_dock(sg) or nil

		-- UI Scale, held down to what the screen can fit.
		local scales = { [m] = make("UIScale", m, {}), [hud] = make("UIScale", hud, {}) }
		local function wanted_scale(win)
			local s = tonumber(x1.UIScale) or 1
			if s ~= s or s <= 0 then s = 1 end
			local room = sg.AbsoluteSize
			if win == m and room.X > 0 and room.Y > 0 then s = math.min(s, (room.X - 12) / W, (room.Y - 12) / H) end
			return math.max(s, 0.3)
		end
		function x5.apply_ui_scale(at_once)
			for win, scale in pairs(scales) do
				if at_once then scale.Scale = wanted_scale(win)
				else v6:Create(scale, A.RESCALE, { Scale = wanted_scale(win) }):Play() end
			end
		end
		x5.apply_ui_scale(true)
		table.insert(x6.c, sg:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() x5.apply_ui_scale(true) end))

		-- Title bar.
		local bar = make("Frame", m, { Name = "TitleBar", BackgroundColor3 = T.side, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, HEAD) })
		label(bar, "Project Gravity", { Font = T.medium, Position = UDim2.new(0, touch and 10 or 14, 0, 0), Size = UDim2.new(1, -(HEAD * 2 + 20), 1, 0) })
		make_draggable(m, bar)
		local function bar_button(name, glyph, place, hot)
			local b = make("TextButton", bar, {
				Name = name, BackgroundColor3 = T.side, BorderSizePixel = 0, AutoButtonColor = false,
				Position = UDim2.new(1, -HEAD * place, 0, 0), Size = UDim2.new(0, HEAD, 1, 0),
				Text = glyph, TextColor3 = T.muted, Font = T.regular, TextSize = touch and 14 or 18,
			})
			E.hover(b, T.side, hot)
			return b
		end
		local minb = bar_button("Minimise", "–", 2, T.hover)
		local closeb = bar_button("UnloadProjectGravity", "×", 1, Color3.fromRGB(150, 58, 54))

		-- Sidebar.
		local nav = make("Frame", m, {
			Name = "Navigation", BackgroundColor3 = T.side, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, HEAD), Size = UDim2.new(0, NAV, 1, -HEAD),
		})
		local links = make("Frame", nav, {
			BackgroundTransparency = 1, Position = UDim2.new(0, 6, 0, touch and 2 or 6), Size = UDim2.new(1, -12, 1, -(T.row + 14)),
		})
		make("UIListLayout", links, { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, touch and 1 or 2) })
		local content = make("Frame", m, {
			Name = "Content", BackgroundTransparency = 1, Position = UDim2.new(0, NAV, 0, HEAD), Size = UDim2.new(1, -NAV, 1, -HEAD),
		})
		local foot = make("Frame", nav, {
			BackgroundTransparency = 1, Position = UDim2.new(0, touch and 10 or 14, 1, -(T.row + 4)), Size = UDim2.new(1, touch and -18 or -26, 0, T.row),
		})
		local _, sync_gravity = et(foot, "Gravity", not x1.Disabled, function(on)
			-- System owns the switch: parts get their collisions back and stop being
			-- driven while it is off, and both are undone when it comes back on.
			if context.x4 and context.x4.apply_disabled then context.x4.apply_disabled(not on) else x1.Disabled = not on end
			if paint_dock then paint_dock() end
		end)

		local pages, collapsed, current = {}, false, nil
		local uai_link

		-- Clicks in the world select parts only while Part Control is on screen.
		-- "Stay Armed" keeps them on past that.
		local function arm_partctl()
			x6.pc_active = current == "partctl" and not collapsed
		end
		x6.pc_active = false
		-- Replaced by the real one when that page is first opened.
		x5.refresh_partctl = function() end

		local function rebuild(page)
			if page.build and (not page.keep or not page.built) then
				local at = page.column.CanvasPosition
				page.clear()
				page.build(page.column, page.frame)
				order_children(page.column)
				-- The new rows have no height until layout runs, which would clamp this to 0.
				if task and task.defer then task.defer(function() page.column.CanvasPosition = at end) end
			end
			page.built, page.stale = true, false
		end
		local function show(id)
			local page = pages[id]
			if not page or (x1.SimpleMode and not page.simple) then id = "shapes"; page = pages[id] end
			current = id
			if page.stale or not page.built then rebuild(page) end
			for other, item in pairs(pages) do
				local on = other == id
				item.frame.Visible = on
				item.link.Visible = item.simple or not x1.SimpleMode
				item.link.BackgroundTransparency = on and 0 or 1
				item.link.TextColor3 = on and T.text or T.muted
				item.link.Font = on and T.medium or T.regular
			end
			if uai_link then uai_link.Visible = not x1.SimpleMode end
			arm_partctl()
			if id == "partctl" and x5.refresh_partctl then x5.refresh_partctl() end
		end
		x5.show, x5.pages = show, pages

		local function link(text, order, fn)
			local b = round(make("TextButton", links, {
				Name = "Nav" .. text:gsub("%s", ""), LayoutOrder = order, BackgroundColor3 = T.field, BackgroundTransparency = 1, BorderSizePixel = 0,
				AutoButtonColor = false, Size = UDim2.new(1, 0, 0, touch and 23 or 28), Text = text, TextColor3 = T.muted, Font = T.regular,
				TextSize = T.size, TextXAlignment = Enum.TextXAlignment.Left,
			}))
			Instance.new("UIPadding", b).PaddingLeft = UDim.new(0, touch and 5 or 8)
			if not touch then
				b.MouseEnter:Connect(function() b.TextColor3 = T.text end)
				b.MouseLeave:Connect(function() if b.BackgroundTransparency > 0.5 then b.TextColor3 = T.muted end end)
			end
			b.MouseButton1Click:Connect(fn)
			return b
		end
		local count = 0
		local function add_page(id, text, props)
			count = count + 1
			local page = props or {}
			page.frame = make("Frame", content, { Name = "Page_" .. id, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Visible = false })
			page.link = link(text, count, function() show(id) end)
			if page.build and not page.column then page.column, page.clear = column(page.frame) end
			pages[id] = page
			return page
		end

		-- Shapes: the list on the left, the selected shape's settings on the right.
		do
			local page = add_page("shapes", "Shapes", { simple = true })
			local LIST = touch and 150 or 208
			local M_ = touch and 6 or 10
			local side = make("Frame", page.frame, { BackgroundTransparency = 1, Size = UDim2.new(0, LIST, 1, 0) })
			make("Frame", page.frame, { BackgroundColor3 = T.line, BorderSizePixel = 0, Position = UDim2.new(0, LIST, 0, 0), Size = UDim2.new(0, 1, 1, 0) })
			local search = E.box(side, { Name = "ShapeSearch", PlaceholderText = "Search shapes", Position = UDim2.new(0, M_, 0, M_), Size = UDim2.new(1, -M_ * 2, 0, T.row) })
			local top = M_ + T.row + 4
			local filter = make("TextButton", side, {
				Name = "CategoryFilter", BackgroundTransparency = 1, AutoButtonColor = false, Text = "",
				Position = UDim2.new(0, M_, 0, top), Size = UDim2.new(1, -M_ * 2, 0, touch and 20 or 24),
			})
			local filter_text = label(filter, "", { TextColor3 = T.muted, Position = UDim2.new(0, 8, 0, 0), Size = UDim2.new(1, -26, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })
			label(filter, "▼", { TextColor3 = T.faint, TextSize = 8, Position = UDim2.new(1, -16, 0, 0), Size = UDim2.new(0, 12, 1, 0) })
			top = top + (touch and 22 or 28)
			local bottom = T.row + M_
			local area = { Position = UDim2.new(0, M_, 0, top), Size = UDim2.new(1, -M_ - 3, 1, -(top + bottom + 4)) }
			local scroller = column(side, area)
			local menu = column(side, area)
			menu.Visible = false
			make("UIListLayout", menu, { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 1) })

			local list = shape_list(scroller, {
				back = T.window,
				category = function() return x1.ShapeCategory end,
				chosen = function() return x1.k6 end,
				pick = function(name)
					if name == x1.k6 then return end
					local x4 = context.x4
					if x4 and x4.switch_shape then x4.switch_shape(name)
					elseif get_shape(name) then
						-- Before System is up.
						x1.k6 = name
						save_settings()
						x5.up()
					end
				end,
			})
			local names, options = {}, {}
			local function paint_filter()
				filter_text.Text = names[x1.ShapeCategory]
				for id, b in pairs(options) do
					b.BackgroundColor3 = id == x1.ShapeCategory and T.select or T.window
				end
			end
			local function add_category(id, text, order)
				names[id] = text
				local b = round(make("TextButton", menu, {
					Name = "Category_" .. id, LayoutOrder = order, BackgroundColor3 = T.window, BorderSizePixel = 0, AutoButtonColor = false,
					Size = UDim2.new(1, -6, 0, touch and 24 or 26), Text = text, TextColor3 = T.text, Font = T.regular, TextSize = T.size,
					TextXAlignment = Enum.TextXAlignment.Left,
				}))
				Instance.new("UIPadding", b).PaddingLeft = UDim.new(0, 8)
				options[id] = b
				b.MouseButton1Click:Connect(function()
					x1.ShapeCategory = id
					menu.Visible, scroller.Visible = false, true
					scroller.CanvasPosition = Vector2.new(0, 0)
					paint_filter()
					list.fill(search.Text)
					save_settings()
				end)
			end
			add_category("all", "All shapes", 1)
			add_category("favorites", "Favourites", 2)
			for i, group in ipairs(Categories.order) do add_category(group.id, group.name, i + 2) end
			add_category("custom", "Custom", #Categories.order + 3)
			-- A saved category this version no longer has would show an empty list.
			if not names[x1.ShapeCategory] then x1.ShapeCategory = "all" end
			paint_filter()
			filter.MouseButton1Click:Connect(function()
				menu.Visible = not menu.Visible
				scroller.Visible = not menu.Visible
			end)
			search:GetPropertyChangedSignal("Text"):Connect(function()
				menu.Visible, scroller.Visible = false, true
				list.fill(search.Text)
			end)
			list.fill("")
			x6.populate_modes = list.fill
			x6.mode_filter = function() return search.Text or "" end

			-- Below the list, so adding a shape is always in reach.
			local foot_row = E.grid(side, 2)
			foot_row.Position, foot_row.Size = UDim2.new(0, M_, 1, -bottom), UDim2.new(1, -M_ * 2, 0, T.row)
			eb(foot_row, "Shuffle", function()
				if context.x4 and context.x4.shuffle_shape then context.x4.shuffle_shape() end
			end).Name = "ShuffleShape"
			local editor, loading
			local custom
			custom = eb(foot_row, (touch and "Custom" or "Add custom"), function()
				if loading or x6.torn_down then return end
				if editor and editor.root.Parent then editor.open() return end
				loading = true
				custom.Text = "Loading"
				local ok, result = pcall(function()
					local builder = load_module("CustomShapeEditor.lua")
					if type(builder) ~= "function" then error("Could not load the shape editor. Try again.", 0) end
					if x6.torn_down or not sg.Parent then return nil end
					return builder(context, sg)
				end)
				loading = false
				if x6.torn_down or not custom.Parent then return end
				custom.Text = (touch and "Custom" or "Add custom")
				if ok and result then
					editor = result
					editor.open()
				elseif not ok then
					notify("Custom shape", tostring(result), 5)
				end
			end)
			custom.Name = "CustomShapeEntry"

			page.column, page.clear = column(page.frame, { Name = "ShapeSettings", Position = UDim2.new(0, LIST + 1, 0, 0), Size = UDim2.new(1, -(LIST + 1), 1, 0) })
			page.build = function(p)
				local name = x1.k6
				local mod = get_shape(name)
				if x6.torn_down then return end
				label(p, name, { Name = "ShapeTitle", Font = T.bold, TextSize = T.title, TextWrapped = true,
					Size = UDim2.new(1, 0, 0, T.title + 4), AutomaticSize = Enum.AutomaticSize.Y })
				local s = x1.S[name]
				if not s then s = {}; x1.S[name] = s end
				if name == "Slingshot" and mod then
					local launch = eb(p, "", function(b)
						x1.IsLaunching = not x1.IsLaunching
						b.Text = x1.IsLaunching and "Reset launch" or "Launch"
					end)
					launch.Name = "Launch"
					-- The shape changes both of these itself, so follow them.
					local conn
					conn = v3.Heartbeat:Connect(function()
						if not launch.Parent then conn:Disconnect() return end
						launch.Visible = x1.SlingshotManual == true
						launch.Text = x1.IsLaunching and "Reset launch" or "Launch"
					end)
					table.insert(x6.c, conn)
				end
				if mod and mod.Controls and #mod.Controls > 0 then
					build_shape_controls(p, name, mod, s)
					if context.reset_shape then
						eb(p, "Reset This Shape", function()
							context.reset_shape(name)
							save_settings()
							x5.up()
						end).Name = "ResetShape"
					end
				else
					E.note(p, mod and "This shape has no settings." or "Could not load this shape. Select it again to retry.")
				end
			end
			page.mark = list.mark
		end

		-- Targets.
		do
			local highlight
			local function clear_highlight()
				if highlight then highlight:Destroy() end
				highlight = nil
			end
			local function build_targets(p)
				clear_highlight()
				x1.Targets = x1.Targets or {}
				local function choose(key, v)
					x1[key] = v
					if v then
						x1[key == "PI_All" and "AnchorSelf" or "PI_All"] = false
						table.clear(x1.Targets)
						x1.TgtActive = false
					end
					x5.up()
				end
				et(p, "Anchor to Self", x1.AnchorSelf, function(v) choose("AnchorSelf", v) end, "The formation follows you.")
				et(p, "Target Everyone", x1.PI_All, function(v) choose("PI_All", v) end, "Splits the parts across all players.")
				et(p, "Spare Friends", x1.SpareFriends, function(v)
					x1.SpareFriends = v
					if x6.crowd then x6.crowd.t = -math.huge end
				end, "Server-wide shapes pass over your friends.")
				if not x1.SimpleMode then
					et(p, "Predictive Tracking", x1.PredictiveTracking ~= false, function(v) x1.PredictiveTracking = v end, "Leads a moving target.")
					es(p, "Prediction Factor", 0, 500, x1.PredictionFactor or 150, function(v) x1.PredictionFactor = v end, false, "In milliseconds.")
					et(p, "Void Protection", x1.VoidProtection, function(v) x1.VoidProtection = v end, "Ignores targets that fall into the void.")
				end
				eh(p, "Players")
				local others = 0
				for _, pl in ipairs(v2:GetPlayers()) do
					if pl ~= v8 then
						others = others + 1
						local height = touch and 32 or 38
						local on = table.find(x1.Targets, pl) ~= nil
						local b = round(make("TextButton", p, {
							Name = "Player", BackgroundColor3 = on and T.select or T.field, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
							Size = UDim2.new(1, 0, 0, height),
						}))
						local face = height - 10
						round(make("ImageLabel", b, {
							BackgroundColor3 = T.off, BorderSizePixel = 0, Position = UDim2.new(0, 6, 0, 5), Size = UDim2.new(0, face, 0, face),
							Image = "rbxthumb://type=AvatarHeadShot&id=" .. pl.UserId .. "&w=48&h=48",
						}), face)
						local text = label(b, pl.DisplayName, { Font = T.medium, Position = UDim2.new(0, face + 16, 0, 0), Size = UDim2.new(0.5, -(face + 16), 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })
						label(b, "@" .. pl.Name, { TextColor3 = T.muted, TextSize = T.small, TextXAlignment = Enum.TextXAlignment.Right,
							Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0.5, -10, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })
						if not touch then
							b.MouseEnter:Connect(function()
								clear_highlight()
								text.TextColor3 = T.knob
								if pl.Character then
									-- Parented to the row, so it goes when the list does.
									highlight = make("Highlight", b, { FillTransparency = 0.7, FillColor = T.accent, OutlineColor = T.knob, Adornee = pl.Character })
								end
							end)
							b.MouseLeave:Connect(function() text.TextColor3 = T.text; clear_highlight() end)
						end
						b.MouseButton1Click:Connect(function()
							local at = table.find(x1.Targets, pl)
							if at then table.remove(x1.Targets, at)
							else
								table.insert(x1.Targets, pl)
								x1.AnchorSelf, x1.PI_All = false, false
							end
							x1.TgtActive = #x1.Targets > 0
							x5.up()
						end)
					end
				end
				if others == 0 then E.note(p, "Nobody else is here.") end
			end
			add_page("targets", "Targets", { build = build_targets, simple = true })
			for _, signal in ipairs({ "PlayerAdded", "PlayerRemoving" }) do
				table.insert(x6.c, v2[signal]:Connect(function()
					pages.targets.stale = true
					if current == "targets" and task and task.defer then
						task.defer(function() if sg.Parent and current == "targets" then rebuild(pages.targets) end end)
					end
				end))
			end
		end

		add_page("motion", "Motion", { build = build_motion })
		add_page("claiming", "Claiming", { build = build_claiming })
		add_page("partctl", "Part control", { build = build_partctl, keep = true })
		if context.setups then add_page("setups", "Setups", { build = build_setups }) end
		if not touch then
			local page = add_page("keybinds", "Keybinds")
			local search = E.box(page.frame, { Name = "KeybindSearch", PlaceholderText = "Search shapes", Position = UDim2.new(0, 16, 0, 12), Size = UDim2.new(1, -32, 0, T.row) })
			page.column, page.clear = column(page.frame, { Position = UDim2.new(0, 0, 0, T.row + 14), Size = UDim2.new(1, 0, 1, -(T.row + 14)) }, 2)
			page.build = function(p) build_keybinds(p, search.Text) end
			search:GetPropertyChangedSignal("Text"):Connect(function() if page.built then rebuild(page) end end)
		end
		add_page("settings", "Settings", { build = build_settings, simple = true })
		add_page("help", "Help", { build = build_help, simple = true })

		-- Launched on demand; repeated clicks share the load in flight.
		local ai_loading = false
		uai_link = link("Project UAI", count + 1, function()
			if ai_loading then return end
			ai_loading = true
			local ok, err = pcall(function()
				loadstring(game:HttpGet("https://raw.githubusercontent.com/Project-Ptolemy/ProjectUAI/main/dist/uai.lua"))({ gravity = context })
			end)
			ai_loading = false
			if not ok then
				warn("Project Gravity: failed to launch Project UAI: " .. tostring(err))
				notify("Project UAI", "Could not launch it. Try again.", 5)
			end
		end)

		-- Repaints whatever changed outside the panel. Only the open page is rebuilt
		-- now; the others wait until they are opened.
		function x5.up()
			if x6.torn_down or not sg.Parent then return end
			for _, page in pairs(pages) do if not page.keep then page.stale = true end end
			pages.shapes.mark()
			sync_gravity(not x1.Disabled)
			if paint_dock then paint_dock() end
			show(current or "shapes")
		end
		x5.refresh_advanced = x5.up
		function x5.refresh_keybinds()
			if not pages.keybinds then return end
			pages.keybinds.stale = true
			if current == "keybinds" then rebuild(pages.keybinds) end
		end
		-- System calls this after every shape switch, including one from a hotkey.
		function x5.sync_shape()
			pages.shapes.mark()
			pages.shapes.stale = true
			if current == "shapes" then rebuild(pages.shapes) end
		end

		minb.MouseButton1Click:Connect(function()
			collapsed = not collapsed
			minb.Text = collapsed and "+" or "–"
			-- Rows pinned to the bottom edge would otherwise slide up over the title bar.
			nav.Visible, content.Visible = not collapsed, not collapsed
			arm_partctl()
			-- The right edge stays put, so the button is still under the pointer. The bar
			-- can have been dragged anywhere, so the window is also kept on screen.
			local room, scale, at, origin = sg.AbsoluteSize, wanted_scale(m), m.AbsolutePosition, sg.AbsolutePosition
			local w, h = collapsed and BAR_W or W, collapsed and HEAD or H
			local x, y = at.X - origin.X + m.AbsoluteSize.X - w * scale, at.Y - origin.Y
			v6:Create(m, A.ROLL, {
				Size = UDim2.new(0, w, 0, h),
				Position = UDim2.new(0, math.max(6, math.min(x, room.X - w * scale - 6)), 0, math.max(6, math.min(y, room.Y - h * scale - 6))),
			}):Play()
		end)
		closeb.MouseButton1Click:Connect(function()
			if context.destroy then
				context.destroy()
			else
				RestoreAllPerf()
				if context.x4 and context.x4.f5 then context.x4.f5() end
				sg:Destroy()
			end
		end)
		pcall(function()
			sg.Destroying:Connect(function()
				local owns_gui = x6.sg == sg
				RestoreAllPerf()
				if x5.g == sg then x5.g = nil end
				if owns_gui then x6.sg = nil end
				if owns_gui and not x6.torn_down and context.destroy then context.destroy() end
			end)
		end)

		for key, apply in pairs(x5.performance_effects) do apply(x1[key]) end
		show("shapes")
	end

	return x5
end
