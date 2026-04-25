class_name Throw

#region ____error____
## Error message for invalid parameter type.
##
## Placeholder:
## - n -> Parameter name.
## - type -> Expected parameter type.
const ERROR_PARAMETER_INVALID := 'Invalid parameter `{n}` type. Expected type: `{type}`.'

## Error message for invalid instance type.
##
## Placeholder:
## - n -> Instance name.
## - type -> Expected class type.
const ERROR_INSTANCE_INVALID := 'Invalid instance `{n}`. Expected type: `{type}`.'

## Error message for empty or null value.
##
## Placeholder:
## - n -> Variable name.
const ERROR_VALUE_IS_EMPTY := 'Variable `{n}` is required and cannot be empty or null.'

## Error message when node is not inside the scene tree.
##
## Placeholder:
## - n -> Node name.
const ERROR_NODE_IS_NOT_IN_TREE := 'Node `{n}` is not in the scene tree or has been freed.'

## Error message when signal is not exists in the target node.
##
## Placeholder:
## - n -> Signal name.
## - node -> Node name.
const ERROR_SIGNAL_NOT_EXISTS := 'Signal name `{n}` from node `{node}` is not exists.'

const ERROR_NO_KEYNAME_IN_ROOT := 'Scene keyname `{n}` is not found in RootScreen.'

const ERROR_NO_KEY_IN_PROJECT_SETTING := 'Key `{n}` is not found in Project Settings'

const ERROR_NO_PACKED_SCENE := 'No packed scene is received'
#endregion

#region ____warning____
## Warning message for invalid negative number.
##
## Placeholder:
## - n -> Variable name.
const WARNING_NUMBER_LESS_THAN_ZERO := 'Invalid value for `{n}`. The value cannot be less than 0.'

## Warning message when key already exists in a collection.
##
## Placeholder:
## - n -> Key name.
## - dict -> Collection name.
const WARNING_KEY_EXISTS_IN_COLLECTION := 'Key `{n}` already exists in collection `{dict}`.'

## Warning message for invalid callable.
##
## Placeholder:
## - n -> Callable name.
const WARNING_CALLABLE_IS_NOT_VALID := 'Callable `{n}` is not valid and cannot be executed.'

## Warning message when array or list is empty.
##
## Placeholder:
## - n -> Collection name.
const WARNING_ARRAY_IS_EMPTY := 'Collection `{n}` is empty.'

## Warning message when replacing an existing persistence ID.
##
## Placeholder:
## - old -> Previous ID value.
## - new -> New ID value.
const WARNING_OLD_VALUE := 'Replace the previous id `{old}` with new value `{new}`'

## Warning message when no configuration with bus server name N
##
## Placeholder:
## - n -> bus name
const WARNING_NO_BUS_CONFIG := 'no audio bus found with name `{n}`'

## Warning message when no configuration with parameter N
##
## Placeholder:
## - n -> parameter name
const WARNING_NO_CONFIG_PARAMETER := 'no settings found with parameter `{n}`'
#endregion
