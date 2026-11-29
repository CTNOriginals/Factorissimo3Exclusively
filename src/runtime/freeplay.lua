-- Adjusts the freeplay script this scenario is built on.

---@return boolean
local function hasFreeplay()
	return remote.interfaces["freeplay"] ~= nil
end

---Freeplay saves the message it is given, so a game keeps the key until this is called again
local function setIntroMessage()
	if hasFreeplay() then
		remote.call("freeplay", "set_custom_intro_message", { "f3e-message.intro" })
	end
end

local function onInit()
	if not hasFreeplay() then
		return
	end

	-- The crash site and its intro cutscene would be placed outside the factory
	remote.call("freeplay", "set_disable_crashsite", true)
	setIntroMessage()
end

return {
	on_init = onInit,
	setIntroMessage = setIntroMessage,
}
