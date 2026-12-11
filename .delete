----------------------------------------------------------------
-- CONFIG
----------------------------------------------------------------
local Config = {
	-- Phím tắt (đặt = nil để tắt phím đó)
	ToggleKey = Enum.KeyCode.RightShift,
	CopyKey = Enum.KeyCode.RightControl,

	-- Hiệu ứng chuyển động (false = tắt hết, giao diện đổi trạng thái ngay lập tức)
	Animations = true,

	-- Dạng copy mặc định: 1 = "x, y, z" | 2 = "Vector3.new(x, y, z)" | 3 = "CFrame.new(x, y, z)"
	DefaultFormat = 1,
	Decimals = 1, -- số chữ số thập phân

	-- Chế độ "Chọn điểm": cộng thêm độ cao để teleport không bị kẹt trong đất
	-- (đặt 0 nếu muốn lấy đúng tọa độ bề mặt)
	PickHeightOffset = 3,
	ShowMarker = true, -- hiện quả cầu vàng tại điểm đã chọn

	-- Lưu file (cần executor hỗ trợ writefile / readfile / isfile)
	UseSaveFile = true,
	AutoSave = true,
	IgnoreSavedFile = false, -- true = bỏ qua file đã lưu, chỉ dùng Waypoints bên dưới
	SaveFile = "PlayerCoordinates_" .. tostring(game.PlaceId) .. ".json",

	-- Tọa độ lưu sẵn trong script. Dán kết quả của nút "Export" vào đây.
	-- Dùng khi chưa có file lưu (hoặc khi IgnoreSavedFile = true).
	Waypoints = {
		-- Spawn = Vector3.new(0, 5, 0),
		-- ["Tầng Cao"] = Vector3.new(120.5, 300, -40),
	},
}

----------------------------------------------------------------
-- SERVICES
----------------------------------------------------------------
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

----------------------------------------------------------------
-- DỌN SCRIPT CŨ NẾU CHẠY LẠI
----------------------------------------------------------------
local env = (getgenv and getgenv()) or _G
if env.__PlayerCoordinatesCleanup then
	pcall(env.__PlayerCoordinatesCleanup)
end
if playerGui:FindFirstChild("PosViewerGui") then
	playerGui.PosViewerGui:Destroy()
end

local connections = {}
local loopTweens = {}
local function track(connection)
	connections[#connections + 1] = connection
	return connection
end

----------------------------------------------------------------
-- TIỆN ÍCH CHUNG
----------------------------------------------------------------
local COLORS = {
	bg = Color3.fromRGB(24, 24, 28),
	panel = Color3.fromRGB(36, 36, 44),
	row = Color3.fromRGB(34, 34, 42),
	input = Color3.fromRGB(44, 44, 54),
	line = Color3.fromRGB(64, 64, 78),
	text = Color3.fromRGB(240, 240, 245),
	muted = Color3.fromRGB(156, 163, 175),
	purple = Color3.fromRGB(110, 86, 230),
	purpleLight = Color3.fromRGB(154, 140, 255),
	blue = Color3.fromRGB(0, 145, 255),
	green = Color3.fromRGB(34, 197, 94),
	red = Color3.fromRGB(239, 68, 68),
	amber = Color3.fromRGB(251, 191, 36),
	gray = Color3.fromRGB(75, 85, 99),
}

local function create(className, props, parent)
	local inst = Instance.new(className)
	for key, value in pairs(props) do
		inst[key] = value
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function addCorner(inst, radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius) }, inst)
end

