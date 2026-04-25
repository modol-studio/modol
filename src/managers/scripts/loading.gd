@tool
extends PersistenceManager
class_name LoadingManager

## Signal: Transition
##
## External systems emit this signal to request a scene transition.
## Parameters:
## - scene -> PackedScene to instantiate and attach to the targeted root scene
## Example: transition.emit(preload('res://scene.tscn'))
signal transition(scene: PackedScene)

## The node that acts as the root scene for the game.
@export var root_scene: Node

var _packed_scene: PackedScene
# Holds reference to newly instantiated scene before attachment.
var _instance: Node = null
# Prevents multiple loading operations from running simultaneously.
var _is_loading: bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	modulate = COLOR_ALPHA
	if not transition.is_connected(_on_transition):
		transition.connect(_on_transition)

#region ____helper/utilities methods____
## Reset the internal state after curtain is completes
func _reset_state_loading() -> void:
	_instance     = null
	_is_loading   = false
	_packed_scene = null

## Instantiate and attach the scene to the target root node with validation parameter.
##
## Parameters:
## - scene -> PackedScene to instantiate and attach to the targeted root scene
func _send_scene_to_root(scene: PackedScene) -> Node:
	# validate the scene before instantiation, with error handling for null scenes.0
	if scene == null:
		Logging.error(
			'LoadingManager._send_scene_to_root',
			Throw.ERROR_NO_PACKED_SCENE
		)
		_reset_state_loading()
		return null
	# instantiate and attach the scene to the root node, with error handling for instantiation failures.
	_instance = scene.instantiate()
	root_scene.add_child(_instance)
	# return the instance for potential further use, with error handling for invalid instances.
	return _instance

## Removes all existing children inside root_scene.
func _clear_root() -> void:
	# iterate through all children of the root scene and queue them for deletion, with error handling for invalid root scenes.
	for child in root_scene.get_children():
		child.queue_free()

# To validate, instantiate, and attach scene to the root scene.
#
# Parameters:
# - scene -> PackedScene to instantiate and attach to the targeted root scene
func _instantiate_and_send_to_root(scene: PackedScene) -> void:
	# clear existing children in root scene before attaching new one, with a short delay to ensure fade-in transition is complete.
	_clear_root()
	# a short delay to ensure fade-in transition is complete before attaching new scene, preventing visual pop-in.
	await Transmitter.delay(.1).timeout
	# validate and attach new scene to root, with error handling for null scenes.
	var instance = _send_scene_to_root(scene)
	# ensures UI scenes fill entire container automatically.
	if _instance is Control:
		_instance.set_anchors_preset(Control.PRESET_FULL_RECT)
	# hide loading UI after scene is attached, with a short delay to ensure new scene is fully loaded and 
	hidden()

#region ____entry points methods for signals____
## Triggered when loading is requested, to prevent concurrent loads, transition fade-in transition, and
## defer scenes trantision with curtains.
##
## Parameters:
## - scene -> PackedScene to instantiate and attach to the targeted root scene
func _on_transition(scene: PackedScene) -> void:
	print('asldkfjasdlfkajs')
	if not _is_loading:
		_is_loading   = true
		_packed_scene = scene
		shown()
#endregion

func shown() -> void:
	# validate the scene before instantiation, with error handling for null scenes.0
	if _packed_scene == null:
		Logging.error(
			'LoadingManager.shown',
			Throw.ERROR_NO_PACKED_SCENE
		)
		_reset_state_loading()
		return
	# toggles visibility of the entire loading UI to true, with error handling for invalid node.
	show()
	# run tween animation for modulate transition
	Common.Tweens.new(
		$'.'
	).do(
		'modulate',
		COLOR_SOLID,
		FADE_DURATION
	).on_finish(
		func():
			_instantiate_and_send_to_root(_packed_scene)
			_invisible_when_hide(true)
			_packed_scene = null
	).run()

func hidden() -> void:
	print('hidden run')
	# toggles visibility of the entire loading UI to true, with error handling for invalid node.
	show()
	# run tween animation for modulate transition
	Common.Tweens.new(
		$'.'
	).do(
		'modulate',
		COLOR_ALPHA,
		FADE_DURATION
	).on_finish(
		func():
			_reset_state_loading()
			_invisible_when_hide(false)
			_packed_scene = null
	).run()
