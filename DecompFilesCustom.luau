local Params = {
	RepoURL = "https://raw.githubusercontent.com/killerovandrej722-ops/Telega-Custom/refs/heads/main/",
	SSI = "decompworkspace",
}
local ssiSource = game:HttpGet(Params.RepoURL .. Params.SSI .. ".luau?v=111", true)
local synsaveinstance = loadstring(ssiSource, Params.SSI)()

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

-- ============ НАСТРОЙКИ ============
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

-- ============ ТЕМЫ ============
local rgb = Color3.fromRGB

local THEMES = {
	Winter = { name = "Зимняя", bg = rgb(14, 24, 45), panel = rgb(24, 40, 70), row = rgb(30, 50, 84), hover = rgb(42, 68, 110), sel = rgb(150, 40, 55), text = rgb(238, 246, 255), dim = rgb(143, 170, 205), line = rgb(70, 110, 165), accent = rgb(220, 55, 70), accent2 = rgb(40, 150, 95), snow = rgb(255, 255, 255) },
	Dark   = { name = "Тёмная", bg = rgb(24, 24, 27), panel = rgb(34, 34, 38), row = rgb(42, 42, 47), hover = rgb(54, 54, 60), sel = rgb(70, 74, 110), text = rgb(236, 236, 238), dim = rgb(148, 148, 156), line = rgb(62, 62, 70), accent = rgb(110, 115, 245), accent2 = rgb(150, 120, 245), snow = rgb(200, 200, 210) },
	Light  = { name = "Светлая", bg = rgb(244, 246, 250), panel = rgb(255, 255, 255), row = rgb(230, 234, 242), hover = rgb(216, 223, 236), sel = rgb(184, 208, 255), text = rgb(28, 32, 42), dim = rgb(100, 108, 124), line = rgb(196, 204, 220), accent = rgb(45, 110, 240), accent2 = rgb(80, 160, 255), snow = rgb(130, 170, 230) },
	Cyber  = { name = "Cyber", bg = rgb(10, 8, 20), panel = rgb(22, 14, 40), row = rgb(30, 20, 52), hover = rgb(46, 30, 78), sel = rgb(110, 20, 120), text = rgb(225, 255, 252), dim = rgb(130, 140, 190), line = rgb(0, 200, 220), accent = rgb(255, 40, 170), accent2 = rgb(0, 230, 255), snow = rgb(0, 240, 255) },
	Sakura = { name = "Сакура", bg = rgb(48, 26, 40), panel = rgb(70, 38, 58), row = rgb(84, 48, 70), hover = rgb(105, 62, 88), sel = rgb(180, 72, 120), text = rgb(255, 238, 245), dim = rgb(212, 164, 188), line = rgb(150, 90, 120), accent = rgb(240, 110, 160), accent2 = rgb(255, 165, 195), snow = rgb(255, 185, 210) },
}
local THEME_ORDER = { "Winter", "Dark", "Light", "Cyber", "Sakura" }

if not THEMES[settingsData.Theme] then
	settingsData.Theme = "Winter"
end
local theme = THEMES[settingsData.Theme]

local painters = {} -- функции перекраски, вызываются при смене темы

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

-- ============ ХЕЛПЕРЫ ============
local function new(class, props, parent)
	local obj = Instance.new(class)
	for k, v in props do
		obj[k] = v
	end
	obj.Parent = parent
	return obj
end

local function corner(obj, radius)
	return new("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, obj)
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
	props.Font = props.Font or Enum.Font.Gotham
	props.TextSize = props.TextSize or 13
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return new("TextLabel", props, parent)
end

local selected = {}
local connections = {}

-- ============ ОКНО ============
local gui = Instance.new("ScreenGui")
gui.Name = "Decompile_" .. tostring(math.random(1e6, 9e6))
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = (gethui and gethui()) or CoreGui

local MAIN_W, MAIN_H = 480, 560
local SET_W, GAP = 280, 10

-- holder - невидимая точка в центре экрана, двигает и масштабирует всё сразу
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
	corner(f, 14)
	outline(f, "line", 1.5)
	paint(f, "BackgroundColor3", "bg")
	return f
end

local settingsFrame = window(SET_W, 1)
settingsFrame.Visible = false
local frame = window(MAIN_W, 2)

-- ============ СНЕГ ============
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

-- ============ HEADER ============
local header = new("Frame", { Size = UDim2.new(1, 0, 0, 56), BorderSizePixel = 0, Active = true, ZIndex = 3 }, frame)
corner(header, 14)
paint(header, "BackgroundColor3", "panel")
-- закрываем нижние скругления шапки
paint(new("Frame", { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 1, -14), BorderSizePixel = 0 }, header), "BackgroundColor3", "panel")

