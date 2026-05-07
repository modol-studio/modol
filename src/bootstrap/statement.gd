extends Node

## Constant variable name of the autosave file.
##
## Used as the default path for saving and loading persistent game state.
const AUTOSAVE_FILE := 'user://autosave.sav'

## Enum representing the defined time phases in the game.
##
## Includes four main periods used for progression and logic branching.
enum TimePhase { DAWN, NOON, DUSK, EVENING }

#region ____World variable distribution cache data___
## Current in-game day progression.
var day: int = 1

## Current time phase of the day.
var time := TimePhase.DAWN

## Current hour in 24-hour format.
var time_hour := 0

## Current minute in the hour.
var time_minute := 0
#endregion

#region ____Progression, action, inventories, and etc____
## Generic flag used for story progression or system state.
var flag: int = -1

## Current available action points for the player.
var action_points: int = 3

## Maximum number of action points.
var max_action_points: int = 3

## Player inventory storage (id -> quantity).
var inventories := {}

## Currently equipped items.
var equipped := []

## Player currency amount.
var currency: int = 0

## Custom persistent data for flexible storage.
var custom_data := {}
#endregion

#region ____Time and action system____
## Checks whether the player has enough currency for a given price.
##
## Parameter:
## - val -> Price value to compare.
##
## Return:
## - true if currency is sufficient, otherwise false.
func check_currency_amount_with_price(val: int) -> bool:
	return currency >= val

## Adds an item to the inventory.
##
## Parameters:
## - id  -> Unique identifier of the item.
## - qty -> Quantity to add.
##
## Logs a warning if the id is empty.
func adding_inventory(id: String, qty: int) -> void:
	# Validate that the item id is provided.
	if id.is_empty():
		Logging.warning('State.adding_inventory', 'parameter id is required')
		return
	# Add the quantity to the existing inventory or create a new entry if it doesn't exist.
	if id in inventories:
		inventories[id] = max(inventories.get(id, 0) + qty, 0)
	else:
		inventories[id] = qty

## Removes an item from the inventory.
##
## Parameters:
## - id  -> Unique identifier of the item.
## - qty -> Quantity to remove.
##
## Logs warnings for invalid id or excessive quantity.
func taking_inventory(id: String, qty: int) -> void:
	# Validate that the item id is provided.
	if id.is_empty():
		Logging.warning('State.adding_inventory', 'parameter id is required')
		return
	# Check if the item id exists in the inventory.
	if id not in inventories:
		Logging.warning('State.taking_inventory', 'parameter id is not found in inventory')
		return
	# Check if the quantity to remove exceeds the current inventory amount.
	if qty > inventories[id]:
		Logging.warning('State.taking_inventory', 'qty for parameter id exceeds the amount, force amount to 0')
		inventories[id] = 0
	else:
		inventories[id] -= qty
	# Remove the item from inventory if quantity drops to zero or below.
	if inventories[id] < 1:
		inventories.erase(id)

## Spends action points.
##
## Parameters:
## - force_all -> If true, consumes all action points at once.
##
## When action points reach zero, advances the time phase.
func spend_action_points(force_all := false) -> void:
	action_points -= 1 if not force_all else max_action_points
	# Advance time phase if action points are depleted.
	if action_points < 1:
		action_points = max_action_points
		advance_time_phase()

## Advances to the next time phase.
##
## Resets action points and increments the day when looping back to DAWN.
func advance_time_phase() -> void:
	flag          = -1
	time          = (time + 1) % TimePhase.size()
	action_points = max_action_points
	# Increment the day if we loop back to DAWN.
	if time == TimePhase.DAWN:
		day += 1

## Advances the time by minutes.
##
## Parameter:
## - val -> Total minutes to advance.
##
## Converts excess minutes into hours.
func advance_time_minutes_phase(val: int) -> void:
	var total := time_minute + val
	var hour := total / 60
	# Update the minute value to the remainder after converting to hours.
	time_minute = total % 60
	# Convert excess minutes to hours and advance time accordingly.
	if hour > 0:
		advance_time_hour_phase(time_hour + hour)

## Advances the time by hours.
##
## Parameter:
## - val -> Total hours to advance.
##
## Rolls over to the next day if exceeding 24 hours.
func advance_time_hour_phase(val: int) -> void:
	time_hour = val
	# Handle hour overflow and increment day if necessary.
	if time_hour >= 24:
		time_hour -= 24
		day += 1

## Returns the current time phase as a string.
##
## Parameter:
## - casual -> If true, returns a more casual naming.
##
## Return:
## - String representation of the current time phase.
func get_time_string(casual := false, n = null) -> String:
	var check = time if n == null else int(n)
	match check:
		TimePhase.DAWN:
			return 'dawn' if not casual else 'morning'
		TimePhase.NOON:
			return 'noon'
		TimePhase.DUSK:
			return 'dusk' if not casual else 'evening'
		TimePhase.EVENING:
			return 'evening' if not casual else 'night'
	return ''
#endregion

func saves() -> Dictionary:
	return {
		'in_game_time': time,
		'in_game_time_hour': time_hour,
		'in_game_time_minutes': time_minute,
		'in_game_day': day,
		'in_game_currency': currency,
		'flag': flag,
		'action_points': action_points,
		'max_action_points': max_action_points,
		'custom_data': custom_data
	}

func read_saves(data: Dictionary) -> Dictionary:
	data['in_game_time']         = get_time_string(false, data.get('in_game_time', null)).to_upper()
	data['in_game_time_hour']    = '%d' % int(data.get('in_game_time_hour', 0))
	data['in_game_time_minutes'] = '%d' % int(data.get('in_game_time_minutes', 0))
	data['in_game_day']          = '%d' % int(data.get('in_game_day', 0))
	data['in_game_currency']     = '%d' % int(data.get('in_game_currency', 0))
	data['action_points']        = '%d' % int(data.get('action_points', 0))
	data['max_action_points']    = '%d' % int(data.get('max_action_points', 0))
	return data

## Called when the node enters the scene tree.
##
## Establishes signal connections and initializes state broadcasting.
func _enter_tree() -> void:
	Transmitter.set_broadcast_idle(Statement, 'time')

## Called when the node exits the scene tree.
##
## Removes signal connections and clears broadcast subscriptions.
func _exit_tree() -> void:
	Transmitter.clear_broadcast(Statement)
