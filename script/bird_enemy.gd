extends CharacterBody2D


const speed = 30 
const contact_damage = 10
const attack_range = 20

@export var hp = 40

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hurtbox: Area2D = $EnemyHurtbox
@onready var hitbox: Area2D = $EnemyHitbox
@onready var timer: Timer = $BirTimer

var dir: Vector2 = Vector2.RIGHT
var is_bird_chase: bool = true
var knockback: Vector2 = Vector2.ZERO
var is_dead: bool = false
var is_hurt: bool = false
var is_attacking: bool = false
var attack_cooldown: float = 0.0

func _ready() -> void:
	is_bird_chase = true
	if timer and timer.is_stopped():
		timer.start()

func _physics_process(delta:float):
	if is_dead: 
		return
	if attack_cooldown > 0.0:
		attack_cooldown = maxf(attack_cooldown - delta, 0.0)
	move(delta)
	hendle_animation()


func move(delta: float):
	var base_vel = Vector2.ZERO

	if is_bird_chase and is_instance_valid(Global.playerBody):
		var to_player : Vector2 = Global.playerBody.global_position - global_position
		var dist = to_player.length()
		
		if dist <= attack_range and not is_attacking and not is_hurt and attack_cooldown <= 0.0:
			start_attack()
		
		if dist > 1.0 and not is_attacking:
			base_vel = to_player.normalized() * speed
			var sx = signf(base_vel.x)
			if sx != 0.0:
				dir.x = sx
		velocity = base_vel if not is_attacking else Vector2.ZERO
	else:
		velocity += dir * speed * delta

	knockback = knockback.move_toward(Vector2.ZERO, 400.0 * delta)
	velocity += knockback

	move_and_slide()

func start_attack():
	is_attacking = true
	attack_cooldown = 0.9 
	if animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation("attack"):
		animated_sprite.play("attack")
		await animated_sprite.animation_finished
	else:
		await get_tree().create_timer(0.35).timeout
	is_attacking = false


func take_damage(amount: int, knock_dir: float = 0.0):
	if is_dead:
		return
	hp -= amount
	knockback = Vector2(knock_dir * 180.0, -90.0)
	
	if hp <= 0:
		die()
		return
	
	is_attacking = false
	is_hurt = true
		
	if animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation("hurt"):
		animated_sprite.play("hurt")
		await animated_sprite.animation_finished
	else:
		await get_tree().create_timer(0.18).timeout
		
	is_hurt = false
	
func die():
	is_dead = true
	is_hurt = false
	is_attacking = false
	velocity = Vector2.ZERO
	hurtbox.set_deferred("monitoring", false)
	hurtbox.set_deferred("monitorable", false)
	hitbox.set_deferred("monitoring", false)
	hitbox.set_deferred("monitorable", false)
	
	if animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation("death"):
		animated_sprite.play("death")
		await animated_sprite.animation_finished
	queue_free()


func _on_enemy_hurtbox_area_entered(area: Area2D):
	pass

func _on_enemy_hitbox_area_entered(_area: Area2D) -> void:
	if not is_dead and not is_hurt and not is_attacking and attack_cooldown <= 0.0:
		start_attack()


func _on_bir_timer_timeout():
	timer.wait_time = choose([0.5, 0.8])
	if not is_bird_chase:
		dir = choose([Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN]) 


func hendle_animation():
	if dir.x < 0.0:
		animated_sprite.flip_h = true
	elif dir.x > 0.0:
		animated_sprite.flip_h = false
	
	if is_hurt or is_dead or is_attacking:
		return
	if animated_sprite.animation != "fly":
		animated_sprite.play("fly")
		
func choose(array):
	return array[randi() % array.size()]
