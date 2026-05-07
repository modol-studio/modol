@tool
@icon('res://addons/modool-framework/src/icons/point_and_clicks.png')
extends Sprite2D
class_name PointAndClick

## PointAndClick node class providing visual and interaction logic
## for point-and-click systems.
##
## Handles clickable area configuration, background switching,
## time-based behavior, and integrates with PointAndClickLib
## through the internal Driver class.
##
## Designed to be used as a Sprite2D node with configurable
## clickable regions and dynamic properties in the editor.

#region ____constants____
## Prefix used for dynamically generated clickable properties.
const CLICKABLES_PREFIX := 'clickables'

## Template definitions for dynamically generated clickable properties.
##
## Each entry defines:
## - prefix      -> Property prefix name.
## - name        -> Property field name.
## - type        -> Property data type.
## - hint_type   -> (Optional) Editor hint type.
## - hint_string -> (Optional) Editor hint constraint.
const CLICKABLES_PROPERTIES := [
	{
		'prefix' : CLICKABLES_PREFIX,
		'name'   : 'function',
		'type'   : TYPE_STRING,
	},
	{
		'prefix'     : CLICKABLES_PREFIX,
		'name'       : 'node',
		'type'       : TYPE_NODE_PATH,
		'hint_type'  : PROPERTY_HINT_NODE_PATH_VALID_TYPES,
		'hint_string': 'Area2D'
	}
]
#endregion

#region ____signals____
## Emitted to enable the overall point-and-click system.
signal enable

## Emitted to disable the overall point-and-click system.
signal disable

## Emitted to toggle the system Statement.
##
## Parameter:
## - status -> True to enable, false to disable.
signal toggle(status: bool)
#endregion

## Identifier used for persistence or referencing.
@export var id: String

## Target node that receives callable interactions.
@export var target: Node

## Duration of fade-in animation.
@export_range(.1, 2) var fade_duration := .25

## Number of clickable areas to generate in the editor.
@export_range(0, 50) var area_counts := 0:
	set(n):
		area_counts = n
		_clickables = Properties.array_adapter(_clickables, area_counts, _factory_object_dictionary)
		notify_property_list_changed()

@export var is_paused := false

## Time-related configuration group.
@export_group('Time', 'time_')

## Current time Statement.
@export var time_now: Statement.TimePhase

## Enables time-based behavior.
@export var time_property: bool

## Subgroup for clickable areas based on time.
@export_subgroup('Area Clickables', 'area_clickables_')

## Clickable areas active during dawn.
@export var area_clickables_dawn: Array[Area2D] = []

## Clickable areas active during noon.
@export var area_clickables_noon: Array[Area2D] = []

## Clickable areas active during dusk.
@export var area_clickables_dusk: Array[Area2D] = []

## Clickable areas active during evening.
@export var area_clickables_evening: Array[Area2D] = []

## Subgroup for background textures based on time.
@export_subgroup('Background', 'background_')

## Background texture for dawn.
@export var background_dawn: Texture2D

## Background texture for noon.
@export var background_noon: Texture2D

## Background texture for dusk.
@export var background_dusk: Texture2D

## Background texture for evening.
@export var background_evening: Texture2D

## Internal storage of clickable configurations.
##
## Each entry contains:
## - 'function' -> Method name to call on target.
## - 'node'     -> NodePath to Area2D.
var _clickables: Array[Dictionary] = [
	{
		'function': '',
		'node'    : null
	}
]

## Cached tween handler for fade animation.
var _tweens: Common.Tweens

