--v1.8: added some new shi

if game.PlaceId ~= 4991214437 then return end

local env = (typeof(getgenv) == "function" and getgenv()) or _G
local GUARD_KEY = "__SCRIPTADFGHUF0EDGQERGERGBHTYJ3674356Y245Y4252ERVGEWRGBTRWH_ACTIVE__"

if env[GUARD_KEY] then
	return
end
env[GUARD_KEY] = true

local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	if workspace.CurrentCamera then
		Camera = workspace.CurrentCamera
	end
end)

-- Fullbright по нажатию P
local fullbrightEnabled = false
local savedLighting = {
	Ambient = Lighting.Ambient,
	OutdoorAmbient = Lighting.OutdoorAmbient,
	Brightness = Lighting.Brightness,
	GlobalShadows = Lighting.GlobalShadows,
	FogEnd = Lighting.FogEnd,
	FogStart = Lighting.FogStart,
	ClockTime = Lighting.ClockTime,
	ColorShift_Top = Lighting.ColorShift_Top,
	ColorShift_Bottom = Lighting.ColorShift_Bottom,
	EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
	EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
	ExposureCompensation = Lighting.ExposureCompensation,
}

local function setFullbright(enabled)
	fullbrightEnabled = enabled
	if enabled then
		Lighting.GlobalShadows = false
		Lighting.FogStart = 9e9
		Lighting.FogEnd = 9e9
		Lighting.Ambient = Color3.fromRGB(255, 255, 255)
		Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
		Lighting.Brightness = 2
		Lighting.ClockTime = 12
		Lighting.ColorShift_Top = Color3.fromRGB(255, 255, 255)
		Lighting.ColorShift_Bottom = Color3.fromRGB(255, 255, 255)
		Lighting.EnvironmentDiffuseScale = 1
		Lighting.EnvironmentSpecularScale = 0
		Lighting.ExposureCompensation = 0.2
	else
		for prop, value in pairs(savedLighting) do
			Lighting[prop] = value
		end
	end
end

-- ESP и друзья
local playerData = {}
local friendsList = {}
local hookedTools = setmetatable({}, { __mode = "k" })

local HIGHLIGHT_TRANSPARENCY = 0.5
local FORCEFIELD_COLOR = Color3.fromRGB(255, 255, 0)
local FRIEND_COLOR = Color3.fromRGB(0, 255, 0)
local DEFAULT_ESP_COLOR = Color3.fromRGB(255, 255, 255)

local NAME_HIDDEN_COLOR = Color3.fromRGB(255, 255, 255)
local NAME_VISIBLE_COLOR = Color3.fromRGB(165, 255, 180)

local function hasForceField(character)
	return character ~= nil and character:FindFirstChildOfClass("ForceField") ~= nil
end

local function isPassiveEnabled(player)
	if not player then return false end
	local workspacePlayer = workspace:FindFirstChild(player.Name)
	if not workspacePlayer then return false end

	local passive = workspacePlayer:FindFirstChild("Passive")
	if passive and passive:IsA("BoolValue") then
		return passive.Value == true
	end
	return false
end

local function getHighlightColor(character, player)
	if friendsList[player] then
		return FRIEND_COLOR
	end
	if hasForceField(character) then
		return FORCEFIELD_COLOR
	end
	return DEFAULT_ESP_COLOR
end

local function updateNameText(player)
	local data = playerData[player]
	if not data or not data.nameLabel then return end

	local hasPassive = isPassiveEnabled(player)
	local prefixes = {}

	if friendsList[player] then
		table.insert(prefixes, "[FR]")
	end
	if hasPassive then
		table.insert(prefixes, "[P]")
	elseif hasForceField(player.Character) then
		table.insert(prefixes, "[FF]")
	end

	if #prefixes > 0 then
		data.nameLabel.Text = table.concat(prefixes, " ") .. " " .. player.DisplayName
	else
		data.nameLabel.Text = player.DisplayName
	end
