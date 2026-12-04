extends Control

const Customization = preload("res://scripts/core/plane_customization.gd")
const LOCK_TEXTURE = preload("res://assets/images/map_menu/lock.png")
const SELECTION_SYMBOL_FONT = preload("res://assets/fonts/NotoSansSymbols2-Regular.ttf")
const CARD_PATH := "res://assets/images/hangar/cards/%s/%s.png"
const SEASONS := {
	"padrao": "Padrão",
	"verao": "Verão",
	"outono": "Outono",
	"inverno": "Inverno",
	"primavera": "Primavera",
}
const REQUIREMENTS := {
	"parts": "Explorador",
	"body": "Piloto",
	"skin": "Comandante",
}

@onready var plane: Node2D = $Layout/Preview/Plane
@onready var grid: GridContainer = $Layout/Inventory/Columns/Cards
@onready var boy: TextureButton = $Layout/Preview/Pilots/Boy
@onready var girl: TextureButton = $Layout/Preview/Pilots/Girl
@onready var save_error: Label = $Layout/Preview/SaveError

var selection: Dictionary
var available_cards: Array[Dictionary] = []
var caption_font := FontVariation.new()


func _ready() -> void:
	var propeller: AnimatedSprite2D = $Layout/Preview/Plane/Propeller
	propeller.stop()
	caption_font.base_font = ThemeDB.fallback_font
	caption_font.fallbacks = [SELECTION_SYMBOL_FONT]
	selection = Customization.read_selection()
	boy.pressed.connect(_select.bind("pilot", "boy"))
	girl.pressed.connect(_select.bind("pilot", "girl"))
	for season in SEASONS:
		for category in REQUIREMENTS:
			_add_card(category, season)
	_refresh_selection()


func _add_card(category: String, season: String) -> void:
	var unlocked := Customization.is_unlocked(category, season)
	var cell := VBoxContainer.new()
	cell.add_theme_constant_override("separation", 3)
	grid.add_child(cell)

	var card := TextureButton.new()
	card.texture_normal = load(CARD_PATH % [season, category]) as Texture2D
	card.ignore_texture_size = true
	card.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	card.custom_minimum_size = Vector2(242, 100)
	cell.add_child(card)

	var caption := Label.new()
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_override("font", caption_font)
	caption.add_theme_font_size_override("font_size", 15)
	caption.add_theme_color_override("font_color", Color("#4f3121"))
	cell.add_child(caption)

	if unlocked:
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.pressed.connect(_select.bind(category, season))
		available_cards.append({"button": card, "caption": caption, "category": category, "season": season})
		return

	caption.text = "3 estrelas · %s · %s" % [SEASONS[season], REQUIREMENTS[category]]
	card.tooltip_text = "Consiga 3 estrelas em %s no modo %s." % [SEASONS[season], REQUIREMENTS[category]]
	card.focus_mode = Control.FOCUS_NONE
	card.self_modulate = Color(0.64, 0.61, 0.59)

	var lock := TextureRect.new()
	lock.texture = LOCK_TEXTURE
	lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	lock.offset_left = -25
	lock.offset_top = -25
	lock.offset_right = 25
	lock.offset_bottom = 25
	lock.pivot_offset = Vector2(25, 25)
	card.add_child(lock)
	card.mouse_entered.connect(_scale_lock.bind(lock, 1.32))
	card.mouse_exited.connect(_scale_lock.bind(lock, 1.0))


func _scale_lock(lock: TextureRect, factor: float) -> void:
	var previous: Tween = lock.get_meta("hover_tween") if lock.has_meta("hover_tween") else null
	if previous:
		previous.kill()
	var tween := create_tween().bind_node(lock)
	lock.set_meta("hover_tween", tween)
	tween.tween_property(lock, "scale", Vector2.ONE * factor, 0.14)


func _select(category: String, item: String) -> void:
	var new_selection := selection.duplicate()
	new_selection[category] = item
	if Customization.save_selection(new_selection) != OK:
		save_error.show()
		_refresh_selection()
		return

	save_error.hide()
	selection = new_selection
	AudioManager.play_button_click()
	_refresh_selection()


func _refresh_selection() -> void:
	plane.apply_customization(selection)
	boy.button_pressed = selection["pilot"] == "boy"
	girl.button_pressed = selection["pilot"] == "girl"
	boy.modulate.a = 1.0 if boy.button_pressed else 0.72
	girl.modulate.a = 1.0 if girl.button_pressed else 0.72

	for entry in available_cards:
		var selected: bool = selection[entry.category] == entry.season
		entry.caption.text = "%s ✓" % SEASONS[entry.season] if selected else SEASONS[entry.season]
		entry.button.tooltip_text = "%s · Selecionado" % SEASONS[entry.season] if selected else SEASONS[entry.season]
		entry.caption.modulate = Color("#26713c") if selected else Color.WHITE


func _on_back_pressed() -> void:
	AudioManager.play_button_click()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
