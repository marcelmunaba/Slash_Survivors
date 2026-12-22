extends CharacterBody2D

const SWING = preload("res://Enemy/melee_swing.gd")

var speed = 100
var BOSS_SPEED = 100
const WALK = 0.75 #pixels per physics frame, soldiers walk 1
const DEATH_SCALE = 10 #the death sheets have one pixel per art pixel, the others ten
const SPREAD = 0.4 #a hit does up to 40% more or less than damage
var health = 150
var player_chase = false
@onready var player = $"../Player"
var damage = 15
var dead = false
var direction = 0 #0 = side, 1 = back, 2 = front
var swing = SWING.new()

func _ready():
	swing.sprite = $AnimatedSprite2D
	swing.reach = $attacking_area
	swing.windup = 0.8
	swing.recover = 0.7
	swing.windup_art = true
	swing.strike_frame = 1
	swing.rest_frame = 0
	swing.struck.connect($AudioStreamPlayer2D.play)
	swing.landed.connect(_on_swing_landed)
	add_child(swing)
	$health_bar.max_value = health
	$health_bar.value = health
	
func _physics_process(_delta):
	if dead or swing.busy(): #finishes the attack, even if the player is gone
		return
	if !player_chase:
		position += ((player.position - position)/speed).normalized() * WALK
		if (player.position.x - position.x) < 0 and (absf(player.position.y - position.y) < 70):
			$AnimatedSprite2D.flip_h = false
			direction = 0
			$AnimatedSprite2D.play("walk_side")
		elif (player.position.x - position.x) >= 0 and (absf(player.position.y - position.y) < 70):
			$AnimatedSprite2D.flip_h = true
			direction = 0
			$AnimatedSprite2D.play("walk_side")
		elif (player.position.y - position.y) < 0:
			$AnimatedSprite2D.flip_h = false
			direction = 1
			$AnimatedSprite2D.play("walk_back")
		else:
			$AnimatedSprite2D.flip_h = false
			direction = 2
			$AnimatedSprite2D.play("walk_front")
	else:
		swing.start(player)
		direction = ["side", "back", "front"].find(swing.view)

func _process(_delta):
	velocity = Vector2.ZERO
	velocity = velocity.normalized() * speed
	move_and_slide()
	
func take_damage(amount):
	if dead:
		return
	health -= amount
	$health_bar.value = health
	if health <= 0:
		die()
	else:
		flash()

#drops his sword, falls over and burns away. The animation is as long as death_timer
func die():
	dead = true
	swing.stop()
	speed = 0
	$attack_timer.stop()
	$CollisionShape2D.set_deferred("disabled", true)
	$health_bar.visible = false
	$AnimatedSprite2D.scale *= DEATH_SCALE
	$AnimatedSprite2D.texture_filter = TEXTURE_FILTER_NEAREST
	$AnimatedSprite2D.speed_scale = 1
	$AnimatedSprite2D.play("dead_" + ["side", "back", "front"][direction])
	$death_timer.start()

#flash red so it is clear that the hit counted
func flash():
	$AnimatedSprite2D.modulate = Color(1, 0.25, 0.25)
	create_tween().tween_property($AnimatedSprite2D, "modulate", Color.WHITE, 0.2)
	
func _on_attacking_area_body_entered(body):
	if dead:
		return
	player = body
	$attack_timer.start()
	speed = 1

func _on_attacking_area_body_exited(body):
	if dead:
		return
	player = body
	player_chase = false
	$attack_timer.stop()
	speed = BOSS_SPEED

func _on_attack_timer_timeout():
	player_chase = true

func _on_death_timer_timeout():
	Global.score += 50
	Global.energy += 20
	queue_free()

func _on_swing_landed():
	player.take_damage(roundi(damage * randf_range(1 - SPREAD, 1 + SPREAD)))