end

local function isCharacterVisibleFromCamera(character)
	if not character or not Camera then return false end

	local origin = Camera.CFrame.Position
	local checkParts = {
		character:FindFirstChild("Head"),
		character:FindFirstChild("HumanoidRootPart"),
		character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"),
	}

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.IgnoreWater = true

	local ignoreList = {}
	if LocalPlayer.Character then
		table.insert(ignoreList, LocalPlayer.Character)
	end
	rayParams.FilterDescendantsInstances = ignoreList

	for _, part in ipairs(checkParts) do
		if part and part:IsA("BasePart") then
			local delta = part.Position - origin
			local distance = delta.Magnitude
			if distance > 0.001 then
				local direction = delta / distance
				local currentOrigin = origin
				local remaining = distance
				local steps = 0

				while remaining > 0.05 and steps < 20 do
					steps += 1
					local result = workspace:Raycast(currentOrigin, direction * remaining, rayParams)
					if not result then
						return true
					end

					local hit = result.Instance
					if hit:IsDescendantOf(character) then
						return true
					end
					if hit.CanCollide and hit.Transparency < 0.9 then
						break
					end

					local traveled = (result.Position - currentOrigin).Magnitude + 0.05
					currentOrigin = result.Position + direction * 0.05
					remaining = distance - traveled
				end
			end
		end
	end

	return false
end

local function updateHighlightColor(player)
	local data = playerData[player]
	if not data or not data.highlight then return end

	local character = player.Character
	if not character then return end

	local color = getHighlightColor(character, player)
	data.highlight.OutlineColor = color
	data.highlight.FillColor = color
end

local function updateNameVisibilityColor(player)
	local data = playerData[player]
	if not data or not data.nameLabel then return end

	local character = player.Character
	if not character then return end

	data.nameLabel.TextColor3 = isCharacterVisibleFromCamera(character) and NAME_VISIBLE_COLOR or NAME_HIDDEN_COLOR
end

local function updateToolLabel(character, toolLabel)
	if not character or not toolLabel then return end
	local tool = character:FindFirstChildOfClass("Tool")
	if tool then
		toolLabel.Text = tool.Name
		toolLabel.Visible = true
	else
		toolLabel.Text = ""
		toolLabel.Visible = false
	end
end

local function createNametag(character, player)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "ESP_Nametag"
	billboard.AlwaysOnTop = true
	billboard.Size = UDim2.new(0, 260, 0, 40)
	billboard.StudsOffset = Vector3.new(0, 2.2, 0)
	billboard.MaxDistance = 9e9

	local adorneePart = character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart")
	billboard.Adornee = adorneePart
	billboard.Parent = character

	local listLayout = Instance.new("UIListLayout")
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	listLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	listLayout.Padding = UDim.new(0, 2)
	listLayout.Parent = billboard

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "Name"
	nameLabel.LayoutOrder = 1
	nameLabel.Size = UDim2.new(1, 0, 0, 16)
	nameLabel.BackgroundTransparency = 1
	nameLabel.TextColor3 = NAME_HIDDEN_COLOR
	nameLabel.TextStrokeTransparency = 0.3
	nameLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
	nameLabel.Text = player.DisplayName
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextSize = 14
	nameLabel.Parent = billboard

	local toolLabel = Instance.new("TextLabel")
	toolLabel.Name = "Tool"
	toolLabel.LayoutOrder = 2
	toolLabel.Size = UDim2.new(1, 0, 0, 14)
	toolLabel.BackgroundTransparency = 1
	toolLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	toolLabel.TextStrokeTransparency = 0.3
	toolLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
	toolLabel.Font = Enum.Font.Gotham
	toolLabel.TextSize = 12
	toolLabel.Parent = billboard

	updateToolLabel(character, toolLabel)

	local addedConn = character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			task.defer(updateToolLabel, character, toolLabel)
		end
	end)

	local removedConn = character.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") then
			task.defer(updateToolLabel, character, toolLabel)
		end
	end)

	return billboard, nameLabel, addedConn, removedConn
