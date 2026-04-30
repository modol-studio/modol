extends PersistenceManager
class_name SaveOrLoadManager

## SaveOrLoadManager handles save slot discovery, save creation,
## overwrite, load requests, deletion, and autosave interactions.
##
## Acts as the UI controller between persistence storage and
## in-game state serialization.

## Group name used for tree-wide lookup and broadcasts.
const GROUPNAME := 'save_or_load_manager'
## Header title of the manager
const HEADER_TITLE_LABEL := '{name} - Save Or Load Manager'

#region ____constant variable for parameter in the project settings____
## Project setting path for save directory location.
const SAVE_DIRECTORY_PARAMETER := 'modol/configurations/saves/directory'
## Project setting path for save file extension.
const SAVE_EXTENSION_PARAMETER := 'modol/configurations/saves/extension'
## Project setting path for save filename format.
const SAVE_FILE_FORMAT_PARAMETER := 'modol/configurations/saves/format_file'
## Project setting path for autosave filename.
const SAVE_FILE_AUTOSAVE_PARAMETER := 'modol/configurations/saves/autosave'
#endregion

## Rich text template used to render save slot information.
const SAVE_SLOT_RICH_TEXT := '''[b]filename[/b]
---
Day [b]in_game_day - in_game_time[/b]
$ [b]in_game_currency[/b] | AP [b]action_points[/b]
'''

## Action aliases for readability.
const SAVE  := Actions.SAVE
const LOAD  := Actions.LOAD
const CLEAR := Actions.CLEAR

#region ____title modal confirmation and labeling____
## Confirmation modal title shown before deleting a save.
const CLEAR_TITLE_MODAL := 'Delete save "filename"? This cannot be undone.'
## Confirmation modal title shown before loading a save.
const LOAD_TITLE_MODAL := 'Load save "filename"? Unsaved progress will be lost.'
## Confirmation modal title shown before overwriting a save.
const SAVE_TITLE_MODAL := 'Overwrite save "filename"? This will replace existing data.'
## Confirm button label for overwrite.
const SAVE_MODAL_CONFIRM := 'Overwrite'
## Confirm button label for load.
const LOAD_MODAL_CONFIRM := 'Load Save'
## Confirm button label for delete.
const CLEAR_MODAL_CONFIRM := 'Clear Save'
## Information save successfull
const SAVE_SUCCESS := 'Save success'
## Information autosave successfull
const AUTOSAVE_SUCCESS := 'Autosave success'
#endregion

## Supported save slot actions.
enum Actions {
	SAVE,
	LOAD,
	CLEAR
}

## Emitted when creating a manual save.
signal new_save
## Emitted when performing autosave.
signal autosave

## Determines whether UI is in load mode or save mode.
@export var is_load := false

## Container holding generated save slot rows.
@onready var _rows := $Wrapper/Body/SaveSlot/Rows
## Confirmation modal root.
@onready var _modal := $Modal
## Confirmation modal title label.
@onready var _modal_title := $Modal/Container/Title
## Confirmation modal primary action button.
@onready var _modal_confirm := $Modal/Container/Buttons/Confirm
## Button used to create a new save.
@onready var _add_save := $Wrapper/Body/AddSave
## Title header ot the save or load manager
@onready var _header_title := $Wrapper/Header/Title

## Cached currently selected save slot data.
var _save := {}

## Runtime-resolved save directory path.
var _save_directory_path: String
## Runtime-resolved save filename format.
var _save_file_format: String
## Runtime-resolved save extension.
var _save_extension: String
## Runtime-resolved autosave filename.
var _save_autosave: String

#region ____ Engine Lifecycles ____
func _init() -> void:
	if not is_in_group(GROUPNAME):
		add_to_group(GROUPNAME)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_acquire_save_settings()
	if not visibility_changed.is_connected(_on_visibility_changed):
		visibility_changed.connect(_on_visibility_changed)
	# check the instance of the header title then write the header title
	if is_instance_valid(_header_title):
		_header_title.text = HEADER_TITLE_LABEL.format({
			'name': ProjectSettings.get_setting('application/config/name')
		})
	call_deferred('acquire_managers')
