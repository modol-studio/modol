extends Area2D
class_name Controller1Axis

## Controller1Axis is a custom input controller that detects mouse
## movement along a single axis (X or Y) when the user clicks and
## holds within its area. It calculates a smoothed axis force based on mouse velocity,
## with options for sensitivity, inversion, and cursor capture.

## Input action name used for click/hold interaction.
const CLICK_ACTION := 'clicked'
## Acceleration factor used for smoothing axis force interpolation.
const ACCELERATION := 10.0
## Constants for axis selection X
const AXIS_X := Axis.X
## Constants for axis selection Y
const AXIS_Y := Axis.Y

## Enumeration for axis selection (X or Y).
enum Axis{
	X, ## Horizontal axis
	Y  ## Vertical axis
}
## Unique identifier for this controller.
@export var id_name := ''
## Sensitivity value used to normalize mouse velocity (higher = less sensitive).
@export var sensitivity := 300.0
## Maximum velocity clamp for axis force.
@export var max_velocity := 5.0
## Axis used for calculation ('X' or 'Y').
@export var axis := Axis.X
## Determines whether the axis input should be inverted.
@export var inverted := true
## Determines whether the mouse cursor should be captured during interaction.
@export var capture_cursor := true

## Internal flag indicating whether the controller is ready to receive input.
var _is_event_ready := false
## Internal flag indicating whether the click/hold state is active.
var _is_hold := false
## Cached axis force value calculated from input.
var _axis_force := 0.0

## Called when the node enters the scene tree for the first time.
##
## Connects mouse enter and exit signals for interaction readiness.
func _ready() -> void:
	if not mouse_entered.is_connected(_on_mouse_entered):
		mouse_entered.connect(_on_mouse_entered)
	if not mouse_exited.is_connected(_on_mouse_exited):
		mouse_exited.connect(_on_mouse_exited)

## Called when the node is removed from the scene tree.
func _exit_tree() -> void:
	if capture_cursor:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

## Called every frame to process input and calculate axis force.
##
## Handles:
## - Click/hold detection
## - Mouse velocity normalization
## - Axis filtering (X/Y)
## - Inversion and clamping
## - Smooth interpolation using acceleration
##
## Parameter:
## - delta -> Frame delta time.
func _process(delta: float) -> void:
	# start hold when input is pressed and controller is ready
	if _is_event_ready and Input.is_action_just_pressed(CLICK_ACTION):
		_is_hold = true
	
	if _is_hold:
		if Input.is_action_pressed(CLICK_ACTION):
			# optionally capture mouse cursor
			if capture_cursor:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			# calculate normalized mouse velocity
			var mouse_velocity := Input.get_last_mouse_velocity()
			var safe_sensitivity := max(sensitivity, 0.001)
			var normalized : Vector2 = mouse_velocity / safe_sensitivity
			# select axis component (X or Y)
			var axis_normalized := normalized.x if axis == Axis.X else normalized.y
			# apply inversion and clamp to max velocity range
			var calculated_vel := clampf(
				axis_normalized if not inverted else -axis_normalized,
				-max_velocity,
				max_velocity
			)
			# smooth interpolation toward target velocity
			_axis_force = lerpf(_axis_force, calculated_vel, delta * ACCELERATION)
		
		# stop hold when input is released
		elif Input.is_action_just_released(CLICK_ACTION):
			if capture_cursor:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_is_hold = false
			_is_event_ready = false
	# decay axis force when not holding
	else:
		var t := clampf(delta * ACCELERATION, 0.0, 1.0)
		_axis_force = lerpf(_axis_force, 0.0, t)

## Triggered when the mouse enters the Area2D.
##
## Enables input readiness if not currently holding.
func _on_mouse_entered() -> void:
	if not _is_hold:
		_is_event_ready = true

## Triggered when the mouse exits the Area2D.
##
## Disables input readiness if not currently holding.
func _on_mouse_exited() -> void:
	if not _is_hold:
		_is_event_ready = false

## Returns the current axis force value.
##
## Return:
## - Float representing the smoothed axis force.
func get_axis_force() -> float:
	return _axis_force

## Returns whether the controller is currently in hold state.
##
## Return:
## - true if holding input, otherwise false.
func is_hold() -> bool:
	return _is_hold

## Returns whether the controller is ready to receive input events.
##
## Return:
## - true if ready, otherwise false.
func is_event_ready() -> bool:
	return _is_event_ready
