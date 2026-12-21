class_name Player extends CharacterBody2D

@onready var animated_sprite = $AnimatedSprite2D

const speed = 200
const jump_power = -300.0

var attack_type: String
var current_attack: bool

var weapon_equip = true

var gravity = 900

func _ready():
	Global.playerBody = self
	current_attack = false
	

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
	
	if weapon_equip and !current_attack:
		current_attack = true
		if  Input.is_action_just_pressed("right_mouse") and is_on_floor():
			attack_type = "double"
		else:
			attack_type = "air"
				
			handle_attack_animation(attack_type)
			   
			
			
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
	
func handle_attack_animation(attack_type):
	if current_attack:
		var animation = str(attack_type, "_attack")
		print(animation)
