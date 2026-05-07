extends Node2D
class_name PointAndClickScreen

@export_group('Point And Click', 'point_and_click_')
## Identifier of the currently active PointAndClick node.
##
## When set, it will trigger the driver to activate the corresponding node.
@export var point_and_click_active_id: String:
	set(n):
		if n.is_empty():
			return
		point_and_click_active_id = n
		call_deferred('_update_active_point_and_click_by_id', point_and_click_active_id)

## Collection of PointAndClick nodes managed by this ActionClick instance.
@export var point_and_click_nodes: Array[PointAndClick]

var _prev_point_and_click: PointAndClick
var _active_point_and_click: PointAndClick

func _ready() -> void:
	Transmitter.subscribe_idle(Statement, 'time', _update_time_point_and_clicks)

func get_active_point_and_click() -> PointAndClick:
	return _active_point_and_click

func go_back() -> void:
	if not is_instance_valid(_prev_point_and_click):
		return
	# set the current active id with previous active point and click
	point_and_click_active_id = _prev_point_and_click.id

func _update_active_point_and_click_by_id(id: String) -> void:
	if id.is_empty():
		Logging.error(
			'PointAndClickScreen.point_and_click_nodes',
			Throw.ERROR_VALUE_IS_EMPTY.format({'n': 'id'})
		)
		return
	 
	if point_and_click_nodes.is_empty():
		Logging.error(
			'PointAndClickScreen.point_and_click_nodes',
			Throw.ERROR_VALUE_IS_EMPTY.format({'n': 'point_and_click_nodes'})
		)
		return
	
	for n in point_and_click_nodes:
		if is_instance_valid(n) and n is PointAndClick:
			# get the targeted point and click, show and skip
			if n.id == id:
				# save the old point and click to the previous cache
				if is_instance_valid(_active_point_and_click):
					_prev_point_and_click = _active_point_and_click
				# set the new point and click
				_active_point_and_click = n
				_active_point_and_click.show()
				continue
			# hide all visible point and click
			if n.visible:
				n.hide()

## Updates the time state for all managed PointAndClick nodes.
##
## Parameters:
## - value -> Current time state.
##
## Also refreshes the active node to apply visual/state updates.
func _update_time_point_and_clicks(value: Statement.TimePhase) -> void:
	for n in point_and_click_nodes:
		if is_instance_valid(n) and n is PointAndClick:
			n.time_now = value
	# refresh active node visibility to apply updates
	var active_node = _active_point_and_click
	active_node.hide()
	# give it a slight pause before shown it
	await Transmitter.delay(.01).timeout
	active_node.show()
	
