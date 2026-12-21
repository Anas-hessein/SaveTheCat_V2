extends Node2D

const LEVEL_1_PATH := "res://scenes/game_1.tscn"
const LEVEL_2_PATH := "res://scenes/game_2.tscn"
const LEVEL_3_PATH := "res://scenes/stage_level.tscn"

func _on_level_1_button_pressed() -> void:
	get_tree().change_scene_to_file(LEVEL_1_PATH)

func _on_level_2_button_pressed() -> void:
	get_tree().change_scene_to_file(LEVEL_2_PATH)

func _on_level_3_button_pressed() -> void:
	get_tree().change_scene_to_file(LEVEL_3_PATH)
