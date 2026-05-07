@tool
extends Node
class_name RootScreen

## Root node is providing the main root scenes for the game to be loaded

## Prefix used for dynamically generated clickable properties.
const PREFIX_PROPERTY_SCENES := 'scenes_item'

## Template definitions for dynamically generated clickable properties.
##
## Each entry defines:
## - prefix      -> Property prefix name.
## - name        -> Property field name.
## - type        -> Property data type.
## - hint_type   -> (Optional) Editor hint type.
## - hint_string -> (Optional) Editor hint constraint.
const PROPERTY_LISTS_SCENES := [
	{
		'prefix': PREFIX_PROPERTY_SCENES,
		'name'  : 'keyname',
		'type'  : TYPE_STRING
	},
	{
		'prefix'     : PREFIX_PROPERTY_SCENES,
		'name'       : 'resource',
		'type'       : TYPE_OBJECT,
		'hint_type'  : PROPERTY_HINT_RESOURCE_TYPE,
		'hint_string': 'PackedScene'
	}
]

## bus audio server name for master volume
const MASTER_BUS := 'Master'
## bus audio server name for background music
const BGM_BUS := 'BGM'
## bus audio server name for sound-effects
const SFX_BUS := 'SFX'
## constant variable of configurations for the game settings
const CONFIG_COLLECTIONS := {
	'window_size' : 'modol/configurations/display/window',
	'window_mode' : 'display/window/size/mode',
	'audio_master': 'modol/configurations/audio/master',
	'audio_bgm'   : 'modol/configurations/audio/bgm',
	'audio_sfx'   : 'modol/configurations/audio/sfx',
}

## Target [LoadingScreen] node
@export_group('Scenes', 'scenes_')
@export var scenes_current_keyname: String:
	set(n):
		_previous_scenes_keyname = scenes_current_keyname
		scenes_current_keyname = n
		call_deferred('_update_scene_transition', scenes_current_keyname)
## Number of scenes in the root that will be loaded
@export_range(0, 25, 1) var scenes_count: int:
	set(n):
		scenes_count = n
		_scenes_library = Properties.array_adapter(
			_scenes_library, scenes_count, _factory_collections_scenes_library
		)
		notify_property_list_changed()

## Internal storage of scene library.
##
## Each entry contains:
## - 'keyname'  -> Keyname of the scene target.
## - 'resource' -> Resource packed scene.
var _scenes_library: Array[Dictionary] = [
	{
		'keyname' : '',
		'resource': null
	}
]

var _previous_scenes_keyname: String

var _loading_manager: LoadingManager

## Dynamically generates property list for clickable areas.
##
## Return:
## - Array of property dictionaries.
func _get_property_list() -> Array[Dictionary]:
	var n_prop: Array[Dictionary] = []
	for i in range(scenes_count):
		var index = i + 1
		n_prop.append_array(
			Properties.make_property_lists(PROPERTY_LISTS_SCENES, index)
		)
	return n_prop

## Retrieves dynamic property value.
##
## Parameter:
## - property -> Property name.
##
## Return:
## - Property value or null.
func _get(property: StringName) -> Variant:
	var n_prop = Properties.get_property_object(_scenes_library, PREFIX_PROPERTY_SCENES, property)
	if n_prop != null:
		return n_prop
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
	var n_prop = Properties.split_and_get_property(_scenes_library, PREFIX_PROPERTY_SCENES, property)
	if n_prop != null:
		_scenes_library[n_prop.index][n_prop.key] = value
		return true
	return false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_acquire_managers()
	_initialize_audio(MASTER_BUS, CONFIG_COLLECTIONS.audio_master)
	_initialize_audio(BGM_BUS, CONFIG_COLLECTIONS.audio_bgm)
	_initialize_audio(SFX_BUS, CONFIG_COLLECTIONS.audio_sfx)
	_initialize_window_size(CONFIG_COLLECTIONS.window_size)
	call_deferred('_update_scene_transition', scenes_current_keyname)

func _acquire_managers() -> void:
	if get_tree().has_group(LoadingManager.GROUPNAME):
		_loading_manager = get_tree().get_first_node_in_group(LoadingManager.GROUPNAME)

func go_to_previous_scene() -> void:
	scenes_current_keyname = _previous_scenes_keyname

func _update_scene_transition(scene_keyname: String) -> void:
	if is_instance_valid(_loading_manager) and _loading_manager.is_inside_tree():
		var scene: PackedScene
		# iterate through the scenes library to find match scene keyname and keyname and check resource
		for n in _scenes_library:
			if n['keyname'] == scene_keyname and n['resource'] != null:
				scene = n['resource']
				break
		# validate if scene is valid, otherwise return as nothing
		if not scene:
			Logging.error(
				'RootScreen._update_scene_transition',
				Throw.ERROR_NO_KEYNAME_IN_ROOT.format({'n': scene_keyname})
			)
			return
		# update to loading screen
		_loading_manager.transition.emit(scene)

# helper method to set the collections scenes library for adapting properties
func _factory_collections_scenes_library() -> Dictionary:
	return {
		'keyname' : '',
		'resource': null
	}

func get_scenes_library() -> Array[Dictionary]:
	return _scenes_library.duplicate()

# helper method to initialize audio settings
#
# Parameter:
# - bus_name -> string value of the bus name audio server
# - settings -> string parameter settings
func _initialize_audio(bus_name: String, settings: String) -> void:
	# validate project settings has parameter settings.
	if not ProjectSettings.has_setting(settings):
		Logging.warning(
			'RootScreen._initialize_audio',
			Throw.WARNING_NO_CONFIG_PARAMETER.format({'n': settings})
		)
		return
	# reference the bus index integer to local
	var bus : int = AudioServer.get_bus_index(bus_name)
	# validate the existing bus index
	if bus == -1:
		Logging.warning(
			'RootScreen._initialize_audio',
			Throw.WARNING_NO_BUS_CONFIG.format({'n': bus_name})
		)
		return
	# set value float from settings and reference it to volume bus
	var value : float = ProjectSettings.get_setting(settings)
	AudioServer.set_bus_volume_db(bus, linear_to_db(value))

# helper method to initialize audio settings
#
# Parameter:
# - settings -> string parameter settings
func _initialize_window_size(settings: String) -> void:
	# validate project settings has parameter settings.
	if not ProjectSettings.has_setting(settings):
		Logging.warning(
			'RootScreen._initialize_window_size',
			Throw.WARNING_NO_CONFIG_PARAMETER.format({'n': settings})
		)
		return
	# set value vector integer to window size
	var value : Vector2i = ProjectSettings.get_setting(settings)
	DisplayServer.window_set_size(value)
