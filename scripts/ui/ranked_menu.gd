extends Control

const RankedData = preload("res://scripts/core/ranked_data.gd")
const MODE_CARD_WIDTH := 348.0
const MODE_CARD_TOP_HEIGHT := 1160
const MODE_CARD_FOOTER_START := 1360
const MODE_CARDS := [
	preload("res://assets/images/difficulty/explorer.png"),
	preload("res://assets/images/difficulty/pilot.png"),
	preload("res://assets/images/difficulty/commander.png"),
]

@onready var difficulty_picker: VBoxContainer = $Difficulty
@onready var modes: HBoxContainer = $Difficulty/Modes
@onready var ranking_panel: CenterContainer = $Center
@onready var content: VBoxContainer = $Center/Panel/Content
@onready var ranking_title: Label = content.get_node("RankingTitle")
@onready var summary: Label = content.get_node("Summary")
@onready var entry: VBoxContainer = content.get_node("Entry")
@onready var player_name: LineEdit = entry.get_node("Name")
@onready var save_button: Button = entry.get_node("Actions/Save")
@onready var ranking: VBoxContainer = content.get_node("Scroll/Ranking")
@onready var start_button: Button = content.get_node("Start")
@onready var back: TextureButton = $Back

var showing_ranking := false


func _ready() -> void:
	AudioManager.start_menu_music()
	for difficulty in RankedData.MODES:
		var card := TextureButton.new()
		var artwork: Texture2D = MODE_CARDS[difficulty - 1]
		var source_size := artwork.get_size()
		var footer_height := source_size.y - MODE_CARD_FOOTER_START
		var zoom := MODE_CARD_WIDTH / source_size.x
		var top_height := roundf(MODE_CARD_TOP_HEIGHT * zoom)
		var card_height := top_height + roundf(footer_height * zoom)
		card.custom_minimum_size = Vector2(MODE_CARD_WIDTH, card_height)
		_add_card_slice(card, artwork, Rect2(0, 0, source_size.x, MODE_CARD_TOP_HEIGHT), 0, top_height)
		_add_card_slice(card, artwork, Rect2(0, MODE_CARD_FOOTER_START, source_size.x, footer_height), top_height, card_height)
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.tooltip_text = "Ver ranking do modo %s" % RankedData.MODES[difficulty]
		modes.add_child(card)
		card.pivot_offset = card.custom_minimum_size / 2.0
		card.mouse_entered.connect(_animate_card.bind(card, 1.045))
		card.mouse_exited.connect(_animate_card.bind(card, 1.0))
		card.pressed.connect(_select_difficulty.bind(difficulty))

	save_button.pressed.connect(_save)
	entry.get_node("Actions/Skip").pressed.connect(_skip)
	player_name.text_changed.connect(_name_changed)
	player_name.text_submitted.connect(func(_text: String) -> void: _save())
	start_button.pressed.connect(_start_game)
	back.pressed.connect(_go_back)
	showing_ranking = RankedData.pending_score >= 0
	_refresh()


func _add_card_slice(card: TextureButton, artwork: Texture2D, region: Rect2, top: float, bottom: float) -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = artwork
	atlas.region = region
	atlas.filter_clip = true

	var piece := TextureRect.new()
	piece.texture = atlas
	piece.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	piece.offset_right = MODE_CARD_WIDTH
	piece.offset_top = top
	piece.offset_bottom = bottom
	card.add_child(piece)


func _animate_card(card: TextureButton, zoom: float) -> void:
	create_tween().tween_property(card, "scale", Vector2.ONE * zoom, 0.12)


func _select_difficulty(difficulty: int) -> void:
	RankedData.difficulty = difficulty
	showing_ranking = true
	AudioManager.play_button_click()
	_refresh()


func _refresh() -> void:
	var pending := RankedData.pending_score >= 0
	difficulty_picker.visible = not showing_ranking
	ranking_panel.visible = showing_ranking
	back.visible = not pending
	back.tooltip_text = "Voltar às dificuldades" if showing_ranking else "Voltar aos mapas"
	if not showing_ranking:
		modes.get_child(0).grab_focus()
		return

	ranking_title.text = "Ranking · %s" % RankedData.MODES[RankedData.difficulty]
	entry.visible = pending
	start_button.visible = not pending
	if pending:
		summary.text = "%d contas em 1:30" % RankedData.pending_score
		_name_changed(player_name.text)
		player_name.grab_focus()
	else:
		summary.text = "Resolva o máximo de contas em 1:30."
		start_button.grab_focus()

	for row in ranking.get_children():
		ranking.remove_child(row)
		row.queue_free()
	(ranking.get_parent() as ScrollContainer).scroll_vertical = 0

	var entries := RankedData.get_entries_for_difficulty(RankedData.difficulty)
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "Ainda não há partidas salvas."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_font_size_override("font_size", 22)
		ranking.add_child(empty)
		return

	_add_ranking_row("Posição", "Nome", "Contas")
	ranking.add_child(HSeparator.new())
	for index in range(entries.size()):
		var result := entries[index]
		_add_ranking_row("%dº" % (index + 1), str(result["name"]), str(result["score"]))


func _add_ranking_row(position_text: String, name_text: String, score_text: String) -> void:
	var row := HBoxContainer.new()
	ranking.add_child(row)
	for value in [position_text, name_text, score_text]:
		var label := Label.new()
		label.text = value
		label.add_theme_font_size_override("font_size", 23)
		row.add_child(label)
		if row.get_child_count() == 2:
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		else:
			label.custom_minimum_size.x = 112
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _name_changed(value: String) -> void:
	save_button.disabled = value.strip_edges().is_empty()


func _save() -> void:
	if save_button.disabled:
		return
	if RankedData.save_result(player_name.text) != OK:
		entry.get_node("Error").show()
		return
	_finish_result()


func _skip() -> void:
	RankedData.pending_score = -1
	_finish_result()


func _finish_result() -> void:
	entry.get_node("Error").hide()
	player_name.clear()
	AudioManager.play_button_click()
	_refresh()


func _start_game() -> void:
	AudioManager.play_button_click()
	get_tree().change_scene_to_file(RankedData.GAME)


func _go_back() -> void:
	AudioManager.play_button_click()
	if showing_ranking:
		showing_ranking = false
		_refresh()
		return
	get_tree().change_scene_to_file("res://scenes/ui/map_menu.tscn")
