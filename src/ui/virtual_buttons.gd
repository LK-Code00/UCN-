extends Node2D

## VirtualButtons - Container para botões touch criados dinamicamente pelo InputManager

class_name VirtualButtons

var _button_container: Node2D = null

func _ready() -> void:
	_button_container = Node2D.new()
	_button_container.name = "ButtonContainer"
	add_child(_button_container)
	
	# InputManager vai popular este container via spawn_buttons_in_scene
	InputManager.spawn_buttons_in_scene(_button_container)

func clear_buttons() -> void:
	if _button_container:
		for child in _button_container.get_children():
			child.queue_free()

func show_buttons(visible: bool) -> void:
	if _button_container:
		_button_container.visible = visible

func set_scale(scale: float) -> void:
	if _button_container:
		_button_container.scale = Vector2(scale, scale)

func set_opacity(opacity: float) -> void:
	if _button_container:
		_button_container.modulate = Color(1, 1, 1, opacity)