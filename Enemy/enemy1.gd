extends CharacterBody2D

const SWING = preload("res://Enemy/melee_swing.gd")

var speed = 150
var player_chase = false
@onready var player = $"../Player"
var damage = 4
var health = 15 #one hit at the start, level.gd raises it
var kill_energy = 2
var dead = false
var swing = SWING.new()

func _ready():
	swing.sprite = $AnimatedSprite2D
	swing.reach = $attacking_area
	swing.windup = 0.6
	swing.recover = 0.5
	swing.windup_frame = 1
	swing.strike_frame = 2
	swing.rest_frame = 0
	swing.landed.connect(_on_swing_landed)
	add_child(swing)

func _physics_process(_delta):
	if dead:
		$CollisionShape2D.disabled = true
		if $AnimatedSprite2D.animation.begins_with("dead"):
			return #let the death animation finish
		if (player.position.y - position.y > 0) and (absf(player.position.x - position.x) < 30):
			$AnimatedSprite2D.play("dead_front")
		elif (player.position.y - position.y <= 0) and (absf(player.position.x - position.x) < 30):
			$AnimatedSprite2D.play("dead_back")
		elif (absf(player.position.x - position.x)) >= 30:
			$AnimatedSprite2D.play("dead_side")
	elif swing.busy(): #finishes the attack, even if the player is gone
		return
	elif !player_chase:
		position += ((player.position - position)/speed).normalized()
		if (player.position.x - position.x) < 0 and (absf(player.position.y - position.y) < 70):
			$AnimatedSprite2D.flip_h = false
			$AnimatedSprite2D.play("walk_side")
		elif (player.position.x - position.x) >= 0 and (absf(player.position.y - position.y) < 70):
			$AnimatedSprite2D.flip_h = true
			$AnimatedSprite2D.play("walk_side")
		elif (player.position.y - position.y) < 0:
			$AnimatedSprite2D.flip_h = false
			$AnimatedSprite2D.play("walk_back")
		else:
			$AnimatedSprite2D.flip_h = false
			$AnimatedSprite2D.play("walk_front")
	else:
		swing.start(player)

func _process(_delta):
	velocity = Vector2.ZERO
	velocity = velocity.normalized() * speed
	move_and_slide()
	
func take_damage(amount):
	health -= amount
	flash()
	if health > 0:
		return
	$death_timer.start()
	swing.stop()
	dead = true
	$skull.visible = true
	speed = 0

#flash red so it is clear that the hit counted
func flash():
	$AnimatedSprite2D.modulate = Color(1, 0.25, 0.25)
	create_tween().tween_property($AnimatedSprite2D, "modulate", Color.WHITE, 0.2)

func _on_attacking_area_body_entered(body):
	player = body
	$attack_timer.start()

func _on_attacking_area_body_exited(body):
	player = body
	player_chase = false
	$attack_timer.stop()

func _on_swing_landed():
	player.take_damage(damage)

func _on_attack_timer_timeout():
	player_chase = true

func _on_death_timer_timeout():
	$AnimatedSprite2D.stop()
	$attack_timer.stop()
	Global.score += 10
	Global.energy += kill_energy
	queue_free()# Replace with function body.
