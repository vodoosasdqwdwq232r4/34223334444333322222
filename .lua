-- =================================================================
-- NEROHOLE TACTICAL HUB [ALL FEATURES + STABLE ESP + FOV PAD]
-- Authors: Nazik & Jura
-- =================================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

local function getCamera()
	return workspace.CurrentCamera
end

local function waitForPlayerGui()
	if gethui then
		local ok, hui = pcall(gethui)
		if ok and hui then return hui end
	end
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if pg then return pg end
	local okWait, waited = pcall(function()
		return LocalPlayer:WaitForChild("PlayerGui", 10)
	end)
	return (okWait and waited) or game:GetService("CoreGui")
end

local PlayerGui = waitForPlayerGui()
if PlayerGui:FindFirstChild("NeroHoleTacticalHub") then
	pcall(function() PlayerGui.NeroHoleTacticalHub:Destroy() end)
end
pcall(function()
	RunService:UnbindFromRenderStep("NeroHoleLoop")
end)

local HasDrawing = typeof(Drawing) == "table" and type(Drawing.new) == "function"
local function safeDrawingNew(kind)
	if not HasDrawing then return nil end
	local ok, obj = pcall(Drawing.new, kind)
	return ok and obj or nil
end

local CurrentLanguage = "UA"
local IsDarkMode = true

local Translations = {
	UA = {
		Combat = "Бій",
		Visuals = "Візуали",
		CharTab = "Персонаж",
		Keys = "Клавіші",
		Configs = "Конфіги",
		Service = "Сервіс",
		Radar = "Радар",
		CameraFOV = "FOV Камери",
		LockMenu = "Закріпити Меню",
		LockFOV = "Заблокувати зсув FOV",
		StreamProof = "StreamProof",
		Aimbot = "Аімбот (ПКМ Lock)",
		Aimbot360 = "Аім 360",
		AutoFire = "Автострільба",
		TeamCheck = "Team Check",
		VisibleCheck = "Visible Check",
		FOVRadius = "Радіус FOV",
		HeadChance = "Шанс на Голову (%)",
		BodyChance = "Шанс на Тіло (%)",
		Boxes = "Бокси ESP",
		HPBar = "HP Bar",
		Skeleton = "Скелет (Skeleton)",
		Lines = "Лінії (Tracers)",
		Distance = "Дистанція (м)",
		RGB_FOV = "RGB Колір FOV",
		RGB_Menu = "Фулл Меню RGB",
		RGB_ESP = "RGB Підсвітка ESP",
		SpeedHack = "SpeedHack",
		SpeedVal = "Швидкість",
		SuperJump = "Super Jump",
		JumpVal = "Висота Стрибка",
		Noclip = "Noclip",
		InfJump = "Inf Jump",
		KeyToggle = "Відкриття Меню",
		KeyAim = "Гаряча клавіша Aim",
		KeyAim360 = "Гаряча клавіша Aim 360",
		KeyESP = "Гаряча клавіша ESP",
		SaveCfg = "Зберегти конфіг",
		LoadCfg = "Завантажити конфіг",
		KillSwitch = "🛑 ВИМКНУТИ СКРИПТ"
	}
}

local Features = {
	Aimbot = false, Aimbot360 = false, AutoFire = false, TeamCheck = false, VisibleCheck = false,
	AimbotFOV = 250, FOVVisible = true, LockFOV = false, FOVOffsetX = 0, FOVOffsetY = 0, FOVStep = 15,
	HeadChance = 80, BodyChance = 20,
	RGB_Menu = false, RGB_FOV = false, RGB_ESP = false,
	ESP_Box = true, ESP_HPBar = true, ESP_Skeleton = false, ESP_Tracers = false, ESP_Distance = true,
	ESP_BoxColor = Color3.fromRGB(255, 50, 80),
	ESP_VisibleColor = Color3.fromRGB(0, 255, 110),
	ESP_HiddenColor = Color3.fromRGB(255, 195, 0),
	Radar_Enabled = false, Radar_Size = 130, Radar_MaxDist = 1000, Radar_Unlocked = false,
	CameraFOVVal = 70, CameraFOVEnabled = false, LockMenu = false, StreamProof = false,
	SpeedHack = false, SpeedValue = 50,
	JumpHack = false, JumpValue = 120,
	Noclip = false, InfJump = false,
	Crosshair_Enabled = false, Crosshair_Type = "Circle", Crosshair_Size = 4, Crosshair_RGB = false,
	UIScale = 13, UIThemeColor = Color3.fromRGB(255, 50, 80)
}

local Keybinds = {
	ToggleMenu = Enum.KeyCode.Insert,
	AimbotKey = nil,
	Aimbot360Key = nil,
	ESPKey = nil
}

local DefaultFOV = (getCamera() and getCamera().FieldOfView) or 70

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "NeroHoleTacticalHub"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = false
ScreenGui.Parent = PlayerGui

local function ApplyTacticalStyle(inst, bg, str, radius)
	inst.BackgroundColor3 = bg or (IsDarkMode and Color3.fromRGB(16, 15, 23) or Color3.fromRGB(240, 240, 246))
	inst.BorderSizePixel = 0
	local corner = inst:FindFirstChildOfClass("UICorner") or Instance.new("UICorner", inst)
	corner.CornerRadius = UDim.new(0, radius or 10)
	local stroke = inst:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke", inst)
	stroke.Color = str or (IsDarkMode and Color3.fromRGB(45, 40, 65) or Color3.fromRGB(200, 200, 215))
	stroke.Thickness = 1.2
	return stroke
end

local CrosshairDrawing = safeDrawingNew("Circle")
if CrosshairDrawing then CrosshairDrawing.Visible, CrosshairDrawing.Filled, CrosshairDrawing.Thickness = false, false, 1.5 end

local SquareCrosshair = safeDrawingNew("Square")
if SquareCrosshair then SquareCrosshair.Visible, SquareCrosshair.Filled, SquareCrosshair.Thickness = false, false, 1.5 end

local FOVCircle = safeDrawingNew("Circle")
if FOVCircle then FOVCircle.Thickness, FOVCircle.Filled, FOVCircle.Visible = 1.5, false, false end

local ESP_Store = {}
local RadarDots = {}

local function ClampFOVOffsets()
	local cam = getCamera()
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local maxX = math.max(0, vp.X * 0.45)
	local maxY = math.max(0, vp.Y * 0.45)
	Features.FOVOffsetX = math.clamp(Features.FOVOffsetX, -maxX, maxX)
	Features.FOVOffsetY = math.clamp(Features.FOVOffsetY, -maxY, maxY)
end

local function GetFOVCenter()
	ClampFOVOffsets()
	local cam = getCamera()
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local center = vp * 0.5
	return Vector2.new(center.X + Features.FOVOffsetX, center.Y + Features.FOVOffsetY)
end

local FOVOffsetLabel = nil
local FOVToggleBtn = nil

local function RefreshFOVPadUI()
	if FOVOffsetLabel then
		FOVOffsetLabel.Text = string.format("FOV зміщення: X=%d, Y=%d", math.floor(Features.FOVOffsetX), math.floor(Features.FOVOffsetY))
	end
	if FOVToggleBtn then
		FOVToggleBtn.Text = Features.FOVVisible and "Закрити FOV" or "Відкрити FOV"
	end
end

local function MoveFOV(dx, dy)
	if Features.LockFOV then return end
	Features.FOVVisible = true
	Features.FOVOffsetX = Features.FOVOffsetX + dx
	Features.FOVOffsetY = Features.FOVOffsetY + dy
	ClampFOVOffsets()
	RefreshFOVPadUI()
end

local function CenterFOV()
	Features.FOVOffsetX = 0
	Features.FOVOffsetY = 0
	RefreshFOVPadUI()
end

local function setDrawVisible(obj, vis)
	if obj then pcall(function() obj.Visible = vis end) end
end

local function removeDraw(obj)
	if obj then pcall(function() obj.Visible = false obj:Remove() end) end
end

