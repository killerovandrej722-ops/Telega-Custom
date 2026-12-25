local Params = {
	RepoURL = "https://raw.githubusercontent.com/killerovandrej722-ops/Telega-Custom/refs/heads/main/",
	SSI = "decompworkspace",
}
local ssiSource = game:HttpGet(Params.RepoURL .. Params.SSI .. ".luau?v=112", true)
local synsaveinstance = loadstring(ssiSource, Params.SSI)()

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

-- settings
local SETTINGS_FILE = "DecompFilesCustom_settings.json"

local settingsData = {
	SavePlayerCharacters = true,
	SafeMode = true,
	Decompile = true,
	BoostFPS = true,
	KillAllScripts = false,
	IgnoreDefaultPlayerScripts = true,
	IsolateLocalPlayer = true,
	IsolatePlayers = false,
	NilInstances = false,
	SaveBytecode = false,
	ShowStatus = true,
	AntiIdle = true,
	Anonymous = false,
	ShutdownWhenDone = false,
	Snow = true,
	Theme = "Winter",
}

pcall(function()
	if isfile and readfile and isfile(SETTINGS_FILE) then
		local saved = HttpService:JSONDecode(readfile(SETTINGS_FILE))
		for k, v in saved do
			if settingsData[k] ~= nil and type(v) == type(settingsData[k]) then
				settingsData[k] = v
			end
		end
	end
end)

local function saveSettings()
	pcall(function()
		if writefile then
			writefile(SETTINGS_FILE, HttpService:JSONEncode(settingsData))
		end
	end)
end

-- themes
local rgb = Color3.fromRGB

local THEMES = {
	Winter = { name = "winter", bg = rgb(14, 24, 45), panel = rgb(24, 40, 70), row = rgb(30, 50, 84), hover = rgb(42, 68, 110), sel = rgb(150, 40, 55), text = rgb(238, 246, 255), dim = rgb(143, 170, 205), line = rgb(70, 110, 165), accent = rgb(220, 55, 70), accent2 = rgb(40, 150, 95), snow = rgb(255, 255, 255) },
	Dark   = { name = "dark", bg = rgb(28, 28, 30), panel = rgb(36, 36, 38), row = rgb(42, 42, 45), hover = rgb(50, 50, 53), sel = rgb(68, 68, 74), text = rgb(235, 235, 235), dim = rgb(150, 150, 150), line = rgb(62, 62, 66), accent = rgb(105, 105, 112), accent2 = rgb(120, 170, 120), snow = rgb(200, 200, 205) },
	Light  = { name = "light", bg = rgb(244, 246, 250), panel = rgb(255, 255, 255), row = rgb(230, 234, 242), hover = rgb(216, 223, 236), sel = rgb(184, 208, 255), text = rgb(28, 32, 42), dim = rgb(100, 108, 124), line = rgb(196, 204, 220), accent = rgb(45, 110, 240), accent2 = rgb(80, 160, 255), snow = rgb(130, 170, 230) },
	Cyber  = { name = "cyber", bg = rgb(10, 8, 20), panel = rgb(22, 14, 40), row = rgb(30, 20, 52), hover = rgb(46, 30, 78), sel = rgb(110, 20, 120), text = rgb(225, 255, 252), dim = rgb(130, 140, 190), line = rgb(0, 200, 220), accent = rgb(255, 40, 170), accent2 = rgb(0, 230, 255), snow = rgb(0, 240, 255) },
	Sakura = { name = "sakura", bg = rgb(48, 26, 40), panel = rgb(70, 38, 58), row = rgb(84, 48, 70), hover = rgb(105, 62, 88), sel = rgb(180, 72, 120), text = rgb(255, 238, 245), dim = rgb(212, 164, 188), line = rgb(150, 90, 120), accent = rgb(240, 110, 160), accent2 = rgb(255, 165, 195), snow = rgb(255, 185, 210) },
}
local THEME_ORDER = { "Winter", "Dark", "Light", "Cyber", "Sakura" }

if not THEMES[settingsData.Theme] then
	settingsData.Theme = "Winter"
end
local theme = THEMES[settingsData.Theme]

local painters = {}

local function onTheme(fn)
	table.insert(painters, fn)
	fn()
end

local function paint(obj, prop, key)
	onTheme(function()
		obj[prop] = theme[key]
	end)
	return obj
