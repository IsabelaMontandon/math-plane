extends "res://scripts/gameplay/gameplay_base.gd"

const RankedData = preload("res://scripts/core/ranked_data.gd")
const RANKED_BACKGROUND = preload("res://assets/images/ranked/background.webp")
const OPERATIONS := ["sum", "subtract", "multiply", "divide"]
const SYMBOLS := ["+", "−", "×", "÷"]
const EASY_FACTORS := {2: [2, 4, 8], 3: [3, 9], 5: [5]}

var score := 0
var operation_bag: Array[int] = []
var last_operation := -1
var round_start := 0
var safe_operand := 1
var replace_manual_columns := false
var scrolling_background: Sprite2D


func _ready() -> void:
	game_mode = RankedData.difficulty
	heart1.get_parent().hide()
	super._ready()


func setup_ui_alignment() -> void:
	# Restore the inherited panels before aligning their contents on Web.
	var panel_positions := {
		$UI/ProgressPanel: Vector2(49, 27),
		$UI/TimerPanel: Vector2(300, 27),
		$UI/CurrentPanel: Vector2(1127, 27),
		$UI/GoalPanel: Vector2(1368, 27),
	}
	for panel: Control in panel_positions:
		panel.position = panel_positions[panel]
		panel.size = Vector2(170, 110)
	super.setup_ui_alignment()


func load_season_config() -> void:
	world_key = "summer"
	_roll_round()


func get_round_start() -> int:
	return round_start


func _roll_round() -> void:
	if operation_bag.is_empty():
		operation_bag.assign([0, 1, 2, 3])
		operation_bag.shuffle()
		if operation_bag.back() == last_operation:
			operation_bag.reverse()
	last_operation = operation_bag.pop_back()
	operation_key = OPERATIONS[last_operation]
	operation_symbol = SYMBOLS[last_operation]

	safe_operand = 1
	var low: int
	var high: int
	match operation_key:
		"sum":
			low = 0
			high = randi_range(6, 20)
		"subtract":
			low = randi_range(0, 5)
			high = randi_range(10, 24)
		"multiply", "divide":
			safe_operand = EASY_FACTORS.keys().pick_random()
			var factors: Array = EASY_FACTORS[safe_operand]
			low = randi_range(1, 4) if operation_key == "multiply" else randi_range(2, 5)
			high = low * int(factors.pick_random())

	if operation_key in ["subtract", "divide"]:
		round_start = high
		goal_value = low
	else:
		round_start = low
		goal_value = high
	targets = [goal_value]


func apply_gameplay_background() -> void:
	# Keep the inherited motion as the scroll offset for both flight controls.
	landscape_a.hide()
	landscape_b.hide()
	landscape_a.position.x = 0.0

	scrolling_background = Sprite2D.new()
	scrolling_background.texture = RANKED_BACKGROUND
	scrolling_background.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	scrolling_background.centered = false
	scrolling_background.region_enabled = true
	scrolling_background.z_index = landscape_a.z_index
	landscape_a.get_parent().add_child(scrolling_background)
	get_viewport().size_changed.connect(reposition_backgrounds)
	reposition_backgrounds()


func reposition_backgrounds() -> void:
	var texture_size := RANKED_BACKGROUND.get_size()
	var viewport_size := get_viewport_rect().size.ceil()
	var zoom := maxf(viewport_size.x / texture_size.x, viewport_size.y / texture_size.y)
	var region_size := (viewport_size / zoom).ceil().min(texture_size)
	var scroll_x := fposmod(-landscape_a.position.x / zoom, 2.0 * texture_size.x)
	scrolling_background.scale = Vector2.ONE * zoom
	scrolling_background.region_rect = Rect2(
		Vector2(scroll_x, texture_size.y - region_size.y),
		region_size
	)


func update_progress_ui() -> void:
	progress_label.text = str(score)


func update_timer_ui() -> void:
	timer_value_label.text = format_time(ceilf(RankedData.DURATION - elapsed_time))


func _process(delta: float) -> void:
	if phase_completed or get_tree().paused:
		return
	elapsed_time = minf(elapsed_time + delta, RankedData.DURATION)
	update_timer_ui()
	if elapsed_time >= RankedData.DURATION:
		phase_completed = true
		RankedData.pending_score = score
		AudioManager.play_popup_open()
		get_tree().change_scene_to_file(RankedData.MENU)
		return
	if game_mode != 1:
		update_automatic_gameplay(delta)
	else:
		reposition_backgrounds()


func create_balloon_column(x_position: float, force_blank: bool = false) -> Node2D:
	var column := super.create_balloon_column(x_position, force_blank)
	if force_blank:
		return column

	# The fallback stays playable even if earlier columns changed the current value.
	var choices: Array[int] = [safe_operand]
	var valid := get_valid_options()
	valid.erase(safe_operand)
	if not valid.is_empty():
		choices.append(valid.pick_random())

	var minimum := 1 if safe_operand == 1 else 2
	var alternatives: Array[int] = []
	for operand in range(minimum, 10):
		if operand not in choices:
			alternatives.append(operand)
	alternatives.shuffle()
	while choices.size() < 3:
		choices.append(alternatives.pop_back())
	choices.shuffle()

	var empty_row := randi_range(0, ROW_POSITIONS.size() - 1)
	for balloon in column.get_children():
		var row: int = balloon.get_meta("row_index")
		if row == empty_row:
			balloon.call("set_blank")
		else:
			balloon.call("set_operation", choices.pop_back(), operation_symbol)
	return column


func advance_to_next_goal() -> void:
	score += 1
	_roll_round()
	current_value = get_round_start()
	current_value_label.text = str(current_value)
	current_value_label.scale = Vector2.ONE
	current_value_label.add_theme_color_override("font_color", TEXT_NORMAL)
	update_progress_ui()
	animate_new_goal()
	replace_manual_columns = game_mode == 1


func handle_wrong_operation() -> void:
	current_value = get_round_start()
	current_value_label.text = str(current_value)
	current_value_label.pivot_offset = current_value_label.size / 2.0
	current_value_label.add_theme_color_override("font_color", ERROR_COLOR)
	var feedback := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	feedback.tween_property(current_value_label, "scale", Vector2(1.45, 1.45), 0.08)
	feedback.tween_property(current_value_label, "scale", Vector2.ONE, 0.1)
	feedback.finished.connect(func() -> void:
		current_value_label.add_theme_color_override("font_color", TEXT_NORMAL)
	)


func move_forward() -> void:
	await super.move_forward()
	if replace_manual_columns and not phase_completed:
		replace_manual_columns = false
		for column in columns:
			column.queue_free()
		create_initial_columns()
