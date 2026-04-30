@tool
extends PersistenceManager
class_name LoadingManager

## Group name used for tree-wide lookup and broadcasts.
const GROUPNAME := 'loading_manager'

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
func _init() -> void:
	if not is_in_group(GROUPNAME):
		add_to_group(GROUPNAME)

func _ready() -> void:
	modulate = COLOR_ALPHA
	hide()
	
	if not transition.is_connected(_on_transition):
		transition.connect(_on_transition)
	call_deferred('acquire_managers')

#region ____helper/utilities methods____
func _reset_state_loading() -> void:
	_instance     = null
	_is_loading   = false
	_packed_scene = null

## Instantiate and attach the scene to the target root node with validation parameter.
##
## Parameters:
## - scene -> PackedScene to instantiate and attach to the targeted root scene
func _send_scene_to_root(scene: PackedScene) -> Node:
	if not is_instance_valid(root_scene):
		Logging.error(
			'LoadingManager._send_scene_to_root',
			Throw.ERROR_INSTANCE_INVALID.format({'n': 'root_scene', 'type': 'Node'})
		)
		_reset_state_loading()
		return null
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
	if not is_instance_valid(root_scene):
		Logging.error(
			'LoadingManager._send_scene_to_root',
			Throw.ERROR_INSTANCE_INVALID.format({'n': 'root_scene', 'type': 'Node'})
		)
		return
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
	if instance is Control:
		instance.set_anchors_preset(Control.PRESET_FULL_RECT)
	# hide loading UI after scene is attached, with a short delay to ensure new scene is fully loaded and 
	hidden()

#region ____entry points methods for signals____
## Triggered when loading is requested, to prevent concurrent loads, transition fade-in transition, and
## defer scenes trantision with curtains.
##
## Parameters:
## - scene -> PackedScene to instantiate and attach to the targeted root scene
func _on_transition(scene: PackedScene) -> void:
	if not _is_loading:
		_is_loading   = true
		_packed_scene = scene
		shown()
#endregion

func hook_shown() -> void:
	_instantiate_and_send_to_root(_packed_scene)

func hook_hidden() -> void:
	_reset_state_loading()
	var notify := get_notification_manager()
	if notify:
		notify.push_notification_text.emit('Loading success...')
