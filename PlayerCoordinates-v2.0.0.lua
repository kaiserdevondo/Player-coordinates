----------------------------------------------------------------
-- CONFIG
----------------------------------------------------------------
local Config = {
	-- Phím tắt (đặt = nil để tắt phím đó)
	ToggleKey = Enum.KeyCode.RightShift,
	CopyKey = Enum.KeyCode.RightControl,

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
local function track(connection)
	connections[#connections + 1] = connection
	return connection
end

----------------------------------------------------------------
-- TIỆN ÍCH
----------------------------------------------------------------
local COLORS = {
	bg = Color3.fromRGB(24, 24, 28),
	panel = Color3.fromRGB(36, 36, 44),
	row = Color3.fromRGB(34, 34, 42),
	input = Color3.fromRGB(44, 44, 54),
	text = Color3.fromRGB(240, 240, 245),
	muted = Color3.fromRGB(156, 163, 175),
	purple = Color3.fromRGB(110, 86, 230),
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
	end
	marker.Position = pos
end

local function clearMarker()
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
-- GIAO DIỆN
----------------------------------------------------------------
local screenGui = create("ScreenGui", {
	Name = "PosViewerGui",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local mainFrame = create("Frame", {
	Name = "Main",
	Size = UDim2.fromOffset(340, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	Position = UDim2.new(0.5, -170, 0.05, 0),
	BackgroundColor3 = COLORS.bg,
	BorderSizePixel = 0,
	Active = true,
}, screenGui)
addCorner(mainFrame, 10)
create("UIStroke", { Color = Color3.fromRGB(60, 60, 72), Thickness = 1 }, mainFrame)
create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, mainFrame)

-- Thanh tiêu đề (kéo thả bằng UserInputService, dùng được trên mobile)
local titleBar = create("Frame", {
	Name = "TitleBar",
	Size = UDim2.new(1, 0, 0, 36),
	BackgroundColor3 = COLORS.panel,
	BorderSizePixel = 0,
	Active = true,
	LayoutOrder = 1,
}, mainFrame)
addCorner(titleBar, 10)

create("TextLabel", {
	Size = UDim2.new(1, -90, 1, 0),
	Position = UDim2.fromOffset(12, 0),
	BackgroundTransparency = 1,
	Text = "📍 Player Coordinates",
	TextColor3 = COLORS.text,
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
}, titleBar)

local minimizeBtn = create("TextButton", {
	Size = UDim2.fromOffset(28, 24),
	Position = UDim2.new(1, -70, 0.5, -12),
	BackgroundColor3 = COLORS.gray,
	Text = "–",
	TextColor3 = COLORS.text,
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	BorderSizePixel = 0,
}, titleBar)
addCorner(minimizeBtn, 6)

local closeBtn = create("TextButton", {
	Size = UDim2.fromOffset(28, 24),
	Position = UDim2.new(1, -38, 0.5, -12),
	BackgroundColor3 = COLORS.red,
	Text = "X",
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBold,
	TextSize = 12,
	BorderSizePixel = 0,
}, titleBar)
addCorner(closeBtn, 6)

-- Phần thân
local body = create("Frame", {
	Name = "Body",
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	LayoutOrder = 2,
}, mainFrame)
create("UIPadding", {
	PaddingTop = UDim.new(0, 8),
	PaddingBottom = UDim.new(0, 12),
	PaddingLeft = UDim.new(0, 12),
	PaddingRight = UDim.new(0, 12),
}, body)
create("UIListLayout", {
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 6),
}, body)

local orderCounter = 0
local function nextOrder()
	orderCounter = orderCounter + 1
	return orderCounter
end

local function makeRow(height)
	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, height),
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(),
	}, body)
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
		BackgroundColor3 = color,
		Text = text,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		BorderSizePixel = 0,
	}, parent)
	addCorner(btn, 6)
	return btn
end

local function makeBox(parent, placeholder, width)
	local box = create("TextBox", {
		Size = UDim2.fromOffset(width, 28),
		BackgroundColor3 = COLORS.input,
		Text = "",
		PlaceholderText = placeholder,
		PlaceholderColor3 = COLORS.muted,
		TextColor3 = COLORS.text,
		Font = Enum.Font.Code,
		TextSize = 12,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
	}, parent)
	addCorner(box, 6)
	return box
end

