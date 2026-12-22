extends CharacterBody2D

const SWING = preload("res://Enemy/melee_swing.gd")

var speed = 100
var BOSS_SPEED = 100
const WALK = 0.75 #pixels per physics frame, soldiers walk 1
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
	swing.strike_frames = {"attack_side": 1, "attack_front": 0, "attack_back": 1}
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
		direction = ["attack_side", "attack_back", "attack_front"].find($AnimatedSprite2D.animation)

func _process(_delta):
	if dead and $death_timer.time_left == 0:
		match direction:
			0:
				$AnimatedSprite2D.play("dead_side")
			1:
				$AnimatedSprite2D.play("dead_back")
			2:
				$AnimatedSprite2D.play("dead_front")
		$death_timer.start() 
		$attack_timer.stop()
		$CollisionShape2D.disabled = true
		speed = 0
	velocity = Vector2.ZERO
	velocity = velocity.normalized() * speed
	move_and_slide()
	
func take_damage(amount):
	health -= amount
	$health_bar.value = health
	flash()
	if health <= 0:
		swing.stop()
		dead = true

#flash red so it is clear that the hit counted
func flash():
	$AnimatedSprite2D.modulate = Color(1, 0.25, 0.25)
	create_tween().tween_property($AnimatedSprite2D, "modulate", Color.WHITE, 0.2)
	
func _on_attacking_area_body_entered(body):
	player = body
	$attack_timer.start()
	speed = 1

func _on_attacking_area_body_exited(body):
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
