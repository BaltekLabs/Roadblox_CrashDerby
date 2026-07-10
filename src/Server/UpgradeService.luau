local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CarDefinitions = require(ReplicatedStorage.Shared.CarDefinitions)
local ArmorDefinitions = require(ReplicatedStorage.Shared.ArmorDefinitions)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local UpgradeService = {}

local function highestOwnedArmorTier(profile)
	local highest = 0
	for _, armorId in profile.OwnedArmor do
		local def = ArmorDefinitions[armorId]
		if def and def.Tier > highest then
			highest = def.Tier
		end
	end
	return highest
end

function UpgradeService:Init(dataService)
	Remotes.RequestProfile.OnServerInvoke = function(player)
		return dataService:Get(player)
	end

	Remotes.PurchaseCar.OnServerInvoke = function(player, carId)
		local carDef = CarDefinitions[carId]
		if not carDef then
			return false, "Unknown car"
		end
		local profile = dataService:Get(player)
		if not profile then
			return false, "Profile not loaded"
		end
		if table.find(profile.OwnedCars, carId) then
			return false, "Already owned"
		end
		if highestOwnedArmorTier(profile) < carDef.RequiredArmorTier then
			return false, "Requires higher armor tier first"
		end
		if profile.Currency < carDef.Price then
			return false, "Not enough currency"
		end
		profile.Currency -= carDef.Price
		table.insert(profile.OwnedCars, carId)
		Remotes.CurrencyUpdate:FireClient(player, profile.Currency)
		return true
	end

	Remotes.PurchaseArmor.OnServerInvoke = function(player, armorId)
		local armorDef = ArmorDefinitions[armorId]
		if not armorDef then
			return false, "Unknown armor"
		end
		local profile = dataService:Get(player)
		if not profile then
			return false, "Profile not loaded"
		end
		if table.find(profile.OwnedArmor, armorId) then
			return false, "Already owned"
		end
		if profile.Currency < armorDef.Price then
			return false, "Not enough currency"
		end
		profile.Currency -= armorDef.Price
		table.insert(profile.OwnedArmor, armorId)
		Remotes.CurrencyUpdate:FireClient(player, profile.Currency)
		return true
	end

	Remotes.EquipCar.OnServerInvoke = function(player, carId)
		local profile = dataService:Get(player)
		if not profile or not table.find(profile.OwnedCars, carId) then
			return false, "Not owned"
		end
		profile.EquippedCar = carId
		return true
	end

	Remotes.EquipArmor.OnServerInvoke = function(player, armorId)
		local profile = dataService:Get(player)
		if not profile or not table.find(profile.OwnedArmor, armorId) then
			return false, "Not owned"
		end
		profile.EquippedArmor = armorId
		return true
	end
end

return UpgradeService
