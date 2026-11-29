-- The scenario script. A saved game only keeps the scenario's control.lua, which runs this file from the mod,
-- so the require paths here are the mod's and updating the mod updates every game.
-- Saved games require this file by its path, so it has to stay at the root of the mod under this name.

local handler = require("event_handler")

-- Freeplay provides the starting items, the intro message and the rocket launch victory
require("__base__/script/freeplay/control.lua")

-- First, so the other scripts get an up to date game
handler.add_lib(require("runtime.migrations.init"))
handler.add_lib(require("runtime.freeplay"))
handler.add_lib(require("runtime.floor"))
handler.add_lib(require("runtime.spawn"))
handler.add_lib(require("runtime.surfaces"))
-- Before the inputs, which need the unlocked resources
handler.add_lib(require("runtime.inputs.unlocks"))
handler.add_lib(require("runtime.inputs.init"))

-- Commands for building the scenario map
require("runtime.editor")
