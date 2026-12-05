extends Node2D

## Settings - Configurações completas do jogo

@onready var _graphics_content: VBoxContainer = $CategoryTabs/GraphicsTab/GraphicsScroll/GraphicsContent
@onready var _audio_content: VBoxContainer = $CategoryTabs/AudioTab/AudioScroll/AudioContent
@onready var _controls_content: VBoxContainer = $CategoryTabs/ControlsTab/ControlsScroll/ControlsContent
@onready var _gameplay_content: VBoxContainer = $CategoryTabs/GameplayTab/GameplayScroll/GameplayContent
@onready var _accessibility_content: VBoxContainer = $CategoryTabs/AccessibilityTab/AccessibilityScroll/AccessibilityContent
@onready var _btn_back: TextureButton = $BottomBar/BtnBack
@onready var _btn_defaults: TextureButton = $BottomBar/BtnDefaults

func _ready() -> void:
	_setup_buttons()
	_build_all_categories()
	InputManager.show_buttons(true)

func _setup_buttons() -> void:
	_btn_back.pressed.connect(_on_back_pressed)
	_btn_defaults.pressed.connect(_on_defaults_pressed)

func _build_all_categories() -> void:
	_build_graphics()
	_build_audio()
	_build_controls()
	_build_gameplay()
	_build_accessibility()

# ============================================================================
# GRAPHICS
# ============================================================================

func _build_graphics() -> void:
	for child in _graphics_content.get_children():
		child.queue_free()
	
	_add_section_header(_graphics_content, "QUALITY PRESET")
	_add_combo_setting(_graphics_content, "graphics/quality_preset", "Quality Preset", 
		["Low (30 FPS)", "Medium (60 FPS)", "High (60 FPS + Effects)", "Custom"], 
		func(v): _apply_quality_preset(v))
	
	_add_section_header(_graphics_content, "DISPLAY")
	_add_bool_setting(_graphics_content, "graphics/vsync", "V-Sync")
	_add_slider_setting(_graphics_content, "graphics/fps_cap", "FPS Cap", 0, 120, 1, 
		"0 = Uncapped", func(v): Engine.max_fps = int(v) if v > 0 else 0)
	
	_add_section_header(_graphics_content, "EFFECTS")
	_add_bool_setting(_graphics_content, "graphics/scanlines", "Scanlines (CRT Effect)")
	_add_slider_setting(_graphics_content, "graphics/scanline_intensity", "Scanline Intensity", 0.0, 1.0, 0.05)
	_add_bool_setting(_graphics_content, "graphics/crt_shader", "CRT Shader (Vignette + Noise)")
	_add_bool_setting(_graphics_content, "graphics/vignette", "Vignette")
	
	_add_section_header(_graphics_content, "RESOLUTION")
	_add_combo_setting(_graphics_content, "graphics/render_scale", "Render Scale", 
		["50%", "75%", "100% (Native)", "125%", "150%"], 
		func(v): _apply_render_scale(v))

# ============================================================================
# AUDIO
# ============================================================================

func _build_audio() -> void:
	for child in _audio_content.get_children():
		child.queue_free()
	
	_add_section_header(_audio_content, "VOLUME")
	_add_slider_setting(_audio_content, "audio/master_volume", "Master Volume", 0.0, 1.0, 0.05, 
		"", func(v): AudioManager.set_bus_volume("Master", AudioManager.linear_to_db(v)))
	_add_slider_setting(_audio_content, "audio/music_volume", "Music Volume", 0.0, 1.0, 0.05, 
		"", func(v): AudioManager.set_bus_volume("Music", AudioManager.linear_to_db(v)))
	_add_slider_setting(_audio_content, "audio/sfx_volume", "SFX Volume", 0.0, 1.0, 0.05, 
		"", func(v): AudioManager.set_bus_volume("SFX", AudioManager.linear_to_db(v)))
	_add_slider_setting(_audio_content, "audio/voice_volume", "Voice Volume", 0.0, 1.0, 0.05, 
		"", func(v): AudioManager.set_bus_volume("Voice", AudioManager.linear_to_db(v)))
	_add_slider_setting(_audio_content, "audio/jumpscare_volume", "Jumpscare Volume", 0.0, 1.0, 0.05, 
		"Warning: Lower may reduce scare factor", func(v): AudioManager.set_bus_volume("Jumpscare", AudioManager.linear_to_db(v)))
	
	_add_section_header(_audio_content, "MUSIC")
	_add_bool_setting(_audio_content, "audio/music_crossfade", "Crossfade Between Tracks")
	_add_bool_setting(_audio_content, "audio/dynamic_music", "Dynamic Tension Music")

# ============================================================================
# CONTROLS
# ============================================================================

