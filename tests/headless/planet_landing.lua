-- Checks that dropping from a space platform onto a planet that was never visited lands on a floor,
-- and that the platform is left as the game makes it

local helpers = require("tests._helpers")

return function()
	if not script.active_mods["space-age"] then
		log("HEADLESS TEST there are no space platforms without Space Age, nothing to check")
		return
	end

	local player = game.players[1]
	local force = player.force
	helpers.researchWithPrerequisites(game.forces.player.technologies["planet-discovery-vulcanus"])
	force.research_all_technologies()

	local platform = force.create_space_platform({
		name = "test",
		planet = "nauvis",
		starter_pack = "space-platform-starter-pack",
	})
	platform.apply_starter_pack()
	local space = platform.surface
	assert(space.map_gen_settings.width > 1000, "the platform is limited to " .. space.map_gen_settings.width)
	assert(space.count_entities_filtered({ name = "factorissimo3-exclusively-floor-pole" }) == 0, "the platform got a floor")
	assert(space.count_entities_filtered({ name = "constant-combinator" }) == 0, "the platform got input combinators")

	assert(not game.planets.vulcanus.surface, "vulcanus exists before anyone went there")

	local landed = false
	script.on_event(defines.events.on_cargo_pod_finished_descending, function(event)
		landed = landed or event.player_index == player.index
	end)

	local ticks = 0
	return function()
		ticks = ticks + 1

		if ticks == 5 then
			platform.space_location = "vulcanus"
			assert(player.enter_space_platform(platform), "cannot enter the platform")
		elseif ticks == 10 then
			assert(player.land_on_planet(), "cannot leave the platform")
		elseif landed then
			local surface = player.physical_surface
			assert(surface.name == "vulcanus", "landed on " .. surface.name)
			local position = player.physical_position
			local tile = surface.get_tile(position.x, position.y).name
			assert(tile == "factory-floor", "landed on " .. tile .. " at " .. position.x .. "," .. position.y)
			assert(surface.count_entities_filtered({ name = "factorissimo3-exclusively-floor-pole" }) == 1, "no floor")

			for _, name in ipairs({ "rocket-silo", "cargo-landing-pad" }) do
				assert(surface.can_place_entity({ name = name, position = { 0, -15 }, force = force }), "no room for a " .. name)
			end

			return true
		end
	end
end
