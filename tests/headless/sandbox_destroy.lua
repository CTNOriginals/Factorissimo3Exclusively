-- Script-destroying a factory in a Blueprint Sandboxes lab deletes it (and nested factories); elsewhere it is rebuilt
return function()
	assert(script.active_mods["blueprint-sandboxes"], "blueprint-sandboxes is not active")
	local force = game.forces["player"]

	local function build(surface, position)
		local e = assert(surface.create_entity({ name = "factory-1", position = position, force = force, raise_built = true }),
			"could not build factory-1 on " .. surface.name)
		local f = assert(remote.call("factorissimo", "get_factory_by_entity", e), "factory not registered")
		return e, f
	end

	-- Control: outside a sandbox the building comes back
	local nauvis = assert(game.get_surface("nauvis"), "no nauvis surface")
	nauvis.request_to_generate_chunks({ 40, 40 }, 2)
	nauvis.force_generate_chunk_requests()
	local n = build(nauvis, { 40, 40 })
	n.destroy({ raise_destroy = true })
	assert(nauvis.count_entities_filtered({ name = "factory-1", position = { 40, 40 }, radius = 3 }) == 1, "factory outside sandbox was not rebuilt")

	-- Sandbox: lab surface named like Blueprint Sandboxes does
	local lab = game.create_surface("bpsb-lab-p-test")
	lab.request_to_generate_chunks({ 0, 0 }, 2)
	lab.force_generate_chunk_requests()
	local outer, f = build(lab, { 0, 0 })
	local inside_surface, ix, iy = f.inside_surface, f.inside_x, f.inside_y
	inside_surface.create_entity({ name = "iron-chest", position = { ix - 4, iy - 4 }, force = force })
	local _, nested = build(inside_surface, { ix + 3, iy + 3 })
	local nested_surface, nx, ny = nested.inside_surface, nested.inside_x, nested.inside_y
	nested_surface.create_entity({ name = "iron-chest", position = { nx - 2, ny - 2 }, force = force })

	outer.destroy({ raise_destroy = true })

	assert(lab.count_entities_filtered({ name = "factory-1" }) == 0, "factory in sandbox was rebuilt")
	assert(remote.call("factorissimo", "find_surrounding_factory", inside_surface, { x = ix, y = iy }) == nil, "outer factory still registered")
	assert(remote.call("factorissimo", "find_surrounding_factory", nested_surface, { x = nx, y = ny }) == nil, "nested factory still registered")
	assert(inside_surface.count_entities_filtered({ area = { { ix - 15, iy - 15 }, { ix + 15, iy + 15 } } }) == 0, "outer interior not cleared")
	assert(nested_surface.count_entities_filtered({ area = { { nx - 15, ny - 15 }, { nx + 15, ny + 15 } } }) == 0, "nested interior not cleared")
end
