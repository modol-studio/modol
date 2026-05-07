extends PersistenceManager
class_name ConfigurationManager

## Configuration Manager
##
## Manages runtime configuration values for display, dialogue,
## and audio settings. Loads values from ProjectSettings into UI
## controls and persists user changes back into ProjectSettings.
##
## Inherits PersistenceManager for transition visibility handling.

enum WindowSize {HD, WXGA, HDP, FHD}

#region ____ Constants ____
## Group name used for tree-wide lookup.
const GROUPNAME := 'configuration_manager'

## Window title format.
const TITLE_LABEL := '{name} - Configuration'

## Maps friendly keys to ProjectSettings paths.
const CONFIGURATIONS := {
	'dialogue_text_speed' : 'modol/configurations/dialogue/text_speed',
	'dialogue_box_opacity': 'modol/configurations/dialogue/box_opacity',
	'display_window_size' : 'modol/configurations/display/window',
	'display_window_mode' : 'display/window/size/mode',
	'audio_master'        : 'modol/configurations/audio/master',
	'audio_bgm'           : 'modol/configurations/audio/bgm',
	'audio_sfx'           : 'modol/configurations/audio/sfx'
}

## Maps configuration keys to UI control paths.
const UI_PATHS := {
	'dialogue_text_speed' : 'Wrapper/Tab/General/Container/DialogueSpeedFieldset/DialogueSpeed',
	'dialogue_box_opacity': 'Wrapper/Tab/General/Container/DialogueOpacityFieldset/DialogueOpacity',
	'audio_master'        : 'Wrapper/Tab/General/Container/AudioMasterFieldset/AudioMaster',
	'audio_bgm'           : 'Wrapper/Tab/General/Container/AudioBGMFieldset/AudioBGM',
	'audio_sfx'           : 'Wrapper/Tab/General/Container/AudioSFXFieldset/AudioSFX',
	'display_window_mode' : 'Wrapper/Tab/Graphics/Container/WindowModeFieldset/Fullscreen',
	'display_window_size' : 'Wrapper/Tab/Graphics/Container/WindowSizeFieldset/WindowSize'
}

## Resolution lookup.
const RESOLUTIONS := {
	Vector2i(1280,720): WindowSize.HD,
	Vector2i(1366,768): WindowSize.WXGA,
	Vector2i(1600,900): WindowSize.HDP,
	Vector2i(1920,1080): WindowSize.FHD
}

## Reverse lookup for applying selected index.
const RESOLUTION_LIST := [
	Vector2i(1280,720),
	Vector2i(1366,768),
	Vector2i(1600,900),
	Vector2i(1920,1080)
]
#endregion


@export var master_bus_name := 'Master'
@export var bgm_bus_name := 'BGM'
@export var sfx_bus_name := 'SFX'

@onready var _title_label := $Wrapper/Header/Title

var _window_sizes: WindowSize

var _master_bus_index := -1
var _bgm_bus_index := -1
var _sfx_bus_index := -1


#region ____ Engine Lifecycles ____
func _init() -> void:
	if not is_in_group(GROUPNAME):
		add_to_group(GROUPNAME)

func _ready() -> void:
	_title_label.text = TITLE_LABEL.format({
		'name': ProjectSettings.get_setting(
			'application/config/name',
			'Application'
		)
	})
	
	_master_bus_index = AudioServer.get_bus_index(master_bus_name)
	_bgm_bus_index    = AudioServer.get_bus_index(bgm_bus_name)
	_sfx_bus_index    = AudioServer.get_bus_index(sfx_bus_name)
	
	for key in CONFIGURATIONS.keys():
		_apply_setting(key)
#endregion


