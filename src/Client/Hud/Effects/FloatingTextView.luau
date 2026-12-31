--!strict
-- Layer 3 (Client Presentation - Single Responsibility):
-- Spawns crisp 3D floating combat text popups (damage over enemies, heals/damage over hero).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local FloatingTextConfig = require(ReplicatedStorage.Shared.Data.Ui.FloatingTextConfig)

local FloatingTextView = {}

-- Fixed-seed RNG for horizontal popup jitter. Keeping one module-local generator avoids touching
-- Lua's global random state and makes the popup spread reproducible across playtests.
local jitterRng = Random.new(FloatingTextConfig.RandomSeed)

-- Spawns a temporary invisible anchor with a BillboardGui that floats upward and self-destructs.
function FloatingTextView.spawn(worldPos: Vector3, text: string, color: Color3)
	local cfg = FloatingTextConfig

	-- Horizontal jitter offsets stacked popups so multiple hits remain readable; the bound is
	-- stored in tenths of a stud to preserve the legacy unseeded random range.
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

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(0, cfg.BillboardWidth, 0, cfg.BillboardHeight)
	gui.AlwaysOnTop = true
	gui.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.TextColor3 = color
	lbl.TextStrokeTransparency = cfg.TextStrokeTransparency
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextSize = cfg.TextSize
	lbl.Text = text
	lbl.Parent = gui

	-- Float upward over ~0.6s in fixed steps, then clean up the temporary Part. Dividing both
	-- rise distance and lifetime by RiseSteps keeps the popup speed consistent if tuning changes.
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

return FloatingTextView
