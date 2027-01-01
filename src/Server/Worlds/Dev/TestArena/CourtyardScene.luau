--!strict
-- Layer 3 (Server Service): builds and removes the whole courtyard (lighting, plaza and
-- Waystone), so the boot script and the test menu share one recipe.

local Workspace = game:GetService("Workspace")

local CourtyardGeometry = require(script.Parent.CourtyardGeometry)
local TempleLighting = require(script.Parent.TempleLighting)
local WaystoneBuilder = require(script.Parent.WaystoneBuilder)

-- The folder name `CourtyardGeometry.build` creates.
local FOLDER_NAME = "GreekTempleArena"

local CourtyardScene = {}

function CourtyardScene.build()
	TempleLighting.apply()
	local zoneFolder = CourtyardGeometry.build()
	WaystoneBuilder.build(zoneFolder)
end

-- Destroying the folder also stops the Waystone animation.
function CourtyardScene.clear()
	local folder = Workspace:FindFirstChild(FOLDER_NAME)
	if folder then
		folder:Destroy()
	end
end

return CourtyardScene
