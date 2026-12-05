extends Node

## InputManager - Mapeamento de input PC → Android (Touch/Gamepad)
## Mapeia: Keyboard/Mouse do Clickteam → InputEvent + Virtual Buttons

class_name InputManager

# ============================================================================
# ACTION NAMES (InputMap actions)
# ============================================================================

# Navegação menus
const ACTION_UI_UP = "ui_up"
const ACTION_UI_DOWN = "ui_down"
const ACTION_UI_LEFT = "ui_left"
const ACTION_UI_RIGHT = "ui_right"
const ACTION_UI_SELECT = "ui_select"
const ACTION_UI_CANCEL = "ui_cancel"
const ACTION_UI_PAGE_UP = "ui_page_up"
const ACTION_UI_PAGE_DOWN = "ui_page_down"

# Gameplay - Escritório
const ACTION_DOOR_LEFT = "door_left"
const ACTION_DOOR_RIGHT = "door_right"
const ACTION_LIGHT_LEFT = "light_left"
const ACTION_LIGHT_RIGHT = "light_right"
const ACTION_MONITOR = "monitor"
const ACTION_MONITOR_UP = "monitor_up"
const ACTION_MONITOR_DOWN = "monitor_down"
const ACTION_MONITOR_LEFT = "monitor_left"
const ACTION_MONITOR_RIGHT = "monitor_right"
const ACTION_AUDIO_LURE = "audio_lure"
const ACTION_VENTILATE = "ventilate"
const ACTION_HEATER = "heater"

# Gameplay - Câmeras (seleção rápida 1-9)
const ACTION_CAM_1 = "cam_1"
const ACTION_CAM_2 = "cam_2"
const ACTION_CAM_3 = "cam_3"
const ACTION_CAM_4 = "cam_4"
const ACTION_CAM_5 = "cam_5"
const ACTION_CAM_6 = "cam_6"
const ACTION_CAM_7 = "cam_7"
const ACTION_CAM_8 = "cam_8"
const ACTION_CAM_9 = "cam_9"

# Sistema
const ACTION_PAUSE = "pause"
const ACTION_SKIP_CUTSCENE = "skip_cutscene"

# ============================================================================
# VIRTUAL BUTTON LAYOUT
# ============================================================================

var _touch_layout: Dictionary = {}
var _button_nodes: Dictionary = {}  # action_name -> TouchScreenButton
var _haptic_enabled: bool = true
var _button_scale: float = 1.0
var _button_opacity: float = 0.8

# Estado de input
var _action_states: Dictionary = {}  # action_name -> pressed (bool)
var _action_strength: Dictionary = {}  # action_name -> strength (0.0-1.0)

# Sinais
signal action_pressed(action: String)
signal action_released(action: String)
signal layout_changed(layout_name: String)

# ============================================================================
# INICIALIZAÇÃO
# ============================================================================

func _ready() -> void:
	_setup_default_input_map()
	_load_layout_settings()
	_create_virtual_buttons()

