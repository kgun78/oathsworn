--!strict
-- Layer 3 (Client Presentation): Renders the Minimalist 6-Button Thumb-Arc HUD anchored
-- to the bottom-right of the screen (ergonomic for both PC and mobile thumb reach),
-- sends combat intents (`Q`, `F`, HUD button taps) to the server, and displays floating numbers.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

-- Require Layer 1 Data via static dot path so luau-lsp resolves types cleanly.
local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)

-- Wait for the runtime Remotes folder created by CombatServer.server.luau.
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local combatIntentRemote = remotes:WaitForChild("CombatIntent") :: RemoteEvent
local combatFeedbackRemote = remotes:WaitForChild("CombatFeedback") :: RemoteEvent

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Build the minimalist HUD container anchored to the bottom-right corner of the viewport.
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "OathswornCombatHud"
screenGui.ResetOnSpawn = false -- Keep HUD intact across character respawns
screenGui.Parent = playerGui

local hudContainer = Instance.new("Frame")
hudContainer.Name = "ThumbArcContainer"
hudContainer.AnchorPoint = Vector2.new(1, 1) -- Anchor by the container's bottom-right corner
hudContainer.Size = UDim2.new(0, 520, 0, 125)
hudContainer.Position = UDim2.new(1, -24, 1, -24) -- 24px margin from bottom and right edges on any screen size
hudContainer.BackgroundColor3 = Color3.fromRGB(18, 22, 30)
hudContainer.BackgroundTransparency = 0.2
hudContainer.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 14)
corner.Parent = hudContainer

-- Helper function: builds a labeled resource bar (Vitality or Fervor) inside `hudContainer`.
local function createResourceBar(name: string, pos: UDim2, fillColor: Color3): (Frame, TextLabel)
	local bg = Instance.new("Frame")
	bg.Name = name .. "Bg"
	bg.Size = UDim2.new(0, 230, 0, 24)
	bg.Position = pos
	bg.BackgroundColor3 = Color3.fromRGB(32, 36, 46)
	bg.BorderSizePixel = 0
	bg.Parent = hudContainer

	local bgCorner = Instance.new("UICorner")
	bgCorner.CornerRadius = UDim.new(0, 6)
	bgCorner.Parent = bg

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = fillColor
	fill.BorderSizePixel = 0
	fill.Parent = bg

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 6)
	fillCorner.Parent = fill

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.Text = name
	label.ZIndex = 2
	label.Parent = bg

	return fill, label
end

-- Create the red Vitality bar (bottom-left) and gold/amber Fervor bar (bottom-right).
local vitalityFill, vitalityLabel = createResourceBar("Vitality", UDim2.new(0, 18, 0, 86), Color3.fromRGB(210, 58, 58))
local fervorFill, fervorLabel = createResourceBar("Fervor", UDim2.new(1, -248, 0, 86), Color3.fromRGB(235, 175, 45))

-- Helper function: creates one of the 6 action buttons along the top row of the HUD.
local function createActionButton(keyText: string, titleText: string, index: number, onClick: (() -> ())?): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = "Btn_" .. keyText
	btn.Size = UDim2.new(0, 72, 0, 64)
	btn.Position = UDim2.new(0, 18 + (index - 1) * 82, 0, 12)
	btn.BackgroundColor3 = Color3.fromRGB(34, 42, 58)
	btn.TextColor3 = Color3.fromRGB(240, 244, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 12
	btn.Text = string.format("[%s]\n%s", keyText, titleText)
	btn.Parent = hudContainer

	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 10)
	btnCorner.Parent = btn

	if onClick then
		btn.Activated:Connect(onClick)
	end

	return btn
end

-- Create the 6 minimalist action buttons reflecting Diablo-style Smart LMB + RMB/Q:
createActionButton("LMB", "Move/Atk", 1, function()
	combatIntentRemote:FireServer("PRIMARY_ATTACK")
end)
createActionButton("Space", "Dodge", 2, nil)
local qButton = createActionButton("RMB/Q", "Surge (35)", 3, function()
	combatIntentRemote:FireServer("CAST_Q")
end)
createActionButton("E", "Oath II", 4, nil)
createActionButton("R", "Ultimate", 5, nil)
local rallyButton = createActionButton("F", "Rally (2/2)", 6, function()
	combatIntentRemote:FireServer("RALLY")
end)

