extends Control

const VOLUME_BAR_COUNT: int = 10
const VOLUME_BAR_HEIGHTS: Array[int] = [18, 22, 26, 30, 34, 38, 42, 46, 50, 54]
const BAR_ON: Texture2D = preload("res://assets/images/ui/settings_volume_bar_on.svg")
const BAR_OFF: Texture2D = preload("res://assets/images/ui/settings_volume_bar_off.svg")
const BAR_HOVER: Texture2D = preload("res://assets/images/ui/settings_volume_bar_hover.svg")
const BAR_PRESSED: Texture2D = preload("res://assets/images/ui/settings_volume_bar_pressed.svg")
const VOLUME_SOUND: Texture2D = preload("res://assets/images/ui/settings_volume_sound.svg")
const VOLUME_MUTE: Texture2D = preload("res://assets/images/ui/settings_volume_mute.svg")
const VOLUME_ICON_HOVER: Texture2D = preload("res://assets/images/ui/settings_volume_icon_hover.svg")
const VOLUME_ICON_PRESSED: Texture2D = preload("res://assets/images/ui/settings_volume_icon_pressed.svg")
const SWITCH_OFF: Texture2D = preload("res://assets/images/ui/settings_switch_off.svg")
const SWITCH_ON: Texture2D = preload("res://assets/images/ui/settings_switch_on.svg")
const SWITCH_OFF_HOVER: Texture2D = preload("res://assets/images/ui/settings_switch_off_hover.svg")
const SWITCH_ON_HOVER: Texture2D = preload("res://assets/images/ui/settings_switch_on_hover.svg")

@onready var master_bars: HBoxContainer = $SettingsPanel/SettingsContainer/MasterRow/MasterBars
@onready var music_bars: HBoxContainer = $SettingsPanel/SettingsContainer/MusicRow/MusicBars
@onready var sfx_bars: HBoxContainer = $SettingsPanel/SettingsContainer/SfxRow/SfxBars
@onready var master_mute: TextureButton = $SettingsPanel/SettingsContainer/MasterRow/MasterMute
@onready var music_mute: TextureButton = $SettingsPanel/SettingsContainer/MusicRow/MusicMute
@onready var sfx_mute: TextureButton = $SettingsPanel/SettingsContainer/SfxRow/SfxMute
@onready var master_value: Label = $SettingsPanel/SettingsContainer/MasterRow/MasterValue
@onready var music_value: Label = $SettingsPanel/SettingsContainer/MusicRow/MusicValue
@onready var sfx_value: Label = $SettingsPanel/SettingsContainer/SfxRow/SfxValue
@onready var fullscreen_toggle: TextureButton = $SettingsPanel/SettingsContainer/FullscreenRow/FullscreenToggle
@onready var fullscreen_status: Label = $SettingsPanel/SettingsContainer/FullscreenRow/FullscreenStatus
@onready var close_button: Button = $SettingsPanel/SettingsContainer/CloseButton

var bars_by_channel: Dictionary = {}
var mute_by_channel: Dictionary = {}
var labels_by_channel: Dictionary = {}
var previous_volume: Dictionary = {"master": 1.0, "music": 0.8, "sfx": 0.8}


func _ready() -> void:
	visible = false
	var settings: Dictionary = AudioManager.get_settings()
	_create_volume_controls("master", master_bars, master_mute, master_value, float(settings["master"]))
	_create_volume_controls("music", music_bars, music_mute, music_value, float(settings["music"]))
	_create_volume_controls("sfx", sfx_bars, sfx_mute, sfx_value, float(settings["sfx"]))
	fullscreen_toggle.button_pressed = bool(settings["fullscreen"])
	_update_fullscreen_label(bool(settings["fullscreen"]))

	fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	close_button.pressed.connect(close_settings)
	close_button.focus_mode = Control.FOCUS_NONE
	fullscreen_toggle.focus_mode = Control.FOCUS_NONE


