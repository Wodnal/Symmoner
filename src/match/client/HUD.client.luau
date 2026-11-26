local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local state = ReplicatedStorage:WaitForChild("SymmonnerMatch")
local inventory = player:WaitForChild("DiceInventory")
local takeItem = state:WaitForChild("TakeItem")
local throwItem = state:WaitForChild("ThrowItem")
local throwStage = state:WaitForChild("ThrowStage")
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")

local oldLobbyGui = player:WaitForChild("PlayerGui"):FindFirstChild("LobbyQueueUI")
if oldLobbyGui then oldLobbyGui:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "SymmonnerHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local function playLocal(asset, volume, pitch)
	local sound = Instance.new("Sound")
	sound.SoundId = asset
	sound.Volume = volume or 0.4
	sound.PlaybackSpeed = pitch or 1
	sound.Parent = SoundService
	SoundService:PlayLocalSound(sound)
	task.delay(5, function()
		if sound.Parent then sound:Destroy() end
	end)
	return sound
end

local function rounded(parent, color, transparency, radius)
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = transparency or 0
	frame.BorderSizePixel = 0
	frame.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 6)
	corner.Parent = frame
	return frame
end

local function text(parent, value, size, color, font)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Text = value
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextSize = size or 16
	label.Font = font or Enum.Font.GothamMedium
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

local objective = rounded(gui, Color3.fromRGB(17, 13, 12), 0.2, 8)
objective.AnchorPoint = Vector2.new(0.5, 0)
objective.Position = UDim2.new(0.5, 0, 0, 18)
objective.Size = UDim2.new(0.58, 0, 0, 48)
local objectiveText = text(objective, "", 20, Color3.fromRGB(255, 237, 195), Enum.Font.GothamBold)
objectiveText.TextXAlignment = Enum.TextXAlignment.Center
objectiveText.Size = UDim2.fromScale(1, 1)
local objectiveStroke = Instance.new("UIStroke")
objectiveStroke.Color = Color3.fromRGB(126, 85, 44)
objectiveStroke.Transparency = 0.35
objectiveStroke.Parent = objective

local vitals = rounded(gui, Color3.fromRGB(12, 11, 14), 0.12, 8)
vitals.Position = UDim2.fromOffset(22, 22)
vitals.Size = UDim2.fromOffset(250, 82)
local hpText = text(vitals, "♥  100 / 100", 18, Color3.fromRGB(255, 210, 180), Enum.Font.GothamBold)
hpText.Position = UDim2.fromOffset(12, 6)
hpText.Size = UDim2.new(1, -24, 0, 24)
local hpBack = rounded(vitals, Color3.fromRGB(67, 26, 27), 0, 3)
hpBack.Position = UDim2.fromOffset(12, 36)
hpBack.Size = UDim2.new(1, -24, 0, 9)
local hpFill = rounded(hpBack, Color3.fromRGB(190, 57, 51), 0, 3)
hpFill.Size = UDim2.fromScale(1, 1)
local staminaText = text(vitals, "STAMINA", 10, Color3.fromRGB(190, 190, 202), Enum.Font.GothamBold)
staminaText.Position = UDim2.fromOffset(12, 51)
staminaText.Size = UDim2.fromOffset(58, 20)
local staminaBack = rounded(vitals, Color3.fromRGB(35, 38, 55), 0, 3)
staminaBack.Position = UDim2.fromOffset(75, 57)
staminaBack.Size = UDim2.new(1, -87, 0, 7)
local staminaFill = rounded(staminaBack, Color3.fromRGB(92, 139, 215), 0, 3)
staminaFill.Size = UDim2.fromScale(1, 1)

local score = rounded(gui, Color3.fromRGB(15, 13, 12), 0.12, 8)
score.AnchorPoint = Vector2.new(1, 0)
score.Position = UDim2.new(1, -22, 0, 22)
score.Size = UDim2.fromOffset(130, 44)
local scoreText = text(score, "◉  0", 21, Color3.fromRGB(255, 218, 125), Enum.Font.GothamBold)
scoreText.TextXAlignment = Enum.TextXAlignment.Center
scoreText.Size = UDim2.fromScale(1, 1)

local carried = rounded(gui, Color3.fromRGB(35, 24, 15), 0.08, 6)
carried.AnchorPoint = Vector2.new(1, 0)
carried.Position = UDim2.new(1, -22, 0, 74)
carried.Size = UDim2.fromOffset(180, 30)
local carriedText = text(carried, "ИДОЛ: НЕТ", 13, Color3.fromRGB(255, 220, 145), Enum.Font.GothamBold)
carriedText.TextXAlignment = Enum.TextXAlignment.Center
carriedText.Size = UDim2.fromScale(1, 1)

