extends Node

## CameraSystem - Sistema de monitor de câmeras

class_name CameraSystem

# ============================================================================
# SINAIS
# ============================================================================

signal monitor_opened()
signal monitor_closed()
signal camera_changed(camera_id: String)
signal audio_lure_played(camera_id: String)
signal static_intensity_changed(intensity: float)

# ============================================================================
# ESTADO
# ============================================================================

var _monitor_open: bool = false
var _current_camera: String = "cam_1"
var _animatronics_on_cameras: Dictionary = {}  # {camera_id: [character_ids]}
var _static_intensity: float = 0.0
var _static_timer: float = 0.0

# Mapas de câmera disponíveis
var _camera_maps: Dictionary = {}  # {camera_id: {texture, animatronic_positions, connections}}

# Referências visuais
var _monitor_scene: Node = null
var _camera_sprite: Sprite2D = null
var _animatronic_sprites: Dictionary = {}  # {character_id: AnimatedSprite2D}
var _static_overlay: ColorRect = null
var _camera_buttons: Dictionary = {}  # {camera_id: TextureButton}
var _map_name_label: Label = null

# ============================================================================
# INICIALIZAÇÃO
# ============================================================================

func _ready() -> void:
	_load_camera_maps()
	_setup_monitor_ui()

func _load_camera_maps() -> void:
	# Carregar do resource
	var maps_resource = ResourceLoader.load("res://assets/data/camera_maps.tres")
	if maps_resource:
		_camera_maps = maps_resource.get_maps()
	else:
		_create_default_maps()

func _create_default_maps() -> void:
	# Mapas padrão baseados no UCN
	var default_maps = {
		"cam_1": {"name": "Show Stage", "texture": "res://assets/sprites/cameras/cam_1.png", "positions": {}},
		"cam_2": {"name": "Dining Area", "texture": "res://assets/sprites/cameras/cam_2.png", "positions": {}},
		"cam_3": {"name": "Pirate Cove", "texture": "res://assets/sprites/cameras/cam_3.png", "positions": {}},
		"cam_4": {"name": "West Hall", "texture": "res://assets/sprites/cameras/cam_4.png", "positions": {}},
		"cam_5": {"name": "West Hall Corner", "texture": "res://assets/sprites/cameras/cam_5.png", "positions": {}},
		"cam_6": {"name": "East Hall", "texture": "res://assets/sprites/cameras/cam_6.png", "positions": {}},
		"cam_7": {"name": "East Hall Corner", "texture": "res://assets/sprites/cameras/cam_7.png", "positions": {}},
		"cam_8": {"name": "Office", "texture": "res://assets/sprites/cameras/cam_8.png", "positions": {}},
		"cam_9": {"name": "Parts/Service", "texture": "res://assets/sprites/cameras/cam_9.png", "positions": {}},
		"cam_10": {"name": "Ventilation", "texture": "res://assets/sprites/cameras/cam_10.png", "positions": {}},
	}
	
	for id, data in default_maps:
		_camera_maps[id] = data

func _setup_monitor_ui() -> void:
	# O monitor UI é criado dinamicamente quando aberto
	pass

# ============================================================================
# CONTROLE DO MONITOR
# ============================================================================

func toggle_monitor() -> void:
	if _monitor_open:
		close_monitor()
	else:
		open_monitor()

func open_monitor() -> void:
	if _monitor_open:
		return
	
	_monitor_open = true
	monitor_opened.emit()
	
	# Criar/instanciar cena do monitor
	if not _monitor_scene:
		_monitor_scene = _create_monitor_scene()
		get_tree().root.add_child(_monitor_scene)
	else:
		_monitor_scene.visible = true
	
	_switch_camera(_current_camera)

func close_monitor() -> void:
	if not _monitor_open:
		return
	
	_monitor_open = false
	monitor_closed.emit()
	
	if _monitor_scene:
		_monitor_scene.visible = false

func is_monitor_open() -> bool:
	return _monitor_open

# ============================================================================
# CRIAÇÃO DA CENA DO MONITOR
# ============================================================================