local function addStroke(inst, color, thickness, transparency)
	return create("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, inst)
end

local function escapeRich(text)
	text = text:gsub("&", "&amp;")
	text = text:gsub("<", "&lt;")
	text = text:gsub(">", "&gt;")
	return text
end

local function fmtNum(value)
	local pattern = "%." .. tostring(Config.Decimals) .. "f"
	local s = string.format(pattern, value)
	if tonumber(s) == 0 then
		s = string.format(pattern, 0)
	end
	return s
end

local function copyToClipboard(text)
	local clipboardFn = setclipboard
		or toclipboard
		or (syn and syn.write_clipboard)
		or (Clipboard and Clipboard.set)
	if clipboardFn then
		local ok = pcall(clipboardFn, text)
		return ok
	end
	return false
end

local hasFileSystem = (typeof(writefile) == "function")
	and (typeof(readfile) == "function")
	and (typeof(isfile) == "function")

local function getRoot()
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

----------------------------------------------------------------
-- HIỆU ỨNG (TWEEN)
----------------------------------------------------------------
local function tween(inst, duration, props, style, direction)
	if not inst then
		return nil
	end
	if (not Config.Animations) or duration <= 0 then
		for key, value in pairs(props) do
			pcall(function()
				inst[key] = value
			end)
		end
		return nil
	end
	local info = TweenInfo.new(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
	local t = TweenService:Create(inst, info, props)
	t:Play()
	return t
end

local function loopTween(inst, duration, props)
	if not Config.Animations then
		return nil
	end
	local info = TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	local t = TweenService:Create(inst, info, props)
	t:Play()
	loopTweens[#loopTweens + 1] = t
	return t
end

local buttonBase = setmetatable({}, { __mode = "k" })

local function lighten(color, amount)
	return color:Lerp(Color3.new(1, 1, 1), amount)
end

local function darken(color, amount)
	return color:Lerp(Color3.new(0, 0, 0), amount)
end

-- Hiệu ứng hover / nhấn cho mọi nút
local function styleButton(btn, color)
	buttonBase[btn] = color
	btn.AutoButtonColor = false
	btn.BackgroundColor3 = color
	btn.MouseEnter:Connect(function()
		tween(btn, 0.12, { BackgroundColor3 = lighten(buttonBase[btn], 0.16) })
	end)
	btn.MouseLeave:Connect(function()
		tween(btn, 0.18, { BackgroundColor3 = buttonBase[btn] })
	end)
	btn.MouseButton1Down:Connect(function()
		tween(btn, 0.06, { BackgroundColor3 = darken(buttonBase[btn], 0.22) })
	end)
	btn.MouseButton1Up:Connect(function()
		local target = UserInputService.MouseEnabled and lighten(buttonBase[btn], 0.16) or buttonBase[btn]
		tween(btn, 0.14, { BackgroundColor3 = target })
	end)
end

local function setButtonColor(btn, color)
	buttonBase[btn] = color
	tween(btn, 0.2, { BackgroundColor3 = color })
end

----------------------------------------------------------------
-- DẠNG COPY
----------------------------------------------------------------
local FORMATS = {
	{ label = "x, y, z", template = "%s, %s, %s" },
	{ label = "Vector3", template = "Vector3.new(%s, %s, %s)" },
	{ label = "CFrame", template = "CFrame.new(%s, %s, %s)" },
}
local formatIndex = math.clamp(math.floor(tonumber(Config.DefaultFormat) or 1), 1, #FORMATS)

local function formatPos(pos)
	return string.format(FORMATS[formatIndex].template, fmtNum(pos.X), fmtNum(pos.Y), fmtNum(pos.Z))
end

----------------------------------------------------------------
-- DỮ LIỆU WAYPOINT
----------------------------------------------------------------
local waypoints = {} -- { { name = string, pos = Vector3 }, ... }

local function findWaypoint(name)
	for i, wp in ipairs(waypoints) do
		if wp.name == name then
			return i
		end
	end
	return nil
end

local function sanitizeName(text)
	text = tostring(text or "")
	text = text:gsub("%c", " ")
	text = text:match("^%s*(.-)%s*$")
	if #text > 32 then
		text = text:sub(1, 32)
	end
	return text
end

local function nextAutoName()
	local i = 1
	while findWaypoint("Point" .. i) do
		i = i + 1
	end
	return "Point" .. i
end

local function toVector3(value)
	local t = typeof(value)
	if t == "Vector3" then
		return value
	elseif t == "CFrame" then
		return value.Position
	elseif t == "table" then
		local x = tonumber(value.x or value.X or value[1])
		local y = tonumber(value.y or value.Y or value[2])
		local z = tonumber(value.z or value.Z or value[3])
		if x and y and z then
			return Vector3.new(x, y, z)
		end
	end
	return nil
end

local function persist()
	if not (Config.AutoSave and Config.UseSaveFile and hasFileSystem) then
		return
	end
	local data = {}
	for _, wp in ipairs(waypoints) do
		data[#data + 1] = { name = wp.name, x = wp.pos.X, y = wp.pos.Y, z = wp.pos.Z }
	end
	pcall(function()
		writefile(Config.SaveFile, HttpService:JSONEncode({ version = 1, waypoints = data }))
	end)
end

local function loadInitialWaypoints()
	local loadedFromFile = false

	if hasFileSystem and Config.UseSaveFile and not Config.IgnoreSavedFile then
		local ok, result = pcall(function()
			if isfile(Config.SaveFile) then
				return HttpService:JSONDecode(readfile(Config.SaveFile))
			end
			return nil
		end)
		if ok and type(result) == "table" and type(result.waypoints) == "table" then
			for _, w in ipairs(result.waypoints) do
				local name = type(w) == "table" and sanitizeName(w.name) or ""
				local pos = type(w) == "table" and toVector3(w) or nil
				if name ~= "" and pos and not findWaypoint(name) then
					waypoints[#waypoints + 1] = { name = name, pos = pos }
				end
			end
			loadedFromFile = true
		end
	end

	if not loadedFromFile then
		local names = {}
		for name in pairs(Config.Waypoints) do
			names[#names + 1] = tostring(name)
		end
		table.sort(names)
		for _, name in ipairs(names) do
			local cleanName = sanitizeName(name)
			local pos = toVector3(Config.Waypoints[name])
			if cleanName ~= "" and pos and not findWaypoint(cleanName) then
				waypoints[#waypoints + 1] = { name = cleanName, pos = pos }
			end
		end
	end
end

local LUA_KEYWORDS = {}
for _, word in ipairs({
	"and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in",
	"local", "nil", "not", "or", "repeat", "return", "then", "true", "until", "while",
}) do
	LUA_KEYWORDS[word] = true
end

local function buildExportText()
	if #waypoints == 0 then
		return nil
	end
	local lines = { "{" }
	for _, wp in ipairs(waypoints) do
		local key
		if wp.name:match("^[%a_][%w_]*$") and not LUA_KEYWORDS[wp.name] then
			key = wp.name
		else
			key = string.format("[%q]", wp.name)
		end
		lines[#lines + 1] = string.format(
			"\t%s = Vector3.new(%s, %s, %s),",
			key,
			fmtNum(wp.pos.X),
			fmtNum(wp.pos.Y),
			fmtNum(wp.pos.Z)
		)
	end
	lines[#lines + 1] = "}"
	return table.concat(lines, "\n")
end

----------------------------------------------------------------
-- ĐIỂM CHỌN (CLICK TRÊN MAP)
----------------------------------------------------------------
local pickMode = false
local picked = nil
local marker = nil
local markerTween = nil

local function setMarker(pos)
	if not Config.ShowMarker then
		return
	end
	if not marker then
		marker = create("Part", {
			Name = "PosViewerMarker",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.2, 1.2, 1.2),
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			Material = Enum.Material.Neon,
			Color = COLORS.amber,
			Transparency = 0.15,
		}, Workspace)
		if Config.Animations then
			markerTween = TweenService:Create(
				marker,
				TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Size = Vector3.new(1.9, 1.9, 1.9), Transparency = 0.55 }
			)
			markerTween:Play()
		end
	end
	marker.Position = pos
end

local function clearMarker()
	if markerTween then
		pcall(function()
			markerTween:Cancel()
		end)
		markerTween = nil
	end
	if marker then
		marker:Destroy()
		marker = nil
	end
end

local function getActivePosition()
	if pickMode and picked then
		return picked, "picked"
	end
	local hrp = getRoot()
	if hrp then
		return hrp.Position, "player"
	end
	return nil, nil
end

----------------------------------------------------------------
-- LOGO (vẽ lại bằng UI từ logo.svg, dùng cho tiêu đề và icon thu nhỏ)
----------------------------------------------------------------
local function buildLogo(parent, size)
	local function u(v)
		return v / 512 * size
	end
	local bg = create("Frame", {
		Name = "Logo",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, parent)
	addCorner(bg, u(116))
	create("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(154, 140, 255), Color3.fromRGB(90, 68, 216)),
		Rotation = 55,
	}, bg)

	local function box(x, y, w, h, color, radius)
		local f = create("Frame", {
			Position = UDim2.fromOffset(u(x), u(y)),
			Size = UDim2.fromOffset(u(w), u(h)),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
		}, bg)
		if radius then
			addCorner(f, u(radius))
		end
		return f
	end

	-- cửa sổ UI
	box(88, 104, 336, 214, Color3.fromRGB(244, 241, 255), 30)
	if size >= 40 then
		box(112, 130, 16, 16, Color3.fromRGB(255, 107, 107), 8)
		box(138, 130, 16, 16, Color3.fromRGB(255, 194, 60), 8)
		box(164, 130, 16, 16, Color3.fromRGB(74, 222, 128), 8)
		box(204, 131, 130, 14, Color3.fromRGB(207, 199, 251), 7)
	end

	-- ba ô X Y Z
	local letters = { "X", "Y", "Z" }
	for i = 0, 2 do
		local pill = box(112 + 100 * i, 176, 88, 68, Color3.fromRGB(226, 220, 255), 20)
		if size >= 72 then
			create("TextLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = letters[i + 1],
				TextColor3 = Color3.fromRGB(90, 68, 216),
				Font = Enum.Font.GothamBlack,
				TextSize = math.max(8, math.floor(u(36))),
			}, pill)
		end
	end
	box(112, 268, 288, 12, Color3.fromRGB(216, 209, 252), 6)
	box(112, 290, 180, 10, Color3.fromRGB(230, 225, 254), 5)

	-- nút Copy
	local copyShape = box(88, 346, 230, 70, Color3.new(1, 1, 1), 35)
	create("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(43, 168, 255), Color3.fromRGB(0, 134, 240)),
		Rotation = 90,
	}, copyShape)

	-- ghim vị trí
	box(346, 326, 64, 64, Color3.new(1, 1, 1), 32)
	local pinTip = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(u(378), u(389.7)),
		Size = UDim2.fromOffset(u(40), u(40)),
		Rotation = 45,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, bg)
	addCorner(pinTip, math.max(1, u(4)))
	box(366, 346, 24, 24, Color3.fromRGB(90, 68, 216), 12)

	return bg
end

----------------------------------------------------------------
-- KHUNG GIAO DIỆN CHÍNH
----------------------------------------------------------------
local ui = {}
local orderCounter = 0
local function nextOrder()
	orderCounter = orderCounter + 1
	return orderCounter
end

local screenGui = create("ScreenGui", {
	Name = "PosViewerGui",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local windowRoot = create("Frame", {
	Name = "Main",
	Size = UDim2.fromOffset(340, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	Position = UDim2.new(0.5, -170, 0.05, 0),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Active = true,
	ClipsDescendants = true,
}, screenGui)
addCorner(windowRoot, 10)
addStroke(windowRoot, Color3.fromRGB(62, 62, 76), 1)
create("UIGradient", {
	Color = ColorSequence.new(Color3.fromRGB(30, 30, 38), Color3.fromRGB(20, 20, 25)),
	Rotation = 90,
}, windowRoot)
local windowScale = create("UIScale", { Scale = 1 }, windowRoot)

local content = create("Frame", {
	Name = "Content",
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
}, windowRoot)
create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, content)

-- Thanh tiêu đề
local titleBar = create("Frame", {
	Name = "TitleBar",
	Size = UDim2.new(1, 0, 0, 38),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Active = true,
	LayoutOrder = 1,
}, content)
local titleGradient = create("UIGradient", {
	Color = ColorSequence.new(Color3.fromRGB(52, 44, 92), Color3.fromRGB(34, 34, 44)),
	Rotation = 0,
	Offset = Vector2.new(-0.15, 0),
}, titleBar)
loopTween(titleGradient, 3.5, { Offset = Vector2.new(0.15, 0) })

local logoHolder = create("Frame", {
	Size = UDim2.fromOffset(22, 22),
	Position = UDim2.fromOffset(10, 8),
	BackgroundTransparency = 1,
}, titleBar)
buildLogo(logoHolder, 22)

create("TextLabel", {
	Size = UDim2.new(1, -150, 1, 0),
	Position = UDim2.fromOffset(40, 0),
	BackgroundTransparency = 1,
	Text = "Player Coordinates",
	TextColor3 = COLORS.text,
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
}, titleBar)

local function makeCircleButton(parent, color, xOffset)
	local b = create("TextButton", {
		Size = UDim2.fromOffset(24, 24),
		Position = UDim2.new(1, xOffset, 0.5, -12),
		Text = "",
		BorderSizePixel = 0,
	}, parent)
	addCorner(b, 12)
	styleButton(b, color)
	return b
end

local function drawBar(parent, w, h, rotation)
	return create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(w, h),
		Rotation = rotation or 0,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, parent)
end

ui.collapseBtn = makeCircleButton(titleBar, COLORS.gray, -90)
ui.minimizeBtn = makeCircleButton(titleBar, COLORS.gray, -62)
ui.closeBtn = makeCircleButton(titleBar, COLORS.red, -34)

-- Icon nút thu gọn (hai ô vuông chồng nhau, như hình mẫu)
ui.collapseIcon = create("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
}, ui.collapseBtn)
do
	local front = create("Frame", {
		Position = UDim2.fromOffset(6, 10),
		Size = UDim2.fromOffset(8, 8),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, ui.collapseIcon)
	addStroke(front, Color3.new(1, 1, 1), 1.5, 0)
	create("Frame", {
		Position = UDim2.fromOffset(10, 6),
		Size = UDim2.fromOffset(9, 2),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, ui.collapseIcon)
	create("Frame", {
		Position = UDim2.fromOffset(17, 6),
		Size = UDim2.fromOffset(2, 9),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, ui.collapseIcon)
end
drawBar(ui.minimizeBtn, 10, 2, 0)
drawBar(ui.closeBtn, 11, 2, 45)
drawBar(ui.closeBtn, 11, 2, -45)

-- Phần thân (thu gọn được)
local bodyWrap = create("Frame", {
	Name = "BodyWrap",
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	LayoutOrder = 2,
}, content)
create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, bodyWrap)

-- Thanh tab
local TABS = {
	{ key = "pos", label = "📍 Vị trí" },
	{ key = "tp", label = "🚀 Teleport" },
	{ key = "wp", label = "💾 Waypoints" },
}

local tabBar = create("Frame", {
	Name = "TabBar",
	Size = UDim2.new(1, 0, 0, 34),
	BackgroundColor3 = Color3.fromRGB(26, 26, 32),
	BorderSizePixel = 0,
	LayoutOrder = 1,
}, bodyWrap)
create("Frame", {
	Size = UDim2.new(1, 0, 0, 1),
	Position = UDim2.new(0, 0, 1, -1),
	BackgroundColor3 = Color3.fromRGB(50, 50, 62),
	BorderSizePixel = 0,
}, tabBar)
local tabIndicator = create("Frame", {
	Size = UDim2.new(1 / 3, -16, 0, 2),
	Position = UDim2.new(0, 8, 1, -2),
	BackgroundColor3 = COLORS.purpleLight,
	BorderSizePixel = 0,
	ZIndex = 2,
}, tabBar)
addCorner(tabIndicator, 1)

-- Thân chứa các trang + thanh trạng thái
local body = create("Frame", {
	Name = "Body",
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	LayoutOrder = 2,
}, bodyWrap)
create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, body)

local pageHolder = create("Frame", {
	Name = "Pages",
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	LayoutOrder = 1,
}, body)
create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, pageHolder)
create("UISizeConstraint", { MinSize = Vector2.new(0, 140) }, pageHolder)

local pages = {}
local function makePage(key)
	local page = create("CanvasGroup", {
		Name = "Page_" .. key,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
	}, pageHolder)
	create("UIPadding", {
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
	}, page)
	create("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, page)
	pages[key] = page
	return page
end

local pagePos = makePage("pos")
local pageTp = makePage("tp")
local pageWp = makePage("wp")

----------------------------------------------------------------
-- HÀM DỰNG PHẦN TỬ GIAO DIỆN
----------------------------------------------------------------
local function makeSection(parent, icon, title)
	local holder = create("Frame", {
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(),
	}, parent)
	create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundTransparency = 1,
		Text = icon .. "  " .. title,
		TextColor3 = COLORS.purpleLight,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, holder)
	local line = create("Frame", {
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 1, -2),
		BackgroundColor3 = Color3.fromRGB(70, 70, 88),
		BorderSizePixel = 0,
	}, holder)
	create("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, line)
	return holder
end

local function makeRow(parent, height)
	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, height),
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(),
	}, parent)
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, row)
	return row
