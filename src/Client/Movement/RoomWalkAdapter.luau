--!strict
-- Layer 3 (Client Adapter): when a drawn room is built, gives movement its paths and slow
-- ground. With no room (the courtyard), walking stays a straight line at full speed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local MovementConfig = require(Shared.Data.MovementConfig)
local RoomBuildConfig = require(Shared.Data.RoomBuildConfig)
local RoomShapeConfig = require(Shared.Data.RoomShapeConfig)
local MovementController = require(Shared.Core.MovementController)
local RoomMapRules = require(Shared.Core.RoomMapRules)
local RoomWalkRules = require(Shared.Core.RoomWalkRules)
local RoomRouteRules = require(Shared.Core.RoomRouteRules)

local SETTINGS: RoomRouteRules.Settings = {
	radius = MovementConfig.HeroRadius,
	slowCost = 1 / MovementConfig.SlowSpeedRatio,
	reach = MovementConfig.RouteReachDistance,
	replan = MovementConfig.RouteReplanDistance,
}

local RoomWalkAdapter = {}
RoomWalkAdapter.__index = RoomWalkAdapter

export type RoomWalkAdapter = typeof(setmetatable(
	{} :: { folder: Instance?, walk: RoomWalkRules.Walk?, steer: RoomRouteRules.Steer? },
	RoomWalkAdapter
))

function RoomWalkAdapter.new(): RoomWalkAdapter
	return setmetatable({ folder = nil, walk = nil, steer = nil }, RoomWalkAdapter)
end

-- Reads the room named on the folder from the same file the server built it from.
local function loadWalk(folder: Instance): RoomWalkRules.Walk?
	local name = folder:GetAttribute("RoomName")
	local module = name and (Shared.Data :: any).Rooms:FindFirstChild(name)
	if not module then
		return nil
	end
	local room = RoomMapRules.load(name :: string, (require :: any)(module), RoomShapeConfig).data
	return if room then RoomWalkRules.new(room.grid, RoomBuildConfig.CellSize) else nil
end

-- Notices a room being built, swapped or removed, and drops any walk from the old one.
local function refresh(self: RoomWalkAdapter, state: MovementController.MovementState)
	local folder = Workspace:FindFirstChild(RoomBuildConfig.FolderName)
	if folder == self.folder then
		return
	end
	self.folder = folder
	local walk = if folder then loadWalk(folder) else nil
	self.walk = walk
	self.steer = if walk then RoomRouteRules.follower(walk, SETTINGS) else nil
	state.targetPos, state.isChasingEnemy = nil, false
end

-- Call before each movement step. Returns the walk speed for the ground underfoot.
function RoomWalkAdapter.apply(
	self: RoomWalkAdapter,
	state: MovementController.MovementState,
	cfg: MovementController.StepConfig,
	baseSpeed: number
): number
	refresh(self, state)
	local walk = self.walk
	local slowed = walk ~= nil and RoomWalkRules.isSlowAt(walk, state.pos.x, state.pos.z)
	cfg.steer = self.steer
	cfg.walkSpeed = if slowed then baseSpeed * MovementConfig.SlowSpeedRatio else baseSpeed
	return cfg.walkSpeed
end

return RoomWalkAdapter
