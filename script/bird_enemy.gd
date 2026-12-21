extends CharacterBody2D


const speed = 30 
const contact_damage = 10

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

func _ready() -> void:
	is_bird_chase = true
	if timer and timer.is_stopped():
		timer.start()

func _physics_process(delta:float):
	if is_dead: 
		return
		
	move(delta)
	hendle_animation()


func move(delta: float):
	var base_vel = Vector2.ZERO

	if is_bird_chase and is_instance_valid(Global.playerBody):
		var to_player : Vector2 = Global.playerBody.global_position - global_position
		if to_player.length() > 1.0:
			base_vel = to_player.normalized() * speed
			var sx = signf(base_vel.x)
			if sx != 0.0:
				dir.x = sx
			velocity = base_vel
			
	else:
		velocity += dir * speed * delta

	knockback = knockback.move_toward(Vector2.ZERO, 400.0 * delta)
	velocity += knockback

	move_and_slide()


func take_damage(amount: int, knock_dir: float = 0.0):
	if is_dead:
		return
	hp -= amount
	knockback = Vector2(knock_dir * 180.0, -90.0)
	
	if hp <= 0:
		die()
		return
	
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

func _on_bir_timer_timeout():
	timer.wait_time = choose([0.5, 0.8])
	if not is_bird_chase:
		dir = choose([Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN]) 


func hendle_animation():
	if dir.x < 0.0:
		animated_sprite.flip_h = true
	elif dir.x > 0.0:
		animated_sprite.flip_h = false
	
	if is_hurt or is_dead:
		return
	if animated_sprite.animation != "fly":
		animated_sprite.play("fly")
		
func choose(array):
	return array[randi() % array.size()]