local slots = rounded(gui, Color3.fromRGB(10, 9, 12), 0.22, 12)
slots.AnchorPoint = Vector2.new(0.5, 1)
slots.Position = UDim2.new(0.5, 0, 1, -22)
slots.Size = UDim2.fromOffset(372, 96)
local slotsStroke = Instance.new("UIStroke")
slotsStroke.Color = Color3.fromRGB(148, 116, 66)
slotsStroke.Thickness = 1
slotsStroke.Transparency = 0.55
slotsStroke.Parent = slots
local slotsGradient = Instance.new("UIGradient")
slotsGradient.Rotation = 90
slotsGradient.Color = ColorSequence.new(Color3.fromRGB(38, 33, 38), Color3.fromRGB(8, 7, 9))
slotsGradient.Parent = slots
local slotLayout = Instance.new("UIListLayout")
slotLayout.FillDirection = Enum.FillDirection.Horizontal
slotLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
slotLayout.VerticalAlignment = Enum.VerticalAlignment.Center
slotLayout.Padding = UDim.new(0, 8)
slotLayout.Parent = slots

local itemLabels = {Heal = "ЛЕЧЕНИЕ", Teleport = "ТЕЛЕПОРТ", AntiGravity = "ЛЕВИТАЦИЯ", Hazard = "ОПАСНОСТЬ", Idol = "ИДОЛ"}
local itemColors = {Heal = Color3.fromRGB(50, 158, 91), Teleport = Color3.fromRGB(102, 67, 185), AntiGravity = Color3.fromRGB(61, 132, 183), Hazard = Color3.fromRGB(177, 72, 44), Idol = Color3.fromRGB(150, 110, 40)}
local itemIcons = {Heal = "✚", Teleport = "➤", AntiGravity = "▲", Hazard = "☠", Idol = "◈"}

local function makeSlot(index)
	local slot = Instance.new("TextButton")
	slot.Text = ""
	slot.AutoButtonColor = false
	slot.BackgroundColor3 = Color3.fromRGB(44, 39, 46)
	slot.BorderSizePixel = 0
	slot.Size = UDim2.fromOffset(112, 76)
	slot.Parent = slots
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = slot
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.fromRGB(96, 88, 100), Color3.fromRGB(26, 22, 28))
	gradient.Parent = slot
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(198, 158, 94)
	stroke.Thickness = 1.4
	stroke.Transparency = 0.5
	stroke.Parent = slot
	local keyBadge = rounded(slot, Color3.fromRGB(12, 10, 14), 0.15, 4)
	keyBadge.Position = UDim2.fromOffset(6, 5)
	keyBadge.Size = UDim2.fromOffset(18, 18)
	local key = text(keyBadge, tostring(index), 11, Color3.fromRGB(228, 206, 164), Enum.Font.GothamBold)
	key.Size = UDim2.fromScale(1, 1)
	key.TextXAlignment = Enum.TextXAlignment.Center
	local icon = text(slot, "·", 26, Color3.fromRGB(126, 118, 132), Enum.Font.GothamBlack)
	icon.Position = UDim2.fromOffset(0, 10)
	icon.Size = UDim2.new(1, 0, 0, 28)
	icon.TextXAlignment = Enum.TextXAlignment.Center
	local name = text(slot, "ПУСТО", 11, Color3.fromRGB(235, 230, 220), Enum.Font.GothamBold)
	name.Position = UDim2.fromOffset(4, 42)
	name.Size = UDim2.new(1, -8, 0, 14)
	name.TextXAlignment = Enum.TextXAlignment.Center
	local status = text(slot, "", 10, Color3.fromRGB(214, 196, 152), Enum.Font.GothamBold)
	status.Position = UDim2.fromOffset(4, 57)
	status.Size = UDim2.new(1, -8, 0, 13)
	status.TextXAlignment = Enum.TextXAlignment.Center
	slot.MouseEnter:Connect(function()
		if slot:GetAttribute("Locked") then return end
		stroke.Transparency = 0.05
	end)
	slot.MouseLeave:Connect(function()
		stroke.Transparency = if slot:GetAttribute("Locked") then 0.85 else 0.5
	end)
	return {frame = slot, name = name, status = status, icon = icon, stroke = stroke, gradient = gradient}
end

local slotButtons = {}
for slotNumber = 1, 3 do
	local slot = makeSlot(slotNumber)
	slot.frame.Activated:Connect(function()
		if slot.frame:GetAttribute("Locked") then return end
		local value = slot.value
		if not value or value == "" or value == "Idol" then return end
		playLocal("rbxasset://sounds/clickfast.wav", 0.3, 1.1)
		takeItem:FireServer(slotNumber)
	end)
	slotButtons[slotNumber] = slot
