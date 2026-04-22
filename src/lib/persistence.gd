class_name PersistenceLib

## PersistenceLib class containing standardized error and warning messages.
##
## Provides reusable constant messages for validation, debugging,
## and logging across the framework to maintain consistency.

## Default group name used to register persistence nodes.
const GROUPNAME := 'persistence'

## Cached persistence node reference.
var _persistence: Node

## Assigns the persistence node and ensures it belongs to the persistence group.
##
## Parameter:
## - node -> The Node to be used as persistence.
func set_persistence(node) -> void:
	# filter the instance persistence
	if not is_instance_valid(node):
		Logging.error(
			'AbstractLib.set_id',
			Throw.ERROR_INSTANCE_INVALID.format({'n': 'node', 'type': 'Node'})
		)
		return
	# set the cache variable persistence
	_persistence = node
	# filter the groupname of the persistence node
	if not _persistence.is_in_group(GROUPNAME):
		_persistence.add_to_group(GROUPNAME)

## Retrieves the current persistence node.
##
## Return:
## - Node instance used for persistence.
func get_persistence() -> Node:
	return _persistence

## Validate the current persistence node.
##
## Parameter:
## - Context logging information
##
## Return:
## - Persistence node or null
func validate_persistence(ctx: String) -> Node:
	if not is_instance_valid(_persistence):
		Logging.error(
			ctx,
			Throw.ERROR_INSTANCE_INVALID.format({'n': 'persist', 'type': 'Node'})
		)
		return null
	return _persistence

## Validate the current persistence node properties.
##
## Parameter:
## - Context logging information
## - Property name string
##
## Return:
## - Persistence node or null
func validate_persistence_property(ctx: String, prop: String, type: String) -> Node:
	var property = _persistence.get(prop)
	# validate the instance and ensure the property
	if not is_instance_valid(property):
		Logging.error(
			ctx,
			Throw.ERROR_INSTANCE_INVALID.format({'n': 'persist.%s' % prop, 'type': type})
		)
		return null
	return property

## Safe connection
## TODO: write documentation
func safe_connect(signal_name: String, callable: Callable):
	var persist = validate_persistence('AbstractLib.set_id')
	# filter the instance persistence
	if persist == null: return
	# check the signal name for safer use
	if not persist.has_signal(signal_name):
		Logging.error(
			'PersistenceLib.safe_connect',
			Throw.ERROR_SIGNAL_NOT_EXISTS.format({'n': signal_name, 'node': 'persistence'})
		)
	# check if connection signal and callable is established
	if not persist.is_connected(signal_name, callable):
		persist.connect(signal_name, callable)

## Safe connection
## TODO: write documentation
func safe_disconnect(signal_name, callable: Callable):
	var persist = validate_persistence('AbstractLib.set_id')
	# filter the instance persistence
	if persist == null: return
	# check the signal name for safer use
	if not persist.has_signal(signal_name):
		Logging.error(
			'PersistenceLib.safe_connect',
			Throw.ERROR_SIGNAL_NOT_EXISTS.format({'n': signal_name, 'node': 'persistence'})
		)
	# check if connection signal and callable is established
	if persist.is_connected(signal_name, callable):
		persist.disconnect(signal_name, callable)

## Acquire the persistence readiness state
func ensure_persistence_ready():
	if is_instance_valid(_persistence) and not _persistence.is_inside_tree():
		await _persistence.ready