#region ____ Helper methods ____
## Applies a ProjectSettings value into its mapped UI control.
##
## Parameter:
## - key -> Configuration key identifier.
func _apply_setting(key: String) -> void:
	if not CONFIGURATIONS.has(key):
		Logging.error(
			'Configuration._apply_setting',
			Throw.ERROR_PARAMETER_INVALID.format({'n': 'key', 'type': 'String'})
		)
		return
	# set reference configuration key parameter
	var setting_path: String = CONFIGURATIONS[key]
	# check if project settings has parameter
	if not ProjectSettings.has_setting(setting_path):
		Logging.error(
			'Configuration._apply_setting',
			Throw.ERROR_NO_KEY_IN_PROJECT_SETTING.format({'n': setting_path})
		)
		return
	# set reference value setting and ui node on the configuration
	var value = ProjectSettings.get_setting(setting_path)
	var node  = _get_node(UI_PATHS.get(key,''))
	# make sure the instance is valid
	if is_instance_valid(node):
		match key:
			'display_window_mode':
				node.button_pressed = (
					value == DisplayServer.WINDOW_MODE_FULLSCREEN
				)
			'display_window_size':
				if value in RESOLUTIONS:
					_window_sizes = RESOLUTIONS[value]
					node.selected = int(_window_sizes)
			_:
				if node is HSlider:
					node.value = value

## Safely fetches node from relative path.
##
## Parameter:
## - path -> Relative node path.
##
## Return:
## - Node or null.
func _get_node(path: String) -> Node:
	if path.is_empty():
		return null
	return get_node_or_null(path)

## Persists a configuration setting and logs the update.
##
## Parameters:
## - key -> Configuration dictionary key.
## - value -> Value to store.
## - label -> Human-readable log value.
func _save_setting(key: String, value, label: String) -> void:
	
	if not CONFIGURATIONS.has(key):
		return

	ProjectSettings.set_setting(
		CONFIGURATIONS[key],
		value
	)

	ProjectSettings.save()

#endregion


#region ____ Event Methods ____
## Shows configuration overlay.
func shown() -> void:
	super.shown()

## Hides configuration overlay.
func hidden() -> void:
	super.hidden()

## Called when close button is pressed.
func _on_close_pressed() -> void:
	hidden()
#endregion


## Handles fullscreen toggle changes.
func _on_fullscreen_toggled(toggled_on: bool) -> void:

	var mode = (
		DisplayServer.WINDOW_MODE_FULLSCREEN
		if toggled_on
		else DisplayServer.WINDOW_MODE_WINDOWED
	)

	DisplayServer.window_set_mode(mode)

	if not toggled_on:
		DisplayServer.window_set_size(
			ProjectSettings.get_setting(
				CONFIGURATIONS.display_window_size,
				Vector2i(1600,900)
			)
		)

	_save_setting(
		'display_window_mode',
		mode,
		'fullscreen' if toggled_on else 'windowed'
	)


## Handles window resolution selection.
func _on_resolutions_item_selected(index: int) -> void:

	if index < 0 or index >= RESOLUTION_LIST.size():
		return

	var resolution = RESOLUTION_LIST[index]

	DisplayServer.window_set_size(resolution)

	_save_setting(
		'display_window_size',
		resolution,
		'(%d x %d)' % [resolution.x,resolution.y]
	)


## Handles dialogue speed changes.
func _on_speed_value_changed(value: float) -> void:
	_save_setting(
		'dialogue_text_speed',
		value,
		'%.1f' % value
	)


## Handles dialogue opacity changes.
func _on_opacity_value_changed(value: float) -> void:
	_save_setting(
		'dialogue_box_opacity',
		value,
		'%.1f' % value
	)


## Handles master volume changes.
func _on_master_value_changed(value: float) -> void:

	if _master_bus_index >= 0:
		AudioServer.set_bus_volume_db(
			_master_bus_index,
			linear_to_db(value)
		)

	_save_setting(
		'audio_master',
		value,
		'%.1f' % value
	)


## Handles BGM volume changes.
func _on_music_value_changed(value: float) -> void:

	if _bgm_bus_index >= 0:
		AudioServer.set_bus_volume_db(
			_bgm_bus_index,
			linear_to_db(value)
		)

	_save_setting(
		'audio_bgm',
		value,
		'%.1f' % value
	)


## Handles SFX volume changes.
func _on_effects_value_changed(value: float) -> void:

	if _sfx_bus_index >= 0:
		AudioServer.set_bus_volume_db(
			_sfx_bus_index,
			linear_to_db(value)
		)

	_save_setting(
		'audio_sfx',
		value,
		'%.1f' % value
	)
