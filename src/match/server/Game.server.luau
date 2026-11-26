local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local state = Instance.new("Folder")
state.Name = "SymmonnerMatch"
state.Parent = ReplicatedStorage
local message = Instance.new("StringValue")
message.Name = "Message"
message.Value = "Исследуйте комнату и бросайте кубик на доске."
message.Parent = state
local takeItem = Instance.new("RemoteEvent")
takeItem.Name = "TakeItem"
takeItem.Parent = state
local throwItem = Instance.new("RemoteEvent")
throwItem.Name = "ThrowItem"
throwItem.Parent = state
local throwStage = Instance.new("RemoteEvent")
throwStage.Name = "ThrowStage"
throwStage.Parent = state

local world = Workspace:WaitForChild("GameRoom")
local board = world:WaitForChild("Board")
local spawn = world:WaitForChild("MatchSpawn")
for _, object in Workspace:GetDescendants() do
	if object:IsA("SpawnLocation") and object ~= spawn then
		object.Enabled = false
	end
end
local function promptOn(part, action, object)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 10
	prompt.Parent = part
	return prompt
end
local function playSound(position, asset, pitch, volume)
	local speaker = Instance.new("Part")
	speaker.Name = "Sfx"
	speaker.Anchored = true
	speaker.CanCollide = false
	speaker.CanTouch = false
	speaker.Transparency = 1
	speaker.Size = Vector3.new(0.2, 0.2, 0.2)
	speaker.CFrame = CFrame.new(position)
	speaker.Parent = Workspace
	local sound = Instance.new("Sound")
	sound.SoundId = asset
	sound.PlaybackSpeed = pitch or 1
	sound.Volume = volume or 0.55
	sound.RollOffMaxDistance = 90
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.Parent = speaker
	sound:Play()
	task.delay(4, function()
		speaker:Destroy()
	end)
end
local function addDieFaces(part, numbers, color)
	local order = {Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top, Enum.NormalId.Bottom}
	for index, faceId in order do
		local surface = Instance.new("SurfaceGui")
		surface.Name = "Face" .. index
		surface.Face = faceId
		surface.AlwaysOnTop = false
		surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surface.PixelsPerStud = 64
		surface.Parent = part
		local frame = Instance.new("Frame")
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundColor3 = color or Color3.fromRGB(46, 26, 70)
		frame.BorderSizePixel = 0
		frame.Parent = surface
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.12, 0)
		corner.Parent = frame
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(216, 170, 84)
		stroke.Thickness = 3
		stroke.Transparency = 0.2
		stroke.Parent = frame
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = numbers[index]
		label.TextColor3 = Color3.fromRGB(255, 232, 176)
		label.TextStrokeColor3 = Color3.fromRGB(58, 28, 8)
		label.TextStrokeTransparency = 0.35
		label.TextScaled = true
		label.Font = Enum.Font.GothamBlack
		label.Parent = frame
	end
end
local inventories = {}
local cooldowns = {}
local progress = 0
local random = Random.new()
local names = {"Heal", "Teleport", "AntiGravity", "Hazard"}
local SLOT_COUNT = 3
local clearHeldDieVisual
local function slotValue(player, index)
	local folder = inventories[player]
	local slot = folder and folder:FindFirstChild("Slot" .. index)
	return slot and slot.Value or ""
end
local function setSlotValue(player, index, value)
	local folder = inventories[player]
	local slot = folder and folder:FindFirstChild("Slot" .. index)
	if slot then slot.Value = value end
end
local function firstFreeSlot(player)
	for index = 1, SLOT_COUNT do
		if slotValue(player, index) == "" then return index end
	end
	return nil
end
local function slotOf(player, item)
	for index = 1, SLOT_COUNT do
		if slotValue(player, index) == item then return index end
	end
	return nil
end
local returnHeldDie
returnHeldDie = function(player)
	local name = player:GetAttribute("HeldItem")
	if type(name) ~= "string" or name == "" then return end
	player:SetAttribute("HeldItem", "")
	player:SetAttribute("HeldSlot", 0)
	if clearHeldDieVisual then clearHeldDieVisual(player) end
