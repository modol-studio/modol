extends PersistenceLib
class_name AbstractLib

## AbstractLib class providing base functionality for persistence handling.
##
## Manages persistence node assignment, identifier metadata,
## and runtime state controls such as input, idle, and physics processing.
##
## Designed to be extended by systems that require consistent
## persistence behavior and node-level state management.

## Cached persistence ID value.
var _id := ''

## Sets the persistence ID as metadata on the persistence node.
##
## Parameter:
## - value -> The ID string to assign.
func set_id(value: String) -> void:
	var persist = validate_persistence('AbstractLib.set_id')
	# filter the instance persistence
	if persist == null: return
	# filter the persistence meta contents
	var prev = persist.get_meta('id', null) if persist.has_meta('id') else null
	# only unmatched id will be replaced
	if prev != value:
		# set logging information
		Logging.warning(
			'AbstractLib.set_id',
			Throw.WARNING_OLD_VALUE.format({'old': prev, 'new': value})
		)
		persist.set_meta('id', value)
	# set the variable contents
	_id = value

## Retrieves the persistence ID value.
##
## Return:
## - String ID assigned to the persistence node.
func get_id() -> String:
	return _id

## Finds and returns a persistence node by its ID.
##
## Parameter:
## - filter -> The ID value to search for.
##
## Return:
## - Node if found, otherwise null.
func get_persistence_by_id(filter: String) -> Node:
	var persist = validate_persistence('AbstractLib.get_persistence_by_id')
	# filter the instance persistence
	if persist == null: return
	# await the persistence ready
	await ensure_persistence_ready()
	# iterate all the group persistence 
	for n in persist.get_tree().get_nodes_in_group(GROUPNAME):
		if n.has_method('is_driver_valid') and n.is_driver_valid():
			if n.driver.get_id() == filter:
				return n
	return null

## Cached input processing status.
var _input_status := true

## Enables or disables input processing on the persistence node.
##
## Parameter:
## - status -> Boolean value to enable or disable input handling.
func set_input_status(status: bool) -> void:
	var persist = validate_persistence('AbstractLib.set_input_status')
	# filter the instance persistence
	if persist == null: return
	# set the cache variable of the input status
	_input_status = status
	# update all the relevant process
	persist.set_process_input(_input_status)
	persist.set_process_unhandled_input(_input_status)
	persist.set_process_unhandled_key_input(_input_status)

## Retrieves the current input processing status.
##
## Return:
## - Boolean indicating whether input is enabled.
func get_input_status() -> bool:
	return _input_status

## Cached idle (process) status.
var _idle_status := true

## Enables or disables idle (frame) processing.
##
## Parameter:
## - status -> Boolean value to enable or disable idle processing.
func set_idle_status(status: bool) -> void:
	var persist = validate_persistence('AbstractLib.set_idle_status')
	# filter the instance persistence
	if persist == null: return
	# set the cache variable of the process frame idle status
	_idle_status = status
	# update all the relevant process
	persist.set_process(_idle_status)

## Retrieves the current idle processing status.
##
## Return:
## - Boolean indicating whether idle processing is enabled.
func get_idle_status() -> bool:
	return _idle_status

## Cached physics processing status.
var _physics_status := true

## Enables or disables physics processing.
##
## Parameter:
## - status -> Boolean value to enable or disable physics processing.
func set_physics_status(status: bool) -> void:
	var persist = validate_persistence('AbstractLib.set_physics_status')
	# filter the instance persistence
	if persist == null: return
	# set the cache variable of the process frame physics status
	_physics_status = status
	# update all the relevant process
	persist.set_physics_process(_physics_status)
	persist.set_physics_process_internal(_physics_status)

## Retrieves the current physics processing status.
##
## Return:
## - Boolean indicating whether physics processing is enabled.
func get_physics_status() -> bool:
	return _physics_status