end

local function updateVitals()
	local health = humanoid.Health
	local maxHealth = math.max(1, humanoid.MaxHealth)
	hpText.Text = string.format("♥  %d / %d", math.floor(health + 0.5), math.floor(maxHealth + 0.5))
	hpFill.Size = UDim2.fromScale(math.clamp(health / maxHealth, 0, 1), 1)
	local color = health <= maxHealth * 0.25 and Color3.fromRGB(244, 60, 47) or Color3.fromRGB(190, 57, 51)
	hpFill.BackgroundColor3 = color
end
humanoid.HealthChanged:Connect(updateVitals)
player.CharacterAdded:Connect(function(newCharacter)
	character = newCharacter
	humanoid = newCharacter:WaitForChild("Humanoid")
	humanoid.HealthChanged:Connect(updateVitals)
	updateVitals()
end)

local function updateMessage()
	objectiveText.Text = state.Message.Value
end
state.Message.Changed:Connect(updateMessage)
updateMessage()

local heartbeat = Instance.new("Sound")
heartbeat.SoundId = "rbxasset://sounds/impact_water.mp3"
heartbeat.Looped = true
heartbeat.Volume = 0
heartbeat.PlaybackSpeed = 0.45
heartbeat.Parent = SoundService
heartbeat:Play()

local function updateHeartbeat()
	local ratio = humanoid.Health / math.max(1, humanoid.MaxHealth)
	if ratio <= 0.35 and humanoid.Health > 0 then
		heartbeat.Volume = math.clamp((0.35 - ratio) * 2.2, 0.05, 0.5)
		heartbeat.PlaybackSpeed = 0.4 + (1 - ratio) * 0.35
	else
		heartbeat.Volume = 0
	end
end
humanoid.HealthChanged:Connect(updateHeartbeat)
updateHeartbeat()

local function heldItemName()
	local name = player:GetAttribute("HeldItem")
	if type(name) == "string" and name ~= "" and name ~= "Idol" then return name end
	return nil
end

local function refreshSlots()
	local held = heldItemName()
	local idolHeld = (player:GetAttribute("CarriedIdol") or 0) > 0
	local heldSlot = player:GetAttribute("HeldSlot") or 0
	for index = 1, 3 do
		local slot = slotButtons[index]
		local value = inventory:FindFirstChild("Slot" .. index)
		local item = value and value.Value or ""
		slot.value = item
		local locked = idolHeld and item ~= "Idol"
		slot.frame:SetAttribute("Locked", locked)
		slot.frame.Active = not locked
		slot.frame.BackgroundTransparency = if locked then 0.45 else 0
		if item == "" then
			slot.icon.Text = "·"
			slot.icon.TextColor3 = Color3.fromRGB(110, 104, 116)
			slot.name.Text = "ПУСТО"
			slot.name.TextColor3 = Color3.fromRGB(150, 144, 154)
			slot.status.Text = ""
			slot.stroke.Color = Color3.fromRGB(198, 158, 94)
			slot.stroke.Transparency = 0.65
			slot.gradient.Color = ColorSequence.new(Color3.fromRGB(58, 53, 60), Color3.fromRGB(22, 19, 24))
		else
			local color = itemColors[item] or Color3.fromRGB(110, 100, 120)
			local inHands = heldSlot == index and held == item
			slot.icon.Text = itemIcons[item] or "?"
			slot.icon.TextColor3 = Color3.fromRGB(255, 242, 210)
			slot.name.Text = itemLabels[item] or item
			slot.name.TextColor3 = Color3.fromRGB(255, 246, 226)
			slot.status.Text = if inHands then "В РУКАХ" elseif item == "Idol" then "ЗАДАНИЕ" else "1–3 / КЛИК"
			slot.status.TextColor3 = if inHands then Color3.fromRGB(255, 226, 158) else Color3.fromRGB(206, 194, 172)
			slot.stroke.Color = color
			slot.stroke.Transparency = if inHands then 0.05 else 0.3
			slot.gradient.Color = if inHands
				then ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.25), color:Lerp(Color3.new(0, 0, 0), 0.55))
				else ColorSequence.new(color, color:Lerp(Color3.new(0, 0, 0), 0.7))
		end
	end
	local amount = player:GetAttribute("CarriedIdol") or 0
	carriedText.Text = if amount > 0 then "ИДОЛ В РУКАХ: " .. amount .. " PTS" else "ИДОЛ: НЕТ"
	carried.BackgroundColor3 = if amount > 0 then Color3.fromRGB(96, 68, 24) else Color3.fromRGB(35, 24, 15)
