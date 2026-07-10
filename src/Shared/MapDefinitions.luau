export type MapDefinition = {
	Id: string,
	DisplayName: string,
	Description: string,
}

-- Metadata only. Each map's actual geometry is built procedurally at round
-- start by ServerScriptService.Server.MapService (keyed by Id) and torn down
-- when the round ends, so only one arena's worth of parts ever exists at a time.
local MapDefinitions: { MapDefinition } = {
	{
		Id = "ScrapyardCircuit",
		DisplayName = "Scrapyard Circuit",
		Description = "An open scrapyard ring littered with car-crushing obstacles.",
	},
	{
		Id = "FrozenLake",
		DisplayName = "Frozen Lake",
		Description = "A slick ice arena where momentum matters more than horsepower.",
	},
	{
		Id = "WarehousePit",
		DisplayName = "Warehouse Pit",
		Description = "A cramped indoor pit surrounded by stacked crates and pillars.",
	},
}

return MapDefinitions