func _build_controls() -> void:
	for child in _controls_content.get_children():
		child.queue_free()
	
	_add_section_header(_controls_content, "TOUCH LAYOUT")
	_add_combo_setting(_controls_content, "input/touch_layout", "Touch Layout", 
		["Default (3 Columns)", "Compact", "Left Handed", "Right Handed", "Tablet"], 
		func(v): InputManager.load_layout(v))
	_add_slider_setting(_controls_content, "input/touch_button_scale", "Button Scale", 0.5, 2.0, 0.1, 
		"", func(v): InputManager.set_button_scale(v))
	_add_slider_setting(_controls_content, "input/touch_button_opacity", "Button Opacity", 0.2, 1.0, 0.1, 
		"", func(v): InputManager.set_button_opacity(v))
	_add_bool_setting(_controls_content, "input/haptic_feedback", "Haptic Feedback")
	
	_add_section_header(_controls_content, "GAMEPAD")
	_add_bool_setting(_controls_content, "input/gamepad_enabled", "Enable Gamepad")
	_add_button_setting(_controls_content, "Remap Gamepad", func(): _open_gamepad_remap())
	
	_add_section_header(_controls_content, "KEYBOARD (PC)")
	_add_info_label(_controls_content, "Q/E - Doors | Z/C - Lights | TAB/M - Monitor | SHIFT - Audio Lure | 1-9 - Cameras")

# ============================================================================
# GAMEPLAY
# ============================================================================

func _build_gameplay() -> void:
	for child in _gameplay_content.get_children():
		child.queue_free()
	
	_add_section_header(_gameplay_content, "DIFFICULTY")
	_add_slider_setting(_gameplay_content, "gameplay/default_difficulty", "Default Difficulty", 0, 20, 1)
	_add_bool_setting(_gameplay_content, "gameplay/auto_pause", "Auto-pause on Focus Loss")
	_add_bool_setting(_gameplay_content, "gameplay/confirm_quit", "Confirm Quit")
	_add_bool_setting(_gameplay_content, "gameplay/show_hints", "Show Tutorial Hints")
	
	_add_section_header(_gameplay_content, "POWER MANAGEMENT")
	_add_info_label(_gameplay_content, "Base Drain: 0.5%/s | Door: 5%/s | Light: 3%/s | Monitor: 2%/s")
	
	_add_section_header(_gameplay_content, "ASSISTS")
	_add_bool_setting(_gameplay_content, "gameplay/assist_power_warning", "Power Warning Flash")
	_add_bool_setting(_gameplay_content, "gameplay/assist_audio_cues", "Enhanced Audio Cues")

# ============================================================================
# ACCESSIBILITY
# ============================================================================

func _build_accessibility() -> void:
	for child in _accessibility_content.get_children():
		child.queue_free()
	
	_add_section_header(_accessibility_content, "JUMPSCARE INTENSITY")
	_add_bool_setting(_accessibility_content, "accessibility/reduced_jumpscare", "Reduced Jumpscare Intensity", 
		"Disables screen shake, zoom, and loud sounds")
	_add_slider_setting(_accessibility_content, "accessibility/jumpscare_volume_mult", "Jumpscare Volume Multiplier", 0.0, 1.0, 0.1)
	
	_add_section_header(_accessibility_content, "VISUAL")
	_add_combo_setting(_accessibility_content, "accessibility/colorblind_mode", "Colorblind Mode", 
		["None", "Protanopia", "Deuteranopia", "Tritanopia", "Monochrome"])
	_add_bool_setting(_accessibility_content, "accessibility/high_contrast", "High Contrast UI")
	
	_add_section_header(_accessibility_content, "LANGUAGE")
	_add_combo_setting(_accessibility_content, "accessibility/language", "Language", 
		["Português (BR)", "English", "Español"], 
		func(v): _apply_language(v))

# ============================================================================
# HELPER METHODS
# ============================================================================

func _add_section_header(parent: VBoxContainer, text: String) -> void:
	var label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.theme_override_font_sizes.font_size = 20
	label.add_theme_color_override("font_color", Color(1, 1, 0, 1))
	label.custom_minimum_size = Vector2(0, 30)
	parent.add_child(label)

func _add_bool_setting(parent: VBoxContainer, key: String, label_text: String, tooltip: String = "") -> void:
	var container = HBoxContainer.new()
	
	var label = Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(400, 40)
	label.theme_override_font_sizes.font_size = 18
	container.add_child(label)
	
	var check = CheckButton.new()
	check.button_pressed = GameManager.get_setting(key)
	check.toggled.connect(func(pressed): _on_setting_changed(key, pressed))
	if tooltip != "":
		check.tooltip_text = tooltip
	container.add_child(check)
	
	parent.add_child(container)

func _add_slider_setting(parent: VBoxContainer, key: String, label_text: String, min_val: float, max_val: float, step: float, tooltip: String = "", callback: Callable = null) -> void:
	var container = VBoxContainer.new()
	
	var top = HBoxContainer.new()
	var label = Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(400, 30)
	label.theme_override_font_sizes.font_size = 18
	top.add_child(label)
	
	var value_label = Label.new()
	var val = GameManager.get_setting(key)
	value_label.text = _format_slider_value(key, val)
	value_label.custom_minimum_size = Vector2(80, 30)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.theme_override_font_sizes.font_size = 18
	top.add_child(value_label)
	
	container.add_child(top)
	
	var slider = HSlider.new()
	slider.min_value = min_val
	slider.max_value = max_val
	slider.step = step
	slider.value = val
	slider.custom_minimum_size = Vector2(0, 30)
	if tooltip != "":
		slider.tooltip_text = tooltip
	slider.value_changed.connect(func(v): 
		GameManager.set_setting(key, v)
		value_label.text = _format_slider_value(key, v)
		if callback:
			callback.call(v)
	)
	container.add_child(slider)
	
	parent.add_child(container)

