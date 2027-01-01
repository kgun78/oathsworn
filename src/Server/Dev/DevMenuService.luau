--!strict
-- Layer 3 (Server Service): the server half of the Studio test menu. It only ever starts in
-- Studio, so a published game has no remote for anyone to call.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local DevMenuConfig = require(Shared.Data.DevMenuConfig)
local RoomBuildConfig = require(Shared.Data.RoomBuildConfig)

local TestSceneService = require(script.Parent.TestSceneService)
local HeroPlacer = require(script.Parent.HeroPlacer)
local PartFactory = require(script.Parent.Parent.Worlds.Dev.TestArena.PartFactory)
local Logger = require(script.Parent.Parent.Shared.Logger)

-- A new character is placed by the engine first; move it just after.
local SPAWN_MOVE_DELAY_SECONDS = 0.1

local DevMenuService = {}

function DevMenuService.isEnabled(): boolean
	return RunService:IsStudio() and DevMenuConfig.Enabled
end

-- Keeps heroes from falling while nothing is loaded. Loading a scene covers or replaces it.
local function buildWaitingFloor()
	if Workspace:FindFirstChild("Baseplate") then
		return
	end
	local size = DevMenuConfig.WaitingFloorSize
	local rgb = RoomBuildConfig.FloorRGB
	PartFactory.makePart(
		Workspace,
		"Baseplate",
		Vector3.new(size, RoomBuildConfig.FloorThickness, size),
		CFrame.new(0, -RoomBuildConfig.FloorThickness / 2, 0),
		Color3.fromRGB(rgb.r, rgb.g, rgb.b),
		Enum.Material.SmoothPlastic
	)
end

-- Rejects anything that is not shaped like a menu request.
local function readRequest(payload: any): TestSceneService.Request?
	if typeof(payload) ~= "table" or typeof(payload.scene) ~= "string" then
		return nil
	end
	return {
		scene = payload.scene,
		room = if typeof(payload.room) == "string" then payload.room else nil,
		enemies = payload.enemies == true,
		invincible = payload.invincible == true,
		party = payload.party == true,
		seed = if typeof(payload.seed) == "number" then payload.seed else nil,
	}
end

-- Heroes who join or respawn appear at the current scene's start.
local function followSpawns(scenes: TestSceneService.TestSceneService)
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character: Model)
			task.wait(SPAWN_MOVE_DELAY_SECONDS)
			HeroPlacer.place(character, scenes.start, 0)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in ipairs(Players:GetPlayers()) do
		watch(player)
	end
end

function DevMenuService.start(encounter: any, content: any)
	if not DevMenuService.isEnabled() then
		return
	end
	buildWaitingFloor()
	local scenes = TestSceneService.new(encounter, content)
	followSpawns(scenes)

	local remote = Instance.new("RemoteEvent")
	remote.Name = DevMenuConfig.RemoteName
	remote.Parent = ReplicatedStorage:FindFirstChild(CombatConfig.RemotesFolderName)
	remote.OnServerEvent:Connect(function(player: Player, payload: unknown)
		local request = readRequest(payload)
		if not request then
			return
		end
		local ran, ok, message = pcall(scenes.show, scenes, request)
		if not ran then
			Logger.warnThrottled("DevMenuService", request.scene, 0, "scene failed", { error = tostring(ok) })
		end
		remote:FireClient(
			player,
			if ran then { ok = ok, message = message } else { ok = false, message = tostring(ok) }
		)
	end)
end

return DevMenuService