-- Dòng tọa độ + thông tin
local posLabel = create("TextLabel", {
	Size = UDim2.new(1, 0, 0, 26),
	BackgroundColor3 = COLORS.panel,
	Text = "Đang chờ nhân vật...",
	TextColor3 = COLORS.text,
	Font = Enum.Font.Code,
	TextSize = 14,
	BorderSizePixel = 0,
	LayoutOrder = nextOrder(),
}, body)
addCorner(posLabel, 6)

local infoLabel = create("TextLabel", {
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
}, body)

-- Hàng 1: Copy | Dạng copy | Chọn điểm
local row1 = makeRow(28)
local copyBtn = makeButton(row1, "Copy", COLORS.blue, 96)
local formatBtn = makeButton(row1, "Dạng: " .. FORMATS[formatIndex].label, COLORS.purple, 112)
local pickBtn = makeButton(row1, "Chọn: TẮT", COLORS.gray, 96)

-- Hàng 2: Tên + Save
local row2 = makeRow(28)
local nameBox = makeBox(row2, "Tên vị trí (bỏ trống = tự đặt)", 226)
local saveBtn = makeButton(row2, "Save", COLORS.green, 84)

-- Hàng 3: nhập X Y Z + Go
local row3 = makeRow(28)
local xBox = makeBox(row3, "X", 70)
local yBox = makeBox(row3, "Y", 70)
local zBox = makeBox(row3, "Z", 70)
local goBtn = makeButton(row3, "Go", COLORS.blue, 88)

-- Hàng 4: tiêu đề danh sách + Export
local row4 = makeRow(26)
local listHeader = create("TextLabel", {
	Size = UDim2.fromOffset(190, 26),
	BackgroundTransparency = 1,
	Text = "Waypoints (0)",
	TextColor3 = COLORS.text,
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
}, row4)
local exportBtn = makeButton(row4, "Export (Lua)", COLORS.purple, 120, 26)

-- Danh sách waypoint
local listFrame = create("ScrollingFrame", {
	Size = UDim2.new(1, 0, 0, 150),
	BackgroundColor3 = COLORS.panel,
	BorderSizePixel = 0,
	ScrollBarThickness = 4,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	LayoutOrder = nextOrder(),
}, body)
addCorner(listFrame, 6)
create("UIPadding", {
	PaddingTop = UDim.new(0, 4),
	PaddingBottom = UDim.new(0, 4),
	PaddingLeft = UDim.new(0, 4),
	PaddingRight = UDim.new(0, 8),
}, listFrame)
create("UIListLayout", {
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 4),
}, listFrame)

