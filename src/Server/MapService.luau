-- Procedurally builds and tears down each arena. Nothing is loaded from a
-- pre-built place file: geometry for the chosen map is generated fresh into
-- workspace.Arena when a round starts, and the whole folder is destroyed when
-- the round ends. That keeps only one map's worth of parts ever resident,
-- instead of shipping all maps built ahead of time.
local Workspace = game:GetService("Workspace")

local MapService = {}
MapService._arenaFolder = nil

local ARENA_NAME = "Arena"
local NUM_SPAWNS = 8

local function newPart(props)
	local part = Instance.new("Part")
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in pairs(props) do
		part[key] = value
	end
	return part
end

local function ringSpawnPoints(radius, height)
	local points = {}
	for i = 1, NUM_SPAWNS do
		local angle = (i / NUM_SPAWNS) * math.pi * 2
		local pos = Vector3.new(math.cos(angle), 0, math.sin(angle)) * (radius * 0.65)
		table.insert(points, CFrame.new(pos + Vector3.new(0, height, 0), Vector3.new(0, height, 0)))
	end
	return points
end

local function buildFloor(parent, radius, material, color, friction)
	local floor = newPart({
		Name = "Floor",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2, radius * 2, radius * 2),
		CFrame = CFrame.new(0, -1, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Material = material,
		Color = color,
	})
	floor.CustomPhysicalProperties = PhysicalProperties.new(1, friction, 0.25, 1, 1)
	floor.Parent = parent
	return floor
end

local function buildRingWalls(parent, radius, height, segments, material, color)
	for i = 1, segments do
		local angle = (i / segments) * math.pi * 2
		local nextAngle = ((i + 1) / segments) * math.pi * 2
		local pos = Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius
		local nextPos = Vector3.new(math.cos(nextAngle), 0, math.sin(nextAngle)) * radius
		local mid = (pos + nextPos) / 2
		local length = (nextPos - pos).Magnitude
		local facing = CFrame.new(mid, mid + (nextPos - pos))
		local wall = newPart({
			Name = "Wall",
			Size = Vector3.new(length + 0.6, height, 2),
			CFrame = facing * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, math.rad(90), 0),
			Material = material,
			Color = color,
		})
		wall.Parent = parent
	end
end

local function scatterObstacles(parent, radius, count, sizeRange, material, color)
	for _ = 1, count do
		local dist = math.random() * radius * 0.7
		local angle = math.random() * math.pi * 2
		local pos = Vector3.new(math.cos(angle), 0, math.sin(angle)) * dist
		local size = Vector3.new(
			math.random(sizeRange[1], sizeRange[2]),
			math.random(sizeRange[1], sizeRange[2]),
			math.random(sizeRange[1], sizeRange[2])
		)
		local obstacle = newPart({
			Name = "Obstacle",
			Size = size,
			CFrame = CFrame.new(pos + Vector3.new(0, size.Y / 2, 0)) * CFrame.Angles(0, math.random() * math.pi * 2, 0),
			Material = material,
			Color = color,
		})
		obstacle.Parent = parent
	end
end

local BUILDERS = {}

BUILDERS.ScrapyardCircuit = function(parent)
	local radius = 90
	buildFloor(parent, radius, Enum.Material.Ground, Color3.fromRGB(120, 100, 80), 0.6)
	buildRingWalls(parent, radius, 12, 28, Enum.Material.Metal, Color3.fromRGB(90, 90, 95))
	scatterObstacles(parent, radius, 14, { 4, 9 }, Enum.Material.Metal, Color3.fromRGB(70, 70, 75))
	return ringSpawnPoints(radius, 3)
end

BUILDERS.FrozenLake = function(parent)
	local radius = 100
	buildFloor(parent, radius, Enum.Material.Ice, Color3.fromRGB(190, 220, 235), 0.05)
	buildRingWalls(parent, radius, 10, 28, Enum.Material.Ice, Color3.fromRGB(170, 200, 220))
	scatterObstacles(parent, radius, 6, { 5, 8 }, Enum.Material.Ice, Color3.fromRGB(150, 190, 215))
	return ringSpawnPoints(radius, 3)
end

BUILDERS.WarehousePit = function(parent)
	local radius = 65
	buildFloor(parent, radius, Enum.Material.Concrete, Color3.fromRGB(80, 80, 85), 0.55)
	buildRingWalls(parent, radius, 16, 24, Enum.Material.Concrete, Color3.fromRGB(60, 60, 65))
	scatterObstacles(parent, radius, 20, { 3, 6 }, Enum.Material.WoodPlanks, Color3.fromRGB(110, 80, 50))

	for i = 1, 6 do
		local angle = (i / 6) * math.pi * 2
		local pos = Vector3.new(math.cos(angle), 0, math.sin(angle)) * (radius * 0.45)
		local pillar = newPart({
			Name = "Pillar",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(18, 4, 4),
			CFrame = CFrame.new(pos + Vector3.new(0, 9, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Material = Enum.Material.Concrete,
			Color = Color3.fromRGB(50, 50, 55),
		})
		pillar.Parent = parent
	end

	return ringSpawnPoints(radius, 3)
end

function MapService:BuildMap(mapId)
	self:ClearMap()

	local builder = BUILDERS[mapId]
	if not builder then
		error("[MapService] Unknown map id: " .. tostring(mapId))
	end

	local folder = Instance.new("Folder")
	folder.Name = ARENA_NAME

	local spawnPoints = builder(folder)

	folder.Parent = Workspace
	self._arenaFolder = folder

	return spawnPoints
end

function MapService:ClearMap()
	if self._arenaFolder then
		self._arenaFolder:Destroy()
		self._arenaFolder = nil
	end
end

return MapService
