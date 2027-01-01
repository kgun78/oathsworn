--!nocheck
-- Test helper (Lune only): a small in-memory Roblox so Layer 3 modules can run headlessly.
-- It mirrors the Rojo tree from `default.project.json` out of the filesystem, so modules use
-- their real `script.Parent` and `game:GetService(...)` paths and a wrong path fails a test.
-- Only the engine surface this project touches is modelled; add to it as modules need more.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Types = require("./RobloxTypes")

local RobloxMock = {}

-- Event names that resolve to a connectable signal instead of nil.
local SIGNALS = {
	Activated = true,
	InputBegan = true,
	InputEnded = true,
	Heartbeat = true,
	RenderStepped = true,
	PlayerAdded = true,
	PlayerRemoving = true,
	CharacterAdded = true,
	OnServerEvent = true,
	OnClientEvent = true,
	Destroying = true,
}

-- Creates a signal whose connections can be fired by a test.
local function newSignal()
	local listeners = {}
	local signal = {}
	function signal:Connect(callback)
		table.insert(listeners, callback)
		return {
			Disconnect = function()
				local index = table.find(listeners, callback)
				if index then
					table.remove(listeners, index)
				end
			end,
		}
	end
	function signal:Fire(...)
		for _, callback in table.clone(listeners) do
			callback(...)
		end
	end
	function signal:Count()
		return #listeners
	end
	return signal
end

local Methods = {}
local InstanceMeta = {}

function InstanceMeta.__index(self, key)
	if Methods[key] then
		return Methods[key]
	end
	local props = rawget(self, "_props")
	if props[key] ~= nil then
		return props[key]
	end
	if SIGNALS[key] then
		props[key] = newSignal()
		return props[key]
	end
	return Methods.FindFirstChild(self, key)
end

function InstanceMeta.__newindex(self, key, value)
	if key ~= "Parent" then
		rawget(self, "_props")[key] = value
		return
	end
	local old = rawget(self, "_parent")
	if old then
		local siblings = rawget(old, "_children")
		table.remove(siblings, table.find(siblings, self))
	end
	rawset(self, "_parent", value)
	if value then
		table.insert(rawget(value, "_children"), self)
	end
end

local function newInstance(className)
	local instance = { _props = { ClassName = className, Name = className }, _children = {}, _attributes = {} }
	if className == "ScreenGui" then
		instance._props.AbsoluteSize = { X = 0, Y = 0 }
	end
	return setmetatable(instance, InstanceMeta)
end

-- `Parent` lives outside `_props`, so expose it through a method-table lookup.
local baseIndex = InstanceMeta.__index
function InstanceMeta.__index(self, key)
	if key == "Parent" then
		return rawget(self, "_parent")
	end
	return baseIndex(self, key)
end

function Methods.FindFirstChild(self, name)
	for _, child in rawget(self, "_children") do
		if child.Name == name then
			return child
		end
	end
	return nil
end

-- Headless tests have no replication delay, so a missing child is a real error.
function Methods.WaitForChild(self, name)
	return Methods.FindFirstChild(self, name) or error("WaitForChild: no child named " .. tostring(name))
end

function Methods.FindFirstChildOfClass(self, className)
	for _, child in rawget(self, "_children") do
		if child.ClassName == className then
			return child
		end
	end
	return nil
end

function Methods.GetChildren(self)
	return table.clone(rawget(self, "_children"))
end

function Methods.IsA(self, className)
	return self.ClassName == className
end

function Methods.Destroy(self)
	local destroying = rawget(self, "_props").Destroying
	if destroying then
		destroying:Fire()
	end
	self.Parent = nil
	for _, child in Methods.GetChildren(self) do
		Methods.Destroy(child)
	end
end

-- Moving a model records where it went.
function Methods.PivotTo(self, cframe)
	rawget(self, "_props").Pivot = cframe
end

function Methods.SetAttribute(self, name, value)
	rawget(self, "_attributes")[name] = value
end

function Methods.GetAttribute(self, name)
	return rawget(self, "_attributes")[name]
end

-- Tests set a property, then fire this signal as the engine would.
function Methods.GetPropertyChangedSignal(self, property)
	local props = rawget(self, "_props")
	local key = property .. "Changed"
	props[key] = props[key] or newSignal()
	return props[key]
end

-- Remote calls are recorded so tests can assert on what would cross the network.
function Methods.FireServer(self, ...)
	table.insert(self.Sent, { ... })
end

function Methods.FireClient(self, player, ...)
	table.insert(self.Sent, { player, ... })
end

