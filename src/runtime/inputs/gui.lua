-- The gui of an input combinator, which replaces the vanilla one.
-- It only offers the unlocked resources, so no other signal can be picked.

local const = require("shared.constants")
local combinator = require("runtime.inputs.combinator")
local planets = require("shared.planets")
local unlocks = require("runtime.inputs.unlocks")

local M = {}

---@alias InputGui.Action "select" | "clear" | "toggle" | "close"

---@class (exact) InputGui
---@field frame LuaGuiElement
---@field combinator LuaEntity
---@field switch LuaGuiElement
---@field choices LuaGuiElement

---@return {[integer]: InputGui} Keyed by the player index
local function getStorage()
	storage.inputGuis = storage.inputGuis or {}
	return storage.inputGuis
end

---@param action InputGui.Action
---@param fields table?
---@return Tags
local function actionTags(action, fields)
	local tags = fields or {}
	tags[const.gui.actionTag] = action
	return tags
end

---@param element LuaGuiElement
---@return InputGui.Action?
local function getAction(element)
	return element.tags[const.gui.actionTag] --[[@as InputGui.Action?]]
end

---@param entity LuaEntity
---@return LuaConstantCombinatorControlBehavior
local function getBehavior(entity)
	return entity.get_or_create_control_behavior() --[[@as LuaConstantCombinatorControlBehavior]]
end

-- Building

---@param frame LuaGuiElement
local function buildTitlebar(frame)
	local titlebar = frame.add({ type = "flow", direction = "horizontal" })
	titlebar.drag_target = frame

	titlebar.add({
		type = "label",
		style = "frame_title",
		caption = { "f3e-gui.input-title" },
		ignored_by_interaction = true,
	})

	local filler = titlebar.add({
		type = "empty-widget",
		style = "draggable_space_header",
		ignored_by_interaction = true,
	})
	filler.style.height = 24
	filler.style.horizontally_stretchable = true

	titlebar.add({
		type = "sprite-button",
		style = "frame_action_button",
		sprite = "utility/close",
		tooltip = { "gui.close-instruction" },
		tags = actionTags("close"),
	})
end

---@param parent LuaGuiElement
---@param kind InputKind
---@param name string
local function addChoice(parent, kind, name)
	parent.add({
		type = "sprite-button",
		style = "slot_button",
		sprite = kind .. "/" .. name,
		tooltip = prototypes[kind][name].localised_name,
		tags = actionTags("select", { kind = kind, name = name }),
	})
end

---@param parent LuaGuiElement
---@param entity LuaEntity The combinator that the choices are for
---@return LuaGuiElement
local function buildChoices(parent, entity)
	local choices = parent.add({ type = "table", style = "filter_slot_table", column_count = 8 })

	local force = entity.force --[[@as LuaForce]]
	for _, source in ipairs(unlocks.list(force, planets.ofSurface(entity.surface))) do
		addChoice(choices, source.kind, source.name)
	end

	choices.add({
		type = "sprite-button",
		style = "slot_button",
		sprite = "utility/trash",
		tooltip = { "f3e-gui.input-clear" },
		tags = actionTags("clear"),
	})

	return choices
end

-- Updating

---Shows the current state of the combinator in the gui
---@param gui InputGui
local function refresh(gui)
	local behavior = getBehavior(gui.combinator)
	local kind, name = combinator.getSelectedSignal(behavior)

	gui.switch.switch_state = behavior.enabled and "right" or "left"

	for _, button in pairs(gui.choices.children) do
		local tags = button.tags
		button.toggled = getAction(button) == "select" and tags.kind == kind and tags.name == name
	end
end

---Tells the player and logs why the input could not be set
---@param player LuaPlayer
---@param entity LuaEntity
---@param reason string
local function reportNotSet(player, entity, reason)
	log("Input combinator " .. entity.unit_number .. " on " .. entity.surface.name .. " not set: " .. reason)
	player.print({ "f3e-message.input-not-set" })
end

---Puts the resource in the first slot, or clears the resources without a kind
---@param player LuaPlayer
---@param entity LuaEntity
---@param kind InputKind?
---@param name string?
local function setSignal(player, entity, kind, name)
	local behavior = getBehavior(entity)
	local section = behavior.get_section(1) or behavior.add_section()
	if not section then
		reportNotSet(player, entity, "no section could be added")
		return
	end

	if not kind or not name then
		combinator.clearAllowedSignals(section, entity)
		return
	end

	local filter = { value = { type = kind, name = name, quality = "normal" }, min = 1 }
	-- A section holds a signal only once. Setting it again does nothing and returns the slot that has it.
	local other = section.set_slot(1, filter)
	if other then
		section.clear_slot(other)
		other = section.set_slot(1, filter)
	end

	if other then
		reportNotSet(player, entity, name .. " is still in slot " .. other)
		return
	end

	section.active = true
end

-- Opening and closing

---@param player LuaPlayer
---@return LuaEntity? combinator The combinator the closed gui belonged to
M.close = function(player)
	local guis = getStorage()
	local gui = guis[player.index]
	guis[player.index] = nil

	if not gui then
		return nil
	end

	if gui.frame.valid then
		gui.frame.destroy()
	end

	return gui.combinator.valid and gui.combinator or nil
end

---Closes every open input gui
M.closeAll = function()
	for playerIndex in pairs(getStorage()) do
		local player = game.get_player(playerIndex)
		if player then
			M.close(player)
		end
	end
end

---Opens the gui for the combinator in place of the vanilla one
---@param player LuaPlayer
---@param entity LuaEntity
M.open = function(player, entity)
	M.close(player)

	local frame = player.gui.screen.add({
		type = "frame",
		name = const.gui.inputFrame,
		direction = "vertical",
	})
	frame.auto_center = true

	buildTitlebar(frame)

	local content = frame.add({
		type = "frame",
		style = "inside_shallow_frame_with_padding",
		direction = "vertical",
	})

	local switch = content.add({
		type = "switch",
		left_label_caption = { "f3e-gui.input-off" },
		right_label_caption = { "f3e-gui.input-on" },
		tags = actionTags("toggle"),
	})
	switch.style.bottom_margin = 8

	---@type InputGui
	local gui = {
		frame = frame,
		combinator = entity,
		switch = switch,
		choices = buildChoices(content, entity),
	}
	getStorage()[player.index] = gui

	refresh(gui)

	-- Replaces the vanilla gui, and makes E and escape close this one
	player.opened = frame
end

---True if the element is the frame of an input gui
---@param element LuaGuiElement?
---@return boolean
M.isFrame = function(element)
	return element ~= nil and element.valid and element.name == const.gui.inputFrame
end

-- Interaction

---Handles a click or switch in the gui
---@param event EventData.on_gui_click | EventData.on_gui_switch_state_changed
---@return LuaEntity? changed The combinator that was changed
M.onInteraction = function(event)
	local element = event.element
	if not element or not element.valid then
		return nil
	end

	local action = getAction(element)
	if not action then
		return nil
	end

	local player = game.get_player(event.player_index)
	local gui = getStorage()[event.player_index]
	if not player or not gui then
		return nil
	end

	if action == "close" or not gui.combinator.valid then
		return M.close(player)
	end

	if action == "select" then
		setSignal(player, gui.combinator, element.tags.kind --[[@as InputKind]], element.tags.name --[[@as string]])
		return M.close(player)
	end

	if action == "clear" then
		setSignal(player, gui.combinator, nil, nil)
		return M.close(player)
	end

	if action == "toggle" then
		getBehavior(gui.combinator).enabled = element.switch_state == "right"
	end

	refresh(gui)
	return gui.combinator
end

return M