end

local function makeButton(parent, text, color, width, height)
	local btn = create("TextButton", {
		Size = UDim2.fromOffset(width, height or 28),
		Text = text,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		BorderSizePixel = 0,
		LayoutOrder = nextOrder(),
	}, parent)
	addCorner(btn, 7)
	styleButton(btn, color)
	return btn
end

local function makeBox(parent, placeholder, width, height)
	local box = create("TextBox", {
		Size = UDim2.fromOffset(width, height or 28),
		BackgroundColor3 = COLORS.input,
		Text = "",
		PlaceholderText = placeholder,
		PlaceholderColor3 = COLORS.muted,
		TextColor3 = COLORS.text,
		Font = Enum.Font.Code,
		TextSize = 12,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
		LayoutOrder = nextOrder(),
	}, parent)
	addCorner(box, 7)
	local stroke = addStroke(box, COLORS.line, 1, 0)
	box.Focused:Connect(function()
		tween(stroke, 0.15, { Color = COLORS.purpleLight })
	end)
	box.FocusLost:Connect(function()
		tween(stroke, 0.2, { Color = COLORS.line })
	end)
	return box
end

----------------------------------------------------------------
-- TRANG 1: VỊ TRÍ
----------------------------------------------------------------
makeSection(pagePos, "📍", "Tọa độ hiện tại")

