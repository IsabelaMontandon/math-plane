extends Control

signal restart_requested
signal map_requested

const STAR_FULL: Texture2D = preload("res://assets/images/ui/star_full.png")
const STAR_EMPTY: Texture2D = preload("res://assets/images/ui/star_empty.png")

@onready var title_label: Label = $ResultPanel/CenterContainer/VBoxContainer/TitleLabel
@onready var message_label: Label = $ResultPanel/CenterContainer/VBoxContainer/MessageLabel
@onready var star1: TextureRect = $ResultPanel/CenterContainer/VBoxContainer/StarsContainer/Star1
@onready var star2: TextureRect = $ResultPanel/CenterContainer/VBoxContainer/StarsContainer/Star2
@onready var star3: TextureRect = $ResultPanel/CenterContainer/VBoxContainer/StarsContainer/Star3
@onready var time_label: Label = $ResultPanel/CenterContainer/VBoxContainer/TimeLabel
@onready var lives_label: Label = $ResultPanel/CenterContainer/VBoxContainer/LivesLabel
@onready var restart_button: TextureButton = $ResultPanel/CenterContainer/VBoxContainer/ButtonsContainer/RestartButton
@onready var map_button: TextureButton = $ResultPanel/CenterContainer/VBoxContainer/ButtonsContainer/MapButton


var victory_sequence: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	visible = false
	restart_button.focus_mode = Control.FOCUS_NONE
	map_button.focus_mode = Control.FOCUS_NONE


func show_result(reason: String, elapsed_time: float, lives: int, time_limit: float = 180.0) -> void:
	if reason == "victory":
		title_label.text = "Vitória"
		message_label.text = ""
		message_label.visible = false
	elif reason == "time":
		title_label.text = "Derrota"
		message_label.text = "Você completou as contas, mas passou de %s e ganhou 0 estrelas." % format_time(time_limit)
		message_label.visible = true
	else:
		title_label.text = "Derrota"
		message_label.text = "Você perdeu todas as vidas."
		message_label.visible = true

	time_label.text = "Tempo: " + format_time(elapsed_time)
	lives_label.text = "Vidas: " + str(lives)

	var star_nodes: Array[TextureRect] = [star1, star2, star3]
	for i in range(3):
		star_nodes[i].texture = STAR_EMPTY
		star_nodes[i].scale = Vector2.ONE
		star_nodes[i].modulate.a = 1.0

	visible = true


func play_victory_sequence(stars: int) -> void:
	var star_nodes: Array[TextureRect] = [star1, star2, star3]
	victory_sequence = create_tween()
	victory_sequence.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	victory_sequence.tween_interval(AudioManager.play_victory_fanfare())
	victory_sequence.tween_callback(AudioManager.play_star_reward.bind(stars))
	for i in range(clampi(stars, 0, 3)):
		if i > 0:
			victory_sequence.tween_interval(0.42)
		victory_sequence.tween_callback(_reveal_star.bind(star_nodes[i]))


func _reveal_star(star: TextureRect) -> void:
	star.texture = STAR_FULL
	star.pivot_offset = star.size / 2.0
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(star, "scale", Vector2(1.45, 1.45), 0.10)
	tween.tween_property(star, "scale", Vector2.ONE, 0.12)
	AudioManager.play_star_glow()


func _exit_tree() -> void:
	if victory_sequence != null:
		victory_sequence.kill()
		AudioManager.stop_victory_audio()


func format_time(seconds_value: float) -> String:
	var total_seconds: int = maxi(0, floori(seconds_value))
	var minutes: int = floori(total_seconds / 60.0)
	var seconds: int = total_seconds % 60
	return "%02d:%02d" % [minutes, seconds]


func _on_restart_button_pressed() -> void:
	AudioManager.play_button_click()
	restart_requested.emit()


func _on_map_button_pressed() -> void:
	AudioManager.play_button_click()
	map_requested.emit()