local function HideESPItem(e)
	if not e then return end
	setDrawVisible(e.Box, false)
	setDrawVisible(e.HPBarBg, false)
	setDrawVisible(e.HPBarFill, false)
	setDrawVisible(e.Distance, false)
	setDrawVisible(e.Tracer, false)
	for _, sk in ipairs(e.Skeleton) do
		setDrawVisible(sk.Line, false)
	end
end

local function RemoveESP(p)
	local e = ESP_Store[p]
	if not e then return end
	removeDraw(e.Box)
	removeDraw(e.HPBarBg)
	removeDraw(e.HPBarFill)
	removeDraw(e.Distance)
	removeDraw(e.Tracer)
	for _, sk in ipairs(e.Skeleton) do
		removeDraw(sk.Line)
	end
	ESP_Store[p] = nil
end

local function ShutdownScript()
	pcall(function() RunService:UnbindFromRenderStep("NeroHoleLoop") end)
	local cam = getCamera()
	if cam then pcall(function() cam.FieldOfView = DefaultFOV end) end

	Features.Aimbot = false
	Features.Aimbot360 = false
	Features.FOVVisible = false
	Features.ESP_Box = false
	Features.ESP_HPBar = false
	Features.ESP_Skeleton = false
	Features.ESP_Tracers = false
	Features.ESP_Distance = false
	Features.Radar_Enabled = false
	Features.Crosshair_Enabled = false

	removeDraw(FOVCircle)
	removeDraw(CrosshairDrawing)
	removeDraw(SquareCrosshair)

	for p in pairs(ESP_Store) do
		RemoveESP(p)
	end
	ESP_Store = {}

	pcall(function() ScreenGui:Destroy() end)
end

-- === UI ===
local Aim360Badge = Instance.new("Frame", ScreenGui)
Aim360Badge.Name = "Aim360Badge"
Aim360Badge.Size = UDim2.new(0, 48, 0, 48)
Aim360Badge.Position = UDim2.new(0, 20, 0, 20)
Aim360Badge.Visible = false
ApplyTacticalStyle(Aim360Badge, Color3.fromRGB(20, 18, 28), Color3.fromRGB(0, 255, 120), 24)

local Aim360Text = Instance.new("TextLabel", Aim360Badge)
Aim360Text.Size = UDim2.new(1, 0, 1, 0)
Aim360Text.BackgroundTransparency = 1
Aim360Text.Text = "360"
Aim360Text.TextColor3 = Color3.fromRGB(0, 255, 120)
Aim360Text.Font = Enum.Font.SourceSansBold
Aim360Text.TextSize = 16

local RadarFrame = Instance.new("Frame", ScreenGui)
RadarFrame.Size = UDim2.new(0, 130, 0, 130)
RadarFrame.Position = UDim2.new(0.5, -65, 0, 40)
RadarFrame.Visible = false
RadarFrame.Active = true
RadarFrame.Draggable = false
ApplyTacticalStyle(RadarFrame, Color3.fromRGB(15, 14, 22), Color3.fromRGB(0, 255, 120), 65)

local RadarCenter = Instance.new("Frame", RadarFrame)
RadarCenter.Size = UDim2.new(0, 8, 0, 8)
RadarCenter.Position = UDim2.new(0.5, -4, 0.5, -4)
ApplyTacticalStyle(RadarCenter, Color3.fromRGB(0, 255, 120), Color3.fromRGB(255, 255, 255), 4)

local RadarDotsContainer = Instance.new("Folder", RadarFrame)
RadarDotsContainer.Name = "Dots"

local OpenToggle = Instance.new("TextButton", ScreenGui)
OpenToggle.Size, OpenToggle.Position = UDim2.new(0, 110, 0, 36), UDim2.new(0, 15, 0.4, 0)
OpenToggle.Text, OpenToggle.TextColor3, OpenToggle.TextSize = "⚡ NEROHOLE", Color3.fromRGB(255, 255, 255), 13
OpenToggle.Font = Enum.Font.SourceSansBold
OpenToggle.Active, OpenToggle.Draggable = true, true
local OpenStroke = ApplyTacticalStyle(OpenToggle, Color3.fromRGB(20, 18, 28), Color3.fromRGB(0, 255, 120), 8)

local Main = Instance.new("Frame", ScreenGui)
Main.Size, Main.Position = UDim2.new(0, 760, 0, 490), UDim2.new(0.5, -380, 0.5, -245)
Main.Active, Main.Draggable, Main.Visible = true, true, true
local MainStroke = ApplyTacticalStyle(Main, Color3.fromRGB(14, 13, 20), Color3.fromRGB(55, 45, 75), 12)

local ConfirmOverlay = Instance.new("Frame", ScreenGui)
ConfirmOverlay.Size, ConfirmOverlay.Position = UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0)
ConfirmOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
ConfirmOverlay.BackgroundTransparency = 0.6
ConfirmOverlay.Visible = false
ConfirmOverlay.ZIndex = 100

local ConfirmBox = Instance.new("Frame", ConfirmOverlay)
ConfirmBox.Size, ConfirmBox.Position = UDim2.new(0, 320, 0, 150), UDim2.new(0.5, -160, 0.5, -75)
ApplyTacticalStyle(ConfirmBox, Color3.fromRGB(20, 18, 28), Color3.fromRGB(80, 50, 90), 12)
ConfirmBox.ZIndex = 101

local ConfirmText = Instance.new("TextLabel", ConfirmBox)
ConfirmText.Size, ConfirmText.Position = UDim2.new(1, -20, 0, 50), UDim2.new(0, 10, 0, 15)
ConfirmText.BackgroundTransparency = 1
ConfirmText.Text = "Ви точно хочете закрити меню та вимкнути скрипт?"
ConfirmText.TextColor3, ConfirmText.Font, ConfirmText.TextSize = Color3.fromRGB(255, 255, 255), Enum.Font.SourceSansBold, 14
ConfirmText.TextWrapped = true
ConfirmText.ZIndex = 102

local YesBtn = Instance.new("TextButton", ConfirmBox)
YesBtn.Size, YesBtn.Position = UDim2.new(0, 130, 0, 38), UDim2.new(0, 20, 0, 85)
YesBtn.Text = "Так"
YesBtn.TextColor3, YesBtn.Font, YesBtn.TextSize = Color3.fromRGB(255, 255, 255), Enum.Font.SourceSansBold, 13
ApplyTacticalStyle(YesBtn, Color3.fromRGB(180, 30, 50), Color3.fromRGB(255, 60, 80), 8)
YesBtn.ZIndex = 102

local NoBtn = Instance.new("TextButton", ConfirmBox)
NoBtn.Size, NoBtn.Position = UDim2.new(0, 130, 0, 38), UDim2.new(1, -150, 0, 85)
NoBtn.Text = "Ні"
NoBtn.TextColor3, NoBtn.Font, NoBtn.TextSize = Color3.fromRGB(255, 255, 255), Enum.Font.SourceSansBold, 13
ApplyTacticalStyle(NoBtn, Color3.fromRGB(40, 35, 55), Color3.fromRGB(75, 65, 100), 8)
NoBtn.ZIndex = 102

NoBtn.MouseButton1Click:Connect(function() ConfirmOverlay.Visible = false end)
YesBtn.MouseButton1Click:Connect(ShutdownScript)

local HeaderBar = Instance.new("Frame", Main)
HeaderBar.Size, HeaderBar.Position = UDim2.new(1, -20, 0, 35), UDim2.new(0, 10, 0, 8)
ApplyTacticalStyle(HeaderBar, Color3.fromRGB(20, 18, 28), Color3.fromRGB(45, 40, 65), 8)

local TitleHeader = Instance.new("TextLabel", HeaderBar)
TitleHeader.Size, TitleHeader.Position, TitleHeader.BackgroundTransparency = UDim2.new(0.5, 0, 1, 0), UDim2.new(0, 12, 0, 0), 1
TitleHeader.Text = "⚡ NEROHOLE Hub (All Fixed)"
TitleHeader.TextColor3, TitleHeader.Font, TitleHeader.TextSize = Color3.fromRGB(255, 255, 255), Enum.Font.SourceSansBold, 14
TitleHeader.TextXAlignment = Enum.TextXAlignment.Left