end

local function cleanupPlayerData(player)
	local data = playerData[player]
	if not data then return end

	if data.highlight then data.highlight:Destroy() end
	if data.nametag then data.nametag:Destroy() end
	for _, conn in ipairs(data.connections) do
		conn:Disconnect()
	end

	playerData[player] = nil
end

local function hookPassiveWatcher(player, connectionsList)
	local passiveValueConn = nil
	local workspaceChildConn = nil

	local function bindPassive(passiveObj)
		if passiveValueConn then
			passiveValueConn:Disconnect()
			passiveValueConn = nil
		end

		if passiveObj and passiveObj:IsA("BoolValue") then
			passiveValueConn = passiveObj:GetPropertyChangedSignal("Value"):Connect(function()
				updateNameText(player)
			end)
		end
		updateNameText(player)
	end

	local function bindWorkspacePlayer(wpObj)
		if workspaceChildConn then
			workspaceChildConn:Disconnect()
			workspaceChildConn = nil
		end
		if passiveValueConn then
			passiveValueConn:Disconnect()
			passiveValueConn = nil
		end

		if not wpObj then
			updateNameText(player)
			return
		end

		bindPassive(wpObj:FindFirstChild("Passive"))

		workspaceChildConn = wpObj.ChildAdded:Connect(function(child)
			if child.Name == "Passive" and child:IsA("BoolValue") then
				bindPassive(child)
			end
		end)

		local removedConn = wpObj.ChildRemoved:Connect(function(child)
			if child.Name == "Passive" then
				bindPassive(nil)
			end
		end)
		table.insert(connectionsList, removedConn)
	end

	bindWorkspacePlayer(workspace:FindFirstChild(player.Name))

	local wsAdded = workspace.ChildAdded:Connect(function(child)
		if child.Name == player.Name then
			bindWorkspacePlayer(child)
		end
	end)

	local wsRemoved = workspace.ChildRemoved:Connect(function(child)
		if child.Name == player.Name then
			bindWorkspacePlayer(nil)
		end
	end)

	table.insert(connectionsList, wsAdded)
	table.insert(connectionsList, wsRemoved)
	table.insert(connectionsList, {
		Disconnect = function()
			if workspaceChildConn then workspaceChildConn:Disconnect() end
			if passiveValueConn then passiveValueConn:Disconnect() end
		end
	})
end

local function createESP(player, character)
	cleanupPlayerData(player)

	local color = getHighlightColor(character, player)

	local highlight = Instance.new("Highlight")
	highlight.Name = "ESP"
	highlight.FillTransparency = HIGHLIGHT_TRANSPARENCY
	highlight.OutlineTransparency = 0
	highlight.OutlineColor = color
	highlight.FillColor = color
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Adornee = character
	highlight.Parent = character

	local nametag, nameLabel, toolAddedConn, toolRemovedConn = createNametag(character, player)

	local ffAddedConn = character.DescendantAdded:Connect(function(child)
		if child:IsA("ForceField") then
			task.defer(function()
				updateHighlightColor(player)
				updateNameText(player)
			end)
		end
	end)

	local ffRemovingConn = character.DescendantRemoving:Connect(function(child)
		if child:IsA("ForceField") then
			task.defer(function()
				updateHighlightColor(player)
				updateNameText(player)
			end)
		end
	end)

	local destroyingConn = character.Destroying:Connect(function()
		cleanupPlayerData(player)
	end)

	local connections = { toolAddedConn, toolRemovedConn, ffAddedConn, ffRemovingConn, destroyingConn }
	hookPassiveWatcher(player, connections)

	playerData[player] = {
		highlight = highlight,
		nametag = nametag,
		nameLabel = nameLabel,
		connections = connections,
	}

	updateNameText(player)
	updateNameVisibilityColor(player)
end