-- Spawns a crisp floating combat text popup in 3D space (damage over enemy, or heal/damage over hero).
local function spawnFloatingText(worldPos: Vector3, text: string, color: Color3)
	local anchor = Instance.new("Part")
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = worldPos + Vector3.new(math.random(-15, 15) / 10, 3.5, 0)
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false -- Prevents mouse raycasts from hitting floating text anchors
	anchor.Transparency = 1
	anchor.Parent = Workspace

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(0, 160, 0, 40)
	gui.AlwaysOnTop = true
	gui.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.TextColor3 = color
	lbl.TextStrokeTransparency = 0.2
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextSize = 20
	lbl.Text = text
	lbl.Parent = gui

	-- Float upward smoothly over ~0.6 seconds, then destroy the temporary anchor part.
	task.spawn(function()
		for _ = 1, 24 do
			anchor.Position += Vector3.new(0, 0.12, 0)
			task.wait(0.025)
		end
		anchor:Destroy()
	end)
end

-- Listen for keyboard shortcuts (`Q` Static Surge and `F` Rally).
UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return
	end

	if input.KeyCode == Enum.KeyCode.Q then
		combatIntentRemote:FireServer("CAST_Q")
	elseif input.KeyCode == Enum.KeyCode.F then
		combatIntentRemote:FireServer("RALLY")
	end
end)

-- Update HUD bars, charge counters, and floating numbers whenever the Server sends authoritative feedback.
combatFeedbackRemote.OnClientEvent:Connect(function(payload: any)
	-- Update Vitality and Fervor bar fills & text labels.
	local vitRatio = math.clamp(payload.vitality / payload.maxVitality, 0, 1)
	vitalityFill.Size = UDim2.fromScale(vitRatio, 1)
	vitalityLabel.Text = string.format("Vitality: %d / %d", payload.vitality, payload.maxVitality)

	local fervRatio = math.clamp(payload.fervor / payload.maxFervor, 0, 1)
	fervorFill.Size = UDim2.fromScale(fervRatio, 1)
	fervorLabel.Text = string.format("Fervor: %d / %d", payload.fervor, payload.maxFervor)

	-- Highlight Q/RMB button in bright storm-blue whenever Fervor >= 35, and update Rally charge count.
	qButton.BackgroundColor3 = if payload.fervor >= CombatConfig.StaticSurgeFervorCost
		then Color3.fromRGB(45, 115, 195)
		else Color3.fromRGB(34, 42, 58)
	rallyButton.Text = string.format("[F]\nRally (%d/%d)", payload.rallyCharges, payload.maxRallyCharges)

	-- Show red floating damage over the player if caught inside an enemy telegraph slam!
	if payload.incomingDamage and payload.incomingDamage > 0 and player.Character then
		local root = player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			spawnFloatingText(
				root.Position,
				string.format("-%d Vitality!", payload.incomingDamage),
				Color3.fromRGB(255, 75, 75)
			)
		end
	end

	local res = payload.result
	if not res then
		return
	end

	if res.success then
		if res.damageDealt > 0 and payload.dummyWorldPos then
			local label = if res.action == "CAST_Q"
				then string.format("⚡ %d!", res.damageDealt)
				else string.format("%d (Hit %d)", res.damageDealt, res.comboStepExecuted or 1)
			local col = if res.action == "CAST_Q" then Color3.fromRGB(95, 215, 255) else Color3.fromRGB(255, 225, 110)
			spawnFloatingText(payload.dummyWorldPos, label, col)
		elseif res.healingDone > 0 and player.Character then
			local root = player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				spawnFloatingText(
					root.Position,
					string.format("+%d Vitality", res.healingDone),
					Color3.fromRGB(90, 240, 130)
				)
			end
		end

		if res.rallyChargeRestored and player.Character then
			local root = player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				spawnFloatingText(
					root.Position + Vector3.new(0, 1.5, 0),
					"+1 Rally Charge!",
					Color3.fromRGB(255, 210, 80)
				)
			end
		end
	else
		print(string.format("[Combat] %s blocked: %s", res.action, tostring(res.reason)))
	end
end)
