class_name Common

## Common class providing common static methods for file handling,
## string formatting, random generation, time retrieval, and environment detection.
#
## These functions are designed to support internal systems like
## console output formatting, file reading, and identifier generation.

const WINDOWS_ENV_HOSTNAME    := 'COMPUTERNAME'
const NONWINDOWS_ENV_HOSTNAME := 'HOSTNAME'

## Retrieves the system hostname.
## - Uses 'COMPUTERNAME' on Windows.
## - Uses 'HOSTNAME' on non-Windows OS.
static func hostname() -> String:
	var env_key := WINDOWS_ENV_HOSTNAME if OS.has_feature('windows') else NONWINDOWS_ENV_HOSTNAME
	var name := OS.get_environment(env_key)
	if name.is_empty():
		name = 'unknown_host'
	return name

## Returns the current or overridden system time in 'YYYY/MM/DD HH:MM' format.
##
## Parameters:
## - y -> Optional override for year.
## - m -> Optional override for month.
## - d -> Optional override for day.
## - h -> Optional override for hour.
## - mi -> Optional override for minute.
static func timestamp(y: int = -1, m: int = -1, d: int = -1, h: int = -1, mi: int = -1) -> String:
	var t := Time.get_datetime_dict_from_system()
	
	return '%04d/%02d/%02d %02d:%02d' % [
		t.year if y == -1 else y,
		t.month if m == -1 else m,
		t.day if d == -1 else d,
		t.hour if h == -1 else h,
		t.minute if mi == -1 else mi,
	]

## Loads and returns the contents of a file as a UTF-8 string.
##
## Parameter:
## - filepath -> path location to the file json
## Return:
## - File contents as String if found, oterwise is null
static func load_file(filepath: String) -> Variant:
	if FileAccess.file_exists(filepath):
		var file = FileAccess.open(filepath, FileAccess.READ)
		return file.get_as_text()
	return null

## Parses a JSON file and returns its contents as a Dictionary.
##
## Parameter:
## - file -> The path to the JSON file.
## Return:
## - Dictionary if parsed successfully, otherwise null.
static func json_parse(file: String) -> Dictionary:
	var load_file = Common.load_file(file)
	var result = JSON.parse_string(load_file) if load_file != null else {}
	return result
## Tweens class for handling and simplifying Tween operations.
##
## Provides a chainable interface to define, configure, and execute
## property-based animations on a target Node.
##
## Designed to reduce repetitive Tween setup and improve readability.

class Tweens:
	# Cached target node for tween operations.
	var _node: Node
	# Cached Tween instance.
	var _tween: Tween
	# Stores queued property modifications [property, value, duration].
	var _properties := []
	
	# Initializes the Tweens object with a target node.
	#
	# Parameter:
	# - node -> The Node that will be animated.
	func _init(node: Node) -> void:
		# validate instance node
		if not is_instance_valid(node):
			Logging.error(
				'Common.Tweens._init',
				Throw.ERROR_INSTANCE_INVALID.format({'n': 'node', 'type': 'Node'})
			)
			return
		# set the cache node
		_node = node
		# validate node is already inside the tree
		if node.is_inside_tree():
			_tween = _node.get_tree().create_tween()
	
	## Adds a property tween modification to the queue.
	##
	## Parameters:
	## - property -> The property name to animate.
	## - value -> The target value of the property.
	## - duration -> Duration of the tween in seconds.
	##
	## Return:
	## - Tweens instance for chaining.
	func do(property: String, value: Variant, duration: float) -> Tweens:
		# validate instance tween
		if not is_instance_valid(_tween):
			Logging.error(
				'Common.Tweens.do',
				Throw.ERROR_INSTANCE_INVALID.format({'n': '_tween', 'type': 'Tween'})
			)
		else:
			# append the modification to the properties
			_properties.append([property, value, duration])
		return self
	
	## Sets the tween to run in parallel mode.
	##
	## Return:
	## - Tweens instance for chaining.
	func parallel() -> Tweens:
		# validate instance tween
		if not is_instance_valid(_tween):
			Logging.error(
				'Common.Tweens.parallel',
				Throw.ERROR_INSTANCE_INVALID.format({'n': '_tween', 'type': 'Tween'})
			)
		else:
			# set the tween parallel
			_tween.set_parallel(true)
		return self
	
	## Connects a callback to be triggered when the tween finishes.
	##
	## Parameter:
	## - callback -> Callable function executed on tween completion.
	##
	## Return:
	## - Tweens instance for chaining.
	func on_finish(callback: Callable) -> Tweens:
		# validate instance tween and using callback when finish
		if not is_instance_valid(_tween):
			Logging.error(
				'Common.Tweens.parallel',
				Throw.ERROR_INSTANCE_INVALID.format({'n': '_tween', 'type': 'Tween'})
			)
		else:
			# check that callback is valid and not already connected
			if callback.is_valid() and not _tween.finished.is_connected(callback):
				_tween.finished.connect(callback)
		return self
	
	## Executes all queued tween property modifications.
	##
	## Iterates through stored properties and applies them to the Tween.
	## Logs warnings if data is invalid or incomplete.
	func run() -> void:
		# check if properties is not empty
		if _properties.is_empty():
			Logging.error('Common.Tweens.run', 'no properties set for tween animation')
			return
		# check if instance valid with tween
		if not is_instance_valid(_tween):
			Logging.warning('Common.Tweens.run', 'Tween is not created, probably _init failed to create cache node')
			return
		# iterate the properties
		for i: Array in _properties:
			# check if size is not 3
			if i.size() != 3:
				Logging.warning('Common.Tweens.run', 'property contains more or less than 3 serialize, skipped!')
				continue
			# run the tween with properties modified
			_tween.tween_property(_node, i[0], i[1], i[2])
	
	## Retrieves the internal Tween object.
	##
	## Return:
	## - Tween instance used by this class.
	func get_tween() -> Tween:
		return _tween


class BlendTree:
	var _node: AnimationTree
	var _parameters := {}
	
	func _init(node: AnimationTree) -> void:
		_node = node
	
	func toward(parameter: String, to: float, speed: float) -> BlendTree:
		var original = _node[parameter]
		_parameters[parameter] = move_toward(original, to, speed)
		return self
	
	func toward_center(parameter: String, speed: float) -> BlendTree:
		return toward(parameter, 0.0, speed)

	func toward_left(parameter: String, speed: float) -> BlendTree:
		return toward(parameter, -1.0, speed)

	func toward_right(parameter: String, speed: float) -> BlendTree:
		return toward(parameter, 1.0, speed)
	
	func run() -> void:
		for i in _parameters:
			_node[i] = _parameters[i]