local function onPlayerAdded(player)
	if player == LocalPlayer then return end

	local function onCharacterAdded(character)
		task.defer(createESP, player, character)
	end

	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player)
	friendsList[player] = nil
	cleanupPlayerData(player)
end)

-- FOV Круг
local FOV_RADIUS = 150
local FOV_COLOR = Color3.fromRGB(255, 255, 255)
local FOV_THICKNESS = 2
local FOV_ANIMATION_SPEED = 0.15
local FIRST_PERSON_MAX_DISTANCE = 1.5

local fovGui = Instance.new("ScreenGui")
fovGui.Name = "FOVCircle"
fovGui.ResetOnSpawn = false
fovGui.IgnoreGuiInset = true
fovGui.Enabled = false
fovGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local fovContainer = Instance.new("Frame")
fovContainer.Name = "FOVContainer"
fovContainer.Size = UDim2.fromOffset(FOV_RADIUS * 2, FOV_RADIUS * 2)
fovContainer.AnchorPoint = Vector2.new(0.5, 0.5)
fovContainer.Position = UDim2.fromScale(0.5, 0.5)
fovContainer.BackgroundTransparency = 1
fovContainer.Parent = fovGui

local fovCircleDraw = Instance.new("Frame")
fovCircleDraw.Name = "FOVCircleDraw"
fovCircleDraw.Size = UDim2.fromScale(1, 1)
fovCircleDraw.BackgroundTransparency = 1
fovCircleDraw.BorderSizePixel = 0
fovCircleDraw.Parent = fovContainer

local fovCorner = Instance.new("UICorner")
fovCorner.CornerRadius = UDim.new(1, 0)
fovCorner.Parent = fovCircleDraw

local fovStroke = Instance.new("UIStroke")
fovStroke.Thickness = FOV_THICKNESS
fovStroke.Color = FOV_COLOR
fovStroke.Transparency = 1
fovStroke.Parent = fovCircleDraw

local fovTween = nil
local fovTargetVisible = nil

local function setFOVVisible(visible)
	if fovTargetVisible == visible then return end
	fovTargetVisible = visible

	if fovTween then
		fovTween:Cancel()
	end

	if visible then
		fovGui.Enabled = true
		fovTween = TweenService:Create(
			fovStroke,
			TweenInfo.new(FOV_ANIMATION_SPEED, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Transparency = 0 }
		)
		fovTween:Play()
	else
		fovTween = TweenService:Create(
			fovStroke,
			TweenInfo.new(FOV_ANIMATION_SPEED, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Transparency = 1 }
		)
		fovTween.Completed:Once(function()
			if not fovTargetVisible and fovStroke.Transparency >= 0.99 then
				fovGui.Enabled = false
			end
		end)
		fovTween:Play()
	end
end

-- Аимбот и удаление AimSway
local aimbotHeld = false
local aimbotActive = false
local currentTarget = nil
local currentTargetPart = nil

local MAX_DISTANCE = 500
local AIM_SPEED = 14

local BODY_PARTS_PRIORITY = {
	"Head", "Torso", "UpperTorso", "HumanoidRootPart", "Left Arm", "Right Arm", "Left Leg", "Right Leg"
}

local function isFirstPerson()
	if not Camera then return false end
	if Camera.CameraType == Enum.CameraType.Scriptable then
		return false
	end

	local character = LocalPlayer.Character
	if not character then return false end

	local focusPart = character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart")
	if not focusPart or not focusPart:IsA("BasePart") then
		return false
	end

	return (Camera.CFrame.Position - focusPart.Position).Magnitude <= FIRST_PERSON_MAX_DISTANCE
end

local function zeroAimSwayValue(obj)
	if obj and obj.Name == "AimSway" and obj:IsA("NumberValue") then
		obj.Value = 0
	end
end

local function scanAndZeroAimSway(root)
	if not root then return end
	for _, desc in ipairs(root:GetDescendants()) do
		zeroAimSwayValue(desc)
	end
end