func _setup_default_input_map() -> void:
	# Teclado (PC original)
	InputMap.action_add_event(ACTION_UI_UP, InputEventKey.new().set(keycode=KEY_W))
	InputMap.action_add_event(ACTION_UI_UP, InputEventKey.new().set(keycode=KEY_UP))
	InputMap.action_add_event(ACTION_UI_DOWN, InputEventKey.new().set(keycode=KEY_S))
	InputMap.action_add_event(ACTION_UI_DOWN, InputEventKey.new().set(keycode=KEY_DOWN))
	InputMap.action_add_event(ACTION_UI_LEFT, InputEventKey.new().set(keycode=KEY_A))
	InputMap.action_add_event(ACTION_UI_LEFT, InputEventKey.new().set(keycode=KEY_LEFT))
	InputMap.action_add_event(ACTION_UI_RIGHT, InputEventKey.new().set(keycode=KEY_D))
	InputMap.action_add_event(ACTION_UI_RIGHT, InputEventKey.new().set(keycode=KEY_RIGHT))
	InputMap.action_add_event(ACTION_UI_SELECT, InputEventKey.new().set(keycode=KEY_SPACE))
	InputMap.action_add_event(ACTION_UI_SELECT, InputEventKey.new().set(keycode=KEY_ENTER))
	InputMap.action_add_event(ACTION_UI_CANCEL, InputEventKey.new().set(keycode=KEY_ESCAPE))
	InputMap.action_add_event(ACTION_UI_CANCEL, InputEventKey.new().set(keycode=KEY_BACKSPACE))
	
	# Gameplay teclado
	InputMap.action_add_event(ACTION_DOOR_LEFT, InputEventKey.new().set(keycode=KEY_Q))
	InputMap.action_add_event(ACTION_DOOR_RIGHT, InputEventKey.new().set(keycode=KEY_E))
	InputMap.action_add_event(ACTION_LIGHT_LEFT, InputEventKey.new().set(keycode=KEY_Z))
	InputMap.action_add_event(ACTION_LIGHT_RIGHT, InputEventKey.new().set(keycode=KEY_C))
	InputMap.action_add_event(ACTION_MONITOR, InputEventKey.new().set(keycode=KEY_TAB))
	InputMap.action_add_event(ACTION_MONITOR, InputEventKey.new().set(keycode=KEY_M))
	InputMap.action_add_event(ACTION_AUDIO_LURE, InputEventKey.new().set(keycode=KEY_SHIFT))
	InputMap.action_add_event(ACTION_VENTILATE, InputEventKey.new().set(keycode=KEY_V))
	InputMap.action_add_event(ACTION_HEATER, InputEventKey.new().set(keycode=KEY_H))
	
	# Câmeras 1-9
	for i in range(1, 10):
		action = "cam_%d" % i
		InputMap.action_add_event(action, InputEventKey.new().set(keycode=KEY_1 + i - 1))
	
	InputMap.action_add_event(ACTION_PAUSE, InputEventKey.new().set(keycode=KEY_ESCAPE))
	InputMap.action_add_event(ACTION_PAUSE, InputEventKey.new().set(keycode=KEY_P))
	InputMap.action_add_event(ACTION_SKIP_CUTSCENE, InputEventKey.new().set(keycode=KEY_SPACE))

	# Gamepad (mapeamento padrão SDL)
	InputMap.action_add_event(ACTION_UI_UP, InputEventJoypadButton.new().set(button_index=JOY_DPAD_UP))
	InputMap.action_add_event(ACTION_UI_DOWN, InputEventJoypadButton.new().set(button_index=JOY_DPAD_DOWN))
	InputMap.action_add_event(ACTION_UI_LEFT, InputEventJoypadButton.new().set(button_index=JOY_DPAD_LEFT))
	InputMap.action_add_event(ACTION_UI_RIGHT, InputEventJoypadButton.new().set(button_index=JOY_DPAD_RIGHT))
	InputMap.action_add_event(ACTION_UI_SELECT, InputEventJoypadButton.new().set(button_index=JOY_A))
	InputMap.action_add_event(ACTION_UI_CANCEL, InputEventJoypadButton.new().set(button_index=JOY_B))
	
	InputMap.action_add_event(ACTION_DOOR_LEFT, InputEventJoypadButton.new().set(button_index=JOY_L))
	InputMap.action_add_event(ACTION_DOOR_RIGHT, InputEventJoypadButton.new().set(button_index=JOY_R))
	InputMap.action_add_event(ACTION_LIGHT_LEFT, InputEventJoypadButton.new().set(button_index=JOY_L2))
	InputMap.action_add_event(ACTION_LIGHT_RIGHT, InputEventJoypadButton.new().set(button_index=JOY_R2))
	InputMap.action_add_event(ACTION_MONITOR, InputEventJoypadButton.new().set(button_index=JOY_Y))
	InputMap.action_add_event(ACTION_AUDIO_LURE, InputEventJoypadButton.new().set(button_index=JOY_X))
	InputMap.action_add_event(ACTION_VENTILATE, InputEventJoypadButton.new().set(button_index=JOY_L3))
	InputMap.action_add_event(ACTION_HEATER, InputEventJoypadButton.new().set(button_index=JOY_R3))
	InputMap.action_add_event(ACTION_PAUSE, InputEventJoypadButton.new().set(button_index=JOY_START))
	
	# Analog sticks para navegação menus
	InputMap.action_add_event(ACTION_UI_UP, InputEventJoypadMotion.new().set(axis=JOY_AXIS_1, axis_value=-1.0))
	InputMap.action_add_event(ACTION_UI_DOWN, InputEventJoypadMotion.new().set(axis=JOY_AXIS_1, axis_value=1.0))
	InputMap.action_add_event(ACTION_UI_LEFT, InputEventJoypadMotion.new().set(axis=JOY_AXIS_0, axis_value=-1.0))
	InputMap.action_add_event(ACTION_UI_RIGHT, InputEventJoypadMotion.new().set(axis=JOY_AXIS_0, axis_value=1.0))

