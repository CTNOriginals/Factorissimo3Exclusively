-- Checks that the eggs only enemies give are fed in once the technology that first uses them is researched,
-- and that the research that takes capturing a nest follows without one

local helpers = require("tests._helpers")

local function offers(player, planet, input)
	for _, choice in ipairs(helpers.pick(player, helpers.visit(player, planet))) do
		if choice == input then
			return true
		end
	end
	return false
end

return function()
	if not script.active_mods["space-age"] then
		log("HEADLESS TEST there are no eggs without Space Age, nothing to check")
		return
	end

	local player = game.players[1]
	player.character_reach_distance_bonus = 1000
	local technologies = player.force.technologies

	assert(not offers(player, "nauvis", "item/biter-egg"), "biter eggs are offered at the start")

	helpers.researchWithPrerequisites(technologies["planet-discovery-gleba"])
	game.planets["gleba"].create_surface()
	assert(not offers(player, "gleba", "item/pentapod-egg"), "pentapod eggs are offered before the biochamber")

	helpers.researchWithPrerequisites(technologies["biochamber"])
	assert(offers(player, "gleba", "item/pentapod-egg"), "no pentapod eggs with the biochamber")
	assert(not offers(player, "nauvis", "item/pentapod-egg"), "pentapod eggs are offered on nauvis")

	assert(not technologies["biter-egg-handling"].researched, "biter egg handling is researched early")
	helpers.researchWithPrerequisites(technologies["captivity"])
	assert(technologies["biter-egg-handling"].researched, "biter egg handling does not follow captivity")
	assert(offers(player, "nauvis", "item/biter-egg"), "no biter eggs after captivity")
	assert(not offers(player, "gleba", "item/biter-egg"), "biter eggs are offered on gleba")
end
