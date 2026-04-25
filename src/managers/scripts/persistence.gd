extends Control
class_name PersistenceManager

## Duration of fade transitions (seconds)
const FADE_DURATION := 0.5
## Solid color with full alpha and RGB
const COLOR_SOLID := Color.WHITE
## Transparent alpha color
const COLOR_ALPHA := Color(1, 1, 1, 0)

var _tween: Common.Tweens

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
		_invisible_when_hide.bind(status)
	)
	# run animation tween
	_tween.run()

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
