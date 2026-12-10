local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Xoá UI cũ nếu chạy lại script
if playerGui:FindFirstChild("PosViewerGui") then
	playerGui.PosViewerGui:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "PosViewerGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 290, 0, 42)
frame.Position = UDim2.new(0.5, -145, 0.05, 0)
frame.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true -- Kéo thả UI dễ dàng
frame.Parent = screenGui

local frameCorner = Instance.new("UICorner")
frameCorner.CornerRadius = UDim.new(0, 8)
frameCorner.Parent = frame

local posLabel = Instance.new("TextLabel")
posLabel.Size = UDim2.new(1, -82, 1, 0)
posLabel.Position = UDim2.new(0, 10, 0, 0)
posLabel.BackgroundTransparency = 1
posLabel.TextColor3 = Color3.fromRGB(240, 240, 245)
posLabel.Font = Enum.Font.Code
posLabel.TextSize = 13
posLabel.TextXAlignment = Enum.TextXAlignment.Left
posLabel.Text = "X: 0.0, Y: 0.0, Z: 0.0"
posLabel.Parent = frame

local copyBtn = Instance.new("TextButton")
copyBtn.Size = UDim2.new(0, 66, 0, 28)
copyBtn.Position = UDim2.new(1, -74, 0.5, -14)
copyBtn.BackgroundColor3 = Color3.fromRGB(0, 145, 255)
copyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
copyBtn.Font = Enum.Font.GothamBold
copyBtn.TextSize = 12
copyBtn.Text = "Copy"
copyBtn.Parent = frame

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 6)
btnCorner.Parent = copyBtn

local currentCoordsText = "0, 0, 0"
local currentCFrameText = "CFrame.new(0, 0, 0)"

local function getRootPart()
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

-- Hàm copy tương thích nhiều executor
local function copyToClipboard(text)
	local clipboardFn = setclipboard or toclipboard or (syn and syn.write_clipboard) or (Clipboard and Clipboard.set)
	if clipboardFn then
		clipboardFn(text)
		return true
	end
	return false
end

copyBtn.MouseButton1Click:Connect(function()
	-- Đổi sang currentCFrameText nếu muốn copy dạng CFrame.new(...)
	local ok = copyToClipboard(currentCoordsText)
	if ok then
		copyBtn.Text = "Copied!"
		copyBtn.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
	else
		copyBtn.Text = "No Clip"
		copyBtn.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
	end
	task.wait(1)
	copyBtn.Text = "Copy"
	copyBtn.BackgroundColor3 = Color3.fromRGB(0, 145, 255)
end)

RunService.RenderStepped:Connect(function()
	local hrp = getRootPart()
	if hrp then
		local pos = hrp.Position
		local x = math.floor(pos.X * 10) / 10
		local y = math.floor(pos.Y * 10) / 10
		local z = math.floor(pos.Z * 10) / 10

		posLabel.Text = string.format("X:%.1f Y:%.1f Z:%.1f", x, y, z)
		currentCoordsText = string.format("%.1f, %.1f, %.1f", x, y, z)
		currentCFrameText = string.format("CFrame.new(%.1f, %.1f, %.1f)", x, y, z)
	else
		posLabel.Text = "Waiting character..."
	end
end)
