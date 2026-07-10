export type ArmorDefinition = {
	Id: string,
	Tier: number,
	DisplayName: string,
	Description: string,
	Price: number,
	HealthBonus: number,
	DamageReduction: number, -- 0..1 fraction of incoming damage absorbed
	HullPadding: number, -- studs added to the car's visual hull size per side
}

-- Armor tiers stack health and damage reduction, and also gate which cars are
-- purchasable (see CarDefinitions.RequiredArmorTier) so bigger cars require
-- players to have already invested in survivability.
local ArmorDefinitions: { [string]: ArmorDefinition } = {
	Scrap = {
		Id = "Scrap",
		Tier = 0,
		DisplayName = "Scrap Plating",
		Description = "Whatever was lying around the yard. Better than nothing.",
		Price = 0,
		HealthBonus = 0,
		DamageReduction = 0,
		HullPadding = 0,
	},
	Light = {
		Id = "Light",
		Tier = 1,
		DisplayName = "Light Armor",
		Description = "Sheet steel panels welded over the crumple zones.",
		Price = 800,
		HealthBonus = 60,
		DamageReduction = 0.12,
		HullPadding = 0.3,
	},
	Reinforced = {
		Id = "Reinforced",
		Tier = 2,
		DisplayName = "Reinforced Armor",
		Description = "Box-tube reinforcement bars behind thick plating.",
		Price = 2600,
		HealthBonus = 140,
		DamageReduction = 0.28,
		HullPadding = 0.6,
	},
	Military = {
		Id = "Military",
		Tier = 3,
		DisplayName = "Military Grade",
		Description = "Surplus composite plating. Nearly impossible to crack.",
		Price = 7000,
		HealthBonus = 260,
		DamageReduction = 0.45,
		HullPadding = 1.0,
	},
}

return ArmorDefinitions