local ControlBtnsFrame = Instance.new("Frame", HeaderBar)
ControlBtnsFrame.Size, ControlBtnsFrame.Position = UDim2.new(0, 70, 0, 24), UDim2.new(1, -75, 0.5, -12)
ControlBtnsFrame.BackgroundTransparency = 1

local MinimizeBtn = Instance.new("TextButton", ControlBtnsFrame)
MinimizeBtn.Size, MinimizeBtn.Position = UDim2.new(0, 30, 1, 0), UDim2.new(0, 0, 0, 0)
MinimizeBtn.Text, MinimizeBtn.TextColor3, MinimizeBtn.TextSize = "—", Color3.fromRGB(220, 220, 220), 14
MinimizeBtn.Font = Enum.Font.SourceSansBold
ApplyTacticalStyle(MinimizeBtn, Color3.fromRGB(32, 28, 45), Color3.fromRGB(60, 50, 85), 6)

local CloseBtn = Instance.new("TextButton", ControlBtnsFrame)
CloseBtn.Size, CloseBtn.Position = UDim2.new(0, 30, 1, 0), UDim2.new(1, -30, 0, 0)
CloseBtn.Text, CloseBtn.TextColor3, CloseBtn.TextSize = "✕", Color3.fromRGB(255, 90, 90), 13
CloseBtn.Font = Enum.Font.SourceSansBold
ApplyTacticalStyle(CloseBtn, Color3.fromRGB(45, 20, 30), Color3.fromRGB(180, 40, 60), 6)

MinimizeBtn.MouseButton1Click:Connect(function() Main.Visible = false end)
CloseBtn.MouseButton1Click:Connect(function() ConfirmOverlay.Visible = true end)
OpenToggle.MouseButton1Click:Connect(function() Main.Visible = not Main.Visible end)

UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if Keybinds.ToggleMenu and input.KeyCode == Keybinds.ToggleMenu then Main.Visible = not Main.Visible end
	if Keybinds.AimbotKey and input.KeyCode == Keybinds.AimbotKey then Features.Aimbot = not Features.Aimbot end
	if Keybinds.Aimbot360Key and input.KeyCode == Keybinds.Aimbot360Key then Features.Aimbot360 = not Features.Aimbot360 end
	if Keybinds.ESPKey and input.KeyCode == Keybinds.ESPKey then Features.ESP_Box = not Features.ESP_Box end

	if Features.FOVVisible and not Features.LockFOV and Main.Visible then
		local step = Features.FOVStep
		if input.KeyCode == Enum.KeyCode.Left then MoveFOV(-step, 0) end
		if input.KeyCode == Enum.KeyCode.Right then MoveFOV(step, 0) end
		if input.KeyCode == Enum.KeyCode.Up then MoveFOV(0, -step) end
		if input.KeyCode == Enum.KeyCode.Down then MoveFOV(0, step) end
		if input.KeyCode == Enum.KeyCode.R then CenterFOV() end
	end
end)

local Sidebar = Instance.new("Frame", Main)
Sidebar.Size, Sidebar.Position = UDim2.new(0, 190, 1, -60), UDim2.new(0, 10, 0, 50)
ApplyTacticalStyle(Sidebar, Color3.fromRGB(18, 16, 26), Color3.fromRGB(40, 35, 60), 10)

local SidebarLayout = Instance.new("UIListLayout", Sidebar)
SidebarLayout.Padding = UDim.new(0, 5)
SidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder

local Content = Instance.new("Frame", Main)
Content.Size, Content.Position = UDim2.new(1, -215, 1, -60), UDim2.new(0, 210, 0, 50)
Content.BackgroundTransparency = 1

local Pages = {}
local function CreatePage()
	local p = Instance.new("ScrollingFrame", Content)
	p.Size, p.Position, p.Visible, p.BackgroundTransparency = UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), false, 1
	p.ScrollBarThickness = 4
	p.AutomaticCanvasSize = Enum.AutomaticSize.Y
	local l = Instance.new("UIListLayout", p)
	l.Padding = UDim.new(0, 6)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	return p
end

local pagesData = {
	Combat = CreatePage(),
	Visuals = CreatePage(),
	CharTab = CreatePage(),
	Keys = CreatePage(),
	Configs = CreatePage(),
	Service = CreatePage()
}

local function AddNavButton(nameKey, icon)
	local btn = Instance.new("TextButton", Sidebar)
	btn.Size = UDim2.new(1, 0, 0, 38)
	btn.Text = "   " .. icon .. "  " .. Translations[CurrentLanguage][nameKey]
	btn.TextColor3, btn.Font, btn.TextSize = Color3.fromRGB(180, 175, 200), Enum.Font.SourceSansBold, 13
	btn.TextXAlignment = Enum.TextXAlignment.Left
	ApplyTacticalStyle(btn, Color3.fromRGB(24, 21, 34), Color3.fromRGB(50, 42, 70), 8)

	btn.MouseButton1Click:Connect(function()
		for _, pg in pairs(Pages) do pg.Visible = false end
		pagesData[nameKey].Visible = true
	end)
	Pages[nameKey] = pagesData[nameKey]
end

AddNavButton("Combat", "⚔️")
AddNavButton("Visuals", "👁️")
AddNavButton("CharTab", "🏃")
AddNavButton("Keys", "⌨️")
AddNavButton("Configs", "📁")
AddNavButton("Service", "⚙️")
pagesData["Combat"].Visible = true

local BottomBar = Instance.new("Frame", Sidebar)
BottomBar.Size, BottomBar.Position = UDim2.new(1, -10, 0, 40), UDim2.new(0, 5, 1, -45)
ApplyTacticalStyle(BottomBar, Color3.fromRGB(14, 13, 20), Color3.fromRGB(40, 35, 60), 8)

local LangToggle = Instance.new("TextButton", BottomBar)
LangToggle.Size, LangToggle.Position = UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0)
LangToggle.Text = "🇺🇦 UA"
LangToggle.TextColor3, LangToggle.Font, LangToggle.TextSize = Color3.fromRGB(255, 255, 255), Enum.Font.SourceSansBold, 12
ApplyTacticalStyle(LangToggle, Color3.fromRGB(30, 26, 42), Color3.fromRGB(60, 50, 85), 6)

local SystemListText
local function UpdateSystemList()
	if not SystemListText then return end
	SystemListText.Text = string.format(
		"• Статус: Активний\n• Drawing API: %s\n• StreamProof: %s\n• Радар: %s",
		HasDrawing and "OK" or "Fallback",
		Features.StreamProof and "Увімкнено" or "Вимкнено",
		Features.Radar_Enabled and "Увімкнено" or "Вимкнено"
	)
end

local function AddToggle(page, textKey, key)
	local card = Instance.new("Frame", page)
	card.Size = UDim2.new(1, -10, 0, 42)
	ApplyTacticalStyle(card, Color3.fromRGB(22, 20, 32), Color3.fromRGB(48, 42, 68), 8)

	local lbl = Instance.new("TextLabel", card)
	lbl.Size, lbl.Position, lbl.BackgroundTransparency = UDim2.new(0.7, 0, 1, 0), UDim2.new(0, 12, 0, 0), 1
	lbl.Text, lbl.TextColor3, lbl.Font, lbl.TextSize = Translations[CurrentLanguage][textKey] or textKey, Color3.fromRGB(230, 225, 245), Enum.Font.SourceSansBold, Features.UIScale
	lbl.TextXAlignment = Enum.TextXAlignment.Left

	local tog = Instance.new("TextButton", card)
	tog.Size, tog.Position = UDim2.new(0, 42, 0, 22), UDim2.new(1, -52, 0.5, -11)
	tog.Text = ""
	ApplyTacticalStyle(tog, Features[key] and Features.UIThemeColor or Color3.fromRGB(40, 35, 55), Color3.fromRGB(75, 65, 100), 11)

	tog.MouseButton1Click:Connect(function()
		Features[key] = not Features[key]
		ApplyTacticalStyle(tog, Features[key] and Features.UIThemeColor or Color3.fromRGB(40, 35, 55), Color3.fromRGB(75, 65, 100), 11)
		if key == "Radar_Enabled" then
			RadarFrame.Visible = Features[key]
		elseif key == "Radar_Unlocked" then
			RadarFrame.Draggable = Features[key]
		elseif key == "LockMenu" then
			Main.Draggable = not Features[key]
		elseif key == "StreamProof" then
			pcall(function() ScreenGui.DisplayOrder = Features[key] and 999999 or 1 end)
		elseif key == "CameraFOVEnabled" and not Features[key] then
			local cam = getCamera()
			if cam then cam.FieldOfView = DefaultFOV end
		elseif key == "RGB_Menu" and not Features[key] then
			MainStroke.Color = Color3.fromRGB(55, 45, 75)
			HeaderBar.BackgroundColor3 = Color3.fromRGB(20, 18, 28)
		end
		UpdateSystemList()
	end)