local function hookToolNoSway(tool)
	if hookedTools[tool] then return end
	hookedTools[tool] = true

	scanAndZeroAimSway(tool)

	tool.DescendantAdded:Connect(function(desc)
		if desc.Name == "AimSway" and desc:IsA("NumberValue") then
			desc.Value = 0
		elseif desc.Name == "Stats" or desc.Name == "AttachmentFolder" then
			scanAndZeroAimSway(desc)
		end
	end)
end

local function hasGunScript(character)
	if not character or not character.Parent then return false end
	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Tool") then
			local gunScript = child:FindFirstChild("GunScript")
			if gunScript and gunScript:IsA("LocalScript") then
				hookToolNoSway(child)
				return true
			end
		end
	end
	return false
end

local function canUseAim()
	return isFirstPerson() and hasGunScript(LocalPlayer.Character)
end

local function clearTarget()
	currentTarget = nil
	currentTargetPart = nil
end

local function stopAimbot()
	aimbotActive = false
	clearTarget()
end

local function startAimbot()
	if not canUseAim() then return end
	aimbotActive = true
	clearTarget()
end

local function isAlive(character)
	if not character then return false end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return false end
	if humanoid:GetState() == Enum.HumanoidStateType.Dead then return false end
	return true
end

local function getPartPriority(partName)
	for index, priorityName in ipairs(BODY_PARTS_PRIORITY) do
		if partName == priorityName then
			return index
		end
	end
	return #BODY_PARTS_PRIORITY + 1
end

local function hasLineOfSight(targetPart, targetCharacter)
	if not targetPart or not targetPart.Parent or not Camera then return false end

	local origin = Camera.CFrame.Position
	local delta = targetPart.Position - origin
	local distance = delta.Magnitude
	if distance <= 0.001 then return true end

	local direction = delta / distance

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.IgnoreWater = true

	local ignoreList = {}
	if LocalPlayer.Character then table.insert(ignoreList, LocalPlayer.Character) end
	if targetCharacter then table.insert(ignoreList, targetCharacter) end
	rayParams.FilterDescendantsInstances = ignoreList

	local currentOrigin = origin
	local remaining = distance
	local steps = 0

	while remaining > 0.05 and steps < 25 do
		steps += 1
		local result = workspace:Raycast(currentOrigin, direction * remaining, rayParams)
		if not result then
			return true
		end

		local hit = result.Instance
		if hit:IsDescendantOf(targetCharacter) then
			return true
		end
		if hit.CanCollide and hit.Transparency < 0.9 then
			return false
		end

		local traveled = (result.Position - currentOrigin).Magnitude + 0.05
		currentOrigin = result.Position + direction * 0.05
		remaining = distance - traveled
	end

	return true
end

local function evaluatePart(part, targetCharacter, screenCenter, viewportSize)
	if not part or not part:IsA("BasePart") or not part.Parent then return nil end

	local dist3D = (part.Position - Camera.CFrame.Position).Magnitude
	if dist3D > MAX_DISTANCE then return nil end

	local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
	if not onScreen then return nil end
	if screenPos.X < 0 or screenPos.X > viewportSize.X or screenPos.Y < 0 or screenPos.Y > viewportSize.Y then
		return nil
	end

	local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - screenCenter).Magnitude
	if screenDist > FOV_RADIUS then return nil end

	if not hasLineOfSight(part, targetCharacter) then return nil end

	return screenDist
end

local function findBestTargetPart(character)
	if not character or not character.Parent or not isAlive(character) or hasForceField(character) then
		return nil, math.huge
	end

	local screenCenter = Vector2.new(Camera.ViewportSize.X * 0.5, Camera.ViewportSize.Y * 0.5)
	local viewportSize = Camera.ViewportSize

	local bestPart = nil
	local bestPriority = #BODY_PARTS_PRIORITY + 1
	local bestScreenDist = math.huge

	for _, partName in ipairs(BODY_PARTS_PRIORITY) do
		local part = character:FindFirstChild(partName)
		local screenDist = evaluatePart(part, character, screenCenter, viewportSize)
		if screenDist then
			local priority = getPartPriority(partName)
			if priority < bestPriority or (priority == bestPriority and screenDist < bestScreenDist) then
				bestPriority = priority
				bestPart = part
				bestScreenDist = screenDist
			end
		end
	end

	return bestPart, bestScreenDist
