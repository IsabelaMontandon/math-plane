extends Node2D

const Customization = preload("res://scripts/core/plane_customization.gd")
const TEXTURE_ROOT := "res://assets/images/plane/"


func _ready() -> void:
	apply_customization(Customization.read_selection())


func apply_customization(selection: Dictionary) -> void:
	var parts: String = selection["parts"]
	var body: String = selection["body"]
	var skin: String = selection["skin"]
	var pilot: String = selection["pilot"]
	var nose_file := "nose_red.png" if parts == Customization.DEFAULT_ITEM else "nose.png"

	$MainWing.texture = _load_piece(parts, "main_wing.png")
	$SmallWing.texture = _load_piece(parts, "small_wing.png")
	$Tail.texture = _load_piece(parts, "tail.png")
	$Nose.texture = _load_piece(parts, nose_file)
	$Body.texture = _load_piece(body, "body.png")
	$Cockpit.texture = _load_piece(body, "cockpit.png")
	$PilotBoy.texture = _load_piece(skin, "pilot_boy.png")
	$PilotGirl.texture = _load_piece(skin, "pilot_girl.png")
	$PilotBoy.visible = pilot == "boy"
	$PilotGirl.visible = pilot == "girl"


func _load_piece(season: String, file_name: String) -> Texture2D:
	return load(TEXTURE_ROOT + season + "/" + file_name) as Texture2D