#endregion

#region ____helper and utilities methods____
## Update visual on the manager
func _refresh_visual() -> void:
	if is_load:
		_add_save.hide()
	_add_save.disabled = is_load

## Loads save-related configuration from project settings.
##
## Retrieves configured save directory path, save filename format,
## and save extension values for runtime save operations.
func _acquire_save_settings() -> void:
	if ProjectSettings.has_setting(SAVE_DIRECTORY_PARAMETER):
		_save_directory_path = ProjectSettings.get_setting(SAVE_DIRECTORY_PARAMETER)
	if ProjectSettings.has_setting(SAVE_FILE_FORMAT_PARAMETER):
		_save_file_format = ProjectSettings.get_setting(SAVE_FILE_FORMAT_PARAMETER)
	if ProjectSettings.has_setting(SAVE_EXTENSION_PARAMETER):
		_save_extension = ProjectSettings.get_setting(SAVE_EXTENSION_PARAMETER)
	if ProjectSettings.has_setting(SAVE_FILE_AUTOSAVE_PARAMETER):
		_save_autosave = ProjectSettings.get_setting(SAVE_FILE_AUTOSAVE_PARAMETER)

## Builds a serialized snapshot of the current game state.
##
## Packages saveable runtime data into a dictionary structure
## suitable for writing to a save file.
##
## Return:
## - Dictionary representing current save state.
func _build_current_save_data() -> Dictionary:
	var data := Statement.saves()
	data['datetime'] = Common.timestamp()
	return data

## Creates an action button used for save slot operations.
##
## Generates a button configured for one of three actions:
## overwrite save, load save, or clear/delete save.
##
## Parameter:
## - type -> Action enum value determining button label.
##
## Return:
## - Configured Button instance.
func _factory_button_load_overwrite_or_clear(type: Actions, data: Dictionary) -> Button:
	var btn := Button.new()
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	match type:
		SAVE:
			btn.text = 'Overwrite'
		LOAD:
			btn.text = 'Load'
		CLEAR:
			btn.text = 'Delete'
	btn.pressed.connect(_on_action_pressed.bind(type, data))
	return btn

## Creates a visual save slot row from save data.
##
## Builds a row container displaying save metadata along with
## action buttons for load/save overwrite and delete operations.
##
## Parameter:
## - save -> Dictionary containing save slot metadata.
##
## Return:
## - PanelContainer representing one save slot row.
func _factory_row_save_slots(save: Dictionary) -> PanelContainer:
	if not save.is_empty():
		save = Statement.read_saves(save)
		var wrapper   := PanelContainer.new()
		var container := HBoxContainer.new()
		var btn_lists := VBoxContainer.new()
		var rich_text := RichTextLabel.new()
		container.custom_minimum_size = Vector2(0, 104)
		# write the brief information on the rich text about the save slot
		rich_text.text = _string_replacer(SAVE_SLOT_RICH_TEXT, save)
		rich_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rich_text.bbcode_enabled = true
		container.add_child(rich_text)
		# setup the button to action save or load and clear
		btn_lists.add_child(_factory_button_load_overwrite_or_clear(LOAD if is_load else SAVE, save))
		btn_lists.add_child(_factory_button_load_overwrite_or_clear(CLEAR, save))
		container.add_child(btn_lists)
		wrapper.add_child(container)
		return wrapper
	return null

