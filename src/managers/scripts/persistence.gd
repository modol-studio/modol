extends Control
class_name PersistenceManager

## Duration of fade transitions (seconds)
const FADE_DURATION := 0.5
## Solid color with full alpha and RGB
const COLOR_SOLID := Color.WHITE
## Transparent alpha color
const COLOR_ALPHA := Color(1, 1, 1, 0)

var _tween: Common.Tweens

var _save_or_load_manager: SaveOrLoadManager
var _notification_manager: NotificationManager
var _loading_manager: LoadingManager

## Updates node visibility after appearance transition.
##
## Hides the node after fade-out completes and synchronizes
## the visibility state of the parent canvas container.
##
## Parameter:
## - status -> Target visibility state.
func _invisible_when_hide(status: bool) -> void:
	if not status:
		hide()
		# tween valid then await
		if _tween and _tween.get_tween().is_valid():
			await _tween.get_tween().finished
	# update visibility parent canvas
	if is_instance_valid(get_parent()):
		get_parent().visible = status

## Toggles visual appearance using fade transition.
##
## Creates and runs a tween that fades the node in or out,
## then delegates final visibility handling when complete.
##
## Parameter:
## - status -> True shows the node, false hides it.
func _toggle_appearance(status: bool) -> void:
	# set the visibility to be true
	show()
	# create tween animation for the node
	_tween = Common.Tweens.new(
		$'.'
	).do(
		'modulate',
		COLOR_SOLID if status else COLOR_ALPHA,
		FADE_DURATION
	).on_finish(
		func():
			if status:
				hook_shown()
			else:
				hook_hidden()
			_invisible_when_hide(status)
	)
	# run animation tween
	_tween.run()

## Replaces placeholder tokens in a string dynamically.
##
## Iterates over a dictionary of replacement values and substitutes
## any matching placeholder keys found in the source string.
##
## Parameters:
## - data -> Source string containing placeholders.
## - values -> Dictionary of token and replacement pairs.
##
## Return:
## - String with placeholders replaced.
func _string_replacer(data: String, values: Dictionary) -> String:
	# Validate only data string that not empty
	if not data.is_empty():
		# Abort if no replacements provided.
		if values.is_empty():
			return data
			
		# Apply replacement tokens.
		for key in values:
			if data.contains(key):
				data = data.replace(str(key), str(values[key]))
	return data

## Called when fade-in transition completes.
func hook_shown() -> void:
	pass

## Called when fade-out transition completes.
func hook_hidden() -> void:
	pass

## Shows the persistence-managed interface.
##
## Starts fade-in appearance transition.
func shown() -> void:
	_toggle_appearance(true)

## Hides the persistence-managed interface.
##
## Starts fade-out appearance transition.
func hidden() -> void:
	_toggle_appearance(false)

## Acquires shared manager references from scene groups.
##
## Resolves and caches commonly used manager nodes such as
## save/load, loading, and notification managers for reuse.
##
## Managers are only assigned if their group exists.
func acquire_managers() -> void:
	if is_inside_tree():
		if get_tree().has_group(SaveOrLoadManager.GROUPNAME):
			_save_or_load_manager = get_tree().get_first_node_in_group(SaveOrLoadManager.GROUPNAME)
		if get_tree().has_group(LoadingManager.GROUPNAME):
			_loading_manager = get_tree().get_first_node_in_group(LoadingManager.GROUPNAME)
		if get_tree().has_group(NotificationManager.GROUPNAME):
			_notification_manager = get_tree().get_first_node_in_group(NotificationManager.GROUPNAME)

## Retrieves cached SaveOrLoadManager reference.
##
## Return:
## - SaveOrLoadManager instance if valid, otherwise null.
func get_save_or_load_manager() -> SaveOrLoadManager:
	if is_instance_valid(_save_or_load_manager):
		return _save_or_load_manager
	return null

## Retrieves cached LoadingManager reference.
##
## Return:
## - LoadingManager instance if valid, otherwise null.
func get_loading_manager() -> LoadingManager:
	if is_instance_valid(_loading_manager):
		return _loading_manager
	return null

## Retrieves cached NotificationManager reference.
##
## Return:
## - NotificationManager instance if valid, otherwise null.
func get_notification_manager() -> NotificationManager:
	if is_instance_valid(_notification_manager):
		return _notification_manager
	return null
