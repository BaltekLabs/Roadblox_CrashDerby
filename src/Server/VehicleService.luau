-- Builds cars entirely out of parts (no imported meshes), sized and colored
-- from CarDefinitions + ArmorDefinitions, then wires up arcade-style driving:
-- a VectorForce for thrust and an AlignOrientation for steering, both driven
-- by the client that's sitting in the seat. Network ownership of the chassis
-- is handed to that player so their own client simulates the physics locally
-- (low-latency, standard technique for Roblox vehicles) while the server
-- still owns damage/health and everyone else just sees the replicated result.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CarDefinitions = require(ReplicatedStorage.Shared.CarDefinitions)
local ArmorDefinitions = require(ReplicatedStorage.Shared.ArmorDefinitions)

local DamageService = require(script.Parent.DamageService)

local VehicleService = {}

local BREAKABLE_TAG = "BreakablePanel"

local function newPart(props)
	local part = Instance.new("Part")
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in pairs(props) do
		part[key] = value
	end
	return part
end

local function weld(part0, part1, breakable)
	local w = Instance.new("WeldConstraint")
	w.Part0 = part0
	w.Part1 = part1
	w.Parent = part1
	if breakable then
		CollectionService:AddTag(part1, BREAKABLE_TAG)
	end
	return w
end

local function buildWheel(model, chassis, offset, radius)
	local wheel = newPart({
		Name = "Wheel",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(radius * 0.9, radius * 2, radius * 2),
		CFrame = chassis.CFrame * CFrame.new(offset) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(20, 20, 20),
	})
	wheel.Parent = model
	weld(chassis, wheel, false)
	return wheel
end

local function buildCar(carDef, armorDef, ownerUserId)
	local model = Instance.new("Model")
	model.Name = carDef.Id .. "_" .. tostring(ownerUserId)

	local hullPadding = armorDef.HullPadding
	local size = carDef.Size + Vector3.new(hullPadding * 2, hullPadding, hullPadding * 2)

	local chassis = newPart({
		Name = "Chassis",
		Size = size,
		Color = carDef.Color,
		Material = Enum.Material.Metal,
	})
	chassis.CustomPhysicalProperties = PhysicalProperties.new(carDef.Mass / (size.X * size.Y * size.Z), 0.4, 0.15, 1, 1)
	chassis.Parent = model
	model.PrimaryPart = chassis

	local frontBumper = newPart({
		Name = "FrontBumper",
		Size = Vector3.new(size.X * 0.9, size.Y * 0.35, 0.8),
		Color = carDef.Color:Lerp(Color3.new(0, 0, 0), 0.2),
		Material = Enum.Material.Metal,
		CanCollide = false,
		CFrame = chassis.CFrame * CFrame.new(0, -size.Y * 0.25, -size.Z / 2 - 0.4),
	})
	frontBumper.Parent = model
	weld(chassis, frontBumper, true)

	local rearBumper = newPart({
		Name = "RearBumper",
		Size = Vector3.new(size.X * 0.9, size.Y * 0.35, 0.8),
		Color = carDef.Color:Lerp(Color3.new(0, 0, 0), 0.2),
		Material = Enum.Material.Metal,
		CanCollide = false,
		CFrame = chassis.CFrame * CFrame.new(0, -size.Y * 0.25, size.Z / 2 + 0.4),
	})
	rearBumper.Parent = model
	weld(chassis, rearBumper, true)

	local wheelRadius = size.Y * 0.42
	local wheelOffsets = {
		Vector3.new(-size.X / 2 - wheelRadius * 0.3, -size.Y * 0.3, -size.Z / 2 + wheelRadius),
		Vector3.new(size.X / 2 + wheelRadius * 0.3, -size.Y * 0.3, -size.Z / 2 + wheelRadius),
		Vector3.new(-size.X / 2 - wheelRadius * 0.3, -size.Y * 0.3, size.Z / 2 - wheelRadius),
		Vector3.new(size.X / 2 + wheelRadius * 0.3, -size.Y * 0.3, size.Z / 2 - wheelRadius),
	}
	for _, offset in wheelOffsets do
		buildWheel(model, chassis, offset, wheelRadius)
	end

	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriveSeat"
	seat.Size = Vector3.new(size.X * 0.5, size.Y * 0.2, size.Z * 0.4)
	seat.CFrame = chassis.CFrame * CFrame.new(0, size.Y * 0.55, 0)
	seat.Parent = model
	weld(chassis, seat, false)

	local driveAttachment = Instance.new("Attachment")
	driveAttachment.Name = "DriveAttachment"
	driveAttachment.Parent = chassis

	local driveForce = Instance.new("VectorForce")
	driveForce.Name = "DriveForce"
	driveForce.Attachment0 = driveAttachment
	driveForce.RelativeTo = Enum.ActuatorRelativeTo.World
	driveForce.ApplyAtCenterOfMass = true
	driveForce.Force = Vector3.zero
	driveForce.Parent = chassis

	local steerAlign = Instance.new("AlignOrientation")
	steerAlign.Name = "SteerAlign"
	steerAlign.Attachment0 = driveAttachment
	steerAlign.Mode = Enum.OrientationAlignmentMode.OneAttachment
	steerAlign.CFrame = chassis.CFrame
	steerAlign.MaxTorque = math.huge
	steerAlign.Responsiveness = 12
	steerAlign.Parent = chassis

	model:SetAttribute("CarId", carDef.Id)
	model:SetAttribute("ArmorId", armorDef.Id)
	model:SetAttribute("OwnerUserId", ownerUserId)
	model:SetAttribute("MaxSpeed", carDef.Speed)
	model:SetAttribute("Acceleration", carDef.Acceleration)
	model:SetAttribute("TurnSpeed", carDef.TurnSpeed)

	return model, seat, chassis
end

function VehicleService:SpawnCarForPlayer(player, spawnCFrame)
	local profile = self._dataService:Get(player)
	if not profile then
		return nil
	end

	local carDef = CarDefinitions[profile.EquippedCar] or CarDefinitions.Compact
	local armorDef = ArmorDefinitions[profile.EquippedArmor] or ArmorDefinitions.Scrap

	self:DespawnCarForPlayer(player)

	local model, seat, chassis = buildCar(carDef, armorDef, player.UserId)
	model.Parent = Workspace
	model:PivotTo(spawnCFrame)

	local maxHealth = carDef.BaseHealth + armorDef.HealthBonus
	DamageService:RegisterCar(model, maxHealth, armorDef.DamageReduction)

	chassis:SetNetworkOwner(player)

	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		if not seat.Occupant then
			pcall(function()
				chassis:SetNetworkOwnershipAuto()
			end)
		end
	end)

	self._activeCars[player.UserId] = model

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		task.defer(function()
			seat:Sit(humanoid)
		end)
	end

	return model
end

function VehicleService:DespawnCarForPlayer(player)
	local existing = self._activeCars[player.UserId]
	if existing then
		existing:Destroy()
		self._activeCars[player.UserId] = nil
	end
end

function VehicleService:GetActiveCar(player)
	return self._activeCars[player.UserId]
end

function VehicleService:Init(dataService)
	self._dataService = dataService
	self._activeCars = {}

	Players.PlayerRemoving:Connect(function(player)
		self:DespawnCarForPlayer(player)
	end)
end

return VehicleService
