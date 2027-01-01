--!strict
-- Layer 3 (Server Service): moves heroes to a scene's start point, side by side.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RoomBuildConfig = require(ReplicatedStorage.Shared.Data.RoomBuildConfig)

local HeroPlacer = {}

-- `slot` 0 stands on the point; later party members line up beside it.
function HeroPlacer.place(character: Model, point: { x: number, z: number }, slot: number)
	local offset = slot * RoomBuildConfig.HeroSpacing
	character:PivotTo(CFrame.new(point.x + offset, RoomBuildConfig.HeroLift, point.z))
end

function HeroPlacer.placeAll(point: { x: number, z: number })
	local slot = 0
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			HeroPlacer.place(player.Character, point, slot)
			slot += 1
		end
	end
end

return HeroPlacer
