--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local RobloxMock = {}

function RobloxMock.new()
	local env = {}
	local remoteLog = {}
	local warnings = {}
	local moduleCache = {}

	local function normalizePath(path)
		return path:gsub("\\", "/")
	end

	local function createModuleEnv()
		local moduleEnv = {}
		setmetatable(moduleEnv, { __index = _G })

		-- script: virtual node representing filePath
		moduleEnv.script = {
			Parent = function()
				return moduleEnv.script
			end,

			__index = function(self, key)
				if key == "Name" then
					return self.filePath
				end

				if key == "Parent" then
					return self.Parent
				end

				if key == "Children" then
					return function()
						local dir = self.filePath:match("^(.-)")
						local files = fs.readdir(dir)
						local children = {}
						for _, file in ipairs(files) do
							if file:match(".luau$") or file:match("/init.luau$") then
								table.insert(children, { Name = file })
							end
						end
						return children
					end
				end
			end,
		}

		-- require(target)
		moduleEnv.require = function(target)
			if type(target) == "string" then
				if target:startswith("@lune/") then
					return require(target)
				end
			else
				local resolvedPath = target.filePath
				return loadModule(resolvedPath)
			end
		end

		-- game:GetService(name)
		moduleEnv.game = {
			GetService = function(name)
				if name == "ReplicatedStorage" then
					return {
						Parent = function()
							return moduleEnv.game
						end,

						__index = function(self, key)
							if key == "Name" then
								return self.Name
							end

							if key == "Parent" then
								return self.Parent
							end

							if key == "Children" then
								return function()
									local dir = self.Name == "Shared" and "src/Shared"
										or self.Name == "Server" and "src/Server"
									local files = fs.readdir(dir)
									local children = {}
									for _, file in ipairs(files) do
										if file:match(".luau$") or file:match("/init.luau$") then
											table.insert(children, { Name = file })
										end
									end
									return children
								end
							end
						end,
					}
				elseif name == "DataStoreService" then
					return {
						GetAsync = function(key)
							return ""
						end,
						SetAsync = function(key, value)
							-- In-memory store
						end,
						UpdateAsync = function(key, func)
							return func("")
						end,
					}
				elseif name == "Players" then
					return {
						GetPlayers = function()
							return {}
						end,
					}
				elseif name == "ServerStorage" then
					return {
						Parent = function()
							return moduleEnv.game
						end,

						__index = function(self, key)
							if key == "Name" then
								return self.Name
							end

							if key == "Parent" then
								return self.Parent
							end

							if key == "Children" then
								return function()
									local dir = "src/Server"
									local files = fs.readdir(dir)
									local children = {}
									for _, file in ipairs(files) do
										if file:match(".luau$") or file:match("/init.luau$") then
											table.insert(children, { Name = file })
										end
									end
									return children
								end
							end
						end,
					}
				end
			end,
		}

		-- Instance.new(className)
		moduleEnv.Instance = {
			new = function(className)
				local instance = {
					Name = "",
					Parent = nil,
					ClassName = className,
					Children = {},

					FindFirstChild = function(self, name)
						for _, child in ipairs(self.Children) do
							if child.Name == name then
								return child
							end
						end
						return nil
					end,

					WaitForChild = function(self, name)
						return self.FindFirstChild(self, name)
					end,

					FireClient = function(self, ...)
						table.insert(remoteLog, { event = self.ClassName, args = { ... } })
					end,

					FireAllClients = function(self, ...)
						table.insert(remoteLog, { event = self.ClassName, args = { ... } })
					end,

					FireServer = function(self, ...)
						table.insert(remoteLog, { event = self.ClassName, args = { ... } })
					end,

					Connect = function(self, callback)
						return {
							Disconnect = function()
								-- No-op
							end,
						}
					end,
				}
				return instance
			end,
		}

		-- Vector3.new(x, y, z)
		moduleEnv.Vector3 = {
			new = function(x, y, z)
				return {
					X = x,
					Y = y,
					Z = z,
					Position = { X = x, Y = y, Z = z },

					__add = function(self, other)
						return Vector3.new(self.X + other.X, self.Y + other.Y, self.Z + other.Z)
					end,

					__sub = function(self, other)
						return Vector3.new(self.X - other.X, self.Y - other.Y, self.Z - other.Z)
					end,

					Magnitude = function(self)
						return math.sqrt(self.X ^ 2 + self.Y ^ 2 + self.Z ^ 2)
					end,
				}
			end,
		}

		-- CFrame.new(x, y, z)
		moduleEnv.CFrame = {
			new = function(x, y, z)
				return {
					X = x,
					Y = y,
					Z = z,

					__add = function(self, other)
						return CFrame.new(self.X + other.X, self.Y + other.Y, self.Z + other.Z)
					end,

					__sub = function(self, other)
						return CFrame.new(self.X - other.X, self.Y - other.Y, self.Z - other.Z)
					end,
				}
			end,
		}

		-- task
		moduleEnv.task = {
			wait = function()
				return 0
			end,

			spawn = function(fn, ...)
				return fn(...)
			end,

			defer = function(fn, ...)
				return fn(...)
			end,
		}

		-- warn(...)
		moduleEnv.warn = function(...)
			table.insert(warnings, table.concat({ "--WARN: " }, { ... }))
		end

		return moduleEnv
	end

	local function loadModule(filePath)
		local normalizedPath = normalizePath(filePath)
		if moduleCache[normalizedPath] then
			return moduleCache[normalizedPath]
		end

		local source = fs.readFile(filePath)
		local moduleEnv = createModuleEnv()
		moduleEnv.script.filePath = filePath

		local result = luau.load(source, { debugName = filePath, environment = moduleEnv })()
		moduleCache[normalizedPath] = result
		return result
	end

	return {
		env = env,
		remoteLog = remoteLog,
		warnings = warnings,
		loadModule = loadModule,
	}
end

return RobloxMock
