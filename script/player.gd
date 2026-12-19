class_name Player extends CharacterBody2D

@onready var animated_sprite = $AnimatedSprite2D

const speed = 200
const jump_power = -300.0

var gravity = 900

func _ready():
	pass
	

func _physics_process(delta):
	if not is_on_floor():
		velocity.y += gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_power
	
	var direction = Input.get_axis("move_left", "move_right")
	if direction:
		velocity.x = direction * speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed) 

	move_and_slide()
	handle_movement_animation(direction)
	
func handle_movement_animation(dir):
	if is_on_floor():
		if !velocity: 
			animated_sprite.play("idle")
		if velocity: 
			animated_sprite.play("walk")
			toggle_flip_sprite(dir)

func toggle_flip_sprite(dir):
	if dir == 1:
		animated_sprite.flip_h = false
	if dir == -1:
		animated_sprite.flip_h = true
	
	
