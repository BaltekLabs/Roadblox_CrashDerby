local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Shared.Constants)

local PROFILE_STORE = DataStoreService:GetDataStore("CrashDerby_PlayerProfiles_v1")

local DataService = {}
DataService._profiles = {}

local DEFAULT_PROFILE = {
	Currency = Constants.CURRENCY.STARTING_BALANCE,
	OwnedCars = { "Compact" },
	OwnedArmor = { "Scrap" },
	EquippedCar = "Compact",
	EquippedArmor = "Scrap",
	Stats = { Wins = 0, RoundsPlayed = 0, DamageDealt = 0, Wrecks = 0 },
}

local function deepCopy(t)
	local copy = {}
	for k, v in pairs(t) do
		copy[k] = typeof(v) == "table" and deepCopy(v) or v
	end
	return copy
end

function DataService:Load(player)
	local key = "Player_" .. player.UserId
	local data
	local ok, err = pcall(function()
		data = PROFILE_STORE:GetAsync(key)
	end)
	if not ok then
		warn("[DataService] Failed to load profile for", player.Name, err)
	end

	local profile = data or deepCopy(DEFAULT_PROFILE)
	-- backfill any fields added to the schema since this profile was last saved
	for k, v in pairs(DEFAULT_PROFILE) do
		if profile[k] == nil then
			profile[k] = typeof(v) == "table" and deepCopy(v) or v
		end
	end

	self._profiles[player.UserId] = profile
	return profile
end

function DataService:Get(player)
	return self._profiles[player.UserId]
end

function DataService:Save(player)
	local profile = self._profiles[player.UserId]
	if not profile then
		return
	end
	local key = "Player_" .. player.UserId
	local ok, err = pcall(function()
		PROFILE_STORE:SetAsync(key, profile)
	end)
	if not ok then
		warn("[DataService] Failed to save profile for", player.Name, err)
	end
end

function DataService:Release(player)
	self:Save(player)
	self._profiles[player.UserId] = nil
end

function DataService:Init()
	Players.PlayerAdded:Connect(function(player)
		self:Load(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		self:Release(player)
	end)
	for _, player in Players:GetPlayers() do
		if not self._profiles[player.UserId] then
			self:Load(player)
		end
	end

	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			self:Save(player)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(120)
			for _, player in Players:GetPlayers() do
				self:Save(player)
			end
		end
	end)
end

return DataService