end

for index = 1, 3 do
	local value = inventory:WaitForChild("Slot" .. index)
	value.Changed:Connect(refreshSlots)
end
refreshSlots()
updateVitals()

local holdBarBack = rounded(gui, Color3.fromRGB(20, 16, 20), 0.2, 6)
holdBarBack.AnchorPoint = Vector2.new(0.5, 1)
holdBarBack.Position = UDim2.new(0.5, 0, 1, -152)
holdBarBack.Size = UDim2.fromOffset(220, 10)
holdBarBack.Visible = false
local holdBarFill = rounded(holdBarBack, Color3.fromRGB(226, 158, 62), 0, 6)
holdBarFill.Size = UDim2.fromScale(0, 1)

local throwHint = text(gui, "", 13, Color3.fromRGB(209, 188, 155), Enum.Font.GothamMedium)
throwHint.AnchorPoint = Vector2.new(0.5, 1)
throwHint.Position = UDim2.new(0.5, 0, 1, -124)
throwHint.Size = UDim2.fromOffset(470, 24)
throwHint.TextXAlignment = Enum.TextXAlignment.Center

local holding = false
local throwStart = 0

local function refreshHint()
	local held = heldItemName()
	local idol = player:GetAttribute("CarriedIdol") or 0
	if player:GetAttribute("HoldingStageDie") == true then
		throwHint.Text = "Удерживайте ЛКМ и отпустите, чтобы бросить кубик этапа"
		throwHint.TextColor3 = Color3.fromRGB(255, 214, 130)
	elseif idol > 0 then
		throwHint.Text = "Идол занимает слот и руки · G — поставить идола · подойдите к доске, чтобы сдать"
		throwHint.TextColor3 = Color3.fromRGB(255, 220, 150)
	elseif held then
		throwHint.Text = "ЛКМ — бросок · " .. (itemLabels[held] or held) .. " · нажмите клавишу слота, чтобы убрать"
		throwHint.TextColor3 = Color3.fromRGB(210, 232, 210)
	else
		throwHint.Text = "E — поднять кубик этапа · 1–3 — взять предмет · ЛКМ — бросить · G — поставить идола"
		throwHint.TextColor3 = Color3.fromRGB(209, 188, 155)
	end
	if not (player:GetAttribute("HoldingStageDie") == true or held) then
		holding = false
		holdBarBack.Visible = false
	end
end

local keyToSlot = {[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3}

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if player:GetAttribute("HoldingStageDie") == true or heldItemName() then
			holding = true
			throwStart = os.clock()
			holdBarBack.Visible = true
			holdBarFill.Size = UDim2.fromScale(0, 1)
			TweenService:Create(holdBarFill, TweenInfo.new(2.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.fromScale(1, 1)}):Play()
		end
		return
	end
	if input.KeyCode == Enum.KeyCode.G then
		if (player:GetAttribute("CarriedIdol") or 0) > 0 then
			local camera = workspace.CurrentCamera
			playLocal("rbxasset://sounds/switch3.wav", 0.4, 0.8)
			throwItem:FireServer("Idol", camera and camera.CFrame.LookVector or Vector3.new(0, 0, -1), 26)
		end
		return
	end
	local index = keyToSlot[input.KeyCode]
	if index then
		local slot = slotButtons[index]
		if slot and slot.value and slot.value ~= "" and slot.value ~= "Idol" then
			playLocal("rbxasset://sounds/clickfast.wav", 0.3, 1.1)
			takeItem:FireServer(index)
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 or not holding then return end
	holding = false
	holdBarBack.Visible = false
	local camera = workspace.CurrentCamera
	local direction = camera and camera.CFrame.LookVector or Vector3.new(0, 0, -1)
	local power = math.clamp(18 + (os.clock() - throwStart) * 12, 18, 45)
	if player:GetAttribute("HoldingStageDie") == true then
		playLocal("rbxasset://sounds/switch3.wav", 0.45, 0.9)
		throwStage:FireServer(direction, power)
	elseif heldItemName() then
		playLocal("rbxasset://sounds/action_falling.mp3", 0.4, 1)
		throwItem:FireServer("Die", direction, power)
	end
end)

player:GetAttributeChangedSignal("HoldingStageDie"):Connect(refreshHint)
player:GetAttributeChangedSignal("HeldItem"):Connect(function()
	refreshSlots()
	refreshHint()
end)
player:GetAttributeChangedSignal("HeldSlot"):Connect(refreshSlots)
player:GetAttributeChangedSignal("CarriedIdol"):Connect(function()
	refreshSlots()
	refreshHint()
end)
refreshHint()
