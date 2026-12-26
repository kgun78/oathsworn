--!strict
-- Layer 3 (Client Presentation - Single Responsibility):
-- Spawns crisp 3D floating combat text popups (damage over enemies, heals/damage over hero).

local Workspace = game:GetService("Workspace")

local FloatingText = {}

-- Spawns a temporary invisible anchor with a BillboardGui that floats upward and self-destructs.
function FloatingText.spawn(worldPos: Vector3, text: string, color: Color3)
	local anchor = Instance.new("Part")
	anchor.Name = "FloatingCombatTextAnchor"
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

	-- Float upward smoothly over ~0.6 seconds, then clean up the temporary Part.
	task.spawn(function()
		for _ = 1, 24 do
			anchor.Position += Vector3.new(0, 0.12, 0)
			task.wait(0.025)
		end
		anchor:Destroy()
	end)
end

return FloatingText