-- Dòng trạng thái
local hints = {}
if Config.ToggleKey then
	hints[#hints + 1] = Config.ToggleKey.Name .. ": ẩn/hiện"
end
if Config.CopyKey then
	hints[#hints + 1] = Config.CopyKey.Name .. ": copy nhanh"
end
local defaultStatus = table.concat(hints, "  •  ")

local statusLabel = create("TextLabel", {
	Size = UDim2.new(1, 0, 0, 16),
	BackgroundTransparency = 1,
	Text = defaultStatus,
	TextColor3 = COLORS.muted,
	Font = Enum.Font.Gotham,
	TextSize = 11,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	LayoutOrder = nextOrder(),
}, body)

local notifyToken = 0
local function notify(text, color)
	notifyToken = notifyToken + 1
	local myToken = notifyToken
	statusLabel.Text = text
	statusLabel.TextColor3 = color or COLORS.text
	task.delay(2.5, function()
		if notifyToken == myToken and statusLabel.Parent then
			statusLabel.Text = defaultStatus
			statusLabel.TextColor3 = COLORS.muted
		end
	end)
end

----------------------------------------------------------------
-- HỘP THOẠI XÁC NHẬN TẮT SCRIPT
----------------------------------------------------------------
local dimmer = create("Frame", {
	Name = "ConfirmDim",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.45,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
	ZIndex = 50,
}, screenGui)

local dialog = create("Frame", {
	Size = UDim2.fromOffset(300, 150),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundColor3 = COLORS.bg,
	BorderSizePixel = 0,
}, dimmer)
addCorner(dialog, 10)
create("UIStroke", { Color = Color3.fromRGB(60, 60, 72), Thickness = 1 }, dialog)

create("TextLabel", {
	Size = UDim2.new(1, -24, 0, 24),
	Position = UDim2.fromOffset(12, 12),
	BackgroundTransparency = 1,
	Text = "Tắt script?",
	TextColor3 = COLORS.text,
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	TextXAlignment = Enum.TextXAlignment.Left,
}, dialog)

create("TextLabel", {
	Size = UDim2.new(1, -24, 0, 56),
	Position = UDim2.fromOffset(12, 40),
	BackgroundTransparency = 1,
	Text = "Bảng sẽ đóng và script dừng chạy. Các waypoint đã được lưu (nếu executor hỗ trợ ghi file).",
	TextColor3 = COLORS.muted,
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
}, dialog)

local confirmYes = makeButton(dialog, "Tắt script", COLORS.red, 130, 32)
confirmYes.Position = UDim2.new(0, 12, 1, -44)
local confirmNo = makeButton(dialog, "Huỷ", COLORS.gray, 130, 32)
confirmNo.Position = UDim2.new(1, -142, 1, -44)

----------------------------------------------------------------
-- DANH SÁCH WAYPOINT (VẼ LẠI GIAO DIỆN)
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

local refreshList

local function deleteWaypoint(index)
	local wp = waypoints[index]
	if not wp then
		return
	end
	table.remove(waypoints, index)
	persist()
	refreshList()
	notify("Đã xoá: " .. wp.name, COLORS.amber)
end

refreshList = function()
	for _, child in ipairs(listFrame:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	listHeader.Text = string.format("Waypoints (%d)", #waypoints)

	if #waypoints == 0 then
		create("TextLabel", {
			Size = UDim2.new(1, 0, 0, 40),
			BackgroundTransparency = 1,
			Text = "Chưa có waypoint nào.\nBấm Save để lưu vị trí hiện tại.",
			TextColor3 = COLORS.muted,
			Font = Enum.Font.Gotham,
			TextSize = 12,
		}, listFrame)
		return
	end

	for index, wp in ipairs(waypoints) do
		local row = create("Frame", {
			Size = UDim2.new(1, 0, 0, 40),
			BackgroundColor3 = COLORS.row,
			BorderSizePixel = 0,
			LayoutOrder = index,
		}, listFrame)
		addCorner(row, 6)

		create("TextLabel", {
			Size = UDim2.new(1, -130, 1, 0),
			Position = UDim2.fromOffset(8, 0),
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
		}, row)

		local tpBtn = makeButton(row, "TP", COLORS.blue, 40, 26)
		tpBtn.Position = UDim2.new(1, -118, 0.5, -13)
		local cpBtn = makeButton(row, "Cp", COLORS.purple, 32, 26)
		cpBtn.Position = UDim2.new(1, -74, 0.5, -13)
		local delBtn = makeButton(row, "Del", COLORS.red, 32, 26)
		delBtn.Position = UDim2.new(1, -38, 0.5, -13)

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
			deleteWaypoint(index)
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
	else
		notify("Executor không hỗ trợ clipboard", COLORS.red)
	end
end

local function setPickMode(enabled)
	pickMode = enabled
	if enabled then
		pickBtn.Text = "Chọn: BẬT"
		pickBtn.BackgroundColor3 = COLORS.amber
		pickBtn.TextColor3 = Color3.fromRGB(30, 30, 30)
		notify("Click vào map để chọn điểm", COLORS.amber)
	else
		picked = nil
		clearMarker()
		pickBtn.Text = "Chọn: TẮT"
		pickBtn.BackgroundColor3 = COLORS.gray
		pickBtn.TextColor3 = Color3.new(1, 1, 1)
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
end

local function parseNumbers(text)
	local numbers = {}
	for token in tostring(text):gmatch("%-?%d+%.?%d*") do
		numbers[#numbers + 1] = tonumber(token)
	end
	return numbers
end

----------------------------------------------------------------
-- KẾT NỐI SỰ KIỆN GIAO DIỆN
----------------------------------------------------------------
track(copyBtn.MouseButton1Click:Connect(copyActive))

track(formatBtn.MouseButton1Click:Connect(function()
	formatIndex = formatIndex % #FORMATS + 1
	formatBtn.Text = "Dạng: " .. FORMATS[formatIndex].label
	notify("Dạng copy: " .. FORMATS[formatIndex].label, COLORS.text)
end))

track(pickBtn.MouseButton1Click:Connect(function()
	setPickMode(not pickMode)
end))

track(saveBtn.MouseButton1Click:Connect(function()
	local pos, source = getActivePosition()
	if not pos then
		notify("Chưa có nhân vật", COLORS.red)
		return
	end
	local name = sanitizeName(nameBox.Text)
	if name == "" then
		name = nextAutoName()
	end
	local existing = findWaypoint(name)
	if existing then
		waypoints[existing].pos = pos
		notify("Đã cập nhật: " .. name, COLORS.green)
	else
		waypoints[#waypoints + 1] = { name = name, pos = pos }
		notify("Đã lưu: " .. name .. (source == "picked" and " (điểm chọn)" or ""), COLORS.green)
	end
	nameBox.Text = ""
	persist()
	refreshList()
end))

track(goBtn.MouseButton1Click:Connect(function()
	local x, y, z = tonumber(xBox.Text), tonumber(yBox.Text), tonumber(zBox.Text)
	if not (x and y and z) then
		notify("Nhập đủ X, Y, Z (dạng số)", COLORS.red)
		return
	end
	if teleportTo(Vector3.new(x, y, z)) then
		notify("Đã teleport tới " .. fmtNum(x) .. ", " .. fmtNum(y) .. ", " .. fmtNum(z), COLORS.green)
	end
end))

-- Dán "1, 2, 3" hoặc "Vector3.new(1, 2, 3)" vào ô X sẽ tự điền cả 3 ô
track(xBox.FocusLost:Connect(function()
	local numbers = parseNumbers(xBox.Text)
	if #numbers >= 3 then
		xBox.Text = tostring(numbers[1])
		yBox.Text = tostring(numbers[2])
		zBox.Text = tostring(numbers[3])
	end
end))

track(exportBtn.MouseButton1Click:Connect(function()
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

track(minimizeBtn.MouseButton1Click:Connect(function()
	body.Visible = not body.Visible
	minimizeBtn.Text = body.Visible and "–" or "+"
end))

local function cleanup()
	for _, connection in ipairs(connections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	connections = {}
	clearMarker()
	if screenGui then
		screenGui:Destroy()
	end
	if env.__PlayerCoordinatesCleanup == cleanup then
		env.__PlayerCoordinatesCleanup = nil
	end
end
env.__PlayerCoordinatesCleanup = cleanup

track(closeBtn.MouseButton1Click:Connect(function()
	dimmer.Visible = true
end))
track(confirmNo.MouseButton1Click:Connect(function()
	dimmer.Visible = false
end))
track(confirmYes.MouseButton1Click:Connect(function()
	persist()
	cleanup()
end))

----------------------------------------------------------------
-- KÉO THẢ BẢNG (UserInputService — hỗ trợ cả chuột và cảm ứng)
----------------------------------------------------------------
local dragging = false
local dragStart, startPos

track(titleBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = mainFrame.Position
		local changedConn
		changedConn = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
				changedConn:Disconnect()
			end
		end)
	end
end))

track(UserInputService.InputChanged:Connect(function(input)
	if dragging
		and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - dragStart
		mainFrame.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + delta.X,
			startPos.Y.Scale,
			startPos.Y.Offset + delta.Y
		)
	end
end))

----------------------------------------------------------------
-- PHÍM TẮT + CLICK CHỌN ĐIỂM
----------------------------------------------------------------
local taps = {}

track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if Config.ToggleKey and input.KeyCode == Config.ToggleKey then
		screenGui.Enabled = not screenGui.Enabled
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

track(RunService.RenderStepped:Connect(function(dt)
	local pos, source = getActivePosition()
	if pos then
		posLabel.Text = string.format("X:%s Y:%s Z:%s", fmtNum(pos.X), fmtNum(pos.Y), fmtNum(pos.Z))
		posLabel.TextColor3 = (source == "picked") and COLORS.amber or COLORS.text
	else
		posLabel.Text = "Đang chờ nhân vật..."
		posLabel.TextColor3 = COLORS.muted
	end

	accumulator = accumulator + dt
	if accumulator < 0.1 then
		return
	end
	accumulator = 0

	local hrp = getRoot()
	if not (hrp and pos) then
		infoLabel.Text = ""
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

	infoLabel.Text = string.format(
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