func _load_layout_settings() -> void:
	# Carregar do GameManager.settings
	var settings = GameManager.settings
	_haptic_enabled = settings.get("input/haptic_feedback", true)
	_button_scale = settings.get("input/touch_button_scale", 1.0)
	_button_opacity = settings.get("input/touch_button_opacity", 0.8)
	
	var layout_name = settings.get("input/touch_layout", "default")
	load_layout(layout_name)

func _create_virtual_buttons() -> void:
	# Será chamado quando a cena de jogo carregar
	# Os botões são criados dinamicamente baseados no layout ativo
	pass

# ============================================================================
# LAYOUTS DE BOTÕES TOUCH
# ============================================================================

func get_available_layouts() -> Dictionary:
	return {
		"default": _create_default_layout(),
		"compact": _create_compact_layout(),
		"left_handed": _create_left_handed_layout(),
		"right_handed": _create_right_handed_layout(),
		"tablet": _create_tablet_layout(),
	}

func _create_default_layout() -> Dictionary:
	# Layout padrão: Esquerda | Centro | Direita
	return {
		"name": "default",
		"display_name": "Padrão (3 colunas)",
		"buttons": [
			# Coluna esquerda
			{"action": ACTION_DOOR_LEFT, "rect": Rect2(20, 300, 120, 120), "icon": "door_left", "haptic": "heavy"},
			{"action": ACTION_LIGHT_LEFT, "rect": Rect2(20, 440, 120, 120), "icon": "light_left", "haptic": "medium"},
			{"action": ACTION_MONITOR, "rect": Rect2(20, 580, 120, 120), "icon": "monitor", "haptic": "light"},
			
			# Coluna centro
			{"action": ACTION_AUDIO_LURE, "rect": Rect2(540, 580, 200, 120), "icon": "audio_lure", "haptic": "medium"},
			{"action": ACTION_VENTILATE, "rect": Rect2(540, 440, 200, 120), "icon": "vent", "haptic": "light"},
			
			# Coluna direita
			{"action": ACTION_DOOR_RIGHT, "rect": Rect2(1140, 300, 120, 120), "icon": "door_right", "haptic": "heavy"},
			{"action": ACTION_LIGHT_RIGHT, "rect": Rect2(1140, 440, 120, 120), "icon": "light_right", "haptic": "medium"},
			{"action": ACTION_HEATER, "rect": Rect2(1140, 580, 120, 120), "icon": "heater", "haptic": "light"},
		]
	}

