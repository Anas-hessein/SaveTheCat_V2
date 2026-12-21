class_name Player extends CharacterBody2D

signal health_changed(current: int, max_hp: int)
signal died


@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox: Area2D = $Hitbox
@onready var hurtbox: Area2D = $Hurtbox
@onready var invuln_timer: Timer = $MeTimer

const speed = 200
const jump_power = -300
const gravity = 900
const max_fall_speed = 600

@export var max_health: int = 100
@export var weapon_equip: bool = true

var health: int
var attack_type: String = ""
var current_attack: bool = false
var invulnerable: bool = false
var knockback_val: Vector2 = Vector2.ZERO
var facing: int = 1
var is_dead: bool = false


func _ready():
	Global.playerBody = self
	health = max_health
	hitbox.monitoring = false
	health_changed.emit(health, max_health)


func _physics_process(delta):
	if is_dead:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
		move_and_slide()
		return
		
	if not is_on_floor():
		velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
	elif velocity.y > 0.0:
		velocity.y = 0.0

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_power
	
	var direction = Input.get_axis("move_left", "move_right")
	if direction != 0.0:
		velocity.x = direction * speed
		facing = int(sign(direction))
		toggle_flip_sprite(facing)
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed) 
	
	var left_click := Input.is_action_just_pressed("left_mouse")
	var right_click := Input.is_action_just_pressed("right_mouse")
	if weapon_equip and not current_attack and (left_click or right_click):
		if not is_on_floor():
			attack_type = "air"
		elif right_click:
			attack_type = "double"
		else:
			attack_type = "single"
		start_attack(attack_type)
		
	velocity.x += knockback_val.x
	knockback_val.x = move_toward(knockback_val.x, 0.0, 900.0 * delta)
	
	move_and_slide()
	handle_movement_animation(direction)


func start_attack(type: String):
	if current_attack:
		return
	current_attack= true
	attack_type = type
	
	var has_attack := animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation("attack")
	if has_attack:
		animated_sprite.play("attack")
	
	var hit_targets: Array = []
	hitbox.set_deferred("monitoring", true)
	await get_tree().physics_frame
	
	for area in hitbox.get_overlapping_areas():
		_apply_hit_to_area(area, hit_targets)
	
	
	await get_tree().create_timer(0.2).timeout
	hitbox.set_deferred("monitoring", false)
	
	if has_attack and animated_sprite.animation == "attack" and animated_sprite.is_playing():
		await animated_sprite.animation_finished
	current_attack = false
	
	var direction := Input.get_axis("move_left", "move_right")
	handle_movement_animation(direction)

func _apply_hit_to_area(area: Area2D, hit_targets: Array) -> void:
	var target := area.get_parent()
	if target and target != self and target not in hit_targets and target.has_method("take_damage"):
		hit_targets.append(target)
		target.take_damage(get_attack_damage(), float(facing))


func get_attack_damage():
	match attack_type:
		"double":
			return 25
		"air": 
			return 20
		_:
			return 15


func  _on_hitbox_area_entered(area: Area2D):
	if not current_attack:
		return
	var target := area.get_parent()
	if target and target != self and target.has_method("take_damage"):
		target.take_damage(get_attack_damage(), facing)


func _on_hurtbox_area_entered(area: Area2D):
	if invulnerable or is_dead:
		return
	var source = area.get_parent()
	var amount = 10
	var knock_dir = float(-facing)
	if source and "contact_damage" in source:
		amount = source.contact_damage
	if source and source.global_position.x > global_position.x:
		knock_dir = -1.0
	elif source:
		knock_dir = 1.0
	take_damage(amount, knock_dir)

func take_damage(amount: int, knock_dir: float = 0.0):
	if invulnerable or health <= 0:
			return
	health = max(health - amount, 0)
	health_changed.emit(health, max_health)
	
	knockback_val.x = knock_dir * 160
	if is_on_floor():
		velocity.y = -90
		
	invulnerable = true
	modulate = Color(1, 0.4, 0.4, 0.7)
	if invuln_timer:
		invuln_timer.start()
	
	if health == 0:
		is_dead = true
		current_attack = false
		hitbox.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitoring", false)
		died.emit()
		if animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation("death"):
			animated_sprite.play("death")
		return
	
	if animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation("hurt"):
		animated_sprite.play("hurt")


func _on_me_timer_timeout():
	invulnerable = false
	modulate = Color.WHITE


func handle_movement_animation(dir: float):
	if is_dead or current_attack:
		return
	if invulnerable and animated_sprite.animation == "hurt" and animated_sprite.is_playing():
		return
		
	if is_on_floor():
		if absf(velocity.x) < 1.0 and dir == 0.0:
			animated_sprite.play("idle")
		else:
			animated_sprite.play("walk")
	elif animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation("jump"):
		animated_sprite.play("jump")

func toggle_flip_sprite(dir):
	animated_sprite.flip_h = dir < 0
	hitbox.position.x = absf(hitbox.position.x) * (-1.0 if dir < 0 else 1.0)