end
local function near(player, object)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return root and humanoid and humanoid.Health > 0 and (root.Position - object.Position).Magnitude <= 12
end
local createIdolVisual
local function updateIdolVisual(player)
	local value = player:GetAttribute("CarriedIdol") or 0
	if createIdolVisual and value > 0 then
		createIdolVisual(player, value)
		return
	end
	local character = player.Character
	local old = character and character:FindFirstChild("CarriedIdolVisual")
	if old then old:Destroy() end
end
local clearHeldStageDie
local function setupPlayer(player)
	player:SetAttribute("CarriedIdol", 0)
	player:SetAttribute("HoldingStageDie", false)
	player:SetAttribute("HeldItem", "")
	player:SetAttribute("HeldSlot", 0)
	player:GetAttributeChangedSignal("CarriedIdol"):Connect(function() updateIdolVisual(player) end)
	local function onCharacter(character)
		local humanoid = character:WaitForChild("Humanoid")
		humanoid.Died:Connect(function()
			player:SetAttribute("CarriedIdol", 0)
			player:SetAttribute("HoldingStageDie", false)
			local idolSlot = slotOf(player, "Idol")
			if idolSlot then setSlotValue(player, idolSlot, "") end
			returnHeldDie(player)
			if clearHeldStageDie then clearHeldStageDie(player) end
		end)
		task.defer(function() updateIdolVisual(player) end)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then task.spawn(onCharacter, player.Character) end
	local folder = Instance.new("Folder")
	folder.Name = "DiceInventory"
	folder.Parent = player
	inventories[player] = folder
	for index = 1, SLOT_COUNT do
		local slot = Instance.new("StringValue")
		slot.Name = "Slot" .. index
		slot.Value = ""
		slot.Parent = folder
	end
	folder.Slot1.Value = "Heal"
	folder.Slot2.Value = "Teleport"
end
Players.PlayerAdded:Connect(setupPlayer)
for _, player in Players:GetPlayers() do
	setupPlayer(player)
end
Players.PlayerRemoving:Connect(function(player)
	inventories[player] = nil
	cooldowns[player] = nil
end)

local BOARD_END = 30
local TARGET_POINTS = 300
local stage = 0
local points = 0
local totalPoints = 0
local phase = "READY"
local stageDie
local dieResolved = false
local createStageDie
local boardPrompt = promptOn(board, "Бросить кубик этапа", "Проклятая доска")
boardPrompt.Enabled = false
local boardInfo = Instance.new("BillboardGui")
boardInfo.Name = "BoardInfo"
boardInfo.Size = UDim2.fromOffset(300, 70)
boardInfo.StudsOffset = Vector3.new(0, 4, 0)
boardInfo.AlwaysOnTop = true
boardInfo.Parent = board
local boardLabel = Instance.new("TextLabel")
boardLabel.Size = UDim2.fromScale(1, 1)
boardLabel.BackgroundTransparency = 1
boardLabel.TextColor3 = Color3.fromRGB(255, 220, 143)
boardLabel.TextStrokeTransparency = 0
boardLabel.TextScaled = true
boardLabel.Font = Enum.Font.GothamBold
boardLabel.Parent = boardInfo
local function updateBoard()
	if phase ~= "READY" then
		for _, participant in Players:GetPlayers() do
			if participant:GetAttribute("HoldingStageDie") then
				participant:SetAttribute("HoldingStageDie", false)
				if clearHeldStageDie then clearHeldStageDie(participant) end
			end
		end
	end
	if phase == "READY" and (not stageDie or dieResolved) then
		dieResolved = false
		createStageDie()
	end
	if phase == "READY" then
		boardLabel.Text = "КУБИК ГОТОВ\nВернитесь в безопасную зону!"
	elseif phase == "EXPLORE" then
		boardLabel.Text = "ДО СЛЕДУЮЩЕГО КУБИКА: " .. math.max(0, TARGET_POINTS - points)
	else
		boardLabel.Text = "ПОБЕДА!"
	end
	boardPrompt.Enabled = false
end
local function addIdolPoints(value, who)
	points += value
	totalPoints += value
	playSound(board.Position, "rbxasset://sounds/electronicpingshort.wav", 0.6, 0.9)
	if points >= TARGET_POINTS then
		phase = "READY"
		message.Value = "Следующий кубик готов! Все игроки должны вернуться к доске."
	else
		message.Value = (who and (who .. " отдаёт идола: +" .. value) or ("Идол упал на доску: +" .. value)) .. ". Осталось " .. (TARGET_POINTS - points)
	end
	updateBoard()