func _create_compact_layout() -> Dictionary:
	return {
		"name": "compact",
		"display_name": "Compacto",
		"buttons": [
			{"action": ACTION_DOOR_LEFT, "rect": Rect2(10, 500, 100, 100), "icon": "door_left"},
			{"action": ACTION_LIGHT_LEFT, "rect": Rect2(120, 500, 100, 100), "icon": "light_left"},
			{"action": ACTION_MONITOR, "rect": Rect2(230, 500, 100, 100), "icon": "monitor"},
			{"action": ACTION_AUDIO_LURE, "rect": Rect2(540, 500, 140, 100), "icon": "audio_lure"},
			{"action": ACTION_VENTILATE, "rect": Rect2(690, 500, 140, 100), "icon": "vent"},
			{"action": ACTION_DOOR_RIGHT, "rect": Rect2(1180, 500, 100, 100), "icon": "door_right"},
			{"action": ACTION_LIGHT_RIGHT, "rect": Rect2(1070, 500, 100, 100), "icon": "light_right"},
			{"action": ACTION_HEATER, "rect": Rect2(960, 500, 100, 100), "icon": "heater"},
		]
	}

func _create_left_handed_layout() -> Dictionary:
	l = _create_default_layout()
	# Espelhar horizontalmente
	for btn in l["buttons"]:
		btn["rect"].position.x = 1280 - btn["rect"].position.x - btn["rect"].size.x
	l["name"] = "left_handed"
	l["display_name"] "Canhoto"
	return l

func _create_right_handed_layout() -> Dictionary:
	return _create_default_layout()

func _create_tablet_layout() -> Dictionary:
	return {
		"name": "tablet",
		"display_name": "Tablet (maior)",
		"buttons": [
			{"action": ACTION_DOOR_LEFT, "rect": Rect2(40, 400, 180, 180), "icon": "door_left"},
			{"action": ACTION_LIGHT_LEFT, "rect": Rect2(40, 600, 180, 180), "icon": "light_left"},
			{"action": ACTION_MONITOR, "rect": Rect2(40, 800, 180, 180), "icon": "monitor"},
			{"action": ACTION_AUDIO_LURE, "rect": Rect2(550, 700, 300, 180), "icon": "audio_lure"},
			{"action": ACTION_VENTILATE, "rect": Rect2(550, 900, 300, 180), "icon": "vent"},
			{"action": ACTION_DOOR_RIGHT, "rect": Rect2(1060, 400, 180, 180), "icon": "door_right"},
			{"action": ACTION_LIGHT_RIGHT, "rect": Rect2(1060, 600, 180, 180), "icon": "light_right"},
			{"action": ACTION_HEATER, "rect": Rect2(1060, 800, 180, 180), "icon": "heater"},
		]
	}

func load_layout(layout_name: String) -> bool:
	var layouts = get_available_layouts()
	if not layouts.has(layout_name):
		return false
	
	_touch_layout = layouts[layout_name]
	_rebuild_virtual_buttons()
	
	GameManager.set_setting("input/touch_layout", layout_name)
	layout_changed.emit(layout_name)
	return true

func _rebuild_virtual_buttons() -> void:
	# Remover botões antigos
	for btn in _button_nodes.values():
		btn.queue_free()
	_button_nodes.clear()
	
	# Criar novos (será feito quando a cena estiver pronta via _spawn_buttons_in_scene)
	pass

func spawn_buttons_in_scene(parent: Node) -> void:
	"""Cria os botões virtuais na cena atual"""
	_rebuild_virtual_buttons()
	
	for btn_data in _touch_layout["buttons"]:
		var btn = TouchScreenButton.new()
		btn.name = "VirtualBtn_%s" % btn_data["action"]
		
		# Configurar rect (escalado)
		var rect = btn_data["rect"]
		btn.rect_position = rect.position * _button_scale
		btn.rect_size = rect.size * _button_scale
		btn.rect_scale = Vector2(_button_scale, _button_scale)
		
		# Aparência
		btn.modulate = Color(1, 1, 1, _button_opacity)
		btn.visible = true
		
		# Ícone (se existir)
		if btn_data.has("icon"):
			var texture = _get_button_texture(btn_data["icon"])
			if texture:
				btn.texture_normal = texture
		
		# Feedback háptico
		btn.passby_press = true  # Pressionar ao entrar no rect
		
		# Conectar sinais
		btn.pressed.connect(_on_virtual_button_pressed.bind(btn_data["action"]))
		btn.released.connect(_on_virtual_button_released.bind(btn_data["action"]))
		
		parent.add_child(btn)
		_button_nodes[btn_data["action"]] = btn

