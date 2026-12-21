extends CanvasLayer

@onready var color_rect: ColorRect = $ColorRect

var scene_to_load: String
var color_rect_tween: Tween
var _is_transitioning := false

func _ready() -> void:
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	color_rect.modulate.a = 0.0

func change_scene_to(scene_path: String) -> void:
	if _is_transitioning or scene_path.is_empty():
		return
	_is_transitioning = true
	scene_to_load = scene_path
	color_rect.mouse_filter = Control.MOUSE_FILTER_STOP

	if color_rect_tween and color_rect_tween.is_valid():
		color_rect_tween.kill()

	color_rect_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	color_rect_tween.tween_property(color_rect, "modulate:a", 1.0, 0.2)
	color_rect_tween.tween_callback(_load_new_scene)
	color_rect_tween.tween_property(color_rect, "modulate:a", 0.0, 0.4)
	color_rect_tween.finished.connect(_on_transition_finished, CONNECT_ONE_SHOT)

func _load_new_scene() -> void:
	get_tree().change_scene_to_file(scene_to_load)

func _on_transition_finished() -> void:
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_is_transitioning = false