ui.posLabel = create("TextLabel", {
	Size = UDim2.new(1, 0, 0, 30),
	BackgroundColor3 = COLORS.panel,
	Text = "Đang chờ nhân vật...",
	TextColor3 = COLORS.text,
	Font = Enum.Font.Code,
	TextSize = 15,
	BorderSizePixel = 0,
	LayoutOrder = nextOrder(),
}, pagePos)
addCorner(ui.posLabel, 7)
ui.posStroke = addStroke(ui.posLabel, COLORS.purple, 1, 0.6)

ui.infoLabel = create("TextLabel", {
	Size = UDim2.new(1, 0, 0, 32),
	BackgroundTransparency = 1,
	Text = "",
	TextColor3 = COLORS.muted,
	Font = Enum.Font.Code,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextWrapped = true,
	LayoutOrder = nextOrder(),
}, pagePos)

makeSection(pagePos, "⚡", "Thao tác")

local row1 = makeRow(pagePos, 28)
ui.copyBtn = makeButton(row1, "📋 Copy", COLORS.blue, 96)
ui.formatBtn = makeButton(row1, "🔀 " .. FORMATS[formatIndex].label, COLORS.purple, 112)
ui.pickBtn = makeButton(row1, "🎯 Chọn: TẮT", COLORS.gray, 96)

ui.saveBtn = makeButton(pagePos, "💾 Lưu vị trí đang đứng", COLORS.green, 316, 32)
ui.saveBtn.LayoutOrder = nextOrder()

----------------------------------------------------------------
-- TRANG 2: TELEPORT
----------------------------------------------------------------
makeSection(pageTp, "🚀", "Teleport tới tọa độ")

local row3 = makeRow(pageTp, 28)
ui.xBox = makeBox(row3, "X", 70)
ui.yBox = makeBox(row3, "Y", 70)
ui.zBox = makeBox(row3, "Z", 70)
ui.goBtn = makeButton(row3, "🚀 Go", COLORS.blue, 88)

create("TextLabel", {
	Size = UDim2.new(1, 0, 0, 30),
	BackgroundTransparency = 1,
	Text = "Mẹo: dán  1, 2, 3  hoặc  Vector3.new(1, 2, 3)  vào ô X để tự điền cả ba ô.",
	TextColor3 = COLORS.muted,
	Font = Enum.Font.Gotham,
	TextSize = 11,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	LayoutOrder = nextOrder(),
}, pageTp)

----------------------------------------------------------------
-- TRANG 3: WAYPOINTS
----------------------------------------------------------------
makeSection(pageWp, "💾", "Waypoint đã lưu")

local row4 = makeRow(pageWp, 28)
ui.listHeader = create("TextLabel", {
	Size = UDim2.fromOffset(128, 28),
	BackgroundTransparency = 1,
	Text = "0 vị trí",
	TextColor3 = COLORS.text,
	Font = Enum.Font.GothamBold,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
	LayoutOrder = nextOrder(),
}, row4)
ui.addBtn = makeButton(row4, "＋ Lưu", COLORS.green, 80)
ui.exportBtn = makeButton(row4, "📤 Export", COLORS.purple, 96)

ui.listFrame = create("ScrollingFrame", {
	Size = UDim2.new(1, 0, 0, 150),
	BackgroundColor3 = COLORS.panel,
	BorderSizePixel = 0,
	ScrollBarThickness = 4,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	LayoutOrder = nextOrder(),
}, pageWp)
addCorner(ui.listFrame, 8)
create("UIPadding", {
	PaddingTop = UDim.new(0, 4),
	PaddingBottom = UDim.new(0, 4),
	PaddingLeft = UDim.new(0, 4),
	PaddingRight = UDim.new(0, 8),
}, ui.listFrame)
create("UIListLayout", {
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 4),
}, ui.listFrame)

