-- Controls for the panel, shared by desktop and touch. Every colour, font and size
-- comes from the theme below, so a change here reaches the whole interface.
return function(context)
	local v1, v6 = context.v1, context.v6
	local save_settings = context.save_settings
	local touch = context.is_mobile and true or false
	local A = context.ANIM or {
		HOVER = TweenInfo.new(0.11, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		TINT = TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		SLIDE = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	}
	local M = {}

	-- Builder Sans is Roblox's own interface typeface. Older clients lack it.
	local function font(name, fallback)
		local ok, found = pcall(function() return Enum.Font[name] end)
		return ok and found or Enum.Font[fallback]
	end
	local rgb = Color3.fromRGB
	local T = {
		window = rgb(31, 32, 35), side = rgb(26, 27, 30), field = rgb(44, 46, 50),
		hover = rgb(54, 56, 61), select = rgb(47, 62, 84), line = rgb(52, 54, 59),
		text = rgb(226, 227, 230), muted = rgb(160, 162, 169), faint = rgb(136, 139, 147),
		accent = rgb(96, 150, 220), knob = rgb(238, 239, 241), off = rgb(74, 77, 84),
		danger = rgb(224, 112, 104), warn = rgb(222, 170, 92), good = rgb(122, 190, 134),
		regular = font("BuilderSans", "Gotham"), medium = font("BuilderSansMedium", "GothamMedium"),
		bold = font("BuilderSansBold", "GothamBold"),
		size = touch and 12 or 14, small = touch and 10 or 12, title = touch and 14 or 17,
		row = touch and 28 or 30, gap = touch and 6 or 8, radius = 4,
	}
	M.theme = T
	context.theme = T

	local function make(class, parent, props)
		local inst = Instance.new(class, parent)
		for key, value in pairs(props) do inst[key] = value end
		return inst
	end
	M.make = make

	local function round(inst, radius)
		Instance.new("UICorner", inst).CornerRadius = UDim.new(0, radius or T.radius)
		return inst
	end
	M.round = round

	function M.label(parent, text, props)
		local inst = make("TextLabel", parent, {
			BackgroundTransparency = 1, Text = text, TextColor3 = T.text, Font = T.regular, TextSize = T.size,
			TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, T.row),
		})
		for key, value in pairs(props or {}) do inst[key] = value end
		return inst
	end

	local function tint(inst, goal) v6:Create(inst, A.TINT, goal):Play() end
	M.tint = tint

	-- Hover tint. A finger has no hover, and on touch MouseEnter fires on a tap and
	-- then sticks, so there the tint only marks the press.
	function M.hover(button, idle, hot, target)
		target = target or button
		local function paint(on)
			v6:Create(target, A.HOVER, { BackgroundColor3 = on and hot or idle }):Play()
		end
		if touch then
			button.InputBegan:Connect(function() paint(true) end)
			button.InputEnded:Connect(function() paint(false) end)
		else
			button.MouseEnter:Connect(function() paint(true) end)
			button.MouseLeave:Connect(function() paint(false) end)
		end
	end

	-- A small wrapped line of explanation. Inside a row it sits under the control.
	function M.note(parent, text, props)
		local inst = M.label(parent, text, {
			TextColor3 = T.faint, TextSize = T.small, TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		})
		for key, value in pairs(props or {}) do inst[key] = value end
		return inst
	end

	local function row(parent, height)
		return make("Frame", parent, {
			BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height), AutomaticSize = Enum.AutomaticSize.Y,
		})
	end

	function M.h(parent, text)
		return M.label(parent, text, {
			Name = "SectionHeader", Font = T.bold, TextYAlignment = Enum.TextYAlignment.Bottom,
			Size = UDim2.new(1, 0, 0, touch and 26 or 32),
		})
	end

	-- Equal columns for short actions, so a button is not stretched across a page.
	function M.grid(parent, columns)
		local frame = make("Frame", parent, {
			BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, T.row), AutomaticSize = Enum.AutomaticSize.Y,
		})
		make("UIGridLayout", frame, {
			CellPadding = UDim2.new(0, T.gap, 0, T.gap), SortOrder = Enum.SortOrder.LayoutOrder,
			CellSize = UDim2.new(1 / columns, -math.ceil(T.gap * (columns - 1) / columns), 0, T.row),
		})
		return frame
	end

	function M.b(parent, text, cb, kind)
		local b = round(make("TextButton", parent, {
			BackgroundColor3 = T.field, AutoButtonColor = false, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, T.row),
			Text = text, TextColor3 = kind == "danger" and T.danger or T.text, Font = T.medium, TextSize = T.size,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}))
		M.hover(b, T.field, T.hover)
		b.MouseButton1Click:Connect(function() cb(b) end)
		return b
	end

	-- For actions with no undo. The first press asks, and the question lapses.
	function M.confirm(parent, text, question, cb)
		local armed = false
		return M.b(parent, text, function(b)
			if armed then
				armed, b.Text = false, text
				cb()
				return
			end
			armed, b.Text = true, question
			task.delay(4, function()
				if armed and b.Parent then armed, b.Text = false, text end
			end)
		end, "danger")
	end

	function M.s(p, t, mn, mx, df, cb, is_int, desc)
		local whole = is_int or mx - mn > 50
		local function snap(v)
			v = whole and math.floor(v + 0.5) or math.floor(v * 10 + 0.5) / 10
			return math.clamp(v, mn, mx)
		end
		local current = snap(df or mn)
		local top = touch and 18 or 20
		local f = row(p, top + 20)

		local box_w = touch and 46 or 56
		M.label(f, t, { Size = UDim2.new(1, -(box_w + 6), 0, top), TextTruncate = Enum.TextTruncate.AtEnd })
		local vl = round(make("TextBox", f, {
			BackgroundColor3 = T.field, BackgroundTransparency = 1, BorderSizePixel = 0,
			Position = UDim2.new(1, -box_w, 0, 0), Size = UDim2.new(0, box_w, 0, top),
			Text = tostring(current), TextColor3 = T.muted, Font = T.regular, TextSize = T.size,
			TextXAlignment = Enum.TextXAlignment.Right, ClearTextOnFocus = true, TextEditable = true,
		}))

		local track = round(make("Frame", f, {
			BackgroundColor3 = T.off, BorderSizePixel = 0,
			Position = UDim2.new(0, 0, 0, top + 7), Size = UDim2.new(1, 0, 0, 3),
		}), 2)
		local function at(v) return (v - mn) / (mx - mn) end
		local fill = round(make("Frame", track, {
			BackgroundColor3 = T.accent, BorderSizePixel = 0, Size = UDim2.new(at(current), 0, 1, 0),
		}), 2)
		local size = touch and 14 or 12
		local knob = round(make("Frame", track, {
			BackgroundColor3 = T.knob, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(at(current), 0, 0.5, 0), Size = UDim2.new(0, size, 0, size),
		}), size)
		-- The line is 3 pixels tall. This is what the pointer actually catches.
		local hit = make("TextButton", f, {
			BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
			Position = UDim2.new(0, 0, 0, top - 1), Size = UDim2.new(1, 0, 0, 20),
		})
		if desc then M.note(f, desc, { Position = UDim2.new(0, 0, 0, top + 18) }) end

		-- The one place a value is committed, so the slider and the box always agree.
		local held
		local function apply(v, silent)
			v = snap(v)
			if silent and current == v then return end
			current = v
			local move = held and A.SLIDE or A.TINT
			v6:Create(fill, move, { Size = UDim2.new(at(v), 0, 1, 0) }):Play()
			v6:Create(knob, move, { Position = UDim2.new(at(v), 0, 0.5, 0) }):Play()
			vl.Text = tostring(v)
			if not silent then
				cb(v)
				if save_settings then save_settings() end
			end
		end
		local function follow(input)
			local width = track.AbsoluteSize.X
			if width > 0 then apply(mn + (mx - mn) * math.clamp((input.Position.X - track.AbsolutePosition.X) / width, 0, 1)) end
		end
		-- A finger on a slider must not scroll the page under it as well.
		local function hold_page(on)
			pcall(function() f:FindFirstAncestorWhichIsA("ScrollingFrame").ScrollingEnabled = not on end)
		end
		hit.InputBegan:Connect(function(i)
			local kind = i.UserInputType
			if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then return end
			held = i
			hold_page(true)
			follow(i)
		end)
		local ended = v1.InputEnded:Connect(function(i)
			if held and (i == held or i.UserInputType == held.UserInputType) then
				held = nil
				hold_page(false)
			end
		end)
		local moved = v1.InputChanged:Connect(function(i)
			if held and (i == held or (held.UserInputType == Enum.UserInputType.MouseButton1
				and i.UserInputType == Enum.UserInputType.MouseMovement)) then follow(i) end
		end)

		-- Keep the box numeric while it is typed in.
		local filtering = false
		local typed = vl:GetPropertyChangedSignal("Text"):Connect(function()
			if filtering then return end
			local clean = vl.Text:gsub("[^%d%.%-]", ""):sub(1, 12)
			if clean ~= vl.Text then
				filtering = true
				vl.Text = clean
				filtering = false
			end
		end)
		vl.Focused:Connect(function() tint(vl, { BackgroundTransparency = 0, TextColor3 = T.text }) end)
		vl.FocusLost:Connect(function()
			tint(vl, { BackgroundTransparency = 1, TextColor3 = T.muted })
			local value = tonumber(vl.Text)
			if not value or value ~= value then
				vl.Text = tostring(current)
				return
			end
			apply(value)
		end)
		if not touch then
			vl.MouseEnter:Connect(function() tint(vl, { TextColor3 = T.text }) end)
			vl.MouseLeave:Connect(function() if not vl:IsFocused() then tint(vl, { TextColor3 = T.muted }) end end)
		end
		f.AncestryChanged:Connect(function(_, parent)
			if parent then return end
			if held then hold_page(false) end
			ended:Disconnect()
			moved:Disconnect()
			typed:Disconnect()
		end)
		return f, function(value) apply(value, true) end
	end

	function M.t(p, t, df, cb, desc)
		df = df == true
		local height = touch and 24 or 26
		local w, k = touch and 30 or 32, touch and 12 or 13
		local f = row(p, height)
		M.label(f, t, { Size = UDim2.new(1, -(w + 4), 0, height), TextTruncate = Enum.TextTruncate.AtEnd })
		if desc then M.note(f, desc, { Position = UDim2.new(0, 0, 0, height - 3), Size = UDim2.new(1, -(w + 10), 0, 0) }) end
		local bg = round(make("Frame", f, {
			BackgroundColor3 = df and T.accent or T.off, BorderSizePixel = 0,
			Position = UDim2.new(1, -w, 0, math.floor((height - k - 4) / 2)), Size = UDim2.new(0, w, 0, k + 4),
		}), k)
		local function spot(on) return on and UDim2.new(1, -(k + 2), 0, 2) or UDim2.new(0, 2, 0, 2) end
		local knob = round(make("Frame", bg, {
			BackgroundColor3 = T.knob, BorderSizePixel = 0, Position = spot(df), Size = UDim2.new(0, k, 0, k),
		}), k)
		local b = make("TextButton", f, { BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, height) })

		local function paint(value)
			df = value == true
			tint(bg, { BackgroundColor3 = df and T.accent or T.off })
			tint(knob, { Position = spot(df) })
		end
		b.MouseButton1Click:Connect(function()
			paint(not df)
			cb(df)
			if save_settings then save_settings() end
		end)
		return b, function(value) if (value == true) ~= df then paint(value) end end
	end

	local function input_box(parent, props)
		local box = round(make("TextBox", parent, {
			BackgroundColor3 = T.field, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, T.row), Text = "",
			PlaceholderColor3 = T.faint, TextColor3 = T.text, Font = T.regular, TextSize = T.size,
			TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ClipsDescendants = true,
		}))
		for key, value in pairs(props) do box[key] = value end
		local pad = Instance.new("UIPadding", box)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
		local line = make("UIStroke", box, { Color = T.field, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
		box.Focused:Connect(function() tint(line, { Color = T.accent }) end)
		box.FocusLost:Connect(function() tint(line, { Color = T.field }) end)
		return box
	end
	M.box = input_box

	function M.tb(p, t, df, cb, desc, max_chars)
		local top = touch and 18 or 22
		local f = row(p, top + T.row)
		M.label(f, t, { Size = UDim2.new(1, 0, 0, top) })
		local box = input_box(f, { Position = UDim2.new(0, 0, 0, top), Text = tostring(df or "") })
		if desc then M.note(f, desc, { Position = UDim2.new(0, 0, 0, top + T.row + 4) }) end
		box.FocusLost:Connect(function()
			local v = box.Text:gsub("[\r\n]", " ")
			if max_chars and #v > max_chars then v = v:sub(1, max_chars) end
			box.Text = v
			cb(v)
			if save_settings then save_settings() end
		end)
		return box
	end

	-- One choice from a short list. The options open underneath, in the page, so
	-- nothing floats over other controls or falls outside the window.
	function M.select(p, t, values, get, set, desc)
		local f = row(p, T.row)
		make("UIListLayout", f, { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) })
		local head = make("TextButton", f, {
			BackgroundTransparency = 1, Text = "", AutoButtonColor = false, LayoutOrder = 1, Size = UDim2.new(1, 0, 0, T.row),
		})
		M.label(head, t, { Size = UDim2.new(0.5, 0, 1, 0) })
		local field = round(make("Frame", head, {
			BackgroundColor3 = T.field, BorderSizePixel = 0,
			Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.new(0.5, 0, 1, -4),
		}))
		local value = M.label(field, "", { Position = UDim2.new(0, 8, 0, 0), Size = UDim2.new(1, -28, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })
		M.label(field, "▼", { Position = UDim2.new(1, -20, 0, 0), Size = UDim2.new(0, 14, 1, 0), TextColor3 = T.faint, TextSize = 8 })
		M.hover(head, T.field, T.hover, field)
		if desc then M.note(f, desc, { LayoutOrder = 2 }) end
		local list = make("Frame", f, {
			BackgroundTransparency = 1, LayoutOrder = 3, Visible = false,
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		})
		make("UIListLayout", list, { SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 1) })
		local rows = {}
		local function refresh()
			local now = get()
			value.Text = tostring(now)
			for v, b in pairs(rows) do b.BackgroundColor3 = v == now and T.select or T.side end
		end
		for i, v in ipairs(values) do
			local b = round(make("TextButton", list, {
				Name = "Option", LayoutOrder = i, BackgroundColor3 = T.side, BorderSizePixel = 0, AutoButtonColor = false,
				Size = UDim2.new(0.5, 0, 0, T.row - 4), Text = tostring(v), TextColor3 = T.text, Font = T.regular,
				TextSize = T.size, TextXAlignment = Enum.TextXAlignment.Left,
			}))
			Instance.new("UIPadding", b).PaddingLeft = UDim.new(0, 8)
			rows[v] = b
			b.MouseButton1Click:Connect(function()
				set(v)
				list.Visible = false
				refresh()
				if save_settings then save_settings() end
			end)
		end
		head.MouseButton1Click:Connect(function() list.Visible = not list.Visible end)
		refresh()
		return head, refresh
	end

	-- Only one row may listen at a time, or two rows would both take the same press.
	local active_capture = nil

	-- A rebindable key. get_key returns the bound key name ("" when unbound);
	-- on_capture gets the new name and does the caller's conflict check. Passing ""
	-- means the user cleared the bind.
	function M.kb(p, label_text, get_key, on_capture, desc)
		local f = row(p, T.row)
		local w = 108
		M.label(f, label_text, { Size = UDim2.new(1, -(w + 10), 0, T.row), TextTruncate = Enum.TextTruncate.AtEnd })
		if desc then M.note(f, desc, { Position = UDim2.new(0, 0, 0, T.row - 5), Size = UDim2.new(1, -(w + 10), 0, 0) }) end
		local btn = round(make("TextButton", f, {
			BackgroundColor3 = T.field, AutoButtonColor = false, BorderSizePixel = 0, ClipsDescendants = true,
			Position = UDim2.new(1, -w, 0, 2), Size = UDim2.new(0, w, 0, T.row - 4),
			Text = "", TextColor3 = T.text, Font = T.regular, TextSize = T.size,
		}))
		M.hover(btn, T.field, T.hover)

		local capturing, conn = false, nil
		local function refresh()
			local key = get_key()
			local bound = type(key) == "string" and key ~= ""
			btn.Text = capturing and "Press a key" or bound and key or "Not set"
			btn.TextColor3 = capturing and T.accent or bound and T.text or T.faint
		end
		local function stop(rebind)
			if conn then conn:Disconnect() end
			conn = nil
			if active_capture == stop then active_capture = nil end
			capturing = false
			-- The script's own hotkeys were taken down for the capture, so that
			-- binding Q could not also fire Stop on the way in.
			local x8 = context.x8
			if rebind and x8 and x8.rebind_all then pcall(x8.rebind_all) end
			refresh()
		end
		btn.MouseButton1Click:Connect(function()
			if capturing then stop(true) return end
			if active_capture then active_capture(true) end
			capturing, active_capture = true, stop
			refresh()
			local x8 = context.x8
			if x8 and x8.unbind_all then pcall(x8.unbind_all) end
			conn = v1.InputBegan:Connect(function(i)
				if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
				-- A focused text box owns the keyboard.
				if v1:GetFocusedTextBox() then return end
				local code = i.KeyCode
				if code == Enum.KeyCode.Unknown then return end
				if code == Enum.KeyCode.Backspace or code == Enum.KeyCode.Delete then on_capture("")
				elseif code ~= Enum.KeyCode.Escape then on_capture(code.Name) end
				stop(true)
			end)
		end)
		-- The list is rebuilt on every search keystroke. Without this a row torn down
		-- while listening would leave the hotkeys unbound for good.
		f.AncestryChanged:Connect(function(_, parent)
			if not parent and capturing then stop(true) end
		end)
		refresh()
		return f, refresh
	end

	return M
end