end

local slidersRegistry = {}
local function AddSlider(page, nameKey, key, minVal, maxVal)
	local card = Instance.new("Frame", page)
	card.Size = UDim2.new(1, -10, 0, 50)
	ApplyTacticalStyle(card, Color3.fromRGB(22, 20, 32), Color3.fromRGB(48, 42, 68), 8)

	local realName = Translations[CurrentLanguage][nameKey] or nameKey
	local lbl = Instance.new("TextLabel", card)
	lbl.Size, lbl.Position, lbl.BackgroundTransparency = UDim2.new(1, -10, 0, 22), UDim2.new(0, 12, 0, 2), 1
	lbl.Text, lbl.TextColor3, lbl.Font, lbl.TextSize = realName .. ": " .. tostring(Features[key]), Color3.fromRGB(230, 225, 245), Enum.Font.SourceSansBold, Features.UIScale
	lbl.TextXAlignment = Enum.TextXAlignment.Left

	local sliderBg = Instance.new("Frame", card)
	sliderBg.Size, sliderBg.Position = UDim2.new(1, -24, 0, 10), UDim2.new(0, 12, 0, 30)
	ApplyTacticalStyle(sliderBg, Color3.fromRGB(14, 13, 20), Color3.fromRGB(40, 35, 55), 5)

	local fill = Instance.new("Frame", sliderBg)
	local pct = math.clamp((Features[key] - minVal) / (maxVal - minVal), 0, 1)
	fill.Size = UDim2.new(pct, 0, 1, 0)
	ApplyTacticalStyle(fill, Features.UIThemeColor, Color3.fromRGB(100, 255, 150), 5)

	slidersRegistry[key] = function(val)
		local newPct = math.clamp((val - minVal) / (maxVal - minVal), 0, 1)
		fill.Size = UDim2.new(newPct, 0, 1, 0)
		lbl.Text = realName .. ": " .. tostring(val)
	end

	local dragging = false
	local function updateSlider(input)
		local posX = math.clamp(input.Position.X - sliderBg.AbsolutePosition.X, 0, sliderBg.AbsoluteSize.X)
		local alpha = posX / sliderBg.AbsoluteSize.X
		local val = math.floor(minVal + (maxVal - minVal) * alpha)
		Features[key] = val
		fill.Size = UDim2.new(alpha, 0, 1, 0)
		lbl.Text = realName .. ": " .. tostring(val)
		if key == "Radar_Size" then
			RadarFrame.Size = UDim2.new(0, val, 0, val)
		end
	end

	sliderBg.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			updateSlider(input)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			updateSlider(input)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

local function AddKeybind(page, textKey, keyName)
	local card = Instance.new("Frame", page)
	card.Size = UDim2.new(1, -10, 0, 42)
	ApplyTacticalStyle(card, Color3.fromRGB(22, 20, 32), Color3.fromRGB(48, 42, 68), 8)

	local lbl = Instance.new("TextLabel", card)
	lbl.Size, lbl.Position, lbl.BackgroundTransparency = UDim2.new(0.4, 0, 1, 0), UDim2.new(0, 12, 0, 0), 1
	lbl.Text, lbl.TextColor3, lbl.Font, lbl.TextSize = Translations[CurrentLanguage][textKey] or textKey, Color3.fromRGB(230, 225, 245), Enum.Font.SourceSansBold, 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left

	local btn = Instance.new("TextButton", card)
	btn.Size, btn.Position = UDim2.new(0.28, 0, 0.8, 0), UDim2.new(0.42, 0, 0.1, 0)
	btn.Text = Keybinds[keyName] and tostring(Keybinds[keyName].Name) or "None"
	btn.TextColor3, btn.Font, btn.TextSize = Color3.fromRGB(255, 255, 255), Enum.Font.SourceSansBold, 12
	ApplyTacticalStyle(btn, Color3.fromRGB(40, 35, 55), Color3.fromRGB(75, 65, 100), 6)

	local resetBtn = Instance.new("TextButton", card)
	resetBtn.Size, resetBtn.Position = UDim2.new(0, 34, 0.8, 0), UDim2.new(0.72, 6, 0.1, 0)
	resetBtn.Text = "✕"
	resetBtn.TextColor3, resetBtn.Font, resetBtn.TextSize = Color3.fromRGB(255, 90, 90), Enum.Font.SourceSansBold, 13
	ApplyTacticalStyle(resetBtn, Color3.fromRGB(45, 20, 30), Color3.fromRGB(180, 40, 60), 6)

	local binding = false
	btn.MouseButton1Click:Connect(function() btn.Text = "..." binding = true end)
	resetBtn.MouseButton1Click:Connect(function() binding = false Keybinds[keyName] = nil btn.Text = "None" end)

	UserInputService.InputBegan:Connect(function(input)
		if binding and input.UserInputType == Enum.UserInputType.Keyboard then
			Keybinds[keyName] = input.KeyCode
			btn.Text = tostring(input.KeyCode.Name)
			binding = false
		end
	end)
end

-- Вкладка Бій
AddToggle(pagesData["Combat"], "Aimbot", "Aimbot")
AddToggle(pagesData["Combat"], "Aimbot360", "Aimbot360")
AddToggle(pagesData["Combat"], "AutoFire", "AutoFire")
AddToggle(pagesData["Combat"], "LockFOV", "LockFOV")
AddSlider(pagesData["Combat"], "FOVRadius", "AimbotFOV", 30, 600)

local FOVPadCard = Instance.new("Frame", pagesData["Combat"])
FOVPadCard.Size = UDim2.new(1, -10, 0, 126)
ApplyTacticalStyle(FOVPadCard, Color3.fromRGB(22, 20, 32), Color3.fromRGB(48, 42, 68), 8)

FOVOffsetLabel = Instance.new("TextLabel", FOVPadCard)
FOVOffsetLabel.Size, FOVOffsetLabel.Position, FOVOffsetLabel.BackgroundTransparency = UDim2.new(0.62, 0, 0, 24), UDim2.new(0, 12, 0, 6), 1
FOVOffsetLabel.TextColor3, FOVOffsetLabel.Font, FOVOffsetLabel.TextSize = Color3.fromRGB(230, 225, 245), Enum.Font.SourceSansBold, 13
FOVOffsetLabel.TextXAlignment = Enum.TextXAlignment.Left

FOVToggleBtn = Instance.new("TextButton", FOVPadCard)
FOVToggleBtn.Size, FOVToggleBtn.Position = UDim2.new(0, 118, 0, 28), UDim2.new(1, -130, 0, 6)
FOVToggleBtn.TextColor3, FOVToggleBtn.Font, FOVToggleBtn.TextSize = Color3.fromRGB(255, 255, 255), Enum.Font.SourceSansBold, 12
ApplyTacticalStyle(FOVToggleBtn, Color3.fromRGB(160, 30, 55), Color3.fromRGB(255, 70, 95), 6)
FOVToggleBtn.MouseButton1Click:Connect(function()
	Features.FOVVisible = not Features.FOVVisible
	if not Features.FOVVisible then setDrawVisible(FOVCircle, false) end
	RefreshFOVPadUI()
end)