func _add_combo_setting(parent: VBoxContainer, key: String, label_text: String, options: Array[String], callback: Callable) -> void:
	var container = HBoxContainer.new()
	
	var label = Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(400, 40)
	label.theme_override_font_sizes.font_size = 18
	container.add_child(label)
	
	var option_btn = OptionButton.new()
	for opt in options:
		option_btn.add_item(opt)
	
	var current = GameManager.get_setting(key)
	if current is int:
		option_btn.selected = current
	elif current is String:
		option_btn.select(options.find(current))
	
	option_btn.item_selected.connect(func(idx): 
		GameManager.set_setting(key, idx)
		callback.call(idx)
	)
	container.add_child(option_btn)
	
	parent.add_child(container)

func _add_button_setting(parent: VBoxContainer, label_text: String, callback: Callable) -> void:
	var container = HBoxContainer.new()
	
	var label = Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(400, 40)
	label.theme_override_font_sizes.font_size = 18
	container.add_child(label)
	
	var btn = TextureButton.new()
	btn.text = "OPEN"
	btn.custom_minimum_size = Vector2(150, 40)
	btn.theme_override_font_sizes.font_size = 16
	btn.pressed.connect(callback)
	container.add_child(btn)
	
	parent.add_child(container)

func _add_info_label(parent: VBoxContainer, text: String) -> void:
	var label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.theme_override_font_sizes.font_size = 14
	label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7, 1))
	label.custom_minimum_size = Vector2(0, 30)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	parent.add_child(label)

func _format_slider_value(key: String, val: float) -> String:
	if key.ends_with("_volume") or key.ends_with("_volume_mult") or key.ends_with("_intensity"):
		return "%d%%" % int(val * 100)
	elif key == "graphics/render_scale":
		return "%d%%" % int(val * 100)
	else:
		return str(int(val))

func _on_setting_changed(key: String, value: Variant) -> void:
	GameManager.set_setting(key, value)

func _apply_quality_preset(preset: int) -> void:
	match preset:
		0: # Low
			GameManager.set_setting("graphics/vsync", false)
			GameManager.set_setting("graphics/fps_cap", 30)
			GameManager.set_setting("graphics/scanlines", false)
			GameManager.set_setting("graphics/crt_shader", false)
			GameManager.set_setting("graphics/render_scale", 0.75)
		1: # Medium
			GameManager.set_setting("graphics/vsync", true)
			GameManager.set_setting("graphics/fps_cap", 60)
			GameManager.set_setting("graphics/scanlines", true)
			GameManager.set_setting("graphics/crt_shader", false)
			GameManager.set_setting("graphics/render_scale", 1.0)
		2: # High
			GameManager.set_setting("graphics/vsync", true)
			GameManager.set_setting("graphics/fps_cap", 60)
			GameManager.set_setting("graphics/scanlines", true)
			GameManager.set_setting("graphics/crt_shader", true)
			GameManager.set_setting("graphics/render_scale", 1.0)
		3: # Custom - não muda nada
			pass
	_build_graphics()  # Refresh UI

func _apply_render_scale(scale_idx: int) -> void:
	var scales = [0.5, 0.75, 1.0, 1.25, 1.5]
	var scale = scales[scale_idx]
	# Godot: RenderingServer.set_render_target_size_multiplier(scale)
	print("Render scale: %f" % scale)

func _apply_language(lang_idx: int) -> void:
	var langs = ["pt", "en", "es"]
	GameManager.set_setting("language", langs[lang_idx])
	# TODO: Recarregar textos

func _open_gamepad_remap() -> void:
	# TODO: Abrir tela de remap de gamepad
	var dialog = AcceptDialog.new()
	dialog.dialog_text = "Gamepad remapping coming soon!"
	dialog.ok_button_text = "OK"
	get_tree().root.add_child(dialog)
	dialog.popup_centered()

func _on_defaults_pressed() -> void:
	var dialog = ConfirmationDialog.new()
	dialog.dialog_text = "Reset all settings to defaults?"
	dialog.ok_button_text = "Yes"
	dialog.cancel_button_text = "No"
	dialog.confirmed.connect(_reset_to_defaults.bind())
	get_tree().root.add_child(dialog)
	dialog.popup_centered()

func _reset_to_defaults() -> void:
	GameManager.settings = GameManager.settings.duplicate()  # Reset para defaults do _ready
	GameManager.save_settings()
	_build_all_categories()

func _on_back_pressed() -> void:
	GameManager.change_state(GameManager.GameState.MAIN_MENU)