----------------------------------------------------------------
-- THANH TRẠNG THÁI (THÔNG BÁO)
----------------------------------------------------------------
local hints = {}
if Config.ToggleKey then
	hints[#hints + 1] = Config.ToggleKey.Name .. ": ẩn/hiện"
end
if Config.CopyKey then
	hints[#hints + 1] = Config.CopyKey.Name .. ": copy nhanh"
end
local defaultStatus = table.concat(hints, "  •  ")

local footer = create("Frame", {
	Size = UDim2.new(1, 0, 0, 28),
	BackgroundColor3 = Color3.fromRGB(26, 26, 32),
	BorderSizePixel = 0,
	LayoutOrder = 2,
}, body)
create("Frame", {
	Size = UDim2.new(1, 0, 0, 1),
	BackgroundColor3 = Color3.fromRGB(50, 50, 62),
	BorderSizePixel = 0,
}, footer)
ui.statusDot = create("Frame", {
	Size = UDim2.fromOffset(6, 6),
	Position = UDim2.new(0, 14, 0.5, -3),
	BackgroundColor3 = COLORS.purpleLight,
	BorderSizePixel = 0,
}, footer)
addCorner(ui.statusDot, 3)
ui.statusLabel = create("TextLabel", {
	Size = UDim2.new(1, -40, 1, 0),
	Position = UDim2.fromOffset(28, 0),
	BackgroundTransparency = 1,
	Text = defaultStatus,
	TextColor3 = COLORS.muted,
	Font = Enum.Font.Gotham,
	TextSize = 11,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
}, footer)

local notifyToken = 0
local function notify(text, color)
	notifyToken = notifyToken + 1
	local myToken = notifyToken
	color = color or COLORS.text
	ui.statusLabel.Text = text
	ui.statusLabel.TextColor3 = color
	ui.statusLabel.TextTransparency = 1
	ui.statusLabel.Position = UDim2.fromOffset(42, 0)
	tween(ui.statusLabel, 0.25, { TextTransparency = 0, Position = UDim2.fromOffset(28, 0) }, Enum.EasingStyle.Quint)
	ui.statusDot.BackgroundColor3 = color
	ui.statusDot.Size = UDim2.fromOffset(2, 2)
	ui.statusDot.Position = UDim2.new(0, 16, 0.5, -1)
	tween(
		ui.statusDot,
		0.3,
		{ Size = UDim2.fromOffset(6, 6), Position = UDim2.new(0, 14, 0.5, -3) },
		Enum.EasingStyle.Back
	)
	task.delay(2.6, function()
		if notifyToken ~= myToken or not ui.statusLabel.Parent then
			return
		end
		ui.statusLabel.Text = defaultStatus
		ui.statusLabel.TextColor3 = COLORS.muted
		ui.statusDot.BackgroundColor3 = COLORS.purpleLight
	end)
end

local function flashPos(color)
	ui.posStroke.Color = color
	ui.posStroke.Transparency = 0
	ui.posStroke.Thickness = 2.5
	tween(ui.posStroke, 0.6, { Transparency = 0.6, Thickness = 1, Color = COLORS.purple })
end

----------------------------------------------------------------
-- LỚP PHỦ + HỘP THOẠI (chỉ làm mờ và nằm giữa cửa sổ gốc)
----------------------------------------------------------------
ui.overlay = create("Frame", {
	Name = "Overlay",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
	ZIndex = 50,
	ClipsDescendants = true,
}, windowRoot)

local function makeDialog(width, height)
	local dialog = create("Frame", {
		Size = UDim2.fromOffset(width, height),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = COLORS.bg,
		BorderSizePixel = 0,
		Active = true,
		Visible = false,
	}, ui.overlay)
	addCorner(dialog, 10)
	addStroke(dialog, Color3.fromRGB(80, 80, 98), 1, 0)
	create("UIScale", { Scale = 1 }, dialog)
	return dialog
end

local function makeDialogLabel(parent, text, x, y, w, h, props)
	local label = create("TextLabel", {
		Size = UDim2.fromOffset(w, h),
		Position = UDim2.fromOffset(x, y),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = COLORS.text,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
	}, parent)
	if props then
		for key, value in pairs(props) do
			label[key] = value
		end
	end
	return label
end

-- Hộp thoại xác nhận tắt script
ui.confirmDialog = makeDialog(292, 128)
makeDialogLabel(ui.confirmDialog, "⚠️  Tắt script?", 14, 12, 264, 22, {
	Font = Enum.Font.GothamBold,
	TextSize = 15,
})
makeDialogLabel(
	ui.confirmDialog,
	"Bảng sẽ đóng và script dừng chạy. Waypoint đã được lưu (nếu executor hỗ trợ ghi file).",
	14,
	38,
	264,
	40,
	{ TextColor3 = COLORS.muted }
)
ui.confirmYes = makeButton(ui.confirmDialog, "Tắt script", COLORS.red, 131, 32)
ui.confirmYes.Position = UDim2.new(0, 14, 1, -44)
ui.confirmNo = makeButton(ui.confirmDialog, "Huỷ", COLORS.gray, 131, 32)
ui.confirmNo.Position = UDim2.new(1, -145, 1, -44)

-- Hộp thoại đặt tên khi lưu vị trí
ui.nameDialog = makeDialog(292, 148)
makeDialogLabel(ui.nameDialog, "💾  Lưu vị trí", 14, 12, 264, 22, {
	Font = Enum.Font.GothamBold,
	TextSize = 15,
})
ui.nameCoords = makeDialogLabel(ui.nameDialog, "", 14, 36, 264, 16, {
	Font = Enum.Font.Code,
	TextColor3 = COLORS.muted,
	TextTruncate = Enum.TextTruncate.AtEnd,
	TextWrapped = false,
})
ui.nameInput = makeBox(ui.nameDialog, "Đặt tên vị trí", 264, 30)
ui.nameInput.Position = UDim2.fromOffset(14, 58)
ui.nameSave = makeButton(ui.nameDialog, "Lưu", COLORS.green, 131, 32)
ui.nameSave.Position = UDim2.new(0, 14, 1, -44)
ui.nameCancel = makeButton(ui.nameDialog, "Huỷ", COLORS.gray, 131, 32)
ui.nameCancel.Position = UDim2.new(1, -145, 1, -44)

----------------------------------------------------------------
-- TRẠNG THÁI CỬA SỔ (tab, thu gọn, hộp thoại, icon thu nhỏ)
----------------------------------------------------------------
local currentTab = nil
local collapsed = false
local minimized = false
local guiHidden = false
local activeDialog = nil

local function switchTab(name, instant)
	if currentTab == name and not instant then
		return
	end
	currentTab = name
	local duration = instant and 0 or 0.25
	for i, tab in ipairs(TABS) do
		local active = (tab.key == name)
		tween(tab.button, instant and 0 or 0.15, { TextColor3 = active and COLORS.text or COLORS.muted })
		if active then
			tween(tabIndicator, duration, { Position = UDim2.new((i - 1) / 3, 8, 1, -2) }, Enum.EasingStyle.Quint)
		end
	end
	for key, page in pairs(pages) do
		if key == name then
			page.Visible = true
			if instant then
				page.GroupTransparency = 0
			else
				page.GroupTransparency = 1
				tween(page, 0.22, { GroupTransparency = 0 })
			end
		else
			page.Visible = false
		end
	end
end

local refreshList

for i, tab in ipairs(TABS) do
	local btn = create("TextButton", {
		Size = UDim2.new(1 / 3, 0, 1, -2),
		Position = UDim2.new((i - 1) / 3, 0, 0, 0),
		BackgroundTransparency = 1,
		Text = tab.label,
		TextColor3 = COLORS.muted,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		AutoButtonColor = false,
	}, tabBar)
	tab.button = btn
	btn.MouseEnter:Connect(function()
		if currentTab ~= tab.key then
			tween(btn, 0.12, { TextColor3 = lighten(COLORS.muted, 0.35) })
		end
	end)
	btn.MouseLeave:Connect(function()
		if currentTab ~= tab.key then
			tween(btn, 0.15, { TextColor3 = COLORS.muted })
		end
	end)
	btn.MouseButton1Click:Connect(function()
		local wasOther = (currentTab ~= tab.key)
		switchTab(tab.key)
		if wasOther and tab.key == "wp" then
			refreshList(true)
		end
	end)
end

local function setCollapsed(state)
	if state == collapsed then
		return
	end
	collapsed = state
	tween(ui.collapseIcon, 0.25, { Rotation = state and 180 or 0 }, Enum.EasingStyle.Back)
	local page = pages[currentTab]
	if state then
		tween(page, 0.12, { GroupTransparency = 1 })
		task.delay(Config.Animations and 0.12 or 0, function()
			if collapsed then
				bodyWrap.Visible = false
			end
		end)
	else
		bodyWrap.Visible = true
		page.GroupTransparency = 1
		tween(page, 0.22, { GroupTransparency = 0 })
	end
end

local function openDialog(dialog)
	if collapsed then
		setCollapsed(false)
	end
	if activeDialog and activeDialog ~= dialog then
		activeDialog.Visible = false
	end
	activeDialog = dialog
	ui.overlay.Visible = true
	ui.overlay.BackgroundTransparency = 1
	tween(ui.overlay, 0.2, { BackgroundTransparency = 0.45 })
	dialog.Visible = true
	local scale = dialog:FindFirstChildOfClass("UIScale")
	scale.Scale = 0.85
	tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
end

local function closeDialog()
	local dialog = activeDialog
	if not dialog then
		return
	end
	activeDialog = nil
	local scale = dialog:FindFirstChildOfClass("UIScale")
	tween(scale, 0.16, { Scale = 0.9 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(ui.overlay, 0.18, { BackgroundTransparency = 1 })
	task.delay(Config.Animations and 0.18 or 0, function()
		if activeDialog == nil then
			ui.overlay.Visible = false
		end
		if dialog ~= activeDialog then
			dialog.Visible = false
		end
	end)
end

-- Icon thu nhỏ (logo trôi nổi, kéo được, bấm để mở lại)
ui.floatIcon = create("Frame", {
	Name = "FloatIcon",
	Size = UDim2.fromOffset(56, 56),
	BackgroundTransparency = 1,
	Visible = false,
}, screenGui)
local floatScale = create("UIScale", { Scale = 0 }, ui.floatIcon)
ui.floatInner = create("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
}, ui.floatIcon)
local floatLogo = buildLogo(ui.floatInner, 56)
local floatStroke = addStroke(floatLogo, COLORS.purpleLight, 1.5, 0.2)
ui.floatBtn = create("TextButton", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Text = "",
	ZIndex = 5,
}, ui.floatIcon)

local floatLoops = {}
local function stopFloatLoops()
	for _, t in ipairs(floatLoops) do
		pcall(function()
			t:Cancel()
		end)
	end
	floatLoops = {}
	ui.floatInner.Position = UDim2.fromOffset(0, 0)
end

local function startFloatLoops()
	stopFloatLoops()
	if not Config.Animations then
		return
	end
	ui.floatInner.Position = UDim2.fromOffset(0, -3)
	local bob = TweenService:Create(
		ui.floatInner,
		TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = UDim2.fromOffset(0, 3) }
	)
	local glow = TweenService:Create(
		floatStroke,
		TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Transparency = 0.85, Thickness = 3.5 }
	)
	bob:Play()
	glow:Play()
	floatLoops = { bob, glow }