func _create_monitor_scene() -> CanvasLayer:
	var layer = CanvasLayer.new()
	layer.layer = 50
	layer.name = "CameraMonitor"
	
	# Background do monitor (tela estática)
	var bg = ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.05, 1)
	bg.rect_min_size = Vector2(1280, 720)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(bg)
	
	# Sprite da câmera
	_camera_sprite = Sprite2D.new()
	_camera_sprite.name = "CameraView"
	_camera_sprite.position = Vector2(640, 360)
	_camera_sprite.z_index = 10
	layer.add_child(_camera_sprite)
	
	# Overlay de estática
	_static_overlay = ColorRect.new()
	_static_overlay.name = "StaticOverlay"
	_static_overlay.color = Color(1, 1, 1, 0)
	_static_overlay.rect_min_size = Vector2(1280, 720)
	_static_overlay.z_index = 20
	_static_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_static_overlay)
	
	# Shader de estática no overlay
	var static_shader = Shader.new()
	static_shader.code = """
	shader_type canvas_item;
	render_mode unshaded;
	uniform float intensity : hint_range(0, 1) = 0.0;
	uniform float time;
	void fragment() {
		vec2 uv = FRAGCOORD.xy / vec2(1280.0, 720.0);
		float noise = 0.0;
		for (int i = 0; i < 4; i++) {
			noise += sin(uv.x * 100.0 + time * 10.0 + float(i) * 3.14) * cos(uv.y * 100.0 - time * 10.0 + float(i) * 3.14);
		}
		noise = noise / 4.0 * intensity;
		COLOR = vec4(noise, noise, noise, intensity * 0.5);
	}
	"""
	var shader_mat = ShaderMaterial.new()
	shader_mat.shader = static_shader
	_static_overlay.material = shader_mat
	
	# Label do nome da câmera
	_map_name_label = Label.new()
	_map_name_label.name = "MapName"
	_map_name_label.position = Vector2(50, 50)
	_map_name_label.z_index = 30
	_map_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_map_name_label.theme_override_font_sizes.font_size = 24
	_map_name_label.add_theme_color_override("font_color", Color(0, 1, 0, 1))
	layer.add_child(_map_name_label)
	
	# Botões de navegação (1-10)
	var btn_container = HBoxContainer.new()
	btn_container.name = "CameraButtons"
	btn_container.position = Vector2(50, 650)
	btn_container.z_index = 30
	layer.add_child(btn_container)
	
	for i in range(1, 11):
		var cam_id = "cam_%d" % i
		var btn = TextureButton.new()
		btn.name = "Btn_%s" % cam_id
		btn.text = str(i)
		btn.custom_minimum_size = Vector2(60, 60)
		btn.theme_override_font_sizes.font_size = 20
		btn.pressed.connect(_on_camera_button_pressed.bind(cam_id))
		btn_container.add_child(btn)
		_camera_buttons[cam_id] = btn
	
	# Botão Audio Lure
	var lure_btn = TextureButton.new()
	lure_btn.name = "AudioLureBtn"
	lure_btn.text = "AUDIO LURE"
	lure_btn.custom_minimum_size = Vector2(200, 60)
	lure_btn.position = Vector2(1030, 650)
	lure_btn.z_index = 30
	lure_btn.pressed.connect(_on_audio_lure_pressed)
	layer.add_child(lure_btn)
	
	# Botão fechar
	var close_btn = TextureButton.new()
	close_btn.name = "CloseBtn"
	close_btn.text = "CLOSE (TAB)"
	close_btn.custom_minimum_size = Vector2(200, 60)
	close_btn.position = Vector2(1030, 50)
	close_btn.z_index = 30
	close_btn.pressed.connect(close_monitor)
	layer.add_child(close_btn)
	
	return layer

# ============================================================================
# NAVEGAÇÃO DE CÂMERAS
# ============================================================================

func _switch_camera(camera_id: String) -> void:
	if not _camera_maps.has(camera_id):
		return
	
	_current_camera = camera_id
	var map_data = _camera_maps[camera_id]
	
	# Carregar textura
	if map_data.has("texture"):
		var texture = ResourceLoader.load(map_data["texture"])
		if texture:
			_camera_sprite.texture = texture
	
	# Atualizar label
	if _map_name_label:
		_map_name_label.text = map_data.get("name", camera_id)
	
	# Atualizar botões
	for id, btn in _camera_buttons:
		btn.disabled = (id == camera_id)
	
	# Spawnar animatrônicos nesta câmera
	_spawn_animatronics_on_camera(camera_id)
	
	camera_changed.emit(camera_id)

func next_camera() -> void:
	var cameras = _camera_maps.keys()
	cameras.sort()
	var idx = cameras.find(_current_camera)
	if idx >= 0:
		var next_idx = (idx + 1) % cameras.size()
		_switch_camera(cameras[next_idx])

func previous_camera() -> void:
	var cameras = _camera_maps.keys()
	cameras.sort()
	var idx = cameras.find(_current_camera)
	if idx >= 0:
		var prev_idx = (idx - 1 + cameras.size()) % cameras.size()
		_switch_camera(cameras[prev_idx])