local accentLine = new("Frame", { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 2 }, header)
local accentGradient = new("UIGradient", {}, accentLine)
onTheme(function()
	accentGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, theme.accent),
		ColorSequenceKeypoint.new(0.5, theme.accent2),
		ColorSequenceKeypoint.new(1, theme.accent),
	})
end)

local titleLabel = label(header, { Size = UDim2.new(1, -110, 0, 22), Position = UDim2.new(0, 16, 0, 9), Font = Enum.Font.GothamBold, TextSize = 17, ZIndex = 2 })
paint(titleLabel, "TextColor3", "text")
local subtitle = label(header, { Size = UDim2.new(1, -110, 0, 16), Position = UDim2.new(0, 16, 0, 31), TextSize = 11, ZIndex = 2 })
paint(subtitle, "TextColor3", "dim")
onTheme(function()
	if settingsData.Theme == "Winter" then
		titleLabel.Text = "🎄 Decompile"
		subtitle.Text = "С Новым 2027 годом! ❄"
	else
		titleLabel.Text = "Decompile"
		subtitle.Text = "выбери объекты и нажми старт"
	end
end)

local function headerButton(text, offset)
	local b = new("TextButton", {
		Size = UDim2.new(0, 34, 0, 34),
		Position = UDim2.new(1, offset, 0, 10),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = text,
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		ZIndex = 3,
	}, header)
	corner(b, 9)
	paint(b, "BackgroundColor3", "row")
	paint(b, "TextColor3", "text")
	b.MouseEnter:Connect(function() tween(b, 0.15, { BackgroundColor3 = theme.accent }) end)
	b.MouseLeave:Connect(function() tween(b, 0.15, { BackgroundColor3 = theme.row }) end)
	return b
end

local settingsBtn = headerButton("⚙", -86)
local closeBtn = headerButton("✕", -44)

