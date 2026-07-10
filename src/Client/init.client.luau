local InputController = require(script.InputController)
local CameraController = require(script.CameraController)
local HUDController = require(script.HUDController)
local GarageUIController = require(script.GarageUIController)

InputController:Init()
CameraController:Init()
HUDController:Init()
GarageUIController:Init()

print("[CrashDerby] Client systems initialized.")
