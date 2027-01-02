--!strict
-- Layer 3 (Client Presentation - Single Responsibility):
-- Spawns crisp 3D floating combat text popups (damage over enemies, heals/damage over hero).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local FloatingTextConfig = require(ReplicatedStorage.Shared.Data.Ui.FloatingTextConfig)
local UiTheme = require(ReplicatedStorage.Shared.Data.Ui.UiTheme)

local FloatingTextView = {}

-- Fixed-seed RNG for horizontal popup jitter. Keeping one module-local generator avoids touching
-- Lua's global random state and makes the popup spread reproducible across playtests.
local jitterRng = Random.new(FloatingTextConfig.RandomSeed)

-- The invisible Part the popup hangs from, offset sideways so stacked hits stay readable.
local function createAnchor(worldPos: Vector3): Part
	local cfg = FloatingTextConfig
	-- The bound is stored in tenths of a stud to preserve the legacy unseeded random range.
	local jitterStuds = jitterRng:NextInteger(-cfg.JitterBound, cfg.JitterBound) * cfg.JitterScale

	local anchor = Instance.new("Part")
	anchor.Name = "FloatingCombatTextAnchor"
	anchor.Size = Vector3.new(cfg.AnchorSize, cfg.AnchorSize, cfg.AnchorSize)
	anchor.Position = worldPos + Vector3.new(jitterStuds, cfg.SpawnHeightOffset, 0)
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false -- Prevents mouse raycasts from hitting floating text anchors
	anchor.Transparency = 1
	anchor.Parent = Workspace
	return anchor
end

local function attachLabel(anchor: Part, text: string, color: Color3)
	local cfg = FloatingTextConfig
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(0, cfg.BillboardWidth, 0, cfg.BillboardHeight)
	gui.AlwaysOnTop = true
	gui.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.TextColor3 = color
	lbl.TextStrokeTransparency = cfg.TextStrokeTransparency
	lbl.Font = (Enum.Font :: any)[UiTheme.Fonts.Heavy]
	lbl.TextSize = cfg.TextSize
	lbl.Text = text
	lbl.Parent = gui
end

-- Floats upward in fixed steps, then removes the Part. Dividing both rise distance and
-- lifetime by RiseSteps keeps the popup speed consistent if tuning changes.
local function riseAndDestroy(anchor: Part)
	local cfg = FloatingTextConfig
	local stepRise = cfg.RiseDistance / cfg.RiseSteps
	local stepDelay = cfg.LifetimeSeconds / cfg.RiseSteps
	task.spawn(function()
		for _ = 1, cfg.RiseSteps do
			anchor.Position += Vector3.new(0, stepRise, 0)
			task.wait(stepDelay)
		end
		anchor:Destroy()
	end)
end

-- Spawns a popup that floats upward and self-destructs.
function FloatingTextView.spawn(worldPos: Vector3, text: string, color: Color3)
	local anchor = createAnchor(worldPos)
	attachLabel(anchor, text, color)
	riseAndDestroy(anchor)
end

return FloatingTextView
