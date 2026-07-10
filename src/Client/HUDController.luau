local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local LocalPlayer = Players.LocalPlayer

local HUDController = {}

local function create(className, props, parent)
	local inst = Instance.new(className)
	for k, v in pairs(props) do
		inst[k] = v
	end
	inst.Parent = parent
	return inst
end

local function getOwnCar()
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if seat and seat:IsA("VehicleSeat") and seat.Name == "DriveSeat" then
		return seat.Parent
	end
	return nil
end

function HUDController:Init()
	local playerGui = LocalPlayer:WaitForChild("PlayerGui")
	local screenGui = create("ScreenGui", { Name = "DerbyHUD", ResetOnSpawn = false }, playerGui)

	local healthBg = create("Frame", {
		Size = UDim2.new(0, 260, 0, 24),
		Position = UDim2.new(0.5, -130, 1, -60),
		BackgroundColor3 = Color3.fromRGB(20, 20, 20),
		BorderSizePixel = 0,
	}, screenGui)
	local healthBar = create("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(70, 200, 90),
		BorderSizePixel = 0,
	}, healthBg)
	local healthLabel = create("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = "HEALTH",
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 14,
	}, healthBg)

	local speedLabel = create("TextLabel", {
		Size = UDim2.new(0, 200, 0, 30),
		Position = UDim2.new(1, -220, 1, -100),
		BackgroundTransparency = 1,
		Text = "",
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, screenGui)

	local currencyLabel = create("TextLabel", {
		Size = UDim2.new(0, 200, 0, 30),
		Position = UDim2.new(0, 20, 0, 20),
		BackgroundTransparency = 1,
		Text = "$0",
		TextColor3 = Color3.fromRGB(255, 215, 90),
		Font = Enum.Font.GothamBold,
		TextSize = 22,
	}, screenGui)

	local roundLabel = create("TextLabel", {
		Size = UDim2.new(0, 400, 0, 40),
		Position = UDim2.new(0.5, -200, 0, 20),
		BackgroundTransparency = 1,
		Text = "",
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 24,
	}, screenGui)

	create("TextLabel", {
		Size = UDim2.new(0, 300, 0, 20),
		Position = UDim2.new(0, 20, 1, -30),
		BackgroundTransparency = 1,
		Text = "WASD/Arrows to drive - Space to brake - G for garage",
		TextColor3 = Color3.fromRGB(200, 200, 200),
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, screenGui)

	Remotes.DamageUpdate.OnClientEvent:Connect(function(model, health, maxHealth)
		if model ~= getOwnCar() then
			return
		end
		local pct = math.clamp(health / maxHealth, 0, 1)
		healthBar.Size = UDim2.new(pct, 0, 1, 0)
		healthBar.BackgroundColor3 = Color3.fromRGB(255 * (1 - pct) + 70 * pct, 200 * pct, 90 * pct)
		healthLabel.Text = string.format("HEALTH %d / %d", math.floor(health), math.floor(maxHealth))
	end)

	Remotes.VehicleWrecked.OnClientEvent:Connect(function(model)
		if model == getOwnCar() then
			roundLabel.Text = "WRECKED"
		end
	end)

	Remotes.CurrencyUpdate.OnClientEvent:Connect(function(amount)
		currencyLabel.Text = "$" .. tostring(amount)
	end)

	Remotes.RoundStateChanged.OnClientEvent:Connect(function(state, message)
		roundLabel.Text = message or state
	end)

	RunService.Heartbeat:Connect(function()
		local car = getOwnCar()
		local chassis = car and car.PrimaryPart
		if chassis then
			speedLabel.Text = string.format("%d mph", math.floor(chassis.AssemblyLinearVelocity.Magnitude * 2.2))
		else
			speedLabel.Text = ""
		end
	end)

	local profile = Remotes.RequestProfile:InvokeServer()
	if profile then
		currencyLabel.Text = "$" .. tostring(profile.Currency)
	end
end

return HUDController