end

-- helpers
local function new(class, props, parent)
	local obj = Instance.new(class)
	for k, v in props do
		obj[k] = v
	end
	obj.Parent = parent
	return obj
end

local function corner(obj, radius)
	return new("UICorner", { CornerRadius = UDim.new(0, radius or 4) }, obj)
end

local function outline(obj, key, thickness, transparency)
	local s = new("UIStroke", {
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, obj)
	paint(s, "Color", key)
	return s
end

local function tween(obj, time, goal, style, direction)
	local t = TweenService:Create(obj, TweenInfo.new(time, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

local function label(parent, props)
	props.BackgroundTransparency = 1
	props.Font = props.Font or Enum.Font.Code
	props.TextSize = props.TextSize or 13
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return new("TextLabel", props, parent)
end

local selected = {}
local connections = {}

-- window
local gui = Instance.new("ScreenGui")
gui.Name = "Decompile_" .. tostring(math.random(1e6, 9e6))
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = (gethui and gethui()) or CoreGui

local MAIN_W, MAIN_H = 480, 560
local SET_W, GAP = 280, 10

-- everything is parented to this so it moves and scales together
local holder = new("Frame", {
	Size = UDim2.new(0, 0, 0, 0),
	Position = UDim2.new(0.5, 0, 0.5, 220),
	BackgroundTransparency = 1,
}, gui)
local uiScale = new("UIScale", { Scale = 0.05 }, holder)

local function fitScale()
	local camera = workspace.CurrentCamera
	local vp = camera and camera.ViewportSize or Vector2.new(1280, 720)
	return math.min(1, vp.X / (MAIN_W + GAP + SET_W + 30), vp.Y / (MAIN_H + 40))
end

local function window(width, zindex)
	local f = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.new(0, width, 0, MAIN_H),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Active = true,
		ZIndex = zindex,
	}, holder)
	corner(f, 6)
	outline(f, "line", 1.5)
	paint(f, "BackgroundColor3", "bg")
	return f
end

local settingsFrame = window(SET_W, 1)
settingsFrame.Visible = false
local frame = window(MAIN_W, 2)

-- snow
local snowLayer = new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 1 }, frame)
local flakes = {}
for _ = 1, 55 do
	local size = math.random(2, 6)
	local dot = new("Frame", {
		Size = UDim2.new(0, size, 0, size),
		BorderSizePixel = 0,
		BackgroundTransparency = math.random(20, 65) / 100,
	}, snowLayer)
	corner(dot, size)
	paint(dot, "BackgroundColor3", "snow")
	table.insert(flakes, {
		dot = dot,
		x = math.random(),
		y = math.random(),
		speed = 0.02 + size * 0.012 + math.random() * 0.02,
		phase = math.random() * math.pi * 2,
	})
end
snowLayer.Visible = settingsData.Snow

table.insert(connections, RunService.RenderStepped:Connect(function(dt)
	if not snowLayer.Visible then return end
	local now = os.clock()
	for _, f in flakes do
		f.y += f.speed * dt * 3
		if f.y > 1.02 then
			f.y = -0.02
			f.x = math.random()
		end
		f.dot.Position = UDim2.new(f.x + math.sin(now + f.phase) * 0.015, 0, f.y, 0)
	end
end))

-- header
local header = new("Frame", { Size = UDim2.new(1, 0, 0, 56), BorderSizePixel = 0, Active = true, ZIndex = 3 }, frame)
corner(header, 6)
paint(header, "BackgroundColor3", "panel")
-- square off the bottom corners
paint(new("Frame", { Size = UDim2.new(1, 0, 0, 6), Position = UDim2.new(0, 0, 1, -6), BorderSizePixel = 0 }, header), "BackgroundColor3", "panel")

