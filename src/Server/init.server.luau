local ReplicatedStorage = game:GetService("ReplicatedStorage")

require(ReplicatedStorage.Shared.Remotes) -- create every remote before any service touches one

local DataService = require(script.DataService)
local DamageService = require(script.DamageService)
local VehicleService = require(script.VehicleService)
local UpgradeService = require(script.UpgradeService)
local RoundService = require(script.RoundService)

DataService:Init()
DamageService:Init(DataService)
VehicleService:Init(DataService)
UpgradeService:Init(DataService)
RoundService:Init(DataService)

print("[CrashDerby] Server systems initialized.")
