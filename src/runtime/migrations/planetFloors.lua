-- Schema version 3: every planet has its own floor and resources, in place of only the one the scenario starts on.

local config = require("shared.config")
local floor = require("runtime.floor")
local setup = require("runtime.inputs.setup")
local spawn = require("runtime.spawn")
local unlocks = require("runtime.inputs.unlocks")
local gui = require("runtime.inputs.gui")
local inputs = require("runtime.inputs.init")

return function()
	-- An open picker still offers what the old rules allowed
	gui.closeAll()
	floor.buildMissing()
	-- Floors built before the inputs of lightning planets were their own entity
	for name in pairs(config.floor.lightningPlanets) do
		local surface = game.get_surface(name)
		if surface then
			setup.replaceInputs(surface)
		end
	end
	spawn.setAll()
	-- The unlocked inputs are kept per planet from here on
	unlocks.rebuild()
	inputs.rescan()
end