local headerLine = new("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BorderSizePixel = 0, ZIndex = 2 }, header)
paint(headerLine, "BackgroundColor3", "line")

local titleLabel = label(header, { Size = UDim2.new(1, -110, 0, 20), Position = UDim2.new(0, 14, 0, 10), Text = "Decompile", TextSize = 15, ZIndex = 2 })
paint(titleLabel, "TextColor3", "text")
local subtitle = label(header, { Size = UDim2.new(1, -110, 0, 16), Position = UDim2.new(0, 14, 0, 30), TextSize = 11, ZIndex = 2 })
paint(subtitle, "TextColor3", "dim")
onTheme(function()
	subtitle.Text = settingsData.Theme == "Winter" and "happy new year 2027" or "pick objects, press start"
end)

local function headerButton(text, offset)
	local b = new("TextButton", {
		Size = UDim2.new(0, 34, 0, 34),
		Position = UDim2.new(1, offset, 0, 10),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = text,
		Font = Enum.Font.Code,
		TextSize = 18,
		ZIndex = 3,
	}, header)
	corner(b, 4)
	paint(b, "BackgroundColor3", "row")
	paint(b, "TextColor3", "text")
	b.MouseEnter:Connect(function() tween(b, 0.15, { BackgroundColor3 = theme.accent }) end)
	b.MouseLeave:Connect(function() tween(b, 0.15, { BackgroundColor3 = theme.row }) end)
	return b
end

local settingsBtn = headerButton("", -86)
local settingsIcon = new("ImageLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(0, 20, 0, 20),
	BackgroundTransparency = 1,
	-- rbxthumb works with both image and decal ids
	Image = "rbxthumb://type=Asset&id=110481567543062&w=150&h=150",
	ZIndex = 4,
}, settingsBtn)
paint(settingsIcon, "ImageColor3", "text")
local closeBtn = headerButton("x", -44)

-- xmas lights: sagging wire with bulbs that blink a bit
local lights = new("Frame", { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 0, 56), BackgroundTransparency = 1, ZIndex = 4 }, frame)

local function wire(x1, y1, x2, y2)
	local dx, dy = x2 - x1, y2 - y1
	new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2),
		Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 1, 1),
		Rotation = math.deg(math.atan2(dy, dx)),
		BorderSizePixel = 0,
		BackgroundColor3 = rgb(60, 95, 70),
		ZIndex = 4,
	}, lights)
end

local lightColors = { rgb(235, 75, 70), rgb(245, 195, 70), rgb(80, 200, 120), rgb(85, 155, 240) }
local bulbs = {}
local SPANS, STEPS = 4, 10
local spanWidth = MAIN_W / SPANS

for span = 0, SPANS - 1 do
	local function point(t)
		return (span + t) * spanWidth, 1 + 5 * 4 * t * (1 - t)
	end

	for i = 1, STEPS do
		local x1, y1 = point((i - 1) / STEPS)
		local x2, y2 = point(i / STEPS)
		wire(x1, y1, x2, y2)
	end

	for i = 1, 5 do
		local x, y = point((i - 0.5) / 5)
		local color = lightColors[#bulbs % #lightColors + 1]

		-- cap
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(3, 3), BorderSizePixel = 0, BackgroundColor3 = rgb(70, 75, 70), ZIndex = 5 }, lights)

		local glow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y + 7), Size = UDim2.fromOffset(13, 13), BorderSizePixel = 0, BackgroundColor3 = color, BackgroundTransparency = 0.8, ZIndex = 4 }, lights)
		corner(glow, 7)
		local bulb = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(x, y + 3), Size = UDim2.fromOffset(6, 9), BorderSizePixel = 0, BackgroundColor3 = color, ZIndex = 5 }, lights)
		corner(bulb, 3)

		table.insert(bulbs, { bulb = bulb, glow = glow, phase = math.random() * math.pi * 2, speed = 1.5 + math.random() * 2 })
	end
end

table.insert(connections, RunService.RenderStepped:Connect(function()
	if not lights.Visible then return end
	local now = os.clock()
	for _, b in bulbs do
		local dim = math.max(0, math.sin(now * b.speed + b.phase)) ^ 3
		b.bulb.BackgroundTransparency = dim * 0.55
		b.glow.BackgroundTransparency = 0.78 + dim * 0.22
	end
end))

onTheme(function()
	lights.Visible = settingsData.Theme == "Winter"
end)

-- search
local searchBox = new("TextBox", {
	Size = UDim2.new(1, -28, 0, 34),
	Position = UDim2.new(0, 14, 0, 74),
	BorderSizePixel = 0,
	Text = "",
	PlaceholderText = "search",
	Font = Enum.Font.Code,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
	ClearTextOnFocus = false,
	ZIndex = 2,
}, frame)
corner(searchBox, 4)
outline(searchBox, "line", 1, 0.4)
paint(searchBox, "BackgroundColor3", "panel")
paint(searchBox, "TextColor3", "text")
paint(searchBox, "PlaceholderColor3", "dim")
new("UIPadding", { PaddingLeft = UDim.new(0, 12) }, searchBox)

