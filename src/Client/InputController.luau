-- Reads WASD/arrow input each frame and drives the seated car's VectorForce
-- (thrust) and AlignOrientation (steering) directly. This only works because
-- VehicleService gives the driving player network ownership of their
-- chassis, so this client is the one actually simulating that part's
-- physics - other clients just see the replicated result.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

local InputController = {}

local KEY_BINDINGS = {
	[Enum.KeyCode.W] = "throttle+",
	[Enum.KeyCode.Up] = "throttle+",
	[Enum.KeyCode.S] = "throttle-",
	[Enum.KeyCode.Down] = "throttle-",
	[Enum.KeyCode.A] = "steer-",
	[Enum.KeyCode.Left] = "steer-",
	[Enum.KeyCode.D] = "steer+",
	[Enum.KeyCode.Right] = "steer+",
}

local pressed = {}
local state = { throttle = 0, steer = 0, handbrake = false }

local function recompute()
	local throttle = 0
	local steer = 0
	if pressed["throttle+"] then
		throttle += 1
	end
	if pressed["throttle-"] then
		throttle -= 1
	end
	if pressed["steer+"] then
		steer += 1
	end
	if pressed["steer-"] then
		steer -= 1
	end
	state.throttle = throttle
	state.steer = steer
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	local action = KEY_BINDINGS[input.KeyCode]
	if action then
		pressed[action] = true
		recompute()
	elseif input.KeyCode == Enum.KeyCode.Space then
		state.handbrake = true
	end
end)

UserInputService.InputEnded:Connect(function(input)
	local action = KEY_BINDINGS[input.KeyCode]
	if action then
		pressed[action] = nil
		recompute()
	elseif input.KeyCode == Enum.KeyCode.Space then
		state.handbrake = false
	end
end)

local function getSeatedChassis()
	local character = LocalPlayer.Character
	if not character then
		return nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or not humanoid.SeatPart then
		return nil, nil
	end
	local seat = humanoid.SeatPart
	if not seat:IsA("VehicleSeat") or seat.Name ~= "DriveSeat" then
		return nil, nil
	end
	local model = seat.Parent
	return model and model.PrimaryPart, model
end

function InputController:Init()
	RunService.Heartbeat:Connect(function(dt)
		local chassis, model = getSeatedChassis()
		if not chassis then
			return
		end

		local driveForce = chassis:FindFirstChild("DriveForce")
		local steerAlign = chassis:FindFirstChild("SteerAlign")
		if not driveForce or not steerAlign then
			return
		end

		local maxSpeed = model:GetAttribute("MaxSpeed") or 40
		local acceleration = model:GetAttribute("Acceleration") or 30
		local turnSpeed = model:GetAttribute("TurnSpeed") or 2.5

		local forward = chassis.CFrame.LookVector
		local currentSpeed = chassis.AssemblyLinearVelocity:Dot(forward)

		local desiredForce = Vector3.zero
		if state.handbrake then
			desiredForce = -chassis.AssemblyLinearVelocity * chassis.AssemblyMass * 2
		elseif state.throttle ~= 0 then
			local speedRatio = math.clamp(currentSpeed / maxSpeed, -1, 1)
			local throttleScale = state.throttle > 0 and (1 - math.max(speedRatio, 0)) or (1 - math.max(-speedRatio, 0))
			desiredForce = forward * acceleration * state.throttle * throttleScale * chassis.AssemblyMass
		end
		driveForce.Force = desiredForce

		if state.steer ~= 0 and (math.abs(currentSpeed) > 1 or state.handbrake) then
			local turnDirection = currentSpeed < 0 and -1 or 1
			local deltaAngle = state.steer * turnSpeed * turnDirection * dt
			steerAlign.CFrame = chassis.CFrame * CFrame.Angles(0, deltaAngle, 0)
		else
			steerAlign.CFrame = chassis.CFrame
		end
	end)
end

return InputController