func _get_button_texture(icon_name: String) -> Texture2D:
	# Carregar textura do ícone
	return ResourceLoader.load("res://assets/sprites/ui/icons/%s.png" % icon_name)

func _on_virtual_button_pressed(action: String) -> void:
	_action_states[action] = true
	_action_strength[action] = 1.0
	action_pressed.emit(action)
	
	if _haptic_enabled:
		_trigger_haptic(action)

func _on_virtual_button_released(action: String) -> void:
	_action_states[action] = false
	_action_strength[action] = 0.0
	action_released.emit(action)

func _trigger_haptic(action: String) -> void:
	# Feedback háptico baseado na ação
	var intensity_map = {
		ACTION_DOOR_LEFT: 1.0,
		ACTION_DOOR_RIGHT: 1.0,
		ACTION_LIGHT_LEFT: 0.5,
		ACTION_LIGHT_RIGHT: 0.5,
		ACTION_MONITOR: 0.3,
		ACTION_AUDIO_LURE: 0.7,
		ACTION_VENTILATE: 0.3,
		ACTION_HEATER: 0.3,
	}
	var intensity = intensity_map.get(action, 0.5)
	# Godot 4: Engine.vibrate_handheld(duration_ms, intensity)
	Engine.vibrate_handheld(50, intensity)

# ============================================================================
# CONSULTA DE ESTADO
# ============================================================================

func is_action_pressed(action: String) -> bool:
	# Verificar virtual buttons primeiro
	if _action_states.has(action):
		return _action_states[action]
	
	# Fallback para InputMap (teclado/gamepad)
	return Input.is_action_pressed(action)

func is_action_just_pressed(action: String) -> bool:
	return Input.is_action_just_pressed(action)

func is_action_just_released(action: String) -> bool:
	return Input.is_action_just_released(action)

func get_action_strength(action: String) -> float:
	if _action_strength.has(action):
		return _action_strength[action]
	return Input.get_action_strength(action)

func get_action_vector2d(action_x_neg: String, action_x_pos: String, 
                          action_y_neg: String, action_y_pos: String) -> Vector2:
	var x = 0.0
	var y = 0.0
	
	if is_action_pressed(action_x_neg): x -= 1.0
	if is_action_pressed(action_x_pos): x += 1.0
	if is_action_pressed(action_y_neg): y -= 1.0
	if is_action_pressed(action_y_pos): y += 1.0
	
	return Vector2(x, y).clamp(1.0)

# ============================================================================
# CONFIGURAÇÕES RUNTIME
# ============================================================================

func set_button_scale(scale: float) -> void:
	_button_scale = clamp(scale, 0.5, 2.0)
	_update_button_visuals()

func set_button_opacity(opacity: float) -> void:
	_button_opacity = clamp(opacity, 0.2, 1.0)
	_update_button_visuals()

func set_haptic_enabled(enabled: bool) -> void:
	_haptic_enabled = enabled

func _update_button_visuals() -> void:
	for action, btn in _button_nodes:
		btn.rect_scale = Vector2(_button_scale, _button_scale)
		btn.modulate = Color(1, 1, 1, _button_opacity)

func show_buttons(visible: bool) -> void:
	for btn in _button_nodes.values():
		btn.visible = visible

# ============================================================================
# PRESETS DE CONTROLE
# ============================================================================

func apply_preset(preset: String) -> void:
	match preset:
		"classic":
			# Mapeamento clássico do UCN PC
			_load_classic_mapping()
		"modern":
			# Mapeamento moderno (WASD + mouse)
			_load_modern_mapping()
		"accessibility":
			# Botões maiores, haptic forte
			set_button_scale(1.5)
			set_button_opacity(1.0)
			set_haptic_enabled(true)

func _load_classic_mapping() -> void:
	# Já é o padrão no _setup_default_input_map
	pass

func _load_modern_mapping() -> void:
	# WASD para movimento, mouse para câmeras
	# Requer suporte a mouse no Android (não recomendado)
	pass