-- list
local scroll = new("ScrollingFrame", {
	Size = UDim2.new(1, -28, 1, -180),
	Position = UDim2.new(0, 14, 0, 116),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 4,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ZIndex = 2,
}, frame)
paint(scroll, "ScrollBarImageColor3", "accent")
new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)

-- start button
local startBtn = new("TextButton", {
	Size = UDim2.new(1, -28, 0, 36),
	Position = UDim2.new(0, 14, 1, -48),
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "start",
	Font = Enum.Font.Code,
	TextSize = 13,
	ZIndex = 2,
}, frame)
corner(startBtn, 4)
outline(startBtn, "line")
paint(startBtn, "BackgroundColor3", "panel")
paint(startBtn, "TextColor3", "text")
startBtn.MouseEnter:Connect(function() startBtn.BackgroundColor3 = theme.hover end)
startBtn.MouseLeave:Connect(function() startBtn.BackgroundColor3 = theme.panel end)

local function selectedCount()
	local n = 0
	for _ in selected do n += 1 end
	return n
end

local function updateStartText()
	local n = selectedCount()
	startBtn.Text = n > 0 and ("start (" .. n .. ")") or "start"
end

-- tree
local rowCount = 0
local rows = {}

local function escape(s)
	return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function createRow(instance, depth, parentFrame, parentRow)
	rowCount += 1
	local container = new("Frame", {
		Size = UDim2.new(1, -6, 0, 28),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = rowCount,
	}, parentFrame)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }, container)

	local rowFrame = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 27),
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = 1,
	}, container)
	corner(rowFrame, 4)

	local leftPad = depth * 16
	local arrow = label(rowFrame, { Size = UDim2.new(0, 16, 1, 0), Position = UDim2.new(0, leftPad + 6, 0, 0), Text = "", TextSize = 11, Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Center })
	local check = label(rowFrame, { Size = UDim2.new(0, 16, 1, 0), Position = UDim2.new(0, leftPad + 24, 0, 0), Text = "", TextXAlignment = Enum.TextXAlignment.Center })
	local nameLabel = label(rowFrame, { Size = UDim2.new(1, -leftPad - 48, 1, 0), Position = UDim2.new(0, leftPad + 46, 0, 0), Text = "", RichText = true, TextTruncate = Enum.TextTruncate.AtEnd, TextSize = 12 })

	local row = {
		instance = instance,
		container = container,
		parentRow = parentRow,
		selfMatch = false,
		childMatch = false,
		userExpanded = false,
		arrow = arrow,
		hasChildren = #instance:GetChildren() > 0,
	}
	table.insert(rows, row)

	local hovering = false
	function row.paint()
		local isSel = selected[instance]
		rowFrame.BackgroundColor3 = isSel and theme.sel or (hovering and theme.hover or theme.row)
		check.Text = isSel and "+" or ""
		check.TextColor3 = isSel and theme.text or theme.dim
		arrow.TextColor3 = theme.dim
		nameLabel.TextColor3 = theme.text
		local cls, name = instance.ClassName, instance.Name
		if cls ~= name then
			nameLabel.Text = string.format('<font color="#%s">[%s]</font> %s', theme.dim:ToHex(), cls, escape(name))
		else
			nameLabel.Text = escape(name)
		end
	end
	row.paint()

	rowFrame.MouseEnter:Connect(function() hovering = true row.paint() end)
	rowFrame.MouseLeave:Connect(function() hovering = false row.paint() end)
	rowFrame.MouseButton1Click:Connect(function()
		selected[instance] = not selected[instance] or nil
		row.paint()
		updateStartText()
	end)

	local childrenFrame = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		Visible = false,
	}, container)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }, childrenFrame)
	row.childrenFrame = childrenFrame

	if row.hasChildren then
		arrow.Text = ">"
	end

	local arrowBtn = new("TextButton", { Size = UDim2.new(0, 24, 1, 0), Position = UDim2.new(0, leftPad, 0, 0), BackgroundTransparency = 1, Text = "" }, rowFrame)
	arrowBtn.MouseButton1Click:Connect(function()
		if not row.hasChildren then return end
		row.userExpanded = not row.userExpanded
		childrenFrame.Visible = row.userExpanded
		arrow.Text = row.userExpanded and "v" or ">"

		if row.userExpanded and not row.childrenBuilt then
			row.childrenBuilt = true
			local i = 0
			for _, child in instance:GetChildren() do
				i += 1
				createRow(child, depth + 1, childrenFrame, row)
				if i % 200 == 0 then task.wait() end
			end
		end
	end)

	return row