-- гирлянда (только в зимней теме)
local garland = new("Frame", { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 0, 56), BackgroundTransparency = 1, ZIndex = 4 }, frame)
local bulbColors = { rgb(255, 70, 70), rgb(255, 205, 60), rgb(70, 220, 120), rgb(80, 170, 255) }
local bulbs = {}
for i = 1, 18 do
	local bulb = new("Frame", {
		Size = UDim2.new(0, 7, 0, 10),
		Position = UDim2.new((i - 0.5) / 18, -3, 0, (i % 2) * 3),
		BorderSizePixel = 0,
		BackgroundColor3 = bulbColors[(i - 1) % #bulbColors + 1],
	}, garland)
	corner(bulb, 4)
	bulbs[i] = bulb
end
onTheme(function()
	garland.Visible = settingsData.Theme == "Winter"
end)
task.spawn(function()
	local step = 0
	while gui.Parent do
		step += 1
		for i, bulb in bulbs do
			tween(bulb, 0.4, { BackgroundTransparency = (i + step) % 2 == 0 and 0 or 0.65 })
		end
		task.wait(0.6)
	end
end)

-- ============ ПОИСК ============
local searchBox = new("TextBox", {
	Size = UDim2.new(1, -28, 0, 34),
	Position = UDim2.new(0, 14, 0, 74),
	BorderSizePixel = 0,
	Text = "",
	PlaceholderText = "🔍 поиск по имени или классу",
	Font = Enum.Font.Gotham,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
	ClearTextOnFocus = false,
	ZIndex = 2,
}, frame)
corner(searchBox, 9)
outline(searchBox, "line", 1, 0.4)
paint(searchBox, "BackgroundColor3", "panel")
paint(searchBox, "TextColor3", "text")
paint(searchBox, "PlaceholderColor3", "dim")
new("UIPadding", { PaddingLeft = UDim.new(0, 12) }, searchBox)

-- ============ СПИСОК ============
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

-- ============ КНОПКА СТАРТ ============
local startBtn = new("TextButton", {
	Size = UDim2.new(1, -28, 0, 40),
	Position = UDim2.new(0, 14, 1, -52),
	BorderSizePixel = 0,
	BackgroundColor3 = Color3.new(1, 1, 1),
	AutoButtonColor = false,
	Text = "",
	ZIndex = 2,
}, frame)
corner(startBtn, 10)
local startGradient = new("UIGradient", {}, startBtn)
onTheme(function()
	startGradient.Color = ColorSequence.new(theme.accent, theme.accent2)
end)
local startText = label(startBtn, { Size = UDim2.new(1, 0, 1, 0), Text = "▶  СТАРТ", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Center })
new("UIStroke", { Transparency = 0.6 }, startText)
startBtn.MouseEnter:Connect(function() tween(startBtn, 0.15, { BackgroundTransparency = 0.15 }) end)
startBtn.MouseLeave:Connect(function() tween(startBtn, 0.15, { BackgroundTransparency = 0 }) end)

local function selectedCount()
	local n = 0
	for _ in selected do n += 1 end
	return n
end

local function updateStartText()
	local n = selectedCount()
	startText.Text = n > 0 and ("▶  СТАРТ (" .. n .. ")") or "▶  СТАРТ"
end

-- ============ СТРОКИ ДЕРЕВА ============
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
	corner(rowFrame, 7)

	local leftPad = depth * 16
	local arrow = label(rowFrame, { Size = UDim2.new(0, 16, 1, 0), Position = UDim2.new(0, leftPad + 6, 0, 0), Text = "", TextSize = 11, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center })
	local check = label(rowFrame, { Size = UDim2.new(0, 16, 1, 0), Position = UDim2.new(0, leftPad + 24, 0, 0), Text = "○", TextXAlignment = Enum.TextXAlignment.Center })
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
		check.Text = isSel and "✔" or "○"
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
		arrow.Text = "▶"
	end

	local arrowBtn = new("TextButton", { Size = UDim2.new(0, 24, 1, 0), Position = UDim2.new(0, leftPad, 0, 0), BackgroundTransparency = 1, Text = "" }, rowFrame)
	arrowBtn.MouseButton1Click:Connect(function()
		if not row.hasChildren then return end
		row.userExpanded = not row.userExpanded
		childrenFrame.Visible = row.userExpanded
		arrow.Text = row.userExpanded and "▼" or "▶"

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

-- ============ ПОИСК ============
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
			r.arrow.Text = r.hasChildren and (r.userExpanded and "▼" or "▶") or ""
		else
			vis = r.selfMatch or r.childMatch
			r.childrenFrame.Visible = vis
			r.arrow.Text = r.hasChildren and "▼" or ""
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

-- ============ ПАНЕЛЬ НАСТРОЕК ============
local setTitle = label(settingsFrame, { Size = UDim2.new(1, -32, 0, 56), Position = UDim2.new(0, 16, 0, 0), Text = "⚙  Настройки", Font = Enum.Font.GothamBold, TextSize = 16 })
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
	local l = label(setScroll, { Size = UDim2.new(1, -8, 0, 20), Text = text, Font = Enum.Font.GothamBold, TextSize = 11, LayoutOrder = nextSetOrder() })
	paint(l, "TextColor3", "dim")
end

local function toggle(key, title, desc, callback)
	local row = new("TextButton", { Size = UDim2.new(1, -8, 0, 46), Text = "", AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = nextSetOrder() }, setScroll)
	corner(row, 9)
	paint(row, "BackgroundColor3", "panel")

	paint(label(row, { Size = UDim2.new(1, -64, 0, 18), Position = UDim2.new(0, 10, 0, 6), Text = title, Font = Enum.Font.GothamMedium, TextSize = 12 }), "TextColor3", "text")
	paint(label(row, { Size = UDim2.new(1, -64, 0, 16), Position = UDim2.new(0, 10, 0, 24), Text = desc, TextSize = 10, TextTruncate = Enum.TextTruncate.AtEnd }), "TextColor3", "dim")

	local pill = new("Frame", { Size = UDim2.new(0, 38, 0, 20), Position = UDim2.new(1, -48, 0.5, -10), BorderSizePixel = 0 }, row)
	corner(pill, 10)
	local knob = new("Frame", { Size = UDim2.new(0, 16, 0, 16), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1) }, pill)
	corner(knob, 8)

	local function render(animate)
		local on = settingsData[key]
		local time = animate and 0.2 or 0
		tween(pill, time, { BackgroundColor3 = on and theme.accent2 or theme.line })
		tween(knob, time, { Position = UDim2.new(0, on and 20 or 2, 0, 2) })
	end
	onTheme(function() render(false) end)

	row.MouseButton1Click:Connect(function()
		settingsData[key] = not settingsData[key]
		render(true)
		saveSettings()
		if callback then callback(settingsData[key]) end
	end)
end

section("СОХРАНЕНИЕ")
toggle("SavePlayerCharacters", "Персонажи игроков", "Добавлять персонажей в файл")
toggle("SafeMode", "SafeMode", "Кикает тебя перед сохранением")
toggle("Decompile", "Декомпиляция", "Декомпилировать скрипты")
toggle("IsolatePlayers", "Объекты игроков", "Все игроки в папку Players")
toggle("IsolateLocalPlayer", "Мой игрок", "LocalPlayer в отдельную папку")
toggle("IgnoreDefaultPlayerScripts", "Без стандартных скриптов", "Пропускать PlayerModule и т.п.")
toggle("NilInstances", "Nil-объекты", "Объекты без родителя")
toggle("SaveBytecode", "Сохранять байткод", "Файл будет больше")

section("ПРОИЗВОДИТЕЛЬНОСТЬ")
toggle("BoostFPS", "BoostFPS", "Отключить 3D на время сохранения")
toggle("KillAllScripts", "Отключить скрипты", "Остановить чужие скрипты")
toggle("AntiIdle", "Anti-AFK", "Не кикать за бездействие")

section("ПРОЧЕЕ")
toggle("ShowStatus", "Статус", "Показывать прогресс на экране")
toggle("Anonymous", "Анонимность", "Скрыть ник и UserId в файле")
toggle("ShutdownWhenDone", "Закрыть игру", "После успешного сохранения")
toggle("Snow", "Снег", "Падающий снег в окне", function(on)
	snowLayer.Visible = on
end)

section("ТЕМА")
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
	local b = new("TextButton", { Text = t.name, Font = Enum.Font.GothamBold, TextSize = 12, BorderSizePixel = 0, AutoButtonColor = false, BackgroundColor3 = t.panel, TextColor3 = t.text, LayoutOrder = i }, themeGrid)
	corner(b, 8)
	local s = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = t.accent }, b)
	onTheme(function()
		s.Thickness = settingsData.Theme == key and 2.5 or 0.5
	end)
	b.MouseButton1Click:Connect(function()
		applyTheme(key)
	end)
