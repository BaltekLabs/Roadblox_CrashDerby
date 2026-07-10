local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local CarDefinitions = require(ReplicatedStorage.Shared.CarDefinitions)
local ArmorDefinitions = require(ReplicatedStorage.Shared.ArmorDefinitions)

local LocalPlayer = Players.LocalPlayer

local GarageUIController = {}

local function create(className, props, parent)
	local inst = Instance.new(className)
	for k, v in pairs(props) do
		inst[k] = v
	end
	inst.Parent = parent
	return inst
end

local function buildRow(list, layoutOrder, labelText, owned, equipped, price, onClick)
	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, 50),
		BackgroundColor3 = Color3.fromRGB(40, 40, 45),
		LayoutOrder = layoutOrder,
	}, list)
	create("UICorner", { CornerRadius = UDim.new(0, 6) }, row)

	create("TextLabel", {
		Size = UDim2.new(0.6, 0, 1, 0),
		Position = UDim2.new(0, 10, 0, 0),
		BackgroundTransparency = 1,
		Text = labelText,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
	}, row)

	local actionButton = create("TextButton", {
		Size = UDim2.new(0, 110, 0, 34),
		Position = UDim2.new(1, -120, 0.5, -17),
		BackgroundColor3 = owned and Color3.fromRGB(60, 110, 70) or Color3.fromRGB(90, 70, 40),
		Text = owned and (equipped and "Equipped" or "Equip") or ("Buy $" .. price),
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 14,
	}, row)
	create("UICorner", { CornerRadius = UDim.new(0, 6) }, actionButton)

	actionButton.MouseButton1Click:Connect(onClick)
end

function GarageUIController:Init()
	local playerGui = LocalPlayer:WaitForChild("PlayerGui")
	local screenGui = create("ScreenGui", { Name = "GarageUI", Enabled = false, ResetOnSpawn = false }, playerGui)

	local frame = create("Frame", {
		Size = UDim2.new(0, 520, 0, 420),
		Position = UDim2.new(0.5, -260, 0.5, -210),
		BackgroundColor3 = Color3.fromRGB(25, 25, 28),
	}, screenGui)
	create("UICorner", { CornerRadius = UDim.new(0, 8) }, frame)

	create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundTransparency = 1,
		Text = "Garage",
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 26,
	}, frame)

	local closeButton = create("TextButton", {
		Size = UDim2.new(0, 30, 0, 30),
		Position = UDim2.new(1, -40, 0, 6),
		BackgroundColor3 = Color3.fromRGB(60, 40, 40),
		Text = "X",
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 18,
	}, frame)
	closeButton.MouseButton1Click:Connect(function()
		screenGui.Enabled = false
	end)

	local list = create("ScrollingFrame", {
		Size = UDim2.new(1, -20, 1, -60),
		Position = UDim2.new(0, 10, 0, 50),
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
	}, frame)
	create("UIListLayout", { Padding = UDim.new(0, 8) }, list)

	local function refresh()
		list:ClearAllChildren()
		create("UIListLayout", { Padding = UDim.new(0, 8) }, list)

		local profile = Remotes.RequestProfile:InvokeServer()
		if not profile then
			return
		end

		local order = 0
		create("TextLabel", {
			Size = UDim2.new(1, 0, 0, 24),
			BackgroundTransparency = 1,
			Text = "Cars   (balance: $" .. profile.Currency .. ")",
			TextColor3 = Color3.fromRGB(255, 215, 90),
			Font = Enum.Font.GothamBold,
			TextSize = 18,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = order,
		}, list)
		order += 1

		for id, carDef in CarDefinitions do
			local owned = table.find(profile.OwnedCars, id) ~= nil
			local equipped = profile.EquippedCar == id
			local label = string.format(
				"%s%s\n$%d - HP %d",
				carDef.DisplayName,
				equipped and " (equipped)" or "",
				carDef.Price,
				carDef.BaseHealth
			)
			buildRow(list, order, label, owned, equipped, carDef.Price, function()
				if not owned then
					local ok, message = Remotes.PurchaseCar:InvokeServer(id)
					if not ok then
						warn("[Garage] purchase failed:", message)
					end
				elseif not equipped then
					Remotes.EquipCar:InvokeServer(id)
				end
				refresh()
			end)
			order += 1
		end

		create("TextLabel", {
			Size = UDim2.new(1, 0, 0, 24),
			BackgroundTransparency = 1,
			Text = "Armor",
			TextColor3 = Color3.fromRGB(255, 215, 90),
			Font = Enum.Font.GothamBold,
			TextSize = 18,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = order,
		}, list)
		order += 1

		for id, armorDef in ArmorDefinitions do
			local owned = table.find(profile.OwnedArmor, id) ~= nil
			local equipped = profile.EquippedArmor == id
			local label = string.format(
				"%s%s\n$%d - +%d HP, -%d%% dmg",
				armorDef.DisplayName,
				equipped and " (equipped)" or "",
				armorDef.Price,
				armorDef.HealthBonus,
				armorDef.DamageReduction * 100
			)
			buildRow(list, order, label, owned, equipped, armorDef.Price, function()
				if not owned then
					local ok, message = Remotes.PurchaseArmor:InvokeServer(id)
					if not ok then
						warn("[Garage] purchase failed:", message)
					end
				elseif not equipped then
					Remotes.EquipArmor:InvokeServer(id)
				end
				refresh()
			end)
			order += 1
		end
	end

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.G then
			screenGui.Enabled = not screenGui.Enabled
			if screenGui.Enabled then
				refresh()
			end
		end
	end)
end

return GarageUIController
