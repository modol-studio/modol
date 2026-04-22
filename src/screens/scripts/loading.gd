@tool
extends CanvasLayer
class_name LoadingScreen

## Loading Screen
##
## A reusable scene transition and loading overlay.
## This class performs visual loading transitions.
## It does NOT perform asynchronous resource loading (threaded loading).

## Duration of fade transitions (seconds)
const FADE_DURATION := 0.75
## Solid color with full alpha and RGB
const COLOR_SOLID := Color.WHITE
## Transparent alpha color
const COLOR_ALPHA := Color(1, 1, 1, 0)
## warning for empty children in LoadingScreen
const WARNING_EMPTY_CHILDREN := 'No child LoadingScreen, LoadingScreen must have ColorRect for overlay and Label'
## warning for non existing node in LoadingScreen
const WARNING_NO_NODE_FOUND := 'No {n} node found in the LoadingScreen'

## Signal: Start
##
## External systems emit this signal to request a scene transition.
## Parameters:
## - scene -> PackedScene to instantiate and attach to the targeted root scene
## Example: start.emit(preload('res://scene.tscn'))
signal start(scene: PackedScene)

## The node that acts as the root scene for the game.
@export var root_scene: Node

# Holds reference to newly instantiated scene before attachment.
var _instance: Node = null
# Prevents multiple loading operations from running simultaneously.
var _is_loading: bool = false
# Reference cache variable of the overlay node in the LoadingScreen
var _overlay: ColorRect
# Reference cache variable of the label node in the LoadingScreen
var _label: Label

#region ____engine lifecycles____
func _get_configuration_warnings() -> PackedStringArray:
	# reference variable for warning information
	var warning := []
	# switch information for basic screen node such as overlay and label
	var overlay_found := false
	var label_found   := false
	# check the contents of the children wether is empty or not, if not then check the contents of the node
	if get_children().is_empty():
		warning.append(WARNING_EMPTY_CHILDREN)
	else:
		for c in get_children():
			if not overlay_found and c is ColorRect:
				overlay_found = true
			if not label_found and c is Label:
				label_found = true
		# append warning if no label found in the child
		if not label_found:
			warning.append(WARNING_NO_NODE_FOUND.format({'n': 'Label'}))
		# append warning if no color rect found in the child
		if not overlay_found:
			warning.append(WARNING_NO_NODE_FOUND.format({'n': 'ColorRect'}))
	return warning

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# acquire the node into cache references
	_acquire_node_caches()
	# set the connection signal start to the entry point methods.
	if not start.is_connected(_on_start):
		start.connect(_on_start)
	# update the configuration warning
	update_configuration_warnings()
#endregion

#region ____API level methods for public or local access___
## Fades overlay into showing state (in-view)
##
## Parameters:
## - callback -> Callable function to execute after fade-out is complete, allowing for deferred actions post
func shown(callback: Callable) -> void:
	# toggles visibility of the entire loading UI to true, with error handling for invalid node.
	if is_instance_valid(_overlay) and is_instance_valid(_label):
		show()
		# run tween animation for modulate transition
		Common.Tweens.new(
			_overlay
		).do(
			'modulate',
			COLOR_SOLID,
			FADE_DURATION
		).on_finish(
			callback
		).run()

## Fades overlay into hiding state (out-view)
##
## Parameters:
## - callback -> Callable function to execute after fade-out is complete, allowing for deferred actions post
func hidden(callback: Callable) -> void:
	# fades overlay into hiding state (out-view), with error handling for invalid overlay nodes.
	if is_instance_valid(_overlay) and is_instance_valid(_label):
		Common.Tweens.new(
			_overlay
		).do(
			'modulate',
			COLOR_ALPHA,
			FADE_DURATION
		).on_finish(
			func():
				if callback.is_valid():
					callback.call()
				hide()
		).run()
#endregion

#region ____entry points methods for signals____
## Triggered when loading is requested, to prevent concurrent loads, start fade-in transition, and
## defer scenes trantision with curtains.
##
## Parameters:
## - scene -> PackedScene to instantiate and attach to the targeted root scene
func _on_start(scene: PackedScene) -> void:
	if not _is_loading:
		_is_loading = true
		shown(
			func(): _instantiate_and_attach(scene)
		)
#endregion

#region ____helper/utilities methods____
# To validate, instantiate, and attach scene to the root scene.
#
# Parameters:
# - scene -> PackedScene to instantiate and attach to the targeted root scene
func _instantiate_and_attach(scene: PackedScene) -> void:
	# clear existing children in root scene before attaching new one, with a short delay to ensure fade-in transition is complete.
	_clear_root()
	# a short delay to ensure fade-in transition is complete before attaching new scene, preventing visual pop-in.
	await Transmitter.delay(.1).timeout
	# validate and attach new scene to root, with error handling for null scenes.
	var instance = _attach_root(scene)
	# ensures UI scenes fill entire container automatically.
	if _instance is Control:
		_instance.set_anchors_preset(Control.PRESET_FULL_RECT)
	# hide loading UI after scene is attached, with a short delay to ensure new scene is fully loaded and 
	hidden(_finish_loading)

## Instantiate and attach the scene to the target root node with validation parameter.
##
## Parameters:
## - scene -> PackedScene to instantiate and attach to the targeted root scene
func _attach_root(scene: PackedScene) -> Node:
	# validate the scene before instantiation, with error handling for null scenes.0
	if scene == null:
		Logging.error(
			'LoadingHandler._attach_root',
			'received null PackedScene'
		)
		_finish_loading()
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

## Reset the internal state after curtain is completes
func _finish_loading() -> void:
	_instance   = null
	_is_loading = false

## Acquire the node path to the caches references
func _acquire_node_caches() -> void:
	# reset the instance overlay and label if not valid and chidren is exists
	if not get_children().is_empty():
		for c in get_children():
			if not is_instance_valid(_overlay) and c is ColorRect:
				_overlay = c
			if not is_instance_valid(_label) and c is Label:
				_label = c
#endregion
