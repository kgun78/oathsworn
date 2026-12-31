--!strict
-- Layer 3 (Client View): the flat diamond that marks an enemy on the ground.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldIndicatorConfig = require(ReplicatedStorage.Shared.Data.Ui.WorldIndicatorConfig)
local IndicatorPartView = require(script.Parent.IndicatorPartView)

local CONFIG = WorldIndicatorConfig.Diamond

local SelectionDiamondView = {}
SelectionDiamondView.__index = SelectionDiamondView

export type SelectionDiamondView = typeof(setmetatable({} :: { part: Part, groundY: number }, SelectionDiamondView))

-- `groundY` lets the selection and chase diamonds stack without z-fighting.
function SelectionDiamondView.new(name: string, groundY: number): SelectionDiamondView
	local size = Vector3.new(CONFIG.Size, CONFIG.Height, CONFIG.Size)
	local part = IndicatorPartView.create(name, Enum.PartType.Block, size)
	return setmetatable({ part = part, groundY = groundY }, SelectionDiamondView)
end

function SelectionDiamondView.showAt(self: SelectionDiamondView, x: number, z: number)
	-- A yawed block reads as a diamond footprint.
	self.part.CFrame = CFrame.new(x, self.groundY, z) * CFrame.Angles(0, math.rad(CONFIG.YawDegrees), 0)
	self.part.Transparency = CONFIG.Transparency
end

function SelectionDiamondView.hide(self: SelectionDiamondView)
	self.part.Transparency = 1
end

function SelectionDiamondView.destroy(self: SelectionDiamondView)
	self.part:Destroy()
end

return SelectionDiamondView