end
local function flyIdolToBoard(player, value)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local start = root and (root.CFrame * CFrame.new(1.3, 0.6, -1.1)).Position or (board.Position + Vector3.new(0, 6, 0))
	playSound(start, "rbxasset://sounds/switch3.wav", 0.6, 0.55)
	local finish = board.Position + Vector3.new(0, 3.6, 0)
	local idol = Instance.new("Part")
	idol.Name = "FlyingIdol"
	idol.Shape = Enum.PartType.Ball
	idol.Size = Vector3.new(1.3, 1.8, 1.3)
	idol.Color = value >= 200 and Color3.fromRGB(178, 78, 255) or Color3.fromRGB(255, 186, 52)
	idol.Material = Enum.Material.Neon
	idol.Anchored = true
	idol.CanCollide = false
	idol.CFrame = CFrame.new(start)
	idol.Parent = Workspace
	local light = Instance.new("PointLight")
	light.Color = idol.Color
	light.Brightness = 2.2
	light.Range = 12
	light.Parent = idol
	task.spawn(function()
		local duration = 0.75
		local elapsed = 0
		while elapsed < duration and idol.Parent do
			elapsed += task.wait()
			local a = math.clamp(elapsed / duration, 0, 1)
			local position = start:Lerp(finish, a) + Vector3.new(0, math.sin(a * math.pi) * 5, 0)
			idol.CFrame = CFrame.new(position) * CFrame.Angles(0, a * 14, 0)
		end
		if idol.Parent then
			idol:Destroy()
			addIdolPoints(value, player.DisplayName)
		end
	end)
end
local function insideSafeZone(root)
	local offset = root.Position - board.Position
	return math.abs(offset.X) <= 17 and math.abs(offset.Z) <= 17 and math.abs(offset.Y) <= 12
end
local resetIdols
local stagePrompt
local rollStage = Instance.new("BindableEvent")
clearHeldStageDie = function(player)
	local character = player.Character
	local held = character and character:FindFirstChild("HeldStageDie")
	if held then held:Destroy() end
