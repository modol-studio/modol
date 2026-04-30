@tool
extends PersistenceManager
class_name NotificationManager

## Group name used for tree-wide lookup and broadcasts.
const GROUPNAME := 'notification_manager'

signal push_notification_text(value: String)
signal push_notification_content(value: String, img: Texture2D)

@export_range(1.0, 5.0, .25) var notification_timeout := 3.0

# Called when the node enters the scene tree for the first time.
func _init() -> void:
	if not is_in_group(GROUPNAME):
		add_to_group(GROUPNAME)

func _ready() -> void:
	if not push_notification_content.is_connected(_on_push_notification_content):
		push_notification_content.connect(_on_push_notification_content)
	if not push_notification_text.is_connected(_on_push_notification_text):
		push_notification_text.connect(_on_push_notification_text)
	call_deferred('_clear_notification')

func _clear_notification() -> void:
	for c in get_children():
		c.queue_free()

func _hide_when_empty() -> void:
	if get_children().is_empty():
		hidden()

func _fade_panel(node: PanelContainer, fade_in: bool, callback = null) -> void:
	Common.Tweens.new(
		node
	).do(
		'modulate',
		COLOR_SOLID if fade_in else COLOR_ALPHA,
		.25
	).on_finish(
		func(): if callback is Callable and callback.is_valid(): callback.call()
	).run()

func _fly_notification(node: Control) -> void:
	if not is_instance_valid(node):
		return
	shown()
	var panel_container := PanelContainer.new()
	panel_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_container.modulate = COLOR_ALPHA
	panel_container.add_child(node)
	add_child(panel_container)
	_fade_panel(panel_container, true)
	# set the timeout delay before removed from memory
	await Transmitter.delay(notification_timeout).timeout
	_fade_panel(panel_container, false, panel_container.queue_free)

func _on_push_notification_text(value: String) -> void:
	if value.is_empty():
		return
	# create label and set value text
	var label = Label.new()
	label.text = value
	# fly immediately
	call_deferred('_fly_notification', label)

func _on_push_notification_content(value: String, img: Texture2D) -> void:
	if value.is_empty() or not img:
		return
	
	# create image node
	var image = TextureRect.new()
	image.custom_minimum_size = Vector2(56.0, 56.0)
	image.expand_mode = TextureRect.EXPAND_FIT_HEIGHT_PROPORTIONAL
	image.texture = img
	# create text rich node
	var text = RichTextLabel.new()
	text.bbcode_enabled = true
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# create columns node
	var column = HBoxContainer.new()
	column.add_child(image)
	column.add_child(text)
	# fly immediately
	call_deferred('_fly_notification', column)
