extends Node2D

@onready var player_camera = $Player/Camera2D

func _ready() -> void:
	player_camera.enabled = true


func _process(delta: float) -> void:
	pass