func go_to_camera(number: int) -> void:
	var cam_id = "cam_%d" % number
	if _camera_maps.has(cam_id):
		_switch_camera(cam_id)

func _on_camera_button_pressed(camera_id: String) -> void:
	_switch_camera(camera_id)

# ============================================================================
# ANIMATRÔNICOS NAS CÂMERAS
# ============================================================================

func set_animatronic_at_camera(character_id: String, camera_id: String) -> void:
	# Remover de câmera anterior
	for cam_id, list in _animatronics_on_cameras:
		list.erase(character_id)
	
	# Adicionar na nova
	if not _animatronics_on_cameras.has(camera_id):
		_animatronics_on_cameras[camera_id] = []
	_animatronics_on_cameras[camera_id].append(character_id)
	
	# Se estamos vendo esta câmera, spawnar visual
	if _monitor_open and camera_id == _current_camera:
		_spawn_animatronic_visual(character_id, camera_id)

func remove_animatronic_from_camera(character_id: String) -> void:
	for cam_id, list in _animatronics_on_cameras:
		if list.erase(character_id):
			# Remover visual se na câmera atual
			if _monitor_open and cam_id == _current_camera:
				_despawn_animatronic_visual(character_id)
			break

func _spawn_animatronics_on_camera(camera_id: String) -> void:
	if not _animatronics_on_cameras.has(camera_id):
		return
	
	for char_id in _animatronics_on_cameras[camera_id]:
		_spawn_animatronic_visual(char_id, camera_id)

func _spawn_animatronic_visual(character_id: String, camera_id: String) -> void:
	if _animatronic_sprites.has(character_id):
		return  # Já spawnado
	
	var map_data = _camera_maps[camera_id]
	var positions = map_data.get("positions", {})
	var pos = positions.get(character_id, Vector2(640, 360))
	
	var sprite = AnimatedSprite2D.new()
	sprite.name = "Anim_%s" % character_id
	sprite.position = pos
	sprite.z_index = 15
	
	# Carregar frames da câmera
	var frames_path = "res://assets/sprites/animatronics/%s/camera.tres" % character_id
	var frames = ResourceLoader.load(frames_path)
	if frames:
		sprite.frames = frames
		sprite.animation = "idle"
	
	_camera_sprite.add_child(sprite)
	_animatronic_sprites[character_id] = sprite

func _despawn_animatronic_visual(character_id: String) -> void:
	if _animatronic_sprites.has(character_id):
		var sprite = _animatronic_sprites[character_id]
		sprite.queue_free()
		_animatronic_sprites.erase(character_id)

func _despawn_all_animatronics() -> void:
	for char_id, sprite in _animatronics_on_cameras:
		sprite.queue_free()
	_animatronic_sprites.clear()

# ============================================================================
# AUDIO LURE
# ============================================================================

func _on_audio_lure_pressed() -> void:
	if OfficeSystems.activate_audio_lure(_current_camera):
		audio_lure_played.emit(_current_camera)
		AudioManager.play_sfx("audio_lure_activate")

# ============================================================================
# ESTÁTICA/RUÍDO
# ============================================================================

func _process(delta: float) -> void:
	if not _monitor_open:
		return
	
	# Atualizar shader de estática
	if _static_overlay and _static_overlay.material:
		(_static_overlay.material as ShaderMaterial).set_shader_parameter("time", Time.get_ticks_msec() / 1000.0)
		(_static_overlay.material as ShaderMaterial).set_shader_parameter("intensity", _static_intensity)
	
	# Calcular intensidade baseada em animatrônicos próximos
	_update_static_intensity()

func _update_static_intensity() -> void:
	var intensity = 0.0
	
	# Verificar animatrônicos na câmera atual
	if _animatronics_on_cameras.has(_current_camera):
		intensity += _animatronics_on_cameras[_current_camera].size() * 0.15
	
	# Verificar animatrônicos no escritório (portas/dutos)
	if OfficeSystems.is_door_closed(0) or OfficeSystems.is_door_closed(1):
		intensity += 0.1
	
	_static_intensity = clamp(intensity, 0.0, 1.0)
	static_intensity_changed.emit(_static_intensity)

# ============================================================================
# GETTERS
# ============================================================================

func get_current_camera() -> String:
	return _current_camera

func get_animatronics_on_camera(camera_id: String) -> Array[String]:
	return _animatronics_on_cameras.get(camera_id, [])

func get_all_cameras() -> Array[String]:
	var cams = _camera_maps.keys()
	cams.sort()
	return cams