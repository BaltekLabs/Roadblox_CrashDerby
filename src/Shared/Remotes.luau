-- Central place that creates (server) or waits for (client) every
-- RemoteEvent/RemoteFunction the game uses, so nothing has to juggle
-- FindFirstChild/WaitForChild calls scattered across scripts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()

local EVENT_NAMES = {
	"RoundStateChanged", -- (state: string, message: string) -- lobby/countdown/round/end announcements
	"DamageUpdate", -- (car: Model, health: number, maxHealth: number)
	"CurrencyUpdate", -- (newBalance: number) -- fired to a single client
	"VehicleWrecked", -- (car: Model)
	"CameraShake", -- (intensity: number) -- fired to a single client
}

local FUNCTION_NAMES = {
	"RequestProfile", -- () -> profile table
	"PurchaseCar", -- (carId: string) -> ok: boolean, message: string?
	"PurchaseArmor", -- (armorId: string) -> ok: boolean, message: string?
	"EquipCar", -- (carId: string) -> ok: boolean, message: string?
	"EquipArmor", -- (armorId: string) -> ok: boolean, message: string?
}

local function getOrCreateFolder()
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	if folder then
		return folder
	end
	if IS_SERVER then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
		return folder
	end
	return ReplicatedStorage:WaitForChild("Remotes")
end

local function getOrCreate(folder, name, className)
	local inst = folder:FindFirstChild(name)
	if inst then
		return inst
	end
	if IS_SERVER then
		inst = Instance.new(className)
		inst.Name = name
		inst.Parent = folder
		return inst
	end
	return folder:WaitForChild(name)
end

local Remotes = {}
local folder = getOrCreateFolder()

for _, name in EVENT_NAMES do
	Remotes[name] = getOrCreate(folder, name, "RemoteEvent")
end

for _, name in FUNCTION_NAMES do
	Remotes[name] = getOrCreate(folder, name, "RemoteFunction")
end

return Remotes
