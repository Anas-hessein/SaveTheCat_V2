extends Node2D

const YOU_WON_PATH := "res://scenes/youwon.tscn"

@export var coins_to_win: int = 5

@onready var player_camera: Camera2D = $Player/Camera2D

var _level_finished := false

func _ready() -> void:
	player_camera.enabled = true
	GameController.total_coins = 0

	if not EventController.coin_collected.is_connected(_on_coin_collected):
		EventController.coin_collected.connect(_on_coin_collected)

func _on_coin_collected(_value: int) -> void:
	if _level_finished:
		return

	if GameController.total_coins >= coins_to_win:
		_level_finished = true
		GameController.total_coins = 0
		get_tree().call_deferred("change_scene_to_file", YOU_WON_PATH)
