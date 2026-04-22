extends Panel
class_name Configuration

## Configuration
##
## Loads stored ProjectSettings into the corresponding UI controls.
## Optimized for readability, scalability, and maintainability.

enum WindowSize {HD, WXGA, HDP, FHD}

#region ____ Constants ____
const GROUPNAME := 'configuration'

## Duration of fade transitions (seconds)
const FADE_DURATION := 0.75
## Solid color with full alpha and RGB
const COLOR_SOLID := Color.WHITE
## Transparent alpha color
const COLOR_ALPHA := Color(1, 1, 1, 0)

const TITLE_LABEL := '{name} - Configuration'

# Maps friendly keys to their actual ProjectSettings paths
const CONFIGURATIONS := {
	'dialogue_text_speed' : 'modol/configurations/dialogue/text_speed',
	'dialogue_box_opacity': 'modol/configurations/dialogue/box_opacity',
	'display_window_size' : 'modol/configurations/display/window',
	'display_window_mode' : 'display/window/size/mode',
	'audio_master'        : 'modol/configurations/audio/master',
	'audio_bgm'           : 'modol/configurations/audio/bgm',
	'audio_sfx'           : 'modol/configurations/audio/sfx',
}

# Defines which UI control corresponds to each configuration key. This avoids repeating node path
# lookups everywhere.
const UI_PATHS := {
	'dialogue_text_speed' : 'Wrapper/Tab/General/Container/DialogueSpeedFieldset/DialogueSpeed',
	'dialogue_box_opacity': 'Wrapper/Tab/General/Container/DialogueOpacityFieldset/DialogueOpacity',
	'audio_master'        : 'Wrapper/Tab/General/Container/AudioMasterFieldset/AudioMaster',
	'audio_bgm'           : 'Wrapper/Tab/General/Container/AudioBGMFieldset/AudioBGM',
	'audio_sfx'           : 'Wrapper/Tab/General/Container/AudioSFXFieldset/AudioSFX',
	'display_window_mode' : 'Wrapper/Tab/Graphics/Container/WindowModeFieldset/Fullscreen',
	'display_window_size' : 'Wrapper/Tab/Graphics/Container/WindowSizeFieldset/WindowSize'
}

# Converts resolution Vector2i → enum (for dropdown UI)
const RESOLUTIONS := {
	Vector2i(1280, 720) : WindowSize.HD,
	Vector2i(1366, 768) : WindowSize.WXGA,
	Vector2i(1600, 900) : WindowSize.HDP,
	Vector2i(1920, 1080): WindowSize.FHD
}

const INFO_LOG := 'Set configuration {key} with value {value}'
#endregion

@export var master_bus_name := 'Master'
@export var bgm_bus_name := 'BGM'
@export var sfx_bus_name := 'SFX'

@onready var _title_label := $Wrapper/Header/Title

# -------------------------------------------------------------------
# VARIABLES
# -------------------------------------------------------------------
var _window_sizes: WindowSize
var _master_bus_index: int
var _bgm_bus_index: int
var _sfx_bus_index:int

#region ____ Engine Lifecycles ____
func _init() -> void:
	if not is_in_group(GROUPNAME):
		add_to_group(GROUPNAME)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Apply all settings when panel becomes ready
	for key in CONFIGURATIONS.keys():
		_apply_setting(key)
	
	_title_label.text = TITLE_LABEL.format({
		'name': ProjectSettings.get_setting('application/config/name')
	})
	
	_master_bus_index = AudioServer.get_bus_index(master_bus_name)
	_bgm_bus_index    = AudioServer.get_bus_index(bgm_bus_name)
	_sfx_bus_index    = AudioServer.get_bus_index(sfx_bus_name)
#endregion

#region ____ Helper methods ____
# Reads ProjectSettings for the given key and applies the value to the corresponding UI node.
# Each key may have special handling depending on its type (slider, checkbox, option button).
func _apply_setting(key: String) -> void:
	var setting_path: String = CONFIGURATIONS[key]
	
	if not ProjectSettings.has_setting(setting_path):
		Logging.error(
			'Configuration._apply_setting',
			Throw.ERROR_NO_KEY_IN_PROJECT_SETTING.format({'n': setting_path})
		)
		return
	
	var value = ProjectSettings.get_setting(setting_path)
	var node  = _get_node(UI_PATHS[key])
	match key:
		'display_window_mode':
			# Special handling: toggle fullscreen checkbox
			node.button_pressed = (value == DisplayServer.WINDOW_MODE_FULLSCREEN)
		
		'display_window_size':
			# Special handling: resolution dropdown
			if value in RESOLUTIONS:
				_window_sizes = RESOLUTIONS[value]
				node.selected = int(_window_sizes)
				
		_:
			# General handling: apply numeric values (sliders, spinboxes)
			node = _get_node(UI_PATHS.get(key, ''))
			if is_instance_valid(node):
				if node is HSlider:
					node.value = value