local function makeArrowBtn(txt, x, y, dx, dy)
	local b = Instance.new("TextButton", FOVPadCard)
	b.Size = UDim2.new(0, 48, 0, 34)
	b.Position = UDim2.new(0, x, 0, y)
	b.Text = txt
	b.TextColor3, b.Font, b.TextSize = Color3.fromRGB(255, 255, 255), Enum.Font.SourceSansBold, 16
	ApplyTacticalStyle(b, Color3.fromRGB(35, 30, 50), Color3.fromRGB(0, 255, 120), 6)
	b.MouseButton1Click:Connect(function() MoveFOV(dx, dy) end)
end

local step = Features.FOVStep
makeArrowBtn("←", 12, 76, -step, 0)
makeArrowBtn("↑", 66, 38, 0, -step)
makeArrowBtn("↓", 66, 76, 0, step)
makeArrowBtn("→", 120, 76, step, 0)

local CenterFOVBtn = Instance.new("TextButton", FOVPadCard)
CenterFOVBtn.Size = UDim2.new(0, 118, 0, 34)
CenterFOVBtn.Position = UDim2.new(1, -130, 0, 76)
CenterFOVBtn.Text = "Центр (R)"
CenterFOVBtn.TextColor3, CenterFOVBtn.Font, CenterFOVBtn.TextSize = Color3.fromRGB(255, 255, 255), Enum.Font.SourceSansBold, 12
ApplyTacticalStyle(CenterFOVBtn, Color3.fromRGB(30, 48, 40), Color3.fromRGB(0, 220, 110), 6)
CenterFOVBtn.MouseButton1Click:Connect(CenterFOV)
RefreshFOVPadUI()

local PresetsCard = Instance.new("Frame", pagesData["Combat"])
PresetsCard.Size = UDim2.new(1, -10, 0, 50)
ApplyTacticalStyle(PresetsCard, Color3.fromRGB(22, 20, 32), Color3.fromRGB(48, 42, 68), 8)
local pLayout = Instance.new("UIListLayout", PresetsCard)
pLayout.FillDirection = Enum.FillDirection.Horizontal
pLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
pLayout.VerticalAlignment = Enum.VerticalAlignment.Center
pLayout.Padding = UDim.new(0, 6)

local function MakePresetBtn(name, headVal, bodyVal)
	local b = Instance.new("TextButton", PresetsCard)
	b.Size = UDim2.new(0, 72, 0, 34)
	b.Text = name
	b.TextColor3, b.Font, b.TextSize = Color3.fromRGB(255, 255, 255), Enum.Font.SourceSansBold, 11
	ApplyTacticalStyle(b, Color3.fromRGB(35, 30, 50), Color3.fromRGB(70, 60, 95), 6)
	b.MouseButton1Click:Connect(function()
		Features.HeadChance = headVal
		Features.BodyChance = bodyVal
		if slidersRegistry["HeadChance"] then slidersRegistry["HeadChance"](headVal) end
		if slidersRegistry["BodyChance"] then slidersRegistry["BodyChance"](bodyVal) end
	end)
end

MakePresetBtn("Safe (20/80)", 20, 80)
MakePresetBtn("50/50", 50, 50)
MakePresetBtn("Risk (70/30)", 70, 30)
MakePresetBtn("Head (100/0)", 100, 0)

AddSlider(pagesData["Combat"], "HeadChance", "HeadChance", 0, 100)
AddSlider(pagesData["Combat"], "BodyChance", "BodyChance", 0, 100)
AddToggle(pagesData["Combat"], "TeamCheck", "TeamCheck")
AddToggle(pagesData["Combat"], "VisibleCheck", "VisibleCheck")
AddToggle(pagesData["Combat"], "RGB_FOV", "RGB_FOV")

-- Вкладка Візуали
AddToggle(pagesData["Visuals"], "Boxes", "ESP_Box")
AddToggle(pagesData["Visuals"], "HPBar", "ESP_HPBar")
AddToggle(pagesData["Visuals"], "Skeleton", "ESP_Skeleton")
AddToggle(pagesData["Visuals"], "Distance", "ESP_Distance")
AddToggle(pagesData["Visuals"], "Lines", "ESP_Tracers")
AddToggle(pagesData["Visuals"], "RGB_ESP", "RGB_ESP")
AddToggle(pagesData["Visuals"], "Radar", "Radar_Enabled")
AddSlider(pagesData["Visuals"], "Розмір Радару", "Radar_Size", 80, 250)
AddSlider(pagesData["Visuals"], "Дистанція Радару (м)", "Radar_MaxDist", 500, 3000)
AddToggle(pagesData["Visuals"], "Переміщення Радару", "Radar_Unlocked")

local CrosshairCard = Instance.new("Frame", pagesData["Visuals"])
CrosshairCard.Size = UDim2.new(1, -10, 0, 95)
ApplyTacticalStyle(CrosshairCard, Color3.fromRGB(22, 20, 32), Color3.fromRGB(48, 42, 68), 8)

local cTitle = Instance.new("TextLabel", CrosshairCard)
cTitle.Size, cTitle.Position, cTitle.BackgroundTransparency = UDim2.new(1, -15, 0, 24), UDim2.new(0, 12, 0, 4), 1
cTitle.Text = "🎯 Кастомний Приціл:"
cTitle.TextColor3, cTitle.Font, cTitle.TextSize = Color3.fromRGB(230, 225, 245), Enum.Font.SourceSansBold, 13
cTitle.TextXAlignment = Enum.TextXAlignment.Left

local cToggleBtn = Instance.new("TextButton", CrosshairCard)
cToggleBtn.Size, cToggleBtn.Position = UDim2.new(0, 90, 0, 28), UDim2.new(0, 12, 0, 32)
cToggleBtn.Text = Features.Crosshair_Enabled and "Ввімкнено" or "Вимкнено"
cToggleBtn.TextColor3, cToggleBtn.Font, cToggleBtn.TextSize = Color3.fromRGB(255, 255, 255), Enum.Font.SourceSansBold, 11
ApplyTacticalStyle(cToggleBtn, Features.Crosshair_Enabled and Color3.fromRGB(0, 160, 80) or Color3.fromRGB(40, 35, 55), Color3.fromRGB(75, 65, 100), 6)
cToggleBtn.MouseButton1Click:Connect(function()
	Features.Crosshair_Enabled = not Features.Crosshair_Enabled
	cToggleBtn.Text = Features.Crosshair_Enabled and "Ввімкнено" or "Вимкнено"
	ApplyTacticalStyle(cToggleBtn, Features.Crosshair_Enabled and Color3.fromRGB(0, 160, 80) or Color3.fromRGB(40, 35, 55), Color3.fromRGB(75, 65, 100), 6)
end)

local cTypeBtn = Instance.new("TextButton", CrosshairCard)
cTypeBtn.Size, cTypeBtn.Position = UDim2.new(0, 80, 0, 28), UDim2.new(0, 110, 0, 32)
cTypeBtn.Text = "Форма: " .. Features.Crosshair_Type
cTypeBtn.TextColor3, cTypeBtn.Font, cTypeBtn.TextSize = Color3.fromRGB(255, 255, 255), Enum.Font.SourceSansBold, 11
ApplyTacticalStyle(cTypeBtn, Color3.fromRGB(40, 35, 55), Color3.fromRGB(75, 65, 100), 6)
cTypeBtn.MouseButton1Click:Connect(function()
	Features.Crosshair_Type = (Features.Crosshair_Type == "Circle") and "Square" or "Circle"
	cTypeBtn.Text = "Форма: " .. Features.Crosshair_Type
end)

