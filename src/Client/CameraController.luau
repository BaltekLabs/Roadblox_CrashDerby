local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local LocalPlayer = Players.LocalPlayer
local camera = workspace.CurrentCamera

local CameraController = {}
local shakeMagnitude = 0

local function getSeatedChassis()
	local character = LocalPlayer.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or not humanoid.SeatPart then
		return nil
	end
	local seat = humanoid.SeatPart
	if not seat:IsA("VehicleSeat") or seat.Name ~= "DriveSeat" then
		return nil
	end
	return seat.Parent and seat.Parent.PrimaryPart
end

function CameraController:Init()
	Remotes.CameraShake.OnClientEvent:Connect(function(intensity)
		shakeMagnitude = math.max(shakeMagnitude, intensity)
	end)

	RunService.RenderStepped:Connect(function(dt)
		local chassis = getSeatedChassis()
		if not chassis then
			if camera.CameraType ~= Enum.CameraType.Custom then
				camera.CameraType = Enum.CameraType.Custom
			end
			return
		end

		camera.CameraType = Enum.CameraType.Scriptable

		local behind = chassis.CFrame * CFrame.new(0, 6, 16)
		local lookAt = chassis.Position + Vector3.new(0, 2, 0)

		local shakeOffset = Vector3.zero
		if shakeMagnitude > 0.01 then
			shakeOffset = Vector3.new(
				(math.random() - 0.5) * shakeMagnitude,
				(math.random() - 0.5) * shakeMagnitude,
				(math.random() - 0.5) * shakeMagnitude
			)
			shakeMagnitude = math.max(shakeMagnitude - dt * 2, 0)
		end

		camera.CFrame = CFrame.new(behind.Position + shakeOffset, lookAt)
	end)
end

return CameraController
