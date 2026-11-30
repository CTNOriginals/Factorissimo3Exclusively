-- Checks that a new game starts on a built factory floor
return function()
	local surface = assert(game.get_surface("nauvis"), "no nauvis surface")
	local player = assert(game.players[1], "no player in the test game")
	assert(player.surface == surface, "player is on " .. player.surface.name)

	local tile = surface.get_tile(player.position.x, player.position.y).name
	assert(tile == "factory-floor", "player stands on " .. tile)

	local poles = surface.count_entities_filtered({ name = "factorissimo3-exclusively-floor-pole" })
	assert(poles == 1, "expected 1 floor pole, found " .. poles)
end