local cRgbBtn = Instance.new("TextButton", CrosshairCard)
cRgbBtn.Size, cRgbBtn.Position = UDim2.new(0, 75, 0, 28), UDim2.new(0, 198, 0, 32)
cRgbBtn.Text = "RGB: " .. (Features.Crosshair_RGB and "ON" or "OFF")
cRgbBtn.TextColor3, cRgbBtn.Font, cRgbBtn.TextSize = Color3.fromRGB(255, 255, 255), Enum.Font.SourceSansBold, 11
ApplyTacticalStyle(cRgbBtn, Features.Crosshair_RGB and Color3.fromRGB(180, 30, 180) or Color3.fromRGB(40, 35, 55), Color3.fromRGB(75, 65, 100), 6)
cRgbBtn.MouseButton1Click:Connect(function()
	Features.Crosshair_RGB = not Features.Crosshair_RGB
	cRgbBtn.Text = "RGB: " .. (Features.Crosshair_RGB and "ON" or "OFF")
	ApplyTacticalStyle(cRgbBtn, Features.Crosshair_RGB and Color3.fromRGB(180, 30, 180) or Color3.fromRGB(40, 35, 55), Color3.fromRGB(75, 65, 100), 6)
end)

local cSizeLbl = Instance.new("TextLabel", CrosshairCard)
cSizeLbl.Size, cSizeLbl.Position, cSizeLbl.BackgroundTransparency = UDim2.new(0, 130, 0, 24), UDim2.new(0, 12, 0, 66), 1
cSizeLbl.Text = "Розмір: " .. tostring(Features.Crosshair_Size)
cSizeLbl.TextColor3, cSizeLbl.Font, cSizeLbl.TextSize = Color3.fromRGB(200, 195, 220), Enum.Font.SourceSansBold, 12
cSizeLbl.TextXAlignment = Enum.TextXAlignment.Left

local minusBtn = Instance.new("TextButton", CrosshairCard)
minusBtn.Size, minusBtn.Position = UDim2.new(0, 36, 0, 24), UDim2.new(0, 140, 0, 66)
minusBtn.Text = "-"
minusBtn.TextColor3, minusBtn.Font, minusBtn.TextSize = Color3.fromRGB(255, 255, 255), Enum.Font.SourceSansBold, 14
ApplyTacticalStyle(minusBtn, Color3.fromRGB(40, 35, 55), Color3.fromRGB(75, 65, 100), 6)
minusBtn.MouseButton1Click:Connect(function()
	Features.Crosshair_Size = math.clamp(Features.Crosshair_Size - 1, 1, 10)
	cSizeLbl.Text = "Розмір: " .. tostring(Features.Crosshair_Size)
end)

local plusBtn = Instance.new("TextButton", CrosshairCard)
plusBtn.Size, plusBtn.Position = UDim2.new(0, 36, 0, 24), UDim2.new(0, 180, 0, 66)
plusBtn.Text = "+"
plusBtn.TextColor3, plusBtn.Font, plusBtn.TextSize = Color3.fromRGB(255, 255, 255), Enum.Font.SourceSansBold, 14
ApplyTacticalStyle(plusBtn, Color3.fromRGB(40, 35, 55), Color3.fromRGB(75, 65, 100), 6)
plusBtn.MouseButton1Click:Connect(function()
	Features.Crosshair_Size = math.clamp(Features.Crosshair_Size + 1, 1, 10)
	cSizeLbl.Text = "Розмір: " .. tostring(Features.Crosshair_Size)
end)

-- Вкладка Персонаж
AddToggle(pagesData["CharTab"], "SpeedHack", "SpeedHack")
AddSlider(pagesData["CharTab"], "SpeedVal", "SpeedValue", 16, 200)
AddToggle(pagesData["CharTab"], "SuperJump", "JumpHack")
AddSlider(pagesData["CharTab"], "JumpVal", "JumpValue", 50, 300)
AddToggle(pagesData["CharTab"], "Noclip", "Noclip")
AddToggle(pagesData["CharTab"], "InfJump", "InfJump")
AddToggle(pagesData["CharTab"], "CameraFOV", "CameraFOVEnabled")
AddSlider(pagesData["CharTab"], "Ширина Камери (FOV)", "CameraFOVVal", 30, 140)

-- Клавіші
AddKeybind(pagesData["Keys"], "KeyToggle", "ToggleMenu")
AddKeybind(pagesData["Keys"], "KeyAim", "AimbotKey")
AddKeybind(pagesData["Keys"], "KeyAim360", "Aimbot360Key")
AddKeybind(pagesData["Keys"], "KeyESP", "ESPKey")

-- Сервіс
AddToggle(pagesData["Service"], "LockMenu", "LockMenu")
AddToggle(pagesData["Service"], "StreamProof", "StreamProof")
AddToggle(pagesData["Service"], "RGB_Menu", "RGB_Menu")

local SystemListCard = Instance.new("Frame", pagesData["Service"])
SystemListCard.Size = UDim2.new(1, -10, 0, 110)
ApplyTacticalStyle(SystemListCard, Color3.fromRGB(22, 20, 32), Color3.fromRGB(48, 42, 68), 8)

local SystemListTitle = Instance.new("TextLabel", SystemListCard)
SystemListTitle.Size, SystemListTitle.Position, SystemListTitle.BackgroundTransparency = UDim2.new(1, -20, 0, 24), UDim2.new(0, 12, 0, 4), 1
SystemListTitle.Text = "📋 Список Активних Систем:"
SystemListTitle.TextColor3, SystemListTitle.Font, SystemListTitle.TextSize = Color3.fromRGB(0, 255, 120), Enum.Font.SourceSansBold, 13
SystemListTitle.TextXAlignment = Enum.TextXAlignment.Left

SystemListText = Instance.new("TextLabel", SystemListCard)
SystemListText.Size, SystemListText.Position, SystemListText.BackgroundTransparency = UDim2.new(1, -20, 1, -30), UDim2.new(0, 12, 0, 26), 1
SystemListText.TextColor3, SystemListText.Font, SystemListText.TextSize = Color3.fromRGB(200, 195, 220), Enum.Font.SourceSans, 12
SystemListText.TextXAlignment = Enum.TextXAlignment.Left
SystemListText.TextYAlignment = Enum.TextYAlignment.Top
UpdateSystemList()

-- Конфіги
local SaveCfgBtn = Instance.new("TextButton", pagesData["Configs"])
SaveCfgBtn.Size = UDim2.new(1, -10, 0, 42)
SaveCfgBtn.Text = "💾 Зберегти конфіг"
SaveCfgBtn.TextColor3, SaveCfgBtn.Font, SaveCfgBtn.TextSize = Color3.fromRGB(255, 255, 255), Enum.Font.SourceSansBold, 13
ApplyTacticalStyle(SaveCfgBtn, Color3.fromRGB(0, 160, 80), Color3.fromRGB(0, 220, 110), 8)

local LoadCfgBtn = Instance.new("TextButton", pagesData["Configs"])
LoadCfgBtn.Size = UDim2.new(1, -10, 0, 42)
LoadCfgBtn.Text = "📂 Завантажити конфіг"
LoadCfgBtn.TextColor3, LoadCfgBtn.Font, LoadCfgBtn.TextSize = Color3.fromRGB(255, 255, 255), Enum.Font.SourceSansBold, 13
ApplyTacticalStyle(LoadCfgBtn, Color3.fromRGB(0, 120, 200), Color3.fromRGB(50, 160, 255), 8)

SaveCfgBtn.MouseButton1Click:Connect(function()
	pcall(function()
		if writefile then writefile("NeroHole_Config.json", HttpService:JSONEncode(Features)) end
	end)
end)

LoadCfgBtn.MouseButton1Click:Connect(function()
	pcall(function()
		if readfile and isfile and isfile("NeroHole_Config.json") then
			local decoded = HttpService:JSONDecode(readfile("NeroHole_Config.json"))
			for k, v in pairs(decoded) do
				if Features[k] ~= nil then Features[k] = v end
			end
			if slidersRegistry["HeadChance"] then slidersRegistry["HeadChance"](Features.HeadChance) end
			if slidersRegistry["BodyChance"] then slidersRegistry["BodyChance"](Features.BodyChance) end
			if slidersRegistry["AimbotFOV"] then slidersRegistry["AimbotFOV"](Features.AimbotFOV) end
			RefreshFOVPadUI()
		end
	end)
end)

