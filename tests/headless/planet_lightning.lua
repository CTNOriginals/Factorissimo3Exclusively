-- Checks that lightning leaves the inputs and the floor pole on Fulgora alone.
-- Nothing on the floor can be damaged, so it is tried on destructible copies filling the floor,
-- between constant combinators that lightning does hit.

local names = {
	proof = "factorissimo3-exclusively-lightning-proof-input",
	pole = "factorissimo3-exclusively-floor-pole",
	vanilla = "constant-combinator",
}

return function()
	if not script.active_mods["space-age"] then
		log("HEADLESS TEST there is no lightning without Space Age, nothing to check")
		return
	end

	local surface = game.planets["fulgora"].create_surface()
	assert(surface.count_entities_filtered({ name = names.proof }) > 0, "no lightning proof inputs on fulgora")
	assert(surface.count_entities_filtered({ name = names.vanilla }) == 0, "fulgora has inputs that lightning hits")

	-- Midnight, when lightning strikes
	surface.daytime = 0.5
	surface.freeze_daytime = true

	---@type {[string]: LuaEntity[]}
	local placed = { [names.proof] = {}, [names.vanilla] = {}, [names.pole] = {} }
	for x = -24, 23 do
		for y = -24, 23 do
			local name = (x + y) % 2 == 0 and names.proof or names.vanilla
			-- A few poles among them
			if x % 8 == 0 and y % 8 == 0 then
				name = names.pole
			end
			local entity = surface.create_entity({ name = name, position = { x + 0.5, y + 0.5 }, force = "player" })
			table.insert(placed[name], entity)
		end
	end

	local function hit(name)
		local count = 0
		for _, entity in ipairs(placed[name]) do
			if not entity.valid or entity.health < entity.max_health then
				count = count + 1
			end
		end
		return count
	end

	local ticks = 0
	return function()
		ticks = ticks + 1
		if ticks < 2900 then
			return false
		end

		local vanilla, proof, pole = hit(names.vanilla), hit(names.proof), hit(names.pole)
		log("HEADLESS TEST lightning hit " .. vanilla .. " constant combinators, " .. proof .. " inputs, " .. pole .. " poles")
		assert(vanilla > 0, "no lightning struck, so nothing was tried")
		assert(proof == 0, "lightning hit " .. proof .. " inputs")
		assert(pole == 0, "lightning hit " .. pole .. " floor poles")
		return true
	end
end
