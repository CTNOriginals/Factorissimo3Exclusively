-- Schema version 1: the inputs are worked out from the game and unlock with what harvests them,
-- in place of a fixed list with storage goals for oil and uranium processing.

local unlocks = require("runtime.inputs.unlocks")
local gui = require("runtime.inputs.gui")
local inputs = require("runtime.inputs.init")

---Clears the goal window where the storage goals filled it, and forgets the goals
local function removeStorageGoals()
	for forceIndex, state in pairs(storage.researchGoals or {}) do
		local force = game.forces[forceIndex]
		if force and state.shown then
			for _, player in pairs(force.players) do
				player.set_goal_description("", true)
			end
		end
	end

	storage.researchGoals = nil
end

return function()
	removeStorageGoals()
	-- An open picker still offers what the old rules allowed
	gui.closeAll()
	-- Also researches the technologies that ask for mining an unlocked resource
	unlocks.rebuild()
	-- Clears what is not unlocked from the combinators and keeps the rest
	inputs.rescan()
end