end

-- ============ АНИМАЦИИ ============
local settingsOpen = false
local settingsToken = 0
local closing = false

local function setSettingsOpen(open)
	settingsOpen = open
	settingsToken += 1
	local token = settingsToken
	local ease = Enum.EasingStyle.Quint
	if open then
		settingsFrame.Visible = true
	end
	-- главное окно чуть уезжает влево, настройки выезжают из середины вправо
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
	tween(holder, 0.35, { Position = UDim2.new(0.5, 0, 0.5, 220) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	tween(uiScale, 0.35, { Scale = 0.05 }, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Wait()
	for _, c in connections do
		c:Disconnect()
	end
	gui:Destroy()
end

closeBtn.MouseButton1Click:Connect(closeGui)

-- ============ ПЕРЕТАСКИВАНИЕ (мышь и тач) ============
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

-- ============ СТАРТ ============
startBtn.MouseButton1Click:Connect(function()
	if closing then return end
	local list = {}
	for inst in selected do
		table.insert(list, inst)
	end
	if #list == 0 then
		startText.Text = "Сначала выбери объекты!"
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
		if key ~= "Theme" and key ~= "Snow" then
			options[key] = value
		end
	end

	closeGui()
	pcall(collectgarbage, "collect")
	synsaveinstance(options)
end)

-- ============ ЗАПОЛНЕНИЕ СПИСКА ============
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
		createRow(root, 0, scroll, nil) -- только корень, дети — по клику
		task.wait()
	end
end)

-- ============ ОТКРЫТИЕ: вылетает из-под середины экрана ============
tween(holder, 0.6, { Position = UDim2.new(0.5, 0, 0.5, 0) }, Enum.EasingStyle.Back)
tween(uiScale, 0.6, { Scale = fitScale() }, Enum.EasingStyle.Back)
