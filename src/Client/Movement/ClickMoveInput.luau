--!strict
-- Layer 3 (Client Input Translation - Single Responsibility):
-- Converts a 2D screen-space pointer position into a world-space ground hit descriptor
-- using a cached RaycastParams filter. Owns no input listeners and no gameplay state:
-- MovementInput acquires intents, and TargetingResolver decides what a hit means.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local ClickMoveInput = {}
ClickMoveInput.__index = ClickMoveInput

-- Local geometry invariant: clicks that miss every world surface within this stud distance
-- are treated as invalid clicks rather than projecting an arbitrarily distant point.
local MAX_RAY_DISTANCE = 500

export type WorldClick = {
	x: number,
	z: number,
	instance: Instance,
}

export type ClickMoveInput = typeof(setmetatable(
	{} :: {
		rayParams: RaycastParams,
	},
	ClickMoveInput
))

-- Constructs the reusable raycast filter. Constructor only allocates configuration and
-- performs no scene reads or instance parenting.
function ClickMoveInput.new(): ClickMoveInput
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	return setmetatable({ rayParams = rayParams }, ClickMoveInput)
end

-- Translates a screen-space pointer position into the first world hit descriptor.
-- Returns nil when the camera is unavailable or the ray hits nothing. The local character
-- is excluded every call so clicking through the hero hits terrain/enemies behind them;
-- visual indicators set `CanQuery = false` and need no explicit exclusion list here.
function ClickMoveInput.raycastScreenPoint(self: ClickMoveInput, screenPos: Vector3): WorldClick?
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end

	local character = Players.LocalPlayer.Character
	self.rayParams.FilterDescendantsInstances = if character then { character } else {}

	local unitRay = camera:ScreenPointToRay(screenPos.X, screenPos.Y)
	local result = Workspace:Raycast(unitRay.Origin, unitRay.Direction * MAX_RAY_DISTANCE, self.rayParams)
	if not result then
		return nil
	end

	return {
		x = result.Position.X,
		z = result.Position.Z,
		instance = result.Instance,
	}
end

-- Clears cached filter references when the owning client system is torn down.
function ClickMoveInput.destroy(self: ClickMoveInput)
	self.rayParams.FilterDescendantsInstances = {}
end

return ClickMoveInput
