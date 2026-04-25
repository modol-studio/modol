@tool
extends EditorPlugin

#region ____Constants____
## Constant variable of dictionary collections of the autoloads
const AUTOLOADS := {
	'Logging'    : 'src/bootstrap/logging.gd',
	'Transmitter': 'src/bootstrap/transmitter.gd',
	'Statement'  : 'src/bootstrap/statement.gd',
}
## Constant variable of dictionary projecct settings for modol
const PROJECT_SETTINGS := {
	'modol/configurations/dialogue/text_speed': .75,
	'modol/configurations/dialogue/box_opacity': 1.0,
	'modol/configurations/dialogue/auto_speed': 5,
	'modol/configurations/display/window': Vector2i(1280, 720),
	'modol/configurations/audio/master': 1.0,
	'modol/configurations/audio/bgm': 1.0,
	'modol/configurations/audio/sfx': 1.0,
	'modol/configurations/audio/voices': 1.0,
	'modol/configurations/author': '',
	'modol/configurations/saves/directory': 'user://',
	'modol/configurations/saves/format_file': 'savegame_{year}{month}{date}{hour}{minute}{second}',
	'modol/configurations/saves/extension': '.sav',
	'modol/configurations/saves/autosave': 'autosave'
}
#endregion

#region ____Utilities____
## Set/update configurations
func set_configs() -> void:
	for config: String in PROJECT_SETTINGS.keys():
		if not ProjectSettings.has_setting(config):
			print_rich(
				'Project settings with key: {key} not found. Attempt to set with value {value}'.format(
					{
						'key'  : config,
						'value': PROJECT_SETTINGS.get(config, null)
					}
			))
			ProjectSettings.set_setting(config, PROJECT_SETTINGS.get(config, null))

## Unset/delete configurations
func unset_configs() -> void:
	for config: String in PROJECT_SETTINGS.keys():
		if ProjectSettings.has_setting(config):
			print_rich(
				'Project settings with key: {key} is found. Attempt to unset'.format(
					{
						'key': config
					}
			))
			ProjectSettings.set_setting(config, null)
#endregion


#region ____Engine Lifecycles____
# Called when the node enters the SceneTree
func _enter_tree() -> void:
	var abs_path = get_script().resource_path.get_base_dir() + '/'
	
	# Initialization of the plugin goes here.
	for i in AUTOLOADS.keys():
		add_autoload_singleton(i, abs_path + AUTOLOADS[i])
	
	# Initialization of the plugin goes here.
	set_configs()
	ProjectSettings.save()

# Called when the node about to leave the SceneTree
func _exit_tree() -> void:
	# Clean-up of the plugin goes here.
	for i in AUTOLOADS.keys():
		remove_autoload_singleton(i)
	
	# Clean-up of the plugin goes here.
	unset_configs()
#endregion
