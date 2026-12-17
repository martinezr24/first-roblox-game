local definitions = {
	Solo = { displayName = "Solo Studio", teamCount = 1, playersPerTeam = 1, enabled = true },
	ClassicDuo = { displayName = "Classic Duo", teamCount = 1, playersPerTeam = 2, enabled = true, matchmaking = true },
	MosaicBattle = { displayName = "Mosaic Battle", teamCount = 2, playersPerTeam = 2, enabled = true, matchmaking = true },
	CoopTrio = { displayName = "Co-op Trio", teamCount = 1, playersPerTeam = 3 },
	CoopQuartet = { displayName = "Co-op Quartet", teamCount = 1, playersPerTeam = 4 },
}
local enabled, matchmaking = {}, {}
for id, definition in pairs(definitions) do
	definition.requiredPlayers = definition.teamCount * definition.playersPerTeam
	definition.colorRule = definition.colorRule or "Shared"
	table.freeze(definition)
	if definition.enabled then
		enabled[id] = definition
		if definition.matchmaking then matchmaking[id] = definition end
	end
end
return table.freeze({ definitions = table.freeze(definitions), enabled = table.freeze(enabled), matchmaking = table.freeze(matchmaking) })
