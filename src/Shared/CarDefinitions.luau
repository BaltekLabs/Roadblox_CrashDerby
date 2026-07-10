export type CarDefinition = {
	Id: string,
	DisplayName: string,
	Description: string,
	Price: number,
	RequiredArmorTier: number, -- minimum owned armor tier before this car appears purchasable
	BaseHealth: number,
	Speed: number,
	Acceleration: number,
	TurnSpeed: number,
	Mass: number,
	Size: Vector3,
	Color: Color3,
}

-- Car roster runs from a cheap, nimble starter car up to a slow, nearly
-- indestructible monster truck. Armor tiers gate the bigger cars so players
-- have to invest in survivability before they can afford to be reckless.
local CarDefinitions: { [string]: CarDefinition } = {
	Compact = {
		Id = "Compact",
		DisplayName = "Compact Wreck",
		Description = "Cheap, nimble, and the first thing you'll total. Everyone starts here.",
		Price = 0,
		RequiredArmorTier = 0,
		BaseHealth = 100,
		Speed = 55,
		Acceleration = 45,
		TurnSpeed = 3.2,
		Mass = 900,
		Size = Vector3.new(6, 3, 10),
		Color = Color3.fromRGB(200, 60, 60),
	},
	Sedan = {
		Id = "Sedan",
		DisplayName = "Steel Sedan",
		Description = "Heavier chassis with more room for armor plating.",
		Price = 1500,
		RequiredArmorTier = 1,
		BaseHealth = 150,
		Speed = 50,
		Acceleration = 38,
		TurnSpeed = 2.7,
		Mass = 1300,
		Size = Vector3.new(7, 3.4, 12),
		Color = Color3.fromRGB(70, 90, 160),
	},
	Muscle = {
		Id = "Muscle",
		DisplayName = "Muscle Wagon",
		Description = "Big engine, big hits. Trades handling for raw power.",
		Price = 4000,
		RequiredArmorTier = 2,
		BaseHealth = 220,
		Speed = 62,
		Acceleration = 50,
		TurnSpeed = 2.3,
		Mass = 1700,
		Size = Vector3.new(7.5, 3.8, 13),
		Color = Color3.fromRGB(40, 40, 40),
	},
	MonsterTruck = {
		Id = "MonsterTruck",
		DisplayName = "Monster Crusher",
		Description = "Massive frame, brutal ramming force. The last car standing.",
		Price = 9000,
		RequiredArmorTier = 3,
		BaseHealth = 320,
		Speed = 45,
		Acceleration = 35,
		TurnSpeed = 1.8,
		Mass = 2600,
		Size = Vector3.new(9, 6, 14),
		Color = Color3.fromRGB(120, 160, 40),
	},
}

return CarDefinitions
