@tool
extends Panel
class_name SplashScreen

## Parameter project setting to get the project name
const PROJECT_SETTING_NAME := 'application/config/name'
## Parameter project setting to get the project author
const PROJECT_SETTING_AUTHOR := 'modol/configurations/author'
## Parameter project setting to get the project version
const PROJECT_SETTING_VERSION := 'application/config/version'
## Format label for footer.
const FOOTER_LABEL := '{name} created by {author} - {version}'

# cache variable for node target footer label
@onready var _footer := $Footer

var _configuration: Configuration
var _save_or_load_manager: SaveOrLoadManager

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_acquire_node_from_group()
	_footer.text = FOOTER_LABEL.format({
		'name'   : _get_string_from_project_setting(PROJECT_SETTING_NAME),
		'author' : _get_string_from_project_setting(PROJECT_SETTING_AUTHOR),
		'version': _get_string_from_project_setting(PROJECT_SETTING_VERSION)
	})

func _on_new_game_pressed() -> void:
	pass # Replace with function body.

func _on_load_game_pressed() -> void:
	if is_instance_valid(_save_or_load_manager):
		_save_or_load_manager.is_load = true
		_save_or_load_manager.shown()

func _on_configuration_pressed() -> void:
	_configuration.shown()

func _on_quit_pressed() -> void:
	get_tree().quit()

func _acquire_node_from_group() -> void:
	if get_tree().has_group(Configuration.GROUPNAME):
		_configuration = get_tree().get_first_node_in_group(Configuration.GROUPNAME)
	if get_tree().has_group(SaveOrLoadManager.GROUPNAME):
		_save_or_load_manager = get_tree().get_first_node_in_group(SaveOrLoadManager.GROUPNAME)

# local helper method to get the string information from project settings based on it's parameter
#
# Parameter:
# - setting -> String parameter project setting
# Return:
# - Strng from project setting if exists, otherwise empty string
func _get_string_from_project_setting(setting: String) -> String:
	# validate project settings has parameter settings.
	if not ProjectSettings.has_setting(setting):
		Logging.warning(
			'SplashScreen._initialize_label',
			Throw.WARNING_NO_CONFIG_PARAMETER.format({'n': setting})
		)
		return ''
	# set value vector integer to window size
	return str(ProjectSettings.get_setting(setting))