-- Mirrors one source directory into Folder / ModuleScript instances, as Rojo would.
local function mountDirectory(directory, instance)
	local entries = fs.readDir(directory)
	table.sort(entries)
	for _, entry in entries do
		local path = directory .. "/" .. entry
		if fs.isDir(path) then
			local folder = newInstance("Folder")
			folder.Name = entry
			folder.Parent = instance
			mountDirectory(path, folder)
		elseif string.match(entry, "%.luau$") then
			local module = newInstance("ModuleScript")
			module.Name = (string.gsub(string.gsub(entry, "%.luau$", ""), "%.%a+$", ""))
			module.SourcePath = path
			module.Parent = instance
		end
	end
end

local function makeService(game, name, className)
	local service = newInstance(className or name)
	service.Name = name
	service.Parent = game
	return service
end

-- Builds the DataModel skeleton described by `default.project.json`.
local function buildGame(root)
	local game = newInstance("DataModel")
	local services = {}
	for _, name in { "ReplicatedStorage", "ServerScriptService", "StarterPlayer", "Workspace", "Lighting", "Players" } do
		services[name] = makeService(game, name)
	end
	-- Records which built-in Roblox UI the client switches off.
	services.StarterGui = makeService(game, "StarterGui")
	services.StarterGui.CoreGui = {}
	services.StarterGui.SetCoreGuiEnabled = function(self, coreGuiType, enabled)
		self.CoreGui[coreGuiType.Name] = enabled
	end
	services.RunService = makeService(game, "RunService")
	services.RunService.IsStudio = function()
		return true
	end
	services.UserInputService = makeService(game, "UserInputService")
	services.UserInputService.IsKeyDown = function()
		return false
	end
	services.Players.GetPlayers = function()
		return {}
	end

	local scripts = newInstance("Folder")
	scripts.Name = "StarterPlayerScripts"
	scripts.Parent = services.StarterPlayer

	for _, mount in
		{
			{ "Shared", services.ReplicatedStorage, "/src/Shared" },
			{ "Server", services.ServerScriptService, "/src/Server" },
			{ "Client", scripts, "/src/Client" },
		}
	do
		local folder = newInstance("Folder")
		folder.Name = mount[1]
		folder.Parent = mount[2]
		mountDirectory(root .. mount[3], folder)
	end

	rawget(game, "_props").GetService = function(_, name)
		return services[name] or error("Unmocked service " .. name)
	end
	return game, services, scripts
end

-- Creates an isolated world. `root` is the repository folder whose `src/` gets mounted.
function RobloxMock.new(root)
	local game, services, clientScripts = buildGame(root or ".")
	local world = { game = game, services = services, warnings = {}, prints = {}, delayed = {} }
	local cache = {}
	local loadInstance

	local environment = Types.create()
	environment.game = game
	environment.workspace = services.Workspace
	environment.Instance = {
		new = function(className)
			local instance = newInstance(className)
			if className == "RemoteEvent" then
				instance.Sent = {}
			end
			return instance
		end,
	}
	-- Deferred work is queued, not run, so tests stay deterministic.
	environment.task = {
		wait = function() end,
		spawn = function(callback, ...)
			table.insert(world.delayed, table.pack(callback, ...))
		end,
		delay = function(_, callback)
			table.insert(world.delayed, table.pack(callback))
		end,
	}
	environment.warn = function(...)
		table.insert(world.warnings, table.concat({ ... }, " "))
	end
	environment.print = function(...)
		table.insert(world.prints, table.concat({ ... }, " "))
	end

	function loadInstance(module)
		if cache[module] == nil then
			local moduleEnvironment = table.clone(environment)
			moduleEnvironment.script = module
			-- Instances load directly. "./Name" strings name a sibling, as Roblox resolves them.
			moduleEnvironment.require = function(target)
				if type(target) ~= "string" then
					return loadInstance(target)
				end
				local name = string.match(target, "^%./([%w_]+)$") or error("Unsupported require path: " .. target)
				return loadInstance(module.Parent:FindFirstChild(name) or error("No sibling module " .. target))
			end
			local chunk = luau.load(fs.readFile(module.SourcePath), {
				debugName = module.SourcePath,
				environment = moduleEnvironment,
			})
			local result = chunk()
			cache[module] = if result == nil then true else result
		end
		return cache[module]
	end

	-- Loads a module or script by slash path, e.g. "Server/Combat/IntentRouter".
	function world.load(path)
		local segments = string.split(path, "/")
		local roots = {
			Shared = services.ReplicatedStorage,
			Server = services.ServerScriptService,
			Client = clientScripts,
		}
		local instance = roots[segments[1]]
		for _, segment in segments do
			instance = instance:FindFirstChild(segment) or error("No module at " .. path)
		end
		return loadInstance(instance)
	end

	world.newInstance = environment.Instance.new
	world.types = environment

	return world
end

return RobloxMock
