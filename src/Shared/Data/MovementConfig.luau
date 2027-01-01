--!strict
-- Layer 1 (Data): Pure primitive configuration table for Slice 2 movement, dodge, and camera tuning.
-- Contains zero Roblox types (Vector3, CFrame, etc.) so it can be shared across any engine or test runner.

local MovementConfig = {
	-- Base planar movement settings (measured in Roblox studs per second)
	WalkSpeed = 18,
	StopThreshold = 0.35, -- How close (in studs) the character gets to a click-to-move point before stopping
	DefaultStopThreshold = 0.35, -- Fallback ground stop distance (studs) used when the controller target omits an explicit threshold
	EnemyStopRangeRatio = 0.85, -- Fraction of enemy attack range used as the enemy-chase stop distance (stops just inside reach)

	-- Slow ground (mud, shallows) and walking around walls in drawn rooms
	SlowSpeedRatio = 0.6, -- Share of walk speed kept on slow ground; a dodge is unaffected
	HeroRadius = 1.5, -- Clearance (studs) paths keep from walls and pits
	RouteReachDistance = 1, -- How close counts as reaching a turn in a path
	RouteReplanDistance = 4, -- A jump this big since the last frame means the path is out of date

	-- 2-Charge Dodge Roll/Dash settings
	MaxDodgeCharges = 2, -- Total dodge charges stored at once
	DodgeRechargeSeconds = 6.0, -- Seconds required to recover 1 spent dodge charge
	DodgeSpeed = 48, -- Burst movement speed during an active dodge
	DodgeDuration = 0.22, -- How long (in seconds) the dodge burst lasts

	-- Locked 45-degree Isometric Camera settings
	CameraPitchDegrees = 45, -- Downward tilt angle of the camera (45 degrees = classic isometric pitch)
	CameraYawDegrees = 45, -- Horizontal rotation angle (45 degrees = diagonal view across X and Z axes)
	CameraDistance = 38, -- How far back (in studs) the camera sits from the Oathsworn hero
	CameraSmoothSpeed = 10, -- Higher = camera follows player tightly; lower = floatier follow
	CameraLeadDistance = 3.5, -- Subtle look-ahead offset (in studs) shifted in your movement direction
	CameraLeadSmoothSpeed = 5, -- How smoothly the look-ahead lead shifts when you start/stop moving
	CameraDefaultFOV = 70, -- Scriptable camera FieldOfView applied every frame by IsometricCamera
	CameraLerpSharpness = 18, -- Multiplier for dt in `math.min(1, sharpness * dt)` when turning the hero root
	CameraFocusHeightOffset = 1.5, -- Vertical offset (studs) added to the hero root Y to frame the camera focus point
}

return MovementConfig