end

onTheme(function()
	for _, r in rows do
		r.paint()
	end
end)

-- search
local function refreshSearch(query)
	local q = string.lower(query)

	for _, r in rows do
		r.childMatch = false
		if q == "" then
			r.selfMatch = false
		else
			local n = string.lower(r.instance.Name)
			local c = string.lower(r.instance.ClassName)
			r.selfMatch = string.find(n, q, 1, true) ~= nil or string.find(c, q, 1, true) ~= nil
		end
	end

	for i = #rows, 1, -1 do
		local r = rows[i]
		local vis
		if q == "" then
			vis = true
			r.childrenFrame.Visible = r.userExpanded
			r.arrow.Text = r.hasChildren and (r.userExpanded and "v" or ">") or ""
		else
			vis = r.selfMatch or r.childMatch
			r.childrenFrame.Visible = vis
			r.arrow.Text = r.hasChildren and "v" or ""
		end
		r.container.Visible = vis
		if vis and r.parentRow then
			r.parentRow.childMatch = true
		end
	end
end

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	refreshSearch(searchBox.Text)
end)

-- settings panel
local setTitle = label(settingsFrame, { Size = UDim2.new(1, -32, 0, 56), Position = UDim2.new(0, 16, 0, 0), Text = "settings", Font = Enum.Font.Code, TextSize = 16 })
paint(setTitle, "TextColor3", "text")

local setScroll = new("ScrollingFrame", {
	Size = UDim2.new(1, -20, 1, -66),
	Position = UDim2.new(0, 10, 0, 56),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, settingsFrame)
paint(setScroll, "ScrollBarImageColor3", "accent")
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, setScroll)

local setOrder = 0
local function nextSetOrder()
	setOrder += 1
	return setOrder
end

local function section(text)
	local l = label(setScroll, { Size = UDim2.new(1, -8, 0, 22), Text = text, TextSize = 11, LayoutOrder = nextSetOrder() })
	paint(l, "TextColor3", "dim")
end

local function toggle(key, title, callback)
	local row = new("TextButton", { Size = UDim2.new(1, -8, 0, 28), Text = "", AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = nextSetOrder() }, setScroll)
	corner(row, 4)
	paint(row, "BackgroundColor3", "panel")
	paint(label(row, { Size = UDim2.new(1, -40, 1, 0), Position = UDim2.new(0, 8, 0, 0), Text = title, TextSize = 12 }), "TextColor3", "text")

	local box = label(row, { Size = UDim2.new(0, 30, 1, 0), Position = UDim2.new(1, -32, 0, 0), TextXAlignment = Enum.TextXAlignment.Center })
	local function render()
		box.Text = settingsData[key] and "[x]" or "[ ]"
		box.TextColor3 = settingsData[key] and theme.text or theme.dim
	end
	onTheme(render)

	row.MouseButton1Click:Connect(function()
		settingsData[key] = not settingsData[key]
		render()
		saveSettings()
		if callback then callback(settingsData[key]) end
	end)
end

section("saving")
toggle("SavePlayerCharacters", "player characters")
toggle("SafeMode", "safe mode (kicks you)")
toggle("Decompile", "decompile scripts")
toggle("IsolatePlayers", "save players")
toggle("IsolateLocalPlayer", "save local player")
toggle("IgnoreDefaultPlayerScripts", "skip default scripts")
toggle("NilInstances", "nil instances")
toggle("SaveBytecode", "save bytecode")

section("performance")
toggle("BoostFPS", "boost fps")
toggle("KillAllScripts", "kill all scripts")
toggle("AntiIdle", "anti afk")

section("other")
toggle("ShowStatus", "show status")
toggle("Anonymous", "anonymous")
toggle("ShutdownWhenDone", "close game when done")
toggle("Snow", "snow", function(on)
	snowLayer.Visible = on
end)

