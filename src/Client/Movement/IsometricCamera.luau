--!strict
-- Layer 3 (Client Presentation - Single Responsibility):
-- Manages the fixed-angle 45° isometric camera follow with smooth velocity lead,
-- and disables Roblox's default touch movement controls.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local MovementConfig = require(Shared.Data.MovementConfig)
local MovementController = require(Shared.Core.MovementController)

local IsometricCamera = {}
IsometricCamera.__index = IsometricCamera

export type IsometricCamera = typeof(setmetatable(
	{} :: {
		offsetVector: Vector3,
		currentFocus: Vector3?,
	},
	IsometricCamera
))

-- Hides Roblox's default mobile thumbstick/jump button so mouse/touch clicks control movement cleanly.
local function disableDefaultTouchControls()
	if not UserInputService.TouchEnabled then
		return
	end
	task.spawn(function()
		local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
		local touchGui = playerGui:WaitForChild("TouchGui", 5)
		if touchGui and touchGui:IsA("ScreenGui") then
			touchGui.Enabled = false
		end
	end)
end

-- Constructs the isometric camera controller from MovementConfig angles and distance.
function IsometricCamera.new(): IsometricCamera
	local pitchRad = math.rad(-MovementConfig.CameraPitchDegrees)
	local yawRad = math.rad(MovementConfig.CameraYawDegrees)
	local rot = CFrame.fromEulerAnglesYXZ(pitchRad, yawRad, 0)
	local offsetVector = -rot.LookVector * MovementConfig.CameraDistance

	disableDefaultTouchControls()

	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
		-- Field of view comes from Layer 1 MovementConfig so camera tuning is centralized.
		camera.FieldOfView = MovementConfig.CameraDefaultFOV
	end

	return setmetatable({
		offsetVector = offsetVector,
		currentFocus = nil,
	}, IsometricCamera)
end

-- Forgets the eased focus on (re)spawn so the next update lands on the target at once. Storing
-- the root position here would glide: the character may not be at its spawn point yet.
function IsometricCamera.resetFocus(self: IsometricCamera)
	self.currentFocus = nil
end

-- Smoothly updates the scriptable camera position and orientation each frame.
function IsometricCamera.update(self: IsometricCamera, dt: number, rootPos: Vector3, lead: MovementController.Vec2)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end

	local desiredFocus =
		Vector3.new(rootPos.X + lead.x, rootPos.Y + MovementConfig.CameraFocusHeightOffset, rootPos.Z + lead.z)
	local prevFocus = self.currentFocus or desiredFocus
	local alpha = 1 - math.exp(-MovementConfig.CameraSmoothSpeed * dt)
	local smoothedFocus = prevFocus:Lerp(desiredFocus, alpha)
	self.currentFocus = smoothedFocus

	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	camera.FieldOfView = MovementConfig.CameraDefaultFOV
	camera.CFrame = CFrame.lookAt(smoothedFocus + self.offsetVector, smoothedFocus)
end

return IsometricCamera