end
local function createHeldStageDie(player)
	clearHeldStageDie(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local held = Instance.new("Part")
	held.Name = "HeldStageDie"
	held.Size = Vector3.new(1.25, 1.25, 1.25)
	held.Color = Color3.fromRGB(116, 60, 165)
	held.Material = Enum.Material.Neon
	held.CanCollide = false
	held.CanTouch = false
	held.Massless = true
	held.CFrame = root.CFrame * CFrame.new(0.95, 0.25, -1.7) * CFrame.Angles(math.rad(-14), math.rad(32), math.rad(6))
	held.Parent = character
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = held
	weld.Parent = held
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(190, 90, 255)
	glow.Brightness = 1.5
	glow.Range = 8
	glow.Parent = held
	addDieFaces(held, {"1", "6", "3", "4", "2", "5"})
end
local diceColors = {Heal = Color3.fromRGB(60, 176, 102), Teleport = Color3.fromRGB(130, 90, 230), AntiGravity = Color3.fromRGB(90, 168, 224), Hazard = Color3.fromRGB(226, 96, 58)}
local diceIcons = {Heal = "✚", Teleport = "➤", AntiGravity = "▲", Hazard = "☠"}
clearHeldDieVisual = function(player)
	local character = player.Character
	local held = character and character:FindFirstChild("HeldDie")
	if held then held:Destroy() end
end
local function createHeldDieVisual(player, name)
	clearHeldDieVisual(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local held = Instance.new("Part")
	held.Name = "HeldDie"
	held.Size = Vector3.new(1.15, 1.15, 1.15)
	held.Color = diceColors[name] or Color3.fromRGB(116, 60, 165)
	held.Material = Enum.Material.Neon
	held.CanCollide = false
	held.CanTouch = false
	held.Massless = true
	held.CFrame = root.CFrame * CFrame.new(-0.95, 0.25, -1.7) * CFrame.Angles(math.rad(-12), math.rad(-28), 0)
	held.Parent = character
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = held
	weld.Parent = held
	local glow = Instance.new("PointLight")
	glow.Color = held.Color
	glow.Brightness = 1.4
	glow.Range = 8
	glow.Parent = held
	addDieFaces(held, {"1", "6", "3", "4", "2", "5"})
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(56, 56)
	billboard.StudsOffset = Vector3.new(0, 1.3, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = held
	local icon = Instance.new("TextLabel")
	icon.Size = UDim2.fromScale(1, 1)
	icon.BackgroundTransparency = 1
	icon.Text = diceIcons[name] or "?"
	icon.TextColor3 = Color3.fromRGB(255, 246, 218)
	icon.TextScaled = true
	icon.Font = Enum.Font.GothamBlack
	icon.TextStrokeTransparency = 0.15
	icon.Parent = billboard
end
createStageDie = function()
	if stageDie then stageDie:Destroy() end
	stageDie = Instance.new("Part")
	stageDie.Name = "StageDie"
	stageDie.Size = Vector3.new(2.2, 2.2, 2.2)
	stageDie.Position = board.Position + Vector3.new(0, 2.1, 0)
	stageDie.Color = Color3.fromRGB(82, 48, 112)
	stageDie.Material = Enum.Material.Neon
	stageDie.Anchored = true
	stageDie.CanCollide = true
	stageDie.Parent = world
	local glow = Instance.new("PointLight")
	glow.Name = "StageDieGlow"
	glow.Color = Color3.fromRGB(190, 90, 255)
	glow.Brightness = 2
	glow.Range = 14
	glow.Parent = stageDie
	addDieFaces(stageDie, {"1", "6", "3", "4", "2", "5"})
	stagePrompt = promptOn(stageDie, "Поднять", "Кубик этапа")
	stagePrompt.Triggered:Connect(function(player)
		if phase == "READY" and near(player, board) and not player:GetAttribute("HoldingStageDie") then
			player:SetAttribute("HoldingStageDie", true)
			createHeldStageDie(player)
			playSound(stageDie.Position, "rbxasset://sounds/switch.wav", 1.2, 0.5)
			stagePrompt.Enabled = false
			stageDie.Transparency = 1
			stageDie.CanCollide = false
			local dieGlow = stageDie:FindFirstChild("StageDieGlow")
			if dieGlow then dieGlow.Enabled = false end
			message.Value = player.DisplayName .. " поднял кубик. Удерживайте ЛКМ и отпустите, чтобы бросить."
			task.delay(15, function()
				if player.Parent and player:GetAttribute("HoldingStageDie") and phase == "READY" and stageDie and stageDie.Parent then
					player:SetAttribute("HoldingStageDie", false)
					clearHeldStageDie(player)
					stageDie.Transparency = 0
					stageDie.CanCollide = true
					local dieGlow = stageDie:FindFirstChild("StageDieGlow")
					if dieGlow then dieGlow.Enabled = true end
					stagePrompt.Enabled = true
					message.Value = "Кубик вернулся на доску. Подойдите и поднимите снова."
				end
			end)
		end
	end)
end
createIdolVisual = function(player, value)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not root then return end
	local old = character:FindFirstChild("CarriedIdolVisual")
	if old then old:Destroy() end
	local idol = Instance.new("Part")
	idol.Name = "CarriedIdolVisual"
	idol.Shape = Enum.PartType.Ball
	idol.Size = Vector3.new(1.1, 1.4, 1.1)
	idol.Color = value >= 200 and Color3.fromRGB(170, 60, 255) or Color3.fromRGB(255, 181, 35)
	idol.Material = Enum.Material.Neon
	idol.CanCollide = false
	idol.Massless = true
	idol.CFrame = root.CFrame * CFrame.new(1.3, 0.1, -1.1)
	idol.Parent = character
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = root, idol
	weld.Parent = idol
	local glow = Instance.new("PointLight")
	glow.Color = idol.Color
	glow.Range = 8
	glow.Brightness = 1.4
	glow.Parent = idol
end
local function clearIdolVisual(player)
	local character = player.Character
	local idol = character and character:FindFirstChild("CarriedIdolVisual")
	if idol then idol:Destroy() end
end
local function clearIdolSlot(player)
	local index = slotOf(player, "Idol")
	if index then setSlotValue(player, index, "") end
	player:SetAttribute("HeldItem", "")
	player:SetAttribute("HeldSlot", 0)
end
local function pickUpIdol(player, value)
	if (player:GetAttribute("CarriedIdol") or 0) > 0 then return false end
	local index = firstFreeSlot(player)
	if not index then
		message.Value = "Все три слота заняты. Освободите слот для идола."
		return false
	end
	setSlotValue(player, index, "Idol")
	returnHeldDie(player)
	player:SetAttribute("CarriedIdol", value)
	player:SetAttribute("HeldItem", "Idol")
	player:SetAttribute("HeldSlot", index)
	createIdolVisual(player, value)
	return true
end
local performRoll
throwStage.OnServerEvent:Connect(function(player, direction, power)
	if phase ~= "READY" or not player:GetAttribute("HoldingStageDie") then return end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not near(player, board) or typeof(direction) ~= "Vector3" then return end
	player:SetAttribute("HoldingStageDie", false)
	clearHeldStageDie(player)
	local die = stageDie
	if not die then return end
	die.Transparency = 0
	die.CanCollide = true
	local dieGlow = die:FindFirstChild("StageDieGlow")
	if dieGlow then dieGlow.Enabled = true end
	die.CFrame = root.CFrame * CFrame.new(0, 1, -4) * CFrame.Angles(math.rad(random:NextInteger(0, 360)), math.rad(random:NextInteger(0, 360)), 0)
	die.Anchored = false
	die:SetNetworkOwner(nil)
	die.AssemblyLinearVelocity = direction.Unit * math.clamp(tonumber(power) or 28, 18, 45) + Vector3.new(0, 14, 0)
	die.AssemblyAngularVelocity = Vector3.new(random:NextNumber(-14, 14), random:NextNumber(-14, 14), random:NextNumber(-14, 14))
	stagePrompt.Enabled = false
	task.spawn(function()
		local deadline = os.clock() + 5
		while os.clock() < deadline do
			task.wait(0.12)
			if not die.Parent then return end
			if die.AssemblyLinearVelocity.Magnitude < 1.6 then break end
		end
		if die.Parent and phase == "READY" then
			die.Anchored = true
			die.AssemblyLinearVelocity = Vector3.zero
			die.AssemblyAngularVelocity = Vector3.zero
			local target = CFrame.new(board.Position + Vector3.new(0, 2.1, 0)) * CFrame.Angles(math.rad(random:NextInteger(0, 359)), math.rad(random:NextInteger(0, 359)), 0)
			TweenService:Create(die, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {CFrame = target}):Play()
			task.wait(0.4)
			rollStage:Fire(player, true)
		end
	end)
end)
boardPrompt.Triggered:Connect(function(player)
	if phase ~= "READY" or not near(player, board) then return end
	performRoll(player)
end)
performRoll = function(player, forced)
	if phase ~= "READY" then return end
	if not forced and not near(player, board) then return end
	phase = "TRANSITION"
	boardPrompt.Enabled = false
	local thrower = player.Character
	local throwerRoot = thrower and thrower:FindFirstChild("HumanoidRootPart")
	playSound(throwerRoot and throwerRoot.Position or board.Position, "rbxasset://sounds/switch3.wav", 0.9, 0.55)
	local casualties = 0
	if stage > 0 then
		for _, participant in Players:GetPlayers() do
			local character = participant.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if root and humanoid and humanoid.Health > 0 and not insideSafeZone(root) then
				playSound(root.Position, "rbxasset://sounds/uuhhh.mp3", 0.85, 0.75)
				humanoid.Health = 0
				casualties += 1
			end
		end
	end
	local roll = random:NextInteger(1, 6)
	if stageDie then
		local up = {
			[1] = CFrame.Angles(math.rad(90), 0, 0),
			[2] = CFrame.new(),
			[3] = CFrame.Angles(0, 0, math.rad(-90)),
			[4] = CFrame.Angles(0, 0, math.rad(90)),
			[5] = CFrame.Angles(math.rad(180), 0, 0),
			[6] = CFrame.Angles(math.rad(-90), 0, 0),
		}
		dieResolved = true
		if stagePrompt then stagePrompt.Enabled = false end
		stageDie.Anchored = true
		stageDie.AssemblyLinearVelocity = Vector3.zero
		stageDie.AssemblyAngularVelocity = Vector3.zero
		local target = CFrame.new(stageDie.Position) * up[roll]
		TweenService:Create(stageDie, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {CFrame = target}):Play()
		stageDie.Color = Color3.fromRGB(210, 140, 48)
		playSound(board.Position, "rbxasset://sounds/clickfast.wav", 0.7, 0.6)
		task.delay(0.5, function()
			playSound(board.Position, "rbxasset://sounds/electronicpingshort.wav", 0.55, 0.7)
		end)
	end
	stage += 1
	progress = math.min(BOARD_END, progress + roll)
	if progress >= BOARD_END then
		phase = "FINISHED"
		message.Value = "Победа! Доска пройдена. Общие очки: " .. totalPoints
	else
		points = 0
		phase = "EXPLORE"
		if resetIdols then resetIdols() end
		message.Value = "Этап " .. stage .. ": выпало " .. roll .. ", путь " .. progress .. "/" .. BOARD_END .. ". Найдите идолов!" .. (if casualties > 0 then " Вне хаба погибло: " .. casualties else "")
	end
	updateBoard()
	task.delay(1.6, function()
		if phase ~= "READY" and stageDie then
			stageDie:Destroy()
			stageDie = nil
		end
	end)
end
rollStage.Event:Connect(performRoll)
updateBoard()

task.spawn(function()
	while true do
		task.wait(0.25)
		for _, participant in Players:GetPlayers() do
			local value = participant:GetAttribute("CarriedIdol") or 0
			if value > 0 then
				local character = participant.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if phase == "EXPLORE" and root and humanoid and humanoid.Health > 0 and (root.Position - board.Position).Magnitude <= 10 then
					participant:SetAttribute("CarriedIdol", 0)
					clearIdolSlot(participant)
					flyIdolToBoard(participant, value)
				end
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	if player:GetAttribute("HoldingStageDie") and phase == "READY" and stageDie and stageDie.Parent then
		stageDie.Transparency = 0
		stageDie.CanCollide = true
		local glow = stageDie:FindFirstChild("StageDieGlow")
		if glow then glow.Enabled = true end
		if stagePrompt then stagePrompt.Enabled = true end
		message.Value = "Кубик вернулся на доску."
	end
end)

local searches = {}
resetIdols = function()
	for _, search in searches do
		search.available = true
		search.prompt.Enabled = true
	end
end
for index = 1, 4 do
	local container = world:WaitForChild("Search" .. index)
	local prompt = promptOn(container, "Обыскать", "Старый ящик")
	local search = {available = true, prompt = prompt}
	table.insert(searches, search)
	prompt.Triggered:Connect(function(player)
		local inventory = inventories[player]
		if phase ~= "EXPLORE" or not search.available or not inventory or not near(player, container) then return end
		if (player:GetAttribute("CarriedIdol") or 0) > 0 then
			message.Value = "Сначала отнесите найденного идола к доске."
			return
		end
		local free = firstFreeSlot(player)
		if not free then
			message.Value = "Все три слота заняты. Используйте или бросьте предмет."
			return
		end
		search.available = false
		prompt.Enabled = false
		task.delay(45, function()
			search.available = true
			prompt.Enabled = true
		end)
		playSound(container.Position, "rbxasset://sounds/switch.wav", 0.8, 0.5)
		if random:NextInteger(1, 4) == 1 then
			local dieName = names[random:NextInteger(1, #names)]
			setSlotValue(player, free, dieName)
			message.Value = player.DisplayName .. " находит кубик: " .. dieName .. "."
			playSound(container.Position, "rbxasset://sounds/electronicpingshort.wav", 1.35, 0.55)
			return
		end
		local values = {100, 150, 200}
		local value = values[random:NextInteger(1, #values)]
		if pickUpIdol(player, value) then
			message.Value = player.DisplayName .. " нашёл идола на " .. value .. " очков. Он занимает слот, отнесите его к доске."
			playSound(container.Position, "rbxasset://sounds/electronicpingshort.wav", 0.75, 0.8)
		end
	end)
end

takeItem.OnServerEvent:Connect(function(player, index)
	index = tonumber(index)
	if not index or index % 1 ~= 0 or index < 1 or index > SLOT_COUNT then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end
	local value = slotValue(player, index)
	if value == "" then return end
	if value == "Idol" then return end
	if (player:GetAttribute("CarriedIdol") or 0) > 0 then
		message.Value = "Идол в руках. Бросьте его на G, чтобы освободить руки."
		return
	end
	local heldSlot = player:GetAttribute("HeldSlot") or 0
	if heldSlot == index and player:GetAttribute("HeldItem") == value then
		returnHeldDie(player)
		message.Value = "Предмет убран в слот."
		return
	end
	returnHeldDie(player)
	player:SetAttribute("HeldSlot", index)
	player:SetAttribute("HeldItem", value)
	createHeldDieVisual(player, value)
	local label = if value == "Heal" then "лечение" elseif value == "Teleport" then "телепорт" elseif value == "AntiGravity" then "левитацию" else "опасность"
	message.Value = player.DisplayName .. " берёт кубик: " .. label .. ". Удерживайте ЛКМ для броска."
end)

local function applyDieEffect(player, name, position, character, root, humanoid)
	if name == "Heal" or name == "Hazard" then
		for _, target in Players:GetPlayers() do
			local targetCharacter = target.Character
			local targetRoot = targetCharacter and targetCharacter:FindFirstChild("HumanoidRootPart")
			local targetHumanoid = targetCharacter and targetCharacter:FindFirstChildOfClass("Humanoid")
			if targetRoot and targetHumanoid and targetHumanoid.Health > 0 and (targetRoot.Position - position).Magnitude <= 12 then
				if name == "Heal" then
					targetHumanoid.Health = math.min(targetHumanoid.MaxHealth, targetHumanoid.Health + 25)
				else
					targetHumanoid:TakeDamage(20)
				end
			end
		end
	elseif name == "Teleport" then
		if player.Character == character and humanoid.Health > 0 then
			character:PivotTo(CFrame.new(0, 5, 15))
		end
	elseif name == "AntiGravity" then
		if root.Parent and humanoid.Health > 0 then
			local attachment = Instance.new("Attachment")
			attachment.Parent = root
			local force = Instance.new("VectorForce")
			force.Attachment0 = attachment
			force.Force = Vector3.new(0, root.AssemblyMass * Workspace.Gravity * 0.65, 0)
			force.Parent = root
			task.delay(5, function()
				force:Destroy()
				attachment:Destroy()
			end)
		end
	end
end

local function throwMagicDie(player, name, direction, power)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then return end
	local slotIndex = player:GetAttribute("HeldSlot") or 0
	if slotValue(player, slotIndex) ~= name then
		slotIndex = slotOf(player, name) or 0
	end
	if slotIndex == 0 then return end
	setSlotValue(player, slotIndex, "")
	player:SetAttribute("HeldItem", "")
	player:SetAttribute("HeldSlot", 0)
	clearHeldDieVisual(player)
	local projectile = Instance.new("Part")
	projectile.Name = "ThrownDie"
	projectile.Size = Vector3.new(1.2, 1.2, 1.2)
	projectile.Material = Enum.Material.Neon
	projectile.Color = diceColors[name] or Color3.fromRGB(140, 100, 220)
	projectile.CFrame = root.CFrame * CFrame.new(0, 1, -3) * CFrame.Angles(math.rad(random:NextInteger(0, 360)), math.rad(random:NextInteger(0, 360)), 0)
	addDieFaces(projectile, {"1", "6", "3", "4", "2", "5"})
	projectile.Parent = Workspace
	projectile:SetNetworkOwner(nil)
	projectile.AssemblyLinearVelocity = direction * math.clamp(power, 20, 55) + Vector3.new(0, 12, 0)
	projectile.AssemblyAngularVelocity = Vector3.new(random:NextNumber(-12, 12), random:NextNumber(-12, 12), random:NextNumber(-12, 12))
	message.Value = player.DisplayName .. " бросает кубик: " .. name
	task.delay(2, function()
		if not projectile.Parent then return end
		local position = projectile.Position
		projectile.Anchored = true
		projectile.CanCollide = false
		projectile.Transparency = 0.55
		local effect = Instance.new("PointLight")
		effect.Color = projectile.Color
		effect.Brightness = 5
		effect.Range = 16
		effect.Parent = projectile
		applyDieEffect(player, name, position, character, root, humanoid)
		task.delay(1, function() projectile:Destroy() end)
	end)
end

local function bankIdol(idol, value)
	local finish = board.Position + Vector3.new(0, 3.6, 0)
	local start = idol.Position
	task.spawn(function()
		local duration = 0.6
		local elapsed = 0
		while elapsed < duration and idol.Parent do
			elapsed += task.wait()
			local a = math.clamp(elapsed / duration, 0, 1)
			local position = start:Lerp(finish, a) + Vector3.new(0, math.sin(a * math.pi) * 3, 0)
			idol.CFrame = CFrame.new(position) * CFrame.Angles(0, a * 10, 0)
		end
		if idol.Parent then
			idol:Destroy()
			playSound(board.Position, "rbxasset://sounds/electronicpingshort.wav", 0.7, 0.85)
			addIdolPoints(value, nil)
		end
	end)
end

local function throwIdol(player, value, direction, power)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	player:SetAttribute("CarriedIdol", 0)
	clearIdolVisual(player)
	clearIdolSlot(player)
	local flat = Vector3.new(direction.X, 0, direction.Z)
	if flat.Magnitude < 0.05 then flat = root.CFrame.LookVector end
	flat = flat.Unit
	local origin = root.Position + Vector3.new(0, 1.6, 0)
	local distance = math.clamp(8 + math.clamp(power, 18, 55) * 0.22, 10, 20)
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = {character}
	local hit = Workspace:Raycast(origin, flat * distance + Vector3.new(0, -16, 0), rayParams)
	local ground = hit and hit.Position or (origin + flat * distance + Vector3.new(0, -8, 0))
	local idol = Instance.new("Part")
	idol.Name = "IdolPickup"
	idol.Shape = Enum.PartType.Ball
	idol.Size = Vector3.new(1.5, 2.1, 1.5)
	idol.Color = value >= 200 and Color3.fromRGB(178, 78, 255) or Color3.fromRGB(255, 186, 52)
	idol.Material = Enum.Material.Neon
	idol.Anchored = true
	idol.CanCollide = false
	idol.CanTouch = false
	local startCFrame = root.CFrame * CFrame.new(1.1, 0.3, -1.2)
	local finishCFrame = CFrame.new(ground + Vector3.new(0, 1.05, 0)) * CFrame.Angles(0, math.atan2(-flat.X, -flat.Z), 0)
	idol.CFrame = startCFrame
	idol.Parent = Workspace
	local light = Instance.new("PointLight")
	light.Color = idol.Color
	light.Brightness = 1.8
	light.Range = 12
	light.Parent = idol
	playSound(root.Position, "rbxasset://sounds/switch3.wav", 0.75, 0.5)
	message.Value = player.DisplayName .. " ставит идола на " .. value .. " очков на землю."
	task.spawn(function()
		local duration = 0.42
		local elapsed = 0
		while elapsed < duration and idol.Parent do
			elapsed += task.wait()
			local a = math.clamp(elapsed / duration, 0, 1)
			local position = startCFrame.Position:Lerp(finishCFrame.Position, a) + Vector3.new(0, math.sin(a * math.pi) * 2.2, 0)
			idol.CFrame = CFrame.new(position) * CFrame.Angles(0, math.atan2(-flat.X, -flat.Z) + (1 - a) * math.rad(80), math.sin(a * math.pi) * 0.4)
		end
		if not idol.Parent then return end
		idol.CFrame = finishCFrame
		playSound(ground, "rbxasset://sounds/impact_water.mp3", 0.85, 0.55)
		local prompt = promptOn(idol, "Поднять", "Идол на " .. value .. " очков")
		local banking = false
		prompt.Triggered:Connect(function(picker)
			if banking or not idol.Parent then return end
			local amount = picker:GetAttribute("CarriedIdol") or 0
			if amount > 0 then return end
			if pickUpIdol(picker, value) then
				idol:Destroy()
				playSound(ground, "rbxasset://sounds/switch.wav", 1.1, 0.55)
				message.Value = picker.DisplayName .. " поднимает идола на " .. value .. " очков."
			end
		end)
		if phase == "EXPLORE" and (idol.Position - board.Position).Magnitude <= 9 then
			banking = true
			prompt.Enabled = false
			bankIdol(idol, value)
		end
	end)
end

throwItem.OnServerEvent:Connect(function(player, kind, direction, power)
	if typeof(direction) ~= "Vector3" or direction.Magnitude < 0.05 then return end
	local unit = direction.Unit
	local amount = math.clamp(tonumber(power) or 28, 18, 55)
	if kind == "Die" then
		local name = player:GetAttribute("HeldItem")
		if type(name) ~= "string" or name == "" or not table.find(names, name) then return end
		throwMagicDie(player, name, unit, amount)
	elseif kind == "Idol" then
		local value = player:GetAttribute("CarriedIdol") or 0
		if value <= 0 then return end
		throwIdol(player, value, unit, amount)
	end
end)