func _create_volume_controls(channel: String, container: HBoxContainer, mute_button: TextureButton, value_label: Label, value: float) -> void:
	var bars: Array[TextureButton] = []
	for index in range(VOLUME_BAR_COUNT):
		var bar: TextureButton = TextureButton.new()
		bar.name = "VolumeBar_%02d" % (index + 1)
		bar.custom_minimum_size = Vector2(20.0, float(VOLUME_BAR_HEIGHTS[index]))
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.texture_normal = BAR_OFF
		bar.texture_hover = BAR_HOVER
		bar.texture_pressed = BAR_PRESSED
		bar.ignore_texture_size = true
		bar.stretch_mode = TextureButton.STRETCH_SCALE
		bar.focus_mode = Control.FOCUS_NONE
		bar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		bar.pivot_offset = Vector2(10.0, float(VOLUME_BAR_HEIGHTS[index]) / 2.0)
		container.add_child(bar)
		bar.pressed.connect(_on_volume_bar_pressed.bind(channel, index, bar))
		bars.append(bar)

	bars_by_channel[channel] = bars
	mute_by_channel[channel] = mute_button
	labels_by_channel[channel] = value_label
	mute_button.texture_normal = VOLUME_SOUND
	mute_button.texture_hover = VOLUME_ICON_HOVER
	mute_button.texture_pressed = VOLUME_ICON_PRESSED
	mute_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mute_button.pressed.connect(_on_mute_pressed.bind(channel, mute_button))
	_update_volume_controls(channel, value)


func open_settings() -> void:
	visible = true
	AudioManager.play_popup_open()


func close_settings() -> void:
	AudioManager.play_popup_close()
	_animate_button_press(close_button)
	await get_tree().create_timer(0.18, true).timeout
	visible = false


func _on_volume_bar_pressed(channel: String, index: int, button: TextureButton) -> void:
	var value: float = float(index + 1) / float(VOLUME_BAR_COUNT)
	_set_channel_volume(channel, value)
	_update_volume_controls(channel, value)
	_animate_button_press(button)
	AudioManager.play_toggle()


func _on_mute_pressed(channel: String, button: TextureButton) -> void:
	var settings: Dictionary = AudioManager.get_settings()
	var current_value: float = float(settings[channel])
	var new_value: float
	if current_value > 0.0:
		previous_volume[channel] = current_value
		AudioManager.play_toggle()
		new_value = 0.0
	else:
		new_value = maxf(float(previous_volume.get(channel, 0.8)), 0.1)
		_set_channel_volume(channel, new_value)
		AudioManager.play_toggle()
		_update_volume_controls(channel, new_value)
		_animate_button_press(button)
		return
	_set_channel_volume(channel, new_value)
	_update_volume_controls(channel, new_value)
	_animate_button_press(button)


func _set_channel_volume(channel: String, value: float) -> void:
	if value > 0.0:
		previous_volume[channel] = value
	match channel:
		"master":
			AudioManager.set_master_volume(value)
		"music":
			AudioManager.set_music_volume(value)
		"sfx":
			AudioManager.set_sfx_volume(value)


func _update_volume_controls(channel: String, value: float) -> void:
	var bars: Array = bars_by_channel[channel]
	var lit_count: int = roundi(clampf(value, 0.0, 1.0) * VOLUME_BAR_COUNT)
	for index in range(bars.size()):
		var bar: TextureButton = bars[index] as TextureButton
		bar.texture_normal = BAR_ON if index < lit_count else BAR_OFF
	var mute_button: TextureButton = mute_by_channel[channel] as TextureButton
	mute_button.texture_normal = VOLUME_MUTE if value <= 0.001 else VOLUME_SOUND
	var value_label: Label = labels_by_channel[channel] as Label
	value_label.text = "%d%%" % roundi(value * 100.0)


func _animate_button_press(button: Control) -> void:
	button.pivot_offset = button.size / 2.0
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", Vector2(1.18, 1.18), 0.07)
	tween.tween_property(button, "scale", Vector2.ONE, 0.11)


func _on_fullscreen_toggled(enabled: bool) -> void:
	_update_fullscreen_label(enabled)
	AudioManager.set_fullscreen(enabled)
	AudioManager.play_toggle()
	_animate_button_press(fullscreen_toggle)


func _update_fullscreen_label(enabled: bool) -> void:
	fullscreen_status.text = "Tela cheia" if enabled else "Em janela"
	fullscreen_toggle.texture_normal = SWITCH_ON if enabled else SWITCH_OFF
	fullscreen_toggle.texture_hover = SWITCH_ON_HOVER if enabled else SWITCH_OFF_HOVER
	fullscreen_toggle.texture_pressed = SWITCH_ON if enabled else SWITCH_OFF


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey:
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close_settings()