section("theme")
local themeGrid = new("Frame", { Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nextSetOrder() }, setScroll)
new("UIGridLayout", { CellSize = UDim2.new(0.5, -3, 0, 32), CellPadding = UDim2.new(0, 6, 0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, themeGrid)

local function applyTheme(key)
	settingsData.Theme = key
	theme = THEMES[key]
	for _, fn in painters do
		fn()
	end
	saveSettings()
end

for i, key in THEME_ORDER do
	local t = THEMES[key]
	local b = new("TextButton", { Text = t.name, Font = Enum.Font.Code, TextSize = 12, BorderSizePixel = 0, AutoButtonColor = false, BackgroundColor3 = t.panel, TextColor3 = t.text, LayoutOrder = i }, themeGrid)
	corner(b, 4)
	local s = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = t.accent }, b)
	onTheme(function()
		s.Thickness = settingsData.Theme == key and 2 or 0
	end)
	b.MouseButton1Click:Connect(function()
		applyTheme(key)
	end)
end

-- open / close
local settingsOpen = false
local settingsToken = 0
local closing = false

local function setSettingsOpen(open)
	settingsOpen = open
	tween(settingsIcon, 0.45, { Rotation = open and 180 or 0 }, Enum.EasingStyle.Quint)
	settingsToken += 1
	local token = settingsToken
	local ease = Enum.EasingStyle.Quint
	if open then
		settingsFrame.Visible = true
	end
	-- main shifts left, settings slides out to the right
	tween(frame, 0.45, { Position = UDim2.new(0, open and -(SET_W + GAP) / 2 or 0, 0, 0) }, ease)
	local t = tween(settingsFrame, 0.45, { Position = UDim2.new(0, open and (MAIN_W + GAP) / 2 or 0, 0, 0) }, ease)
	if not open then
		t.Completed:Connect(function()
			if token == settingsToken then
				settingsFrame.Visible = false
			end
		end)
	end
end

settingsBtn.MouseButton1Click:Connect(function()
	setSettingsOpen(not settingsOpen)
end)

local function closeGui()
	if closing then return end
	closing = true
	if settingsOpen then
		setSettingsOpen(false)
		task.wait(0.25)
	end
	tween(holder, 0.35, { Position = UDim2.new(0.5, 0, 0.5, 220) }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
	tween(uiScale, 0.35, { Scale = 0.05 }, Enum.EasingStyle.Quart, Enum.EasingDirection.In).Completed:Wait()
	for _, c in connections do
		c:Disconnect()
	end
	gui:Destroy()
end

closeBtn.MouseButton1Click:Connect(closeGui)

-- drag
do
	local dragInput, dragStart, startPos

	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragInput, dragStart, startPos = input, input.Position, holder.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragInput = nil
				end
			end)
		end
	end)

	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if not dragInput or closing then return end
		local mouse = dragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement
		if mouse or input == dragInput then
			local d = input.Position - dragStart
			holder.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))
end

-- start
startBtn.MouseButton1Click:Connect(function()
	if closing then return end
	local list = {}
	for inst in selected do
		table.insert(list, inst)
	end
	if #list == 0 then
		startBtn.Text = "nothing selected"
		task.delay(1.5, updateStartText)
		return
	end

	local options = {
		mode = "custom",
		ExtraInstances = list,
		IsModel = false,
		DecompileTimeout = 8,
		BytecodeTimeout = 3,
		CompressionLevel = 3,
	}
	for key, value in settingsData do
		options[key] = value -- Theme and Snow also style the progress bar
	end

	closeGui()
	pcall(collectgarbage, "collect")
	synsaveinstance(options)
end)

-- roots
local roots = {}
for _, serviceName in { "Workspace", "ReplicatedStorage", "StarterPlayer", "StarterGui", "Lighting", "SoundService", "ReplicatedFirst", "MaterialService" } do
	table.insert(roots, game:GetService(serviceName))
end

local lp = Players.LocalPlayer
local pg = lp and lp:FindFirstChild("PlayerGui")
if pg then
	table.insert(roots, pg)
end

task.spawn(function()
	for _, root in roots do
		createRow(root, 0, scroll, nil)
		task.wait()
	end
end)

-- open animation
tween(holder, 0.6, { Position = UDim2.new(0.5, 0, 0.5, 0) }, Enum.EasingStyle.Quart)
tween(uiScale, 0.6, { Scale = fitScale() }, Enum.EasingStyle.Quart)
