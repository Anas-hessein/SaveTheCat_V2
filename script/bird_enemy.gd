extends CharacterBody2D


const speed = 30 
const contact_damage = 10

@export var hp = 40

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hurtbox: Area2D = $EnemyHurtbox
@onready var timer: Timer = $BirTimer

var dir: Vector2 = Vector2.RIGHT
var is_bird_chase: bool = true
var knockback: Vector2 = Vector2.ZERO
var is_dead: bool = false

func _ready():
	is_bird_chase = true

func _physics_process(delta:float):
	if is_dead: 
		return
	move(delta)
	hendle_animation()


func move(delta: float):
	var base_vel = Vector2.ZERO

	if is_bird_chase and is_instance_valid(Global.playerBody):
		var to_player := Global.playerBody.global_position - global_position
		if to_player.length() > 1.0:
			base_vel = to_player.normalized() * speed
			var sx = signf(base_vel.x)
			if sx != 0.0:
				dir.x = sx
	elif not is_bird_chase:
		velocity += dir * speed * delta
		base_vel = velocity

	knockback = knockback.move_toward(Vector2.ZERO, 400.0 * delta)
	velocity = (base_vel if is_bird_chase else velocity) + knockback

	move_and_slide()


func take_damage(amount: int, knock_dir: float = 0.0):
	if is_dead:
		return
	hp -= amount
	knockback = Vector2(knock_dir * 180.0, -90.0)
	
	if animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation("hit"):
		animated_sprite.play("hit")
	
	animated_sprite.modulate = Color(1.0, 0.35, 0.35)
	var tween = create_tween()
	tween.tween_property(animated_sprite, "modulate", Color.WHITE, 0.15)
	
	if hp <= 0:
		die()


func die():
	is_dead = true
	hurtbox.set_deferred("monitoring", false)
	$EnemyHitbox.set_deferred("monitoring", false)
	if animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation("death"):
		animated_sprite.play("death")
		await animated_sprite.animation_finished
	queue_free()


func _on_enemy_hurtbox_area_entered(area: Area2D) -> void:
	if area.name == "Hitbox" and area.get_parent() is Player:
		var player_node = area.get_parent() as Player
		take_damage(player_node.get_attack_damage(), player_node.facing)


func _on_bir_timer_timeout() -> void:
	timer.wait_time = choose([0.5, 0.8])
	if not is_bird_chase:
		dir = choose([Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN]) 


func hendle_animation():
	animated_sprite.play("fly")
	if dir.x < 0.0:
		animated_sprite.flip_h = true
	elif dir.x > 0.0:
		animated_sprite.flip_h = false

func choose(array):
	array.shuffle()
	return array.front()
