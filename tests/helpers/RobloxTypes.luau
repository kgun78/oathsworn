--!nocheck
-- Test helper (Lune only): stand-ins for Roblox value types used by `RobloxMock`.
-- Values are plain tables tagged with `_type` so `typeof` works and tests can inspect them.

local Types = {}

local function value(typeName, fields, meta)
	fields._type = typeName
	return setmetatable(fields, meta)
end

local Vector3Meta = {}
Vector3Meta.__index = Vector3Meta
function Vector3Meta.Lerp(from, to, alpha)
	return from + (to - from) * alpha
end

local function vector3(x, y, z)
	return value("Vector3", { X = x or 0, Y = y or 0, Z = z or 0 }, Vector3Meta)
end

Vector3Meta.__add = function(a, b)
	return vector3(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end
Vector3Meta.__sub = function(a, b)
	return vector3(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end
Vector3Meta.__unm = function(a)
	return vector3(-a.X, -a.Y, -a.Z)
end
Vector3Meta.__mul = function(a, scale)
	return vector3(a.X * scale, a.Y * scale, a.Z * scale)
end

-- CFrames only track position; rotation is irrelevant to the headless assertions.
local CFrameMeta = {}
CFrameMeta.__index = CFrameMeta
-- Turning is rotation only, which the mock does not track, so the position stays put.
function CFrameMeta.Lerp(from)
	return from
end

local function cframe(x, y, z)
	if type(x) == "table" then
		x, y, z = x.X, x.Y, x.Z
	end
	return value("CFrame", { X = x or 0, Y = y or 0, Z = z or 0 }, CFrameMeta)
end

CFrameMeta.__mul = function(a)
	return a
end

local function udim(scale, offset)
	return value("UDim", { Scale = scale, Offset = offset })
end

local function udim2(xScale, xOffset, yScale, yOffset)
	return value("UDim2", { X = udim(xScale, xOffset), Y = udim(yScale, yOffset) })
end

-- `Enum.Category.Item` resolves to a cached value so comparisons behave like real enums.
local function enumProxy()
	return setmetatable({}, {
		__index = function(enums, category)
			local items = setmetatable({}, {
				__index = function(cached, item)
					-- Key names match Roblox ("F"); other enums keep their category for readable checks.
					local name = if category == "KeyCode" then item else category .. "." .. item
					local entry = value("EnumItem", { Name = name })
					rawset(cached, item, entry)
					return entry
				end,
			})
			rawset(enums, category, items)
			return items
		end,
	})
end

-- Returns a fresh global environment table containing the mocked value types.
function Types.create()
	return {
		Vector3 = { new = vector3, zero = vector3(0, 0, 0) },
		Vector2 = {
			new = function(x, y)
				return value("Vector2", { X = x, Y = y })
			end,
		},
		CFrame = {
			new = cframe,
			Angles = cframe,
			lookAt = cframe,
			fromEulerAnglesYXZ = function()
				local rotation = cframe()
				rotation.LookVector = vector3(0, 0, -1)
				return rotation
			end,
		},
		NumberSequenceKeypoint = {
			new = function(time, keypointValue)
				return value("NumberSequenceKeypoint", { Time = time, Value = keypointValue })
			end,
		},
		NumberSequence = {
			new = function(keypoints)
				return value("NumberSequence", { Keypoints = keypoints })
			end,
		},
		Color3 = {
			fromRGB = function(r, g, b)
				return value("Color3", { R = r, G = g, B = b })
			end,
		},
		UDim = { new = udim },
		UDim2 = {
			new = udim2,
			fromOffset = function(x, y)
				return udim2(0, x, 0, y)
			end,
			fromScale = function(x, y)
				return udim2(x, 0, y, 0)
			end,
		},
		Enum = enumProxy(),
		RaycastParams = {
			new = function()
				return value("RaycastParams", {})
			end,
		},
		Random = {
			new = function()
				return {
					NextInteger = function(_, low)
						return low
					end,
				}
			end,
		},
		typeof = function(subject)
			if type(subject) == "table" then
				return rawget(subject, "_type") or (rawget(subject, "_children") and "Instance") or "table"
			end
			return type(subject)
		end,
	}
end

return Types