## Walks through the save slot directory and collects all valid save files.
##
## Iterates all files inside the provided directory path, reads JSON save data,
## injects filename metadata into each save dictionary, and returns them as
## an array of save slot entries.
##
## Parameter:
## - dir -> Directory path containing save slot files.
##
## Return:
## - Array[Dictionary] of parsed save slot data.
func _walk_save_slots_files(dir: String) -> Array[Dictionary]:
	if _save_extension.is_empty():
		return []
	
	var results: Array[Dictionary] = []
	# Validate target directory.
	if not dir.is_empty():
		# open the directory access 
		var opened := DirAccess.open(dir)
		# Validate the opened access directory and begin walking directory entries.
		if opened != null:
			opened.list_dir_begin()
			# iterate the possibilities
			while true:
				var filename := opened.get_next()
				# End of iteration.
				if filename.is_empty():
					break
				# Only file with extensions .save, otherwise is not valid
				if not opened.current_is_dir() and filename.ends_with(_save_extension):
					var save_data := Common.json_parse(dir.path_join(filename))
					# Check only save data that is not empty
					if not save_data.is_empty():
						save_data['filename'] = filename
						results.append(save_data)
			# Close directory walker.
			opened.list_dir_end()
	return results

## Appends generated save slot rows into the UI container.
##
## Parameters:
## - data -> Array of save slot dictionaries.
func _append_row_child_save_slots(data: Array[Dictionary]) -> void:
	if not data.is_empty():
		for n: Dictionary in data:
			_rows.add_child(_factory_row_save_slots(n))

## Removes all generated save slot rows from the UI.
##
## Queues all row nodes for deletion.
func _clear_row_child_save_slots() -> void:
	if not _rows.get_children().is_empty():
		for n in _rows.get_children():
			n.queue_free()

## Creates a save file on disk.
##
## Validates save configuration, appends extension,
## writes serialized save data, and returns whether
## file creation succeeded.
##
## Parameter:
## - filename -> Target save filename.
##
## Return:
## - True if file was created, otherwise false.
func _make_save_file(filename: String) -> bool:
	if _save_directory_path.is_empty() or _save_extension.is_empty():
		return false
	# adding the extension to the filename
	if not filename.ends_with(_save_extension):
		filename += _save_extension
	# join the filepath
	var filepath := _save_directory_path.path_join(filename)
	# Prevent accidental overwrite.
	if not FileAccess.file_exists(filepath):
		var file := FileAccess.open(filepath, FileAccess.WRITE)
		# file open should be accessible
		if file != null:
			file.store_string(JSON.stringify(Statement.saves()))
		# flush the file and hide the UI
		file.flush()
		return true
	return false
#endregion

#region ____entrypoint method signals____
## Overwrites the selected save slot file.
##
## Removes the existing save file first, then creates a fresh
## save file using the standard new save workflow.
func _on_confirm_overwrite() -> void:
	if _save.has('filename'):
		_on_confirm_clear()
		_on_new_save()

## Removes the selected save slot file permanently.
##
## Deletes the selected save file from disk and refreshes
## the save slot listing.
func _on_confirm_clear() -> void:
	if _save_directory_path.is_empty():
		return
	
	if _save.has('filename'):
		var filepath := _save_directory_path.path_join(_save.filename)
		# checking the file existing of the filepath
		if FileAccess.file_exists(filepath):
			DirAccess.remove_absolute(filepath)
		# Cleanup and reset the UI.
		_save.clear()
		_on_visibility_changed()

## Loads the selected save slot data.
##
## Reads the selected save file from disk, parses its JSON
## contents into a dictionary, and stores the loaded state
## into the internal save cache for later game-state assignment.
func _on_confirm_load() -> void:
	if _save_directory_path.is_empty():
		return
	
	if _save.has('filename'):
		var filepath := _save_directory_path.path_join(_save.filename)
		# Validate file exists.
		if FileAccess.file_exists(filepath):
			# Parse save file into dictionary.
			var loaded_data := Common.json_parse(filepath)
			# Ignore invalid save data.
			if not loaded_data.is_empty():
				# Preserve filename metadata.
				loaded_data['filename'] = _save.filename
				# Replace cache with loaded save data.
				_save = loaded_data
		# Hide panel. You can use _save afterward.
		hide()

