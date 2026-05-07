extends AbstractLib
class_name PointAndClickLib

## PointAndClickLib class providing point-and-click interaction management.
##
## Handles signal connections, clickable area registration,
## background switching, and interaction control based on Statement.
##
## Designed to work with PointAndClick nodes and provide a
## structured and extendable interaction system.

## Overrides the persistence setter.
##
## Parameter:
## - node -> PointAndClick node instance.
func set_persistence(node: PointAndClick) -> void:
	super(node)

## Overrides the persistence getter.
##
## Return:
## - PointAndClick instance.
func get_persistence() -> PointAndClick:
	return super()

## Connects point-and-click related signals to provided callables.
##
## Parameters:
## - on_input_enable    -> Callable triggered when input is enabled.
## - on_idle_enable     -> Callable triggered when idle processing is enabled.
## - on_physics_enable  -> Callable triggered when physics processing is enabled.
## - on_input_disable   -> Callable triggered when input is disabled.
## - on_idle_disable    -> Callable triggered when idle processing is disabled.
## - on_physics_disable -> Callable triggered when physics processing is disabled.
## - toggle             -> Callable triggered when toggle signal is emitted.
func set_signal_connection(
	on_input_enable: Callable,
	on_idle_enable: Callable,
	on_physics_enable: Callable,
	on_input_disable: Callable,
	on_idle_disable: Callable,
	on_physics_disable: Callable,
	toggle: Callable
) -> void:
	safe_connect('enable' , on_input_enable)
	safe_connect('enable' , on_idle_enable)
	safe_connect('enable' , on_physics_enable)
	safe_connect('disable', on_input_disable)
	safe_connect('disable', on_idle_disable)
	safe_connect('disable', on_physics_disable)
	safe_connect('toggle' , toggle)

## Disconnects point-and-click related signals from provided callables.
##
## Parameters:
## - on_input_enable    -> Callable triggered when input is enabled.
## - on_idle_enable     -> Callable triggered when idle processing is enabled.
## - on_physics_enable  -> Callable triggered when physics processing is enabled.
## - on_input_disable   -> Callable triggered when input is disabled.
## - on_idle_disable    -> Callable triggered when idle processing is disabled.
## - on_physics_disable -> Callable triggered when physics processing is disabled.
## - toggle             -> Callable triggered when toggle signal is emitted.
func set_signal_disconnection(
	on_input_enable: Callable,
	on_idle_enable: Callable,
	on_physics_enable: Callable,
	on_input_disable: Callable,
	on_idle_disable: Callable,
	on_physics_disable: Callable,
	toggle: Callable
) -> void:
	safe_disconnect('enable' , on_input_enable)
	safe_disconnect('enable' , on_idle_enable)
	safe_disconnect('enable' , on_physics_enable)
	safe_disconnect('disable', on_input_disable)
	safe_disconnect('disable', on_idle_disable)
	safe_disconnect('disable', on_physics_disable)
	safe_disconnect('toggle' , toggle)

## Cached list of clickable Area2D nodes.
var _click_areas: Array[Area2D]

## Evaluates and registers clickable areas from a configuration list.
##
## Each item in the list must contain:
## - 'node'     -> NodePath to Area2D
## - 'function' -> Method name to call on target
##
## Parameters:
## - target -> Object that will receive method calls.
## - lists  -> Array of dictionaries defining clickable areas.
func eval_click_areas(target: Node, lists: Array[Dictionary]) -> void:
	var persist = validate_persistence('PointAndClickLib.eval_click_areas')
	# halt when persistence is null
	if persist == null: return
	
	# reset cached click areas
	_click_areas.clear()
	
	# iterate through configuration list
	for i in lists:
		# validate required keys and values
		if 'node' in i and 'function' in i and i['node'] != null and not i['function'].is_empty():
			var node: Area2D = persist.get_node_or_null(i['node'])
			
			# ensure node is valid
			if is_instance_valid(node):
				# skip if already registered
				if node in _click_areas:
					continue
				# connect input event to callable
				var func_name = i['function']
				node.input_event.connect(
					func (v: Node, e: InputEvent, s: int):
						# validate mouse click and input status
						if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and get_input_status():
							# validate target and method existence
							if is_instance_valid(target) and target.has_method(func_name):
								target.call(func_name)
				)
				
				_click_areas.append(node)

## Retrieves all registered clickable areas.
##
## Return:
## - Array of Area2D nodes.
func get_click_areas() -> Array[Area2D]:
	return _click_areas

## Sets the background texture of the persistence node.
##
## Parameter:
## - texture -> Texture2D to apply.
func set_background(texture: Texture2D) -> void:
	var persist = validate_persistence('PointAndClickLib.set_background')
	# halt when persistence is null
	if persist == null: return
	
	# validate texture instance
	if not is_instance_valid(texture):
		Logging.error(
			'PointAndClickLib.set_background',
			Throw.ERROR_INSTANCE_INVALID.format({'n': 'texture', 'type': 'Texture2D'})
		)
		return
	
	# assign texture to persistence
	persist.texture = texture

## Enables or disables a clickable Area2D node.
##
## Parameters:
## - node   -> Target Area2D node.
## - status -> True to enable, false to disable.
func set_clickables_status(node: Area2D, status: bool) -> void:
	# validate node instance
	if not is_instance_valid(node):
		Logging.error(
			'PointAndClickLib.set_clickables_disabled',
			Throw.ERROR_INSTANCE_INVALID.format({'n': 'node', 'type': 'Area2D'})
		)
		return
	
	# update collision shapes
	for n in node.get_children():
		if n is CollisionShape2D or n is CollisionPolygon2D:
			n.disabled = not status
	
	# update visibility
	node.visible = status

## Sets the background based on the current time Statement.
##
## Parameter:
## - time -> Statement.TimePhase enum value.
func set_background_by_time(time: Statement.TimePhase) -> void:
	var persist = validate_persistence('PointAndClickLib.set_background_by_time')
	# halt when persistence is null
	if persist == null: return
	
	# ensure time-based background is enabled
	if persist.time_property:
		match time:
			Statement.TimePhase.DAWN:
				set_background(persist.background_dawn)
			Statement.TimePhase.NOON:
				set_background(persist.background_noon)
			Statement.TimePhase.DUSK:
				set_background(persist.background_dusk)
			Statement.TimePhase.EVENING:
				set_background(persist.background_evening)

## Enables or disables clickable areas based on the current time Statement.
##
## Parameter:
## - time -> Statement.TimePhase enum value.
func set_clickables_by_time(time: Statement.TimePhase) -> void:
	var lists   = get_click_areas()
	var persist = validate_persistence('PointAndClickLib.set_clickables_by_time')
	# halt when persistence is null
	if persist == null: return
	
	# ensure time-based clickables are enabled
	if persist.time_property:
		# disable all clickables first
		for n in lists:
			if n is Area2D:
				set_clickables_status(n, false)
		
		# select appropriate list based on time
		match time:
			Statement.TimePhase.DAWN:
				lists = persist.area_clickables_dawn
			Statement.TimePhase.NOON:
				lists = persist.area_clickables_noon
			Statement.TimePhase.DUSK:
				lists = persist.area_clickables_dusk
			Statement.TimePhase.EVENING:
				lists = persist.area_clickables_evening
		
		# enable selected clickables
		for n in lists:
			if n is Area2D:
				set_clickables_status(n, true)