end

local function findTarget()
	if not canUseAim() then
		return nil, nil
	end

	local closestPlayer = nil
	local closestPart = nil
	local closestScreenDist = math.huge

	for _, player in ipairs(Players:GetPlayers()) do
		if player == LocalPlayer or friendsList[player] then continue end
		local part, screenDist = findBestTargetPart(player.Character)
		if part and screenDist < closestScreenDist then
			closestScreenDist = screenDist
			closestPlayer = player
			closestPart = part
		end
	end

	return closestPlayer, closestPart
end

local function updateAimState()
	local allowed = canUseAim()
	setFOVVisible(allowed)

	if not allowed and aimbotActive then
		stopAimbot()
	elseif allowed and aimbotHeld and not aimbotActive then
		startAimbot()
	end
end

RunService.RenderStepped:Connect(function(dt)
	updateAimState()

	for player in pairs(playerData) do
		updateNameVisibilityColor(player)
	end

	if not aimbotActive or not aimbotHeld or not Camera then return end

	if currentTarget then
		if not currentTarget.Character or friendsList[currentTarget] then
			clearTarget()
		else
			local part = findBestTargetPart(currentTarget.Character)
			if part then
				currentTargetPart = part
			else
				clearTarget()
			end
		end
	end

	if not currentTarget or not currentTargetPart then
		currentTarget, currentTargetPart = findTarget()
	end

	if currentTarget and currentTargetPart and currentTargetPart.Parent then
		local camPos = Camera.CFrame.Position
		local targetCFrame = CFrame.lookAt(camPos, currentTargetPart.Position)
		local alpha = 1 - math.exp(-AIM_SPEED * dt)
		Camera.CFrame = Camera.CFrame:Lerp(targetCFrame, alpha)
	end
end)

local localCharConnections = {}
local function hookLocalCharacter(character)
	for _, conn in ipairs(localCharConnections) do
		conn:Disconnect()
	end
	table.clear(localCharConnections)

	updateAimState()
	if not character then return end

	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Tool") and child:FindFirstChild("GunScript") then
			hookToolNoSway(child)
		end
	end

	table.insert(localCharConnections, character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			task.defer(updateAimState)
		end
	end))

	table.insert(localCharConnections, character.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") then
			task.defer(updateAimState)
		end
	end))
end

LocalPlayer.CharacterAdded:Connect(hookLocalCharacter)
if LocalPlayer.Character then
	hookLocalCharacter(LocalPlayer.Character)
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end

	if input.KeyCode == Enum.KeyCode.P then
		setFullbright(not fullbrightEnabled)
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		aimbotHeld = true
		startAimbot()
	elseif input.UserInputType == Enum.UserInputType.MouseButton3 then
		local mouseLocation = UserInputService:GetMouseLocation()
		local ray = Camera:ViewportPointToRay(mouseLocation.X, mouseLocation.Y)
		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		if LocalPlayer.Character then
			rayParams.FilterDescendantsInstances = { LocalPlayer.Character }
		end

		local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, rayParams)
		if result and result.Instance then
			for _, player in ipairs(Players:GetPlayers()) do
				if player ~= LocalPlayer and player.Character and result.Instance:IsDescendantOf(player.Character) then
					if friendsList[player] then
						friendsList[player] = nil
					else
						friendsList[player] = true
						if currentTarget == player then
							clearTarget()
						end
					end
					updateHighlightColor(player)
					updateNameText(player)
					break
				end
			end
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		aimbotHeld = false
		stopAimbot()
	end
end)