# Safely fetches a node by relative path from this Panel, and eturns `null` if the path is empty/invalid.
func _get_node(path: String) -> Node:
	if path.is_empty(): return null
	return get_node_or_null(path)
#endregion

#region ____ Event Methods ____
## Public method for all to open configuration overlay in the game.
func shown() -> void:
	_toggle_config(true)

func hidden() -> void:
	_toggle_config(false)

# Called when button `close_config` is pressed
func _on_close_pressed() -> void:
	hidden()

# An utilities method to toggle the configuration based on the parameter to shown.
func _toggle_config(state: bool) -> void:
	visible = true
	var tween = Common.Tweens.new(
		$'.'
	).do(
		'modulate',
		COLOR_SOLID if state else COLOR_ALPHA,
		FADE_DURATION
	).on_finish(
		func(): if not state: visible = false
	)
	tween.run()
	
	if not state:
		await tween.get_tween().finished
	
	if is_instance_valid(get_parent()):
		print(get_parent())
		get_parent().visible = state
#endregion

func _on_fullscreen_toggled(toggled_on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if toggled_on else DisplayServer.WINDOW_MODE_WINDOWED)
	ProjectSettings.set_setting(
		CONFIGURATIONS.display_window_mode,
		DisplayServer.WINDOW_MODE_FULLSCREEN if toggled_on else DisplayServer.WINDOW_MODE_WINDOWED
	)
	ProjectSettings.save()
	
	if not toggled_on:
		# Update the resolutions with the size on the configuration or default viewport
		DisplayServer.window_set_size(
			ProjectSettings.get_setting(CONFIGURATIONS.display_window_size, Vector2i(1600, 900))
		)
	
	Logging.info(
		'Configuration._on_fullscreen_toggled',
		INFO_LOG.format({
			'key'  : CONFIGURATIONS.display_window_mode,
			'value': 'fullscreen' if toggled_on else 'windowed'
		})
	)

func _on_resolutions_item_selected(index: int) -> void:
	var resolution_lists := [
		Vector2i(1280, 720),
		Vector2i(1366, 768),
		Vector2i(1600, 900),
		Vector2i(1920, 1080)
	]
	DisplayServer.window_set_size(resolution_lists.get(index))
	ProjectSettings.set_setting(CONFIGURATIONS.display_window_size, resolution_lists.get(index))
	ProjectSettings.save()
	
	Logging.info(
		'Configuration._on_resolutions_item_selected',
		INFO_LOG.format({
			'key'  : CONFIGURATIONS.display_window_size,
			'value': '(%d x %d)' % [resolution_lists.get(index).x, resolution_lists.get(index).y]
		})
	)

func _on_speed_value_changed(value: float) -> void:
	ProjectSettings.set_setting(CONFIGURATIONS.dialogue_text_speed, value)
	ProjectSettings.save()
	Logging.info(
		'Configuration._on_speed_value_changed',
		INFO_LOG.format({
			'key'  : CONFIGURATIONS.dialogue_text_speed,
			'value': '%.1f' % value
		})
	)

func _on_opacity_value_changed(value: float) -> void:
	ProjectSettings.set_setting(CONFIGURATIONS.dialogue_box_opacity, value)
	ProjectSettings.save()
	Logging.info(
		'Configuration._on_opacity_value_changed',
		INFO_LOG.format({
			'key'  : CONFIGURATIONS.dialogue_box_opacity,
			'value': '%.1f' % value
		})
	)

func _on_master_value_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(_master_bus_index, linear_to_db(value))
	ProjectSettings.set_setting(CONFIGURATIONS.audio_master, value)
	ProjectSettings.save()
	Logging.info(
		'Configuration._on_master_value_changed',
		INFO_LOG.format({
			'key'  : CONFIGURATIONS.audio_master,
			'value': '%.1f' % value
		})
	)

func _on_music_value_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(_bgm_bus_index, linear_to_db(value))
	ProjectSettings.set_setting(CONFIGURATIONS.audio_bgm, value)
	ProjectSettings.save()
	Logging.info(
		'Configuration._on_music_value_changed',
		INFO_LOG.format({
			'key'  : CONFIGURATIONS.audio_bgm,
			'value': '%.1f' % value
		})
	)

func _on_effects_value_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(_sfx_bus_index, linear_to_db(value))
	ProjectSettings.set_setting(CONFIGURATIONS.audio_sfx, value)
	ProjectSettings.save()
	Logging.info(
		'Configuration._on_effects_value_changed',
		INFO_LOG.format({
			'key'  : CONFIGURATIONS.audio_sfx,
			'value': '%.1f' % value
		})
	)
