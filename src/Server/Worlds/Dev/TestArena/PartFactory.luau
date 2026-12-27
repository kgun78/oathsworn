--!strict
-- Layer 3 (Server Presentation - Shared Builder Utility):
-- Single source for anchored Part construction used by every TestArena world builder.
-- Centralizing smoothing, collision defaults, and shape defaults keeps geometry consistent.

local PartFactory = {}

-- Creates an anchored Part inside `parent`.
-- Shape defaults to Block and CanCollide defaults to true unless explicitly overridden.
function PartFactory.makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?,
	canCollide: boolean?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	-- Explicit nil check preserves `false` as a valid non-colliding override.
	part.Shape = shape or Enum.PartType.Block
	part.Anchored = true
	part.CanCollide = if canCollide ~= nil then canCollide else true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

return PartFactory
