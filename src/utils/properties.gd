class_name Properties

## Simple static method to define property include with hint and it's hint_string
static func property_object(
	name: String,
	type: int,
	hint := PROPERTY_HINT_NONE,
	hint_string := '',
	usage := PROPERTY_USAGE_DEFAULT
) -> Dictionary:
	return {
		'name'       : name,
		'type'       : type,
		'hint'       : hint,
		'hint_string': hint_string,
		'usage'      : usage
	}

## Simple static method to define property as group only
static func properties_group(name: String) -> Dictionary:
	return {
		'name' : name,
		'type' : TYPE_NIL,
		'usage': PROPERTY_USAGE_GROUP
	}

## Static funciton to create property lists
static func make_property_lists(properties_type: Array, order := -1) -> Array:
	var prop := []
	# iterate the value of the range number of properties
	for item in properties_type:
		var hint_type   = PROPERTY_HINT_NONE if not item.has('hint_type') else item.hint_type
		var hint_string = '' if not item.has('hint_string') else item.hint_string
		var keyname := '%s/%s' % [item.prefix, item.name]
		# filter if order itself is absolute number then create endfix with number
		if order >= 0:
			keyname = '%s_%d/%s' % [item.prefix, order, item.name]
		# append to lists properties
		prop.append(Properties.property_object(keyname, item.type, hint_type, hint_string))
	# return the lists after iteration complete
	return prop

static func get_property_object(object: Array[Dictionary], prefix: String, property_name: StringName) -> Variant:
	var result = Properties.split_and_get_property(object, prefix, property_name)
	
	if result != null:
		return object[result.index][result.key]
	return null

static func split_and_get_property(object: Array[Dictionary], prefix: String, property_name: StringName) -> Variant:
	if property_name.begins_with(prefix):
		var parts := property_name.split('/')
		
		if parts.size() == 2:
			var index := int(parts[0].replace(prefix, '')) - 1
			var key   := parts[1]
			
			# Validation of the index number and it's contains
			if index >= 0 and index < object.size() and object[index].has(key):
				return {
					'index': index,
					'key'  : key
				}
	return null

static func array_adapter(arr: Array, len: int, factory: Callable) -> Array:
	var tmp := arr.duplicate(true)
	
	while tmp.size() < len:
		tmp.append(factory.call())
		
	while tmp.size() > len:
		tmp.pop_back()
	
	return tmp
