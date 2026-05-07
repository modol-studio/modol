@tool
extends Node

#region ____Delay Sections____
## Creates a timer that emits a timeout signal after a specified duration.
##
## Parameters:
## - value -> Time in seconds before the timer times out.
##
## Return:
## - SceneTreeTimer instance.
func delay(value: float) -> SceneTreeTimer:
	if is_inside_tree():
		return get_tree().create_timer(value)
	return null

## Creates a timer with a randomized delay within a specified range.
##
## Parameters:
## - min_value -> Minimum delay time in seconds.
## - max_value -> Maximum delay time in seconds.
##
## Return:
## - SceneTreeTimer instance.
func delay_range(min_value: float, max_value: float) -> SceneTreeTimer:
	if is_inside_tree():
		return delay(randf_range(min_value, max_value))
	return null
#endregion


#region ____Subscription-Broadcast____
## Cache collection for physics-based property broadcasting.
var _collection_physics: Dictionary
## Cache collection for idle-based property broadcasting.
var _collection_idle: Dictionary

## Creates a default subscription structure for a given target and property.
##
## Parameters:
## - target -> Object that owns the property.
## - prop   -> Property name to observe.
##
## Return:
## - Dictionary containing initial value and callback list.
func _default(target: Object, prop: String) -> Dictionary:
	return {
		prop: {
			'value': target.get(prop),
			'callback': []
		}
	}

## Internal loopback mechanism to detect property changes and trigger callbacks.
##
## Iterates through registered targets and properties:
## - Compares current and previous values.
## - Executes callbacks when a change is detected.
## - Updates cached value after processing.
##
## Parameter:
## - d -> Dictionary collection of tracked targets and properties.
##
## Return:
## - Updated dictionary with synchronized values.
func _loopback(d: Dictionary) -> Dictionary:
	for n in d.keys():
		if not is_instance_valid(n):
			d.erase(n)
			continue
		# Access the property collection for the current target.
		var _node = d[n]
		# Iterate through each property being tracked for the target.
		for p in _node:
			var _current = n.get(p)
			var _prevs   = _node[p].value
			# trigger callbacks if value has changed
			if _current != _prevs:
				if 'callback' in _node[p]:
					for c: Callable in _node[p].callback:
						if c.is_valid():
							c.call(_current)
				d[n][p].value = _current
	return d

## Registers a property for idle-based broadcasting.
##
## Parameters:
## - target -> Object that owns the property.
## - prop   -> Property name to observe.
func set_broadcast_idle(target: Object, prop: String) -> void:
	# merge with existing subscription if already registered
	if target in _collection_idle and !_collection_idle[target].is_empty():
		_collection_idle[target].merge(_default(target, prop))
		return
	_collection_idle[target] = _default(target, prop)

## Registers a property for physics-based broadcasting.
##
## Parameters:
## - target -> Object that owns the property.
## - prop   -> Property name to observe.
func set_broadcast_physics(target: Object, prop: String) -> void:
	# merge with existing subscription if already registered
	if target in _collection_physics and !_collection_physics[target].is_empty():
		_collection_physics[target].merge(_default(target, prop))
		return
	_collection_physics[target] = _default(target, prop)

## Called every frame to process idle-based subscriptions.
##
## Parameter:
## - _d -> Delta time (unused).
func _process(_d: float) -> void:
	if _collection_idle.is_empty():
		return
	_collection_idle = _loopback(_collection_idle)

## Called every physics frame to process physics-based subscriptions.
##
## Parameter:
## - _d -> Delta time (unused).
func _physics_process(_d: float) -> void:
	if _collection_physics.is_empty():
		return
	_collection_physics = _loopback(_collection_physics)

## Subscribes a callback to a physics-based property change.
##
## Parameters:
## - target -> Object that owns the property.
## - prop   -> Property name to observe.
## - method -> Callable executed when the property changes.
func subscribe_physics(target: Object, prop: String, method: Callable) -> void:
	if target not in _collection_physics:
		set_broadcast_physics(target, prop)
	# merge with existing subscription if already registered
	if prop not in _collection_physics[target]:
		_collection_physics[target].merge(_default(target, prop))
	# append method to callback list if not already present
	if method not in _collection_physics[target][prop].callback:
		_collection_physics[target][prop].callback.append(method)

## Subscribes a callback to an idle-based property change.
##
## Parameters:
## - target -> Object that owns the property.
## - prop   -> Property name to observe.
## - method -> Callable executed when the property changes.
func subscribe_idle(target: Object, prop: String, method: Callable) -> void:
	if target not in _collection_idle:
		set_broadcast_idle(target, prop)
	# merge with existing subscription if already registered
	if prop not in _collection_idle[target]:
		_collection_idle[target].merge(_default(target, prop))
	# append method to callback list if not already present
	if method not in _collection_idle[target][prop].callback:
		_collection_idle[target][prop].callback.append(method)

## Clears all broadcast subscriptions for a given target.
##
## Parameter:
## - target -> Object to remove from broadcast collections.
func clear_broadcast(target: Object) -> void:
	_collection_idle.erase(target)
	_collection_physics.erase(target)
#endregion
