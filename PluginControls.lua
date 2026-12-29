-- Shared by local imports, both panels and the AI shape writer.
local M = {}

function M.defaults(controls, into)
	local values = into or {}
	for _, control in ipairs(controls or {}) do
		if type(control) == "table" and control.Key and control.Type ~= "Button" then
			local value = control.Default
			if value == nil then
				if control.Type == "Toggle" then
					value = false
				elseif control.Type == "TextBox" then
					value = ""
				else
					value = (control.Min or 0) / (control.Div or 1)
				end
			end
			if values[control.Key] == nil then values[control.Key] = value end
		end
	end
	return values
end

-- The stored value a control may hold: in range, of its type, or nil to keep the
-- default. For values that did not come from the panel, such as a shared setup.
function M.fit(control, value)
	if control.Type == "Slider" then
		if control.LegacyToggle and type(value) == "boolean" then value = value and 2 or 1 end
		if type(value) ~= "number" or value ~= value then return nil end
		local div, high = control.Div or 1, control.Max
		-- The panels stretch speed sliders the same way.
		if tostring(control.Name):lower():find("speed", 1, true) and not control.ExactMax then high = high + 300 end
		return math.clamp(value * div, control.Min, high) / div
	elseif control.Type == "Toggle" and type(value) == "boolean" then
		return value
	elseif control.Type == "TextBox" and type(value) == "string" then
		return control.MaxChars and value:sub(1, control.MaxChars) or value
	end
	return nil
end

-- Buttons are actions, not saved settings. Never run a callback at build time.
-- The guard also prevents a yielding callback being started twice by a double tap.
function M.activate(control, c, x6, x1)
	if x6.torn_down then return false, "Session has ended" end
	if control.Type ~= "Button" or type(control.Callback) ~= "function" then
		return false, "Button needs a Callback(c, x6, x1) function"
	end
	x6.button_busy = x6.button_busy or setmetatable({}, { __mode = "k" })
	if x6.button_busy[control] then return false, "Action is already running" end
	x6.button_busy[control] = true
	local ok, err = pcall(control.Callback, c, x6, x1)
	x6.button_busy[control] = nil
	return ok, err
end

return M