## Handles action button selection for a save slot.
##
## Stores selected save metadata, configures confirmation modal,
## and binds the appropriate confirm callback based on action type.
##
## Parameters:
## - type -> Selected Actions enum.
## - data -> Save slot metadata.
func _on_action_pressed(type: Actions, data: Dictionary) -> void:
	# transfer parameter collection into cache variable, and clear excessive signal connections
	_save = data
	# filter based on the type
	match type:
		CLEAR:
			_modal_title.text   = _string_replacer(CLEAR_TITLE_MODAL, data)
			_modal_confirm.text = CLEAR_MODAL_CONFIRM
			_modal_confirm.pressed.connect(_on_confirm_clear, CONNECT_ONE_SHOT)
		SAVE:
			_modal_title.text   = _string_replacer(SAVE_TITLE_MODAL, data)
			_modal_confirm.text = SAVE_MODAL_CONFIRM
			_modal_confirm.pressed.connect(_on_confirm_overwrite, CONNECT_ONE_SHOT)
		LOAD:
			_modal_title.text   = _string_replacer(LOAD_TITLE_MODAL, data)
			_modal_confirm.text = LOAD_MODAL_CONFIRM
			_modal_confirm.pressed.connect(_on_confirm_load, CONNECT_ONE_SHOT)
	_modal.show()

## Handles panel visibility updates.
##
## When the panel becomes visible, reads save slots and populates
## the slot rows dynamically.
##
## When hidden, clears all generated rows to prevent duplicate UI
## generation on subsequent openings.
func _on_visibility_changed() -> void:
	if _save_directory_path.is_empty():
		return
	# everytime visibility updates clear save slots and hide the modal
	_modal.hide()
	_clear_row_child_save_slots()
	_refresh_visual()
	# on visible UI process will be continue to append the child save slots
	if visible:
		# run walk data slots files
		var slots := _walk_save_slots_files(_save_directory_path)
		# check the slots contents and visibility status, if correct then append
		if not slots.is_empty():
			_append_row_child_save_slots(slots)

## Cancels the active modal confirmation.
##
## Clears cached save selection, removes pending confirm signal
## connections, and hides the modal safely.
func _on_cancel_pressed() -> void:
	# disconnect leftover signal confirm clear
	if _modal_confirm.pressed.is_connected(_on_confirm_clear):
		_modal_confirm.pressed.disconnect(_on_confirm_clear)
	# disconnect leftover signal confirm overwrite
	if _modal_confirm.pressed.is_connected(_on_confirm_overwrite):
		_modal_confirm.pressed.disconnect(_on_confirm_overwrite)
	# disconnect leftover signal confirm load
	if _modal_confirm.pressed.is_connected(_on_confirm_load):
		_modal_confirm.pressed.disconnect(_on_confirm_load)
	# clear save cache and hide modal
	_save.clear()
	_modal.hide()

## Creates a new save file.
##
## Generates a new save filename using configured file format,
## builds a save data structure, writes a new save file to disk,
## and refreshes the panel.
func _on_new_save() -> void:
	# collections format string
	var _create_save_file = _make_save_file(_string_replacer(
		_save_file_format,
		{
			'{year}'  : str(Time.get_datetime_dict_from_system().year),
			'{month}' : str(Time.get_datetime_dict_from_system().month),
			'{date}'  : str(Time.get_datetime_dict_from_system().day),
			'{hour}'  : str(Time.get_datetime_dict_from_system().hour),
			'{minute}': str(Time.get_datetime_dict_from_system().minute),
			'{second}': str(Time.get_datetime_dict_from_system().second)
		}
	))
	if _create_save_file:
		# condition when save file is success
		hide()
		get_notification_manager().push_notification_text.emit(SAVE_SUCCESS)
	else:
		pass # condition when save file is failed

## Performs autosave operation.
##
## Creates or updates the configured autosave file
## and closes the interface if successful.
func _on_autosave() -> void:
	var _create_autosave = _make_save_file(_save_autosave)
	if _create_autosave:
		# condition when save file is success
		hide()
		get_notification_manager().push_notification_text.emit(AUTOSAVE_SUCCESS)
	else:
		pass # condition when save file is failed

## Closes the save/load manager interface.
##
## Triggers persistence fade-out transition.
func _on_close_pressed() -> void:
	hidden()
#endregion