end

ui.floatBtn.MouseEnter:Connect(function()
	tween(floatScale, 0.15, { Scale = 1.12 }, Enum.EasingStyle.Back)
end)
ui.floatBtn.MouseLeave:Connect(function()
	tween(floatScale, 0.15, { Scale = 1 })
end)

local function minimizeToIcon()
	if minimized then
		return
	end
	minimized = true
	activeDialog = nil
	ui.overlay.Visible = false
	if ui.confirmDialog then
		ui.confirmDialog.Visible = false
		ui.nameDialog.Visible = false
	end
	ui.floatIcon.Position = windowRoot.Position
	tween(windowScale, 0.2, { Scale = 0.05 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.delay(Config.Animations and 0.2 or 0, function()
		if not minimized then
			return
		end
		windowRoot.Visible = false
		ui.floatIcon.Visible = true
		floatScale.Scale = 0
		tween(floatScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		startFloatLoops()
	end)
end

local function restoreFromIcon()
	if not minimized then
		return
	end
	minimized = false
	stopFloatLoops()
	tween(floatScale, 0.15, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

	-- Đặt cửa sổ tại vị trí icon, kẹp trong màn hình
	local screenSize = screenGui.AbsoluteSize
	local abs = ui.floatIcon.AbsolutePosition - screenGui.AbsolutePosition
	local x = math.clamp(abs.X, 6, math.max(6, screenSize.X - 346))
	local y = math.clamp(abs.Y, 6, math.max(6, screenSize.Y - 320))
	windowRoot.Position = UDim2.fromOffset(x, y)
	windowRoot.Visible = true
	windowScale.Scale = 0.05
	tween(windowScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(Config.Animations and 0.15 or 0, function()
		if not minimized then
			ui.floatIcon.Visible = false
		end
	end)
end

local function setGuiVisible(visible)
	guiHidden = not visible
	local scale = minimized and floatScale or windowScale
	if visible then
		screenGui.Enabled = true
		scale.Scale = 0.85
		tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	else
		tween(scale, 0.15, { Scale = 0.85 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(Config.Animations and 0.15 or 0, function()
			if guiHidden then
				screenGui.Enabled = false
			end
		end)
	end
end

----------------------------------------------------------------
-- DANH SÁCH WAYPOINT
----------------------------------------------------------------
local function teleportTo(pos)
	local hrp = getRoot()
	if not hrp then
		notify("Chưa có nhân vật để teleport", COLORS.red)
		return false
	end
	local rotation = hrp.CFrame - hrp.CFrame.Position
	hrp.CFrame = CFrame.new(pos) * rotation
	hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
	hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
	return true
end

local function updateCount()
	ui.listHeader.Text = string.format("%d vị trí", #waypoints)
end

local function removeWaypoint(wp, row)
	local index = table.find(waypoints, wp)
	if not index then
		return
	end
	table.remove(waypoints, index)
	persist()
	updateCount()
	notify("Đã xoá: " .. wp.name, COLORS.amber)
	if row and row.Parent and Config.Animations then
		row.ClipsDescendants = true
		tween(row, 0.2, { Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1 })
		task.delay(0.22, function()
			refreshList()
		end)
	else
		refreshList()
	end
end

local function animateRowIn(row, inner, label, buttons, delay)
	row.BackgroundTransparency = 1
	inner.Position = UDim2.fromOffset(16, 0)
	label.TextTransparency = 1
	for _, b in ipairs(buttons) do
		b.BackgroundTransparency = 1
		b.TextTransparency = 1
	end
	task.delay(delay, function()
		if not row.Parent then
			return
		end
		tween(row, 0.25, { BackgroundTransparency = 0 })
		tween(inner, 0.35, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)
		tween(label, 0.25, { TextTransparency = 0 })
		for _, b in ipairs(buttons) do
			tween(b, 0.25, { BackgroundTransparency = 0, TextTransparency = 0 })
		end
	end)
end

refreshList = function(animate)
	for _, child in ipairs(ui.listFrame:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	updateCount()

	if #waypoints == 0 then
		local empty = create("TextLabel", {
			Size = UDim2.new(1, 0, 0, 60),
			BackgroundTransparency = 1,
			Text = "Chưa có waypoint nào.\nBấm  ＋ Lưu  để lưu vị trí đang đứng.",
			TextColor3 = COLORS.muted,
			Font = Enum.Font.Gotham,
			TextSize = 12,
			TextTransparency = 1,
		}, ui.listFrame)
		tween(empty, 0.3, { TextTransparency = 0 })
		return
	end

	local scrollTo = nil
	for index, wp in ipairs(waypoints) do
		local row = create("Frame", {
			Size = UDim2.new(1, 0, 0, 42),
			BackgroundColor3 = COLORS.row,
			BorderSizePixel = 0,
			LayoutOrder = index,
		}, ui.listFrame)
		addCorner(row, 8)

		local inner = create("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
		}, row)

		local accent = create("Frame", {
			Size = UDim2.new(0, 3, 1, -16),
			Position = UDim2.new(0, 0, 0, 8),
			BackgroundColor3 = COLORS.purple,
			BorderSizePixel = 0,
		}, inner)
		addCorner(accent, 2)

		local label = create("TextLabel", {
			Size = UDim2.new(1, -134, 1, 0),
			Position = UDim2.fromOffset(12, 0),
			BackgroundTransparency = 1,
			RichText = true,
			Text = string.format(
				'<b>%s</b>\n<font color="#9CA3AF" size="11">%s, %s, %s</font>',
				escapeRich(wp.name),
				fmtNum(wp.pos.X),
				fmtNum(wp.pos.Y),
				fmtNum(wp.pos.Z)
			),
			TextColor3 = COLORS.text,
			Font = Enum.Font.Code,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, inner)

		local tpBtn = makeButton(inner, "🚀", COLORS.blue, 40, 28)
		tpBtn.Position = UDim2.new(1, -122, 0.5, -14)
		local cpBtn = makeButton(inner, "📋", COLORS.purple, 34, 28)
		cpBtn.Position = UDim2.new(1, -78, 0.5, -14)
		local delBtn = makeButton(inner, "🗑", COLORS.red, 34, 28)
		delBtn.Position = UDim2.new(1, -40, 0.5, -14)
		tpBtn.TextSize = 15
		cpBtn.TextSize = 15
		delBtn.TextSize = 15

		tpBtn.MouseButton1Click:Connect(function()
			if teleportTo(wp.pos) then
				notify("Đã teleport tới: " .. wp.name, COLORS.green)
			end
		end)
		cpBtn.MouseButton1Click:Connect(function()
			local text = formatPos(wp.pos)
			if copyToClipboard(text) then
				notify("Đã copy: " .. text, COLORS.green)
			else
				notify("Executor không hỗ trợ clipboard", COLORS.red)
			end
		end)
		delBtn.MouseButton1Click:Connect(function()
			removeWaypoint(wp, row)
		end)

		if Config.Animations and (animate == true or animate == wp.name) then
			local delay = (animate == true) and ((index - 1) * 0.04) or 0
			animateRowIn(row, inner, label, { tpBtn, cpBtn, delBtn }, delay)
		end
		if animate == wp.name then
			scrollTo = index
		end
	end

	if scrollTo then
		task.delay(0.05, function()
			if ui.listFrame.Parent then
				ui.listFrame.CanvasPosition = Vector2.new(0, (scrollTo - 1) * 46)
			end
		end)
	end
end

----------------------------------------------------------------
-- HÀNH ĐỘNG
----------------------------------------------------------------
local function copyActive()
	local pos = getActivePosition()
	if not pos then
		notify("Chưa có nhân vật", COLORS.red)
		return
	end
	local text = formatPos(pos)
	if copyToClipboard(text) then
		notify("Đã copy: " .. text, COLORS.green)
		flashPos(COLORS.green)
	else
		notify("Executor không hỗ trợ clipboard", COLORS.red)
		flashPos(COLORS.red)
	end
end

local function setPickMode(enabled)
	pickMode = enabled
	if enabled then
		ui.pickBtn.Text = "🎯 Chọn: BẬT"
		ui.pickBtn.TextColor3 = Color3.fromRGB(30, 30, 30)
		setButtonColor(ui.pickBtn, COLORS.amber)
		notify("Click vào map để chọn điểm", COLORS.amber)
	else
		picked = nil
		clearMarker()
		ui.pickBtn.Text = "🎯 Chọn: TẮT"
		ui.pickBtn.TextColor3 = Color3.new(1, 1, 1)
		setButtonColor(ui.pickBtn, COLORS.gray)
	end
end

local function pickAt(screenPos)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local ray = camera:ScreenPointToRay(screenPos.X, screenPos.Y)
	local ignore = {}
	if player.Character then
		ignore[#ignore + 1] = player.Character
	end
	if marker then
		ignore[#ignore + 1] = marker
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local result = Workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
	if not result then
		notify("Không bắn trúng vật thể nào", COLORS.red)
		return
	end
	picked = result.Position + Vector3.new(0, Config.PickHeightOffset, 0)
	setMarker(result.Position)
	notify("Đã chọn: " .. formatPos(picked), COLORS.amber)
	flashPos(COLORS.amber)
end

local function parseNumbers(text)
	local numbers = {}
	for token in tostring(text):gmatch("%-?%d+%.?%d*") do
		numbers[#numbers + 1] = tonumber(token)
	end
	return numbers
end

-- Mở hộp thoại đặt tên để lưu vị trí
local pendingPos = nil
local function openSaveDialog()
	local pos, source = getActivePosition()
	if not pos then
		notify("Chưa có nhân vật", COLORS.red)
		return
	end
	pendingPos = pos
	ui.nameCoords.Text = (source == "picked" and "📌 " or "📍 ") .. formatPos(pos)
	ui.nameInput.Text = ""
	ui.nameInput.PlaceholderText = nextAutoName()
	openDialog(ui.nameDialog)
	task.delay(Config.Animations and 0.28 or 0.05, function()
		if activeDialog == ui.nameDialog then
			pcall(function()
				ui.nameInput:CaptureFocus()
			end)
		end
	end)
end

local function commitSave()
	if not pendingPos then
		closeDialog()
		return
	end
	local name = sanitizeName(ui.nameInput.Text)
	if name == "" then
		name = nextAutoName()
	end
	local existing = findWaypoint(name)
	if existing then
		waypoints[existing].pos = pendingPos
		notify("Đã cập nhật: " .. name, COLORS.green)
	else
		waypoints[#waypoints + 1] = { name = name, pos = pendingPos }
		notify("Đã lưu: " .. name, COLORS.green)
	end
	pendingPos = nil
	closeDialog()
	persist()
	refreshList(name)
end

local function cleanup()
	for _, connection in ipairs(connections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	connections = {}
	for _, t in ipairs(loopTweens) do
		pcall(function()
			t:Cancel()
		end)
	end
	loopTweens = {}
	stopFloatLoops()
	clearMarker()
	if screenGui then
		screenGui:Destroy()
	end
	if env.__PlayerCoordinatesCleanup == cleanup then
		env.__PlayerCoordinatesCleanup = nil
	end
end
env.__PlayerCoordinatesCleanup = cleanup

----------------------------------------------------------------
-- KẾT NỐI SỰ KIỆN GIAO DIỆN
----------------------------------------------------------------
track(ui.copyBtn.MouseButton1Click:Connect(copyActive))

track(ui.formatBtn.MouseButton1Click:Connect(function()
	formatIndex = formatIndex % #FORMATS + 1
	ui.formatBtn.Text = "🔀 " .. FORMATS[formatIndex].label
	notify("Dạng copy: " .. FORMATS[formatIndex].label, COLORS.text)
end))

track(ui.pickBtn.MouseButton1Click:Connect(function()
	setPickMode(not pickMode)
end))

track(ui.saveBtn.MouseButton1Click:Connect(openSaveDialog))
track(ui.addBtn.MouseButton1Click:Connect(openSaveDialog))
track(ui.nameSave.MouseButton1Click:Connect(commitSave))
track(ui.nameCancel.MouseButton1Click:Connect(function()
	pendingPos = nil
	closeDialog()
end))
track(ui.nameInput.FocusLost:Connect(function(enterPressed)
	if enterPressed and activeDialog == ui.nameDialog then
		commitSave()
	end
end))

track(ui.goBtn.MouseButton1Click:Connect(function()
	local x, y, z = tonumber(ui.xBox.Text), tonumber(ui.yBox.Text), tonumber(ui.zBox.Text)
	if not (x and y and z) then
		notify("Nhập đủ X, Y, Z (dạng số)", COLORS.red)
		return
	end
	if teleportTo(Vector3.new(x, y, z)) then
		notify("Đã teleport tới " .. fmtNum(x) .. ", " .. fmtNum(y) .. ", " .. fmtNum(z), COLORS.green)
	end
end))

-- Dán "1, 2, 3" hoặc "Vector3.new(1, 2, 3)" vào ô X sẽ tự điền cả 3 ô
track(ui.xBox.FocusLost:Connect(function()
	local numbers = parseNumbers(ui.xBox.Text)
	if #numbers >= 3 then
		ui.xBox.Text = tostring(numbers[1])
		ui.yBox.Text = tostring(numbers[2])
		ui.zBox.Text = tostring(numbers[3])
	end
end))

track(ui.exportBtn.MouseButton1Click:Connect(function()
	local text = buildExportText()
	if not text then
		notify("Chưa có waypoint để export", COLORS.red)
		return
	end
	if copyToClipboard(text) then
		notify(string.format("Đã copy bảng Lua (%d waypoint)", #waypoints), COLORS.green)
	else
		notify("Executor không hỗ trợ clipboard", COLORS.red)
	end
end))

-- Nút điều khiển cửa sổ
track(ui.collapseBtn.MouseButton1Click:Connect(function()
	setCollapsed(not collapsed)
end))
track(ui.minimizeBtn.MouseButton1Click:Connect(minimizeToIcon))
track(ui.closeBtn.MouseButton1Click:Connect(function()
	openDialog(ui.confirmDialog)
end))
track(ui.confirmNo.MouseButton1Click:Connect(closeDialog))
track(ui.confirmYes.MouseButton1Click:Connect(function()
	persist()
	closeDialog()
	tween(windowScale, 0.2, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.delay(Config.Animations and 0.22 or 0, cleanup)
end))

----------------------------------------------------------------
-- KÉO THẢ (UserInputService — hỗ trợ cả chuột và cảm ứng)
----------------------------------------------------------------
local function makeDraggable(handle, target, onTap)
	local dragging = false
	local moved = false
	local dragStart, startPos

	track(handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			dragStart = input.Position
			startPos = target.Position
			local changedConn
			changedConn = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					changedConn:Disconnect()
					if not moved and onTap then
						onTap()
					end
				end
			end)
		end
	end))

	track(UserInputService.InputChanged:Connect(function(input)
		if dragging
			and (input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			if delta.Magnitude > 5 then
				moved = true
			end
			if moved then
				target.Position = UDim2.new(
					startPos.X.Scale,
					startPos.X.Offset + delta.X,
					startPos.Y.Scale,
					startPos.Y.Offset + delta.Y
				)
			end
		end
	end))
end

makeDraggable(titleBar, windowRoot, nil)
makeDraggable(ui.floatBtn, ui.floatIcon, restoreFromIcon)

----------------------------------------------------------------
-- PHÍM TẮT + CLICK CHỌN ĐIỂM
----------------------------------------------------------------
local taps = {}

track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if Config.ToggleKey and input.KeyCode == Config.ToggleKey then
		setGuiVisible(guiHidden)
		return
	end
	if Config.CopyKey and input.KeyCode == Config.CopyKey then
		copyActive()
		return
	end
	if pickMode
		and (input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch) then
		taps[input] = { pos = input.Position, time = os.clock() }
	end
end))

-- Chỉ tính là "click" khi nhả nhanh và gần như không di chuyển (tránh nhầm với xoay camera)
track(UserInputService.InputEnded:Connect(function(input)
	local tap = taps[input]
	if not tap then
		return
	end
	taps[input] = nil
	if os.clock() - tap.time > 0.35 then
		return
	end
	local moved = Vector2.new(input.Position.X - tap.pos.X, input.Position.Y - tap.pos.Y).Magnitude
	if moved > 12 then
		return
	end
	pickAt(input.Position)
end))

----------------------------------------------------------------
-- VÒNG CẬP NHẬT
----------------------------------------------------------------
local DIRECTIONS = { "N", "NE", "E", "SE", "S", "SW", "W", "NW" }
local function compassName(deg)
	return DIRECTIONS[math.floor(((deg + 22.5) % 360) / 45) + 1]
end

local accumulator = 0
local lastSaveText = nil

track(RunService.RenderStepped:Connect(function(dt)
	local pos, source = getActivePosition()
	if pos then
		ui.posLabel.Text = string.format("X:%s Y:%s Z:%s", fmtNum(pos.X), fmtNum(pos.Y), fmtNum(pos.Z))
		ui.posLabel.TextColor3 = (source == "picked") and COLORS.amber or COLORS.text
	else
		ui.posLabel.Text = "Đang chờ nhân vật..."
		ui.posLabel.TextColor3 = COLORS.muted
	end

	accumulator = accumulator + dt
	if accumulator < 0.1 then
		return
	end
	accumulator = 0

	-- Nút lưu đổi chữ theo nguồn tọa độ
	local saveText = (source == "picked") and "📌 Lưu điểm đã chọn" or "💾 Lưu vị trí đang đứng"
	if saveText ~= lastSaveText then
		lastSaveText = saveText
		ui.saveBtn.Text = saveText
	end

	local hrp = getRoot()
	if not (hrp and pos) then
		ui.infoLabel.Text = ""
		return
	end

	-- Hướng nhìn (0° = hướng -Z, 90° = hướng +X)
	local look = hrp.CFrame.LookVector
	local heading = math.deg(math.atan2(look.X, -look.Z)) % 360

	-- Độ cao so với mặt đất bên dưới nhân vật
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { player.Character }
	local groundHit = Workspace:Raycast(hrp.Position, Vector3.new(0, -2000, 0), rayParams)
	local heightText = groundHit and fmtNum(hrp.Position.Y - groundHit.Position.Y) or "--"

	-- Waypoint gần nhất
	local nearestName, nearestDist = nil, math.huge
	for _, wp in ipairs(waypoints) do
		local dist = (wp.pos - pos).Magnitude
		if dist < nearestDist then
			nearestName, nearestDist = wp.name, dist
		end
	end
	local nearestText = nearestName
		and string.format("Gần nhất: %s (%s)", nearestName, fmtNum(nearestDist))
		or "Gần nhất: --"

	ui.infoLabel.Text = string.format(
		"Hướng: %d° %s  •  Cao: %s\n%s",
		math.floor(heading + 0.5) % 360,
		compassName(heading),
		heightText,
		nearestText
	)
end))

----------------------------------------------------------------
-- KHỞI ĐỘNG
----------------------------------------------------------------
loadInitialWaypoints()
refreshList()
switchTab("pos", true)

windowScale.Scale = 0.85
tween(windowScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
