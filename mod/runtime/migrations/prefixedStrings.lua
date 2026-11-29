-- Schema version 2: the strings of the scripts moved into prefixed locale sections,
-- so the keys a game has saved have to follow.

local freeplay = require("runtime.freeplay")
local gui = require("runtime.inputs.gui")

return function()
	freeplay.setIntroMessage()
	-- The captions of an open picker are saved with it
	gui.closeAll()
end