local KillBtn = Instance.new("TextButton", pagesData["Service"])
KillBtn.Size = UDim2.new(1, -10, 0, 42)
KillBtn.Text = "🛑 ВИМКНУТИ СКРИПТ (KILL SWITCH)"
KillBtn.TextColor3, KillBtn.Font, KillBtn.TextSize = Color3.fromRGB(255, 255, 255), Enum.Font.SourceSansBold, 13
ApplyTacticalStyle(KillBtn, Color3.fromRGB(180, 30, 50), Color3.fromRGB(255, 60, 80), 8)
KillBtn.MouseButton1Click:Connect(function() ConfirmOverlay.Visible = true end)

local function CreateSkeleton()
	local lines = {}
	local joints = {
		{"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"},
		{"UpperTorso", "LeftUpperArm"}, {"LeftUpperArm", "LeftLowerArm"},
		{"UpperTorso", "RightUpperArm"}, {"RightUpperArm", "RightLowerArm"},
		{"LowerTorso", "LeftUpperLeg"}, {"LeftUpperLeg", "LeftLowerLeg"},
		{"LowerTorso", "RightUpperLeg"}, {"RightUpperLeg", "RightLowerLeg"},
		{"Head", "Torso"}, {"Torso", "Left Arm"}, {"Torso", "Right Arm"},
		{"Torso", "Left Leg"}, {"Torso", "Right Leg"}
	}
	for _, j in ipairs(joints) do
		local line = safeDrawingNew("Line")
		if line then line.Thickness, line.Visible = 1.5, false end
		table.insert(lines, {Line = line, A = j[1], B = j[2]})
	end
	return lines
end

Players.PlayerRemoving:Connect(RemoveESP)

local function IsVisible(targetPart, targetChar)
	if not Features.VisibleCheck then return true end
	local cam = getCamera()
	if not cam then return true end
	local origin = cam.CFrame.Position
	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = {cam}
	if LocalPlayer.Character then table.insert(ignore, LocalPlayer.Character) end
	if targetChar then table.insert(ignore, targetChar) end
	raycastParams.FilterDescendantsInstances = ignore
	local result = workspace:Raycast(origin, targetPart.Position - origin, raycastParams)
	return result == nil
end

local function IsValidTarget(p)
	if p == LocalPlayer then return false end
	local ch = p.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return false end
	if Features.TeamCheck and LocalPlayer.Team and p.Team and LocalPlayer.Team == p.Team then
		return false
	end
	return true
end

local function PickAimPart(ch)
	local head = ch:FindFirstChild("Head")
	local root = ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")
	if not head then return root end
	if not root then return head end
	local total = math.max(1, Features.HeadChance + Features.BodyChance)
	local roll = math.random(1, total)
	return (roll <= Features.HeadChance) and head or root
end

local function GetClosestTargetAimbot()
	local cam = getCamera()
	if not cam then return nil end
	local target, minMetric = nil, math.huge
	local centerPos = GetFOVCenter()
	local clampedFOV = math.clamp(Features.AimbotFOV, 30, 600)

	for _, p in ipairs(Players:GetPlayers()) do
		if IsValidTarget(p) and p.Character then
			local checkPart = p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart")
			if checkPart and IsVisible(checkPart, p.Character) then
				local pos, onS = cam:WorldToViewportPoint(checkPart.Position)
				if onS and pos.Z > 0 then
					local fovDist = (Vector2.new(pos.X, pos.Y) - centerPos).Magnitude
					if fovDist <= clampedFOV and fovDist < minMetric then
						minMetric = fovDist
						target = PickAimPart(p.Character)
					end
				end
			end
		end
	end
	return target
end

local function GetClosestTarget360()
	local cam = getCamera()
	if not cam then return nil end
	local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	local originPos = myRoot and myRoot.Position or cam.CFrame.Position
	local target, minDist = nil, math.huge

	for _, p in ipairs(Players:GetPlayers()) do
		if IsValidTarget(p) and p.Character then
			local checkPart = p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart")
			if checkPart and IsVisible(checkPart, p.Character) then
				local d = (originPos - checkPart.Position).Magnitude
				if d < minDist then
					minDist = d
					target = PickAimPart(p.Character)
				end
			end
		end
	end
	return target
end

local function ComputeCharacterBox(cam, ch, root, head, hum)
	local vp = cam.ViewportSize
	local hip = (hum and hum.HipHeight and hum.HipHeight > 0) and hum.HipHeight or 2
	local footWorld = root.Position - Vector3.new(0, hip + 1.0, 0)
	local headWorld = (head and (head.Position + Vector3.new(0, head.Size.Y * 0.55, 0))) or (root.Position + Vector3.new(0, 2.8, 0))

	local topV, topOn = cam:WorldToViewportPoint(headWorld)
	local botV, botOn = cam:WorldToViewportPoint(footWorld)
	if topV.Z <= 0 and botV.Z <= 0 then return nil end
	if not topOn and not botOn then return nil end

	local rawH = math.abs(botV.Y - topV.Y)
	if rawH < 4 then return nil end
	local boxH = math.clamp(rawH, 14, vp.Y * 0.92)
	local boxW = math.clamp(boxH * 0.55, 10, vp.X * 0.5)
	local centerX = (topV.X + botV.X) * 0.5
	local boxX = centerX - (boxW * 0.5)
	local boxY = math.min(topV.Y, botV.Y)

	if boxX + boxW < 0 or boxX > vp.X or boxY + boxH < 0 or boxY > vp.Y then
		return nil
	end
	return boxX, boxY, boxW, boxH
end

task.spawn(function()
	local hue = 0
	while ScreenGui.Parent and task.wait(0.05) do
		hue = (hue + 0.01) % 1
		local rgbCol = Color3.fromHSV(hue, 1, 1)
		OpenStroke.Color = rgbCol
		if Features.RGB_Menu then
			MainStroke.Color = rgbCol
			HeaderBar.BackgroundColor3 = rgbCol
		end
		if Features.RGB_FOV and FOVCircle then pcall(function() FOVCircle.Color = rgbCol end) end
	end
end)