## Driver class responsible for handling interaction logic.
##
## Extends PointAndClickLib and manages signals, input Statements,
## and runtime interaction behavior.
class Driver extends PointAndClickLib:

	## Initializes the driver with a PointAndClick node.
	##
	## Parameter:
	## - node -> PointAndClick instance used as persistence.
	func _init(node: PointAndClick) -> void:
		set_persistence(node)

	## Connects internal handlers to signals.
	func start_connection() -> void:
		set_signal_connection(
			_on_enable_input, 
			_on_enable_idle,
			_on_enable_physics,
			_on_disable_input,
			_on_disable_idle,
			_on_disable_physics,
			_on_toggle
		)

	## Disconnects internal handlers from signals.
	func end_connection() -> void:
		set_signal_disconnection(
			_on_enable_input,
			_on_enable_idle,
			_on_enable_physics,
			_on_disable_input,
			_on_disable_idle,
			_on_disable_physics,
			_on_toggle
		)

	#region ____on_signal_method____
	## Handles toggle signal and updates system Statement.
	##
	## Parameter:
	## - status -> True to enable, false to disable.
	func _on_toggle(status: bool) -> void:
		var persist = validate_persistence('PointAndClickLib._on_toggle')
		if persist == null: return

		# emit corresponding enable/disable signal
		persist.emit_signal('disable' if not status else 'enable')

		# update all registered clickable areas
		for i: Area2D in get_click_areas():
			for collision in i.get_children():
				if is_instance_valid(collision) and (collision is CollisionShape2D or collision is CollisionPolygon2D):
					collision.disabled = not status
			i.visible = status

		# apply time-based configuration if enabled
		if persist.time_property and status:
			set_background_by_time(persist.time_now)
			set_clickables_by_time(persist.time_now)

	#region ____on_enable method____
	## Enables input processing.
	func _on_enable_input() -> void:
		set_input_status(true)

	## Enables idle processing.
	func _on_enable_idle() -> void:
		set_idle_status(true)

	## Enables physics processing.
	func _on_enable_physics() -> void:
		set_physics_status(true)
	#endregion

	#region ____on_disable method____
	## Disables input processing.
	func _on_disable_input() -> void:
		set_input_status(false)

	## Disables idle processing.
	func _on_disable_idle() -> void:
		set_idle_status(false)

	## Disables physics processing.
	func _on_disable_physics() -> void:
		set_physics_status(false)
	#endregion
	#endregion

## Driver instance managing interaction logic.
var driver: Driver

#region ____engine lifecycles____
## Initializes the node and driver instance.
func _init() -> void:
	driver = Driver.new(self)

## Called when the node enters the scene tree.
## Establishes signal connections.
func _enter_tree() -> void:
	if is_driver_valid():
		driver.start_connection()

## Called when the node exits the scene tree.
## Removes signal connections.
func _exit_tree() -> void:
	if is_driver_valid():
		driver.end_connection()

## Called when the node is ready.
##
## Initializes driver, evaluates clickable areas,
## and connects visibility signal.
func _ready() -> void:
	if is_driver_valid():
		driver.set_id(id)
		driver.eval_click_areas(target, _clickables)

	if not visibility_changed.is_connected(_on_visibility_changed):
		visibility_changed.connect(_on_visibility_changed)

## Dynamically generates property list for clickable areas.
##
## Return:
## - Array of property dictionaries.
func _get_property_list() -> Array[Dictionary]:
	var props: Array[Dictionary] = []
	for i in range(area_counts):
		var index := i + 1
		props.append_array(
			Properties.make_property_lists(CLICKABLES_PROPERTIES, index)
		)
	return props

## Retrieves dynamic property value.
##
## Parameter:
## - property -> Property name.
##
## Return:
## - Property value or null.
func _get(property: StringName) -> Variant:
	var prop = Properties.get_property_object(_clickables, CLICKABLES_PREFIX, property)
	if prop != null:
		return prop
	return null

## Sets dynamic property value.
##
## Parameters:
## - property -> Property name.
## - value    -> Value to assign.
##
## Return:
## - True if successful, otherwise false.
func _set(property: StringName, value: Variant) -> bool:
	var prop = Properties.split_and_get_property(_clickables, CLICKABLES_PREFIX, property)
	if prop != null:
		_clickables[prop.index][prop.key] = value
		return true
	return false
#endregion

#region ____Api access methods____
## Validates whether the driver and persistence are valid.
##
## Return:
## - True if valid, otherwise false.
func is_driver_valid() -> bool:
	if driver != null and is_instance_valid(driver):
		var persistence = driver.validate_persistence('PointAndClick.is_driver_valid')
		return persistence != null

	Logging.error(
		'PointAndClick.is_driver_valid',
		Throw.ERROR_INSTANCE_INVALID.format({
			'n'   : 'driver',
			'type': 'Driver'
		})
	)
	return false
#endregion

## Handles visibility changes and plays fade-in animation.
##
## Emits toggle(false) on hide and toggle(true) after fade-in.
func _on_visibility_changed() -> void:
	modulate = Color(1, 1, 1, 0)
	toggle.emit(false)

	if visible:
		if is_instance_valid(_tweens) and _tweens.get_tween():
			_tweens.get_tween().kill()

		_tweens = Common.Tweens.new(
			$'.'
		).do(
			'modulate', Color.WHITE, fade_duration
		).on_finish(
			func():
				if not is_paused:
					toggle.emit(true)
		)
		_tweens.run()

## Factory method for generating default clickable dictionary.
##
## Return:
## - Dictionary with default clickable structure.
func _factory_object_dictionary() -> Dictionary:
	return {
		'function': '',
		'node'    : null
	}
