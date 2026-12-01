-- Checks that respawning on a floor removes the enemies there, so what hatched on it cannot keep killing,
-- and that nothing else does

return function()
	local player = game.players[1]
	local force = player.force
	local floor = player.surface

	local function enemies()
		return floor.count_entities_filtered({ force = "enemy" })
	end

	assert(floor.create_entity({ name = "big-biter", position = { 10, 10 }, force = "enemy" }), "no biter")
	-- What a captive spawner left to rot turns into
	assert(floor.create_entity({ name = "biter-spawner", position = { -10, 10 }, force = "enemy" }), "no spawner")

	-- A surface that is not a floor keeps its enemies
	local other = game.create_surface("not-a-floor")
	other.request_to_generate_chunks({ 0, 0 }, 1)
	other.force_generate_chunk_requests()
	local elsewhere = assert(other.create_entity({ name = "big-biter", position = { 5, 5 }, force = "enemy" }), "no biter")

	local respawned = false
	script.on_event(defines.events.on_player_respawned, function()
		respawned = true
	end)

	local own = floor.create_entity({ name = "steel-chest", position = { 4.5, 4.5 }, force = force })
	local ticks = 0
	return function()
		ticks = ticks + 1

		if ticks == 5 then
			assert(enemies() > 0, "the enemies are gone before anyone respawned")
			player.character.die("enemy")
		elseif ticks == 10 then
			assert(enemies() > 0, "the enemies are gone with the death")
			player.ticks_to_respawn = 1
		elseif respawned then
			assert(player.character, "the player has no character")
			assert(enemies() == 0, enemies() .. " enemies are left on the floor")
			assert(own.valid, "what the player built is gone")
			assert(elsewhere.valid, "enemies off the floor are gone")
			return true
		end
	end
end
