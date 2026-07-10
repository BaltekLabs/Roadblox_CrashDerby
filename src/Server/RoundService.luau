-- The main game loop: pick a random map, build it, spawn every player into a
-- car, run until one car is left standing or time runs out, pay out
-- currency, then tear the arena back down and repeat.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Shared.Constants)
local MapDefinitions = require(ReplicatedStorage.Shared.MapDefinitions)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local MapService = require(script.Parent.MapService)
local VehicleService = require(script.Parent.VehicleService)
local DamageService = require(script.Parent.DamageService)

local RoundService = {}

local STATE = {
	LOBBY = "Lobby",
	COUNTDOWN = "Countdown",
	IN_ROUND = "InRound",
	ROUND_END = "RoundEnd",
}

function RoundService:_setState(state, message)
	self._state = state
	Remotes.RoundStateChanged:FireAllClients(state, message)
end

function RoundService:_alivePlayers()
	local alive = {}
	for _, player in Players:GetPlayers() do
		local car = VehicleService:GetActiveCar(player)
		if car and not car:GetAttribute("Wrecked") then
			table.insert(alive, player)
		end
	end
	return alive
end

function RoundService:_awardCurrency(player, amount)
	local profile = self._dataService:Get(player)
	if not profile then
		return
	end
	profile.Currency += amount
	Remotes.CurrencyUpdate:FireClient(player, profile.Currency)
end

function RoundService:_runRound()
	local mapDef = MapDefinitions[math.random(1, #MapDefinitions)]
	self:_setState(STATE.COUNTDOWN, "Loading " .. mapDef.DisplayName .. "...")

	local spawnPoints = MapService:BuildMap(mapDef.Id)

	task.wait(Constants.ROUND.COUNTDOWN_TIME)

	local players = Players:GetPlayers()
	if #players < Constants.ROUND.MIN_PLAYERS then
		self:_setState(STATE.LOBBY, "Waiting for players...")
		MapService:ClearMap()
		return
	end

	for i, player in players do
		local spawnCFrame = spawnPoints[((i - 1) % #spawnPoints) + 1]
		if not player.Character then
			player.CharacterAdded:Wait()
		end
		VehicleService:SpawnCarForPlayer(player, spawnCFrame)
		local profile = self._dataService:Get(player)
		if profile then
			profile.Stats.RoundsPlayed += 1
		end
	end

	self:_setState(STATE.IN_ROUND, mapDef.DisplayName)

	local endTime = os.clock() + Constants.ROUND.ROUND_TIME
	while os.clock() < endTime do
		local alive = self:_alivePlayers()
		if #alive <= 1 and #players > 1 then
			break
		end
		task.wait(1)
	end

	local survivors = self:_alivePlayers()
	self:_setState(STATE.ROUND_END, #survivors == 1 and (survivors[1].Name .. " wins!") or "Round over!")

	for _, player in survivors do
		self:_awardCurrency(player, Constants.CURRENCY.WIN_BONUS)
		local profile = self._dataService:Get(player)
		if profile then
			profile.Stats.Wins += 1
		end
	end
	for _, player in players do
		if not table.find(survivors, player) then
			self:_awardCurrency(player, Constants.CURRENCY.SURVIVAL_BONUS / 2)
		end
	end

	task.wait(Constants.ROUND.INTERMISSION_TIME)

	for _, player in players do
		VehicleService:DespawnCarForPlayer(player)
	end
	MapService:ClearMap()
end

function RoundService:Init(dataService)
	self._dataService = dataService
	self._state = STATE.LOBBY

	DamageService:OnWrecked(function(model)
		local ownerUserId = model:GetAttribute("OwnerUserId")
		local player = ownerUserId and Players:GetPlayerByUserId(ownerUserId)
		if player then
			local profile = dataService:Get(player)
			if profile then
				profile.Stats.Wrecks += 1
			end
		end
	end)

	task.spawn(function()
		while true do
			if #Players:GetPlayers() >= Constants.ROUND.MIN_PLAYERS then
				local ok, err = pcall(function()
					self:_runRound()
				end)
				if not ok then
					warn("[RoundService] round errored:", err)
					MapService:ClearMap()
				end
			else
				self:_setState(STATE.LOBBY, "Waiting for players...")
				task.wait(3)
			end
		end
	end)
end

return RoundService