local lastAutoFire = 0
RunService:BindToRenderStep("NeroHoleLoop", Enum.RenderPriority.Camera.Value + 1, function()
	local cam = getCamera()
	if not cam then return end

	local centerPos = GetFOVCenter()
	local clampedFOV = math.clamp(Features.AimbotFOV, 30, 600)
	if FOVCircle then
		pcall(function()
			FOVCircle.Position = centerPos
			FOVCircle.Radius = clampedFOV
			FOVCircle.Visible = Features.FOVVisible and Features.Aimbot and not Features.Aimbot360
			if not Features.RGB_FOV then FOVCircle.Color = Features.ESP_BoxColor end
		end)
	end

	Aim360Badge.Visible = Features.Aimbot360

	if Features.Crosshair_Enabled and CrosshairDrawing and SquareCrosshair then
		local screenCenter = cam.ViewportSize * 0.5
		local cColor = Features.Crosshair_RGB and Color3.fromHSV((os.clock() % 5) / 5, 1, 1) or Color3.fromRGB(255, 255, 255)
		pcall(function()
			if Features.Crosshair_Type == "Circle" then
				SquareCrosshair.Visible = false
				CrosshairDrawing.Visible = true
				CrosshairDrawing.Position = screenCenter
				CrosshairDrawing.Radius = Features.Crosshair_Size * 2.5
				CrosshairDrawing.Color = cColor
			else
				CrosshairDrawing.Visible = false
				SquareCrosshair.Visible = true
				SquareCrosshair.Size = Vector2.new(Features.Crosshair_Size * 4, Features.Crosshair_Size * 4)
				SquareCrosshair.Position = screenCenter - (SquareCrosshair.Size * 0.5)
				SquareCrosshair.Color = cColor
			end
		end)
	else
		setDrawVisible(CrosshairDrawing, false)
		setDrawVisible(SquareCrosshair, false)
	end

	local isRmbPressed = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
	local aimTarget = nil
	if Features.Aimbot360 then
		aimTarget = GetClosestTarget360()
		if aimTarget then
			cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, aimTarget.Position), 1)
		end
	elseif Features.Aimbot and isRmbPressed then
		aimTarget = GetClosestTargetAimbot()
		if aimTarget then
			cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, aimTarget.Position), 0.75)
		end
	end
	if aimTarget and Features.AutoFire and (os.clock() - lastAutoFire) > 0.14 then
		lastAutoFire = os.clock()
		pcall(function()
			VirtualUser:Button1Down(Vector2.new(0, 0))
			task.delay(0.04, function() pcall(function() VirtualUser:Button1Up(Vector2.new(0, 0)) end) end)
		end)
	end

	if Features.CameraFOVEnabled then
		cam.FieldOfView = Features.CameraFOVVal
	end

	-- Radar
	if Features.Radar_Enabled then
		for _, dot in pairs(RadarDots) do dot.Visible = false end
		local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if myRoot then
			local count = 1
			for _, p in ipairs(Players:GetPlayers()) do
				if IsValidTarget(p) and p.Character then
					local pRoot = p.Character:FindFirstChild("HumanoidRootPart")
					if pRoot then
						local dist = (pRoot.Position - myRoot.Position).Magnitude
						if dist <= Features.Radar_MaxDist then
							local dot = RadarDots[count]
							if not dot then
								dot = Instance.new("Frame", RadarDotsContainer)
								dot.Size = UDim2.new(0, 6, 0, 6)
								ApplyTacticalStyle(dot, Color3.fromRGB(255, 40, 40), Color3.fromRGB(255, 255, 255), 3)
								RadarDots[count] = dot
							end
							local lookFlat = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
							if lookFlat.Magnitude < 1e-3 then lookFlat = Vector3.zAxis end
							local relPos = CFrame.lookAt(cam.CFrame.Position, cam.CFrame.Position + lookFlat):PointToObjectSpace(pRoot.Position)
							local radarSize = RadarFrame.AbsoluteSize.X
							local scale = (radarSize * 0.5) / math.max(1, Features.Radar_MaxDist)
							local x = (radarSize * 0.5) + (relPos.X * scale)
							local y = (radarSize * 0.5) + (-relPos.Z * scale)
							if x > 4 and x < radarSize - 4 and y > 4 and y < radarSize - 4 then
								dot.Visible = true
								dot.Position = UDim2.new(0, x - 3, 0, y - 3)
							end
							count += 1
						end
					end
				end
			end
		end
	else
		for _, dot in pairs(RadarDots) do dot.Visible = false end
	end

	-- ESP
	local anyEspEnabled = Features.ESP_Box or Features.ESP_HPBar or Features.ESP_Skeleton or Features.ESP_Tracers or Features.ESP_Distance
	local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	local currentEspColor = Features.RGB_ESP and Color3.fromHSV((os.clock() % 5) / 5, 1, 1) or Features.ESP_BoxColor

	for _, p in ipairs(Players:GetPlayers()) do
		if p == LocalPlayer then continue end

		if not ESP_Store[p] then
			local box = safeDrawingNew("Square")
			local hpBg = safeDrawingNew("Square")
			local hpFill = safeDrawingNew("Square")
			local distTxt = safeDrawingNew("Text")
			local tracer = safeDrawingNew("Line")
			if box then pcall(function() box.Filled, box.Thickness = false, 1.6 end) end
			if hpBg then pcall(function() hpBg.Filled, hpBg.Color = true, Color3.fromRGB(15, 15, 20) end) end
			if hpFill then pcall(function() hpFill.Filled = true end) end
			if distTxt then pcall(function() distTxt.Size, distTxt.Center, distTxt.Outline = 13, true, true end) end
			ESP_Store[p] = { Box = box, HPBarBg = hpBg, HPBarFill = hpFill, Distance = distTxt, Tracer = tracer, Skeleton = CreateSkeleton() }
		end

		local e = ESP_Store[p]
		local ch = p.Character
		local root = ch and (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso"))
		local head = ch and ch:FindFirstChild("Head")
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")

		if not anyEspEnabled or not root or not hum or hum.Health <= 0 then
			HideESPItem(e)
			continue
		end

		local boxX, boxY, boxW, boxH = ComputeCharacterBox(cam, ch, root, head, hum)
		if not boxX then
			HideESPItem(e)
			continue
		end

		local boxColor = currentEspColor
		if not Features.RGB_ESP then
			local visPart = head or root
			boxColor = IsVisible(visPart, ch) and Features.ESP_VisibleColor or Features.ESP_HiddenColor
		end

		local centerX = boxX + (boxW * 0.5)
		if e.Box then pcall(function() e.Box.Visible, e.Box.Size, e.Box.Position, e.Box.Color = Features.ESP_Box, Vector2.new(boxW, boxH), Vector2.new(boxX, boxY), boxColor end) end

		if Features.ESP_HPBar and e.HPBarBg and e.HPBarFill then
			local hpPct = math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1)
			pcall(function()
				e.HPBarBg.Visible, e.HPBarBg.Size, e.HPBarBg.Position = true, Vector2.new(4, boxH), Vector2.new(boxX - 7, boxY)
				e.HPBarFill.Visible, e.HPBarFill.Size, e.HPBarFill.Position, e.HPBarFill.Color = true, Vector2.new(4, math.max(1, boxH * hpPct)), Vector2.new(boxX - 7, boxY + (boxH * (1 - hpPct))), Color3.fromHSV(hpPct * 0.33, 0.9, 1)
			end)
		else
			setDrawVisible(e.HPBarBg, false)
			setDrawVisible(e.HPBarFill, false)
		end

		if Features.ESP_Distance and e.Distance then
			local dist = myRoot and math.floor((myRoot.Position - root.Position).Magnitude) or 0
			pcall(function()
				e.Distance.Visible, e.Distance.Text, e.Distance.Position, e.Distance.Color = true, string.format("%s [%dm]", p.DisplayName, dist), Vector2.new(centerX, boxY + boxH + 4), Color3.fromRGB(235, 235, 245)
			end)
		else
			setDrawVisible(e.Distance, false)
		end

		if e.Tracer then
			pcall(function()
				e.Tracer.Visible, e.Tracer.From, e.Tracer.To, e.Tracer.Color = Features.ESP_Tracers, Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y), Vector2.new(centerX, boxY + boxH), boxColor
			end)
		end

		if Features.ESP_Skeleton then
			for _, sk in ipairs(e.Skeleton) do
				local pA = ch:FindFirstChild(sk.A)
				local pB = ch:FindFirstChild(sk.B)
				if sk.Line and pA and pB and pA:IsA("BasePart") and pB:IsA("BasePart") then
					local vA, sA = cam:WorldToViewportPoint(pA.Position)
					local vB, sB = cam:WorldToViewportPoint(pB.Position)
					if sA and sB and vA.Z > 0 and vB.Z > 0 then
						pcall(function() sk.Line.Visible, sk.Line.From, sk.Line.To, sk.Line.Color = true, Vector2.new(vA.X, vA.Y), Vector2.new(vB.X, vB.Y), boxColor end)
					else
						setDrawVisible(sk.Line, false)
					end
				else
					setDrawVisible(sk.Line, false)
				end
			end
		else
			for _, sk in ipairs(e.Skeleton) do setDrawVisible(sk.Line, false) end
		end
	end
end)

RunService.Stepped:Connect(function()
	local char = LocalPlayer.Character
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			if Features.SpeedHack then hum.WalkSpeed = Features.SpeedValue end
			if Features.JumpHack then hum.UseJumpPower = true hum.JumpPower = Features.JumpValue end
		end
		if Features.Noclip then
			for _, v in ipairs(char:GetDescendants()) do
				if v:IsA("BasePart") then v.CanCollide = false end
			end
		end
	end
end)

UserInputService.JumpRequest:Connect(function()
	local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if Features.InfJump and hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end)
