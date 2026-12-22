extends CharacterBody2D

const SWING_TIME = 0.25 #seconds his swing stays visible after a blow
const WINDUP = 0.8 #seconds before a blow in which he raises his sword
const VIEWS = ["side", "back", "front"]

var speed = 100
var BOSS_SPEED = 100
var health = 150
var player_chase = false
@onready var player = $"../Player"
var damage = 20
var dead = false
var swung = false #he already struck, so the first part of the wait shows his swing
var direction = 0 #0 = side, 1 = back, 2 = front

func _ready():
	$health_bar.value = health
	
func _physics_process(_delta):
	if !player_chase and !dead:
		stop_windup()
		$AnimatedSprite2D.speed_scale = 1
		if $damage_rate.time_left > 0:
			$damage_rate.stop()
		position += ((player.position - position)/speed).normalized()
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
	elif !dead:
		if $damage_rate.time_left == 0:
			$damage_rate.start()
		wind_up()

func face_player():
	var away = player.position - position
	if absf(away.x) >= 30:
		direction = 0
	else:
		direction = 2 if away.y > 0 else 1
	$AnimatedSprite2D.flip_h = direction == 0 and away.x > 0

#raise the sword, which gets hotter and hotter until the blow lands.
#Follows the timer that deals the damage, so what you see is when it hits
func wind_up():
	var left = $damage_rate.time_left
	if swung and $damage_rate.wait_time - left < SWING_TIME:
		return
	swung = false
	face_player()
	var charge = 1 - left / WINDUP
	if charge < 0:
		$AnimatedSprite2D.play("idle_" + VIEWS[direction])
		return
	$AnimatedSprite2D.animation = "windup_" + VIEWS[direction]
	$AnimatedSprite2D.pause()
	$AnimatedSprite2D.frame = mini(int(charge * 4), 3)
	#he trembles just before he strikes
	$AnimatedSprite2D.offset.x = 10 * (Engine.get_physics_frames() / 3 % 2) if charge > 0.7 else 0

func stop_windup():
	swung = false
	$AnimatedSprite2D.offset.x = 0

func _process(_delta):
	if dead and $death_timer.time_left == 0:
		match direction:
			0:
				$AnimatedSprite2D.play("dead_side")
			1:
				$AnimatedSprite2D.play("dead_back")
			2:
				$AnimatedSprite2D.play("dead_front")
		stop_windup()
		$death_timer.start() 
		$attack_timer.stop()
		$damage_rate.stop()
		$CollisionShape2D.disabled = true
		speed = 0
	velocity = Vector2.ZERO
	velocity = velocity.normalized() * speed
	move_and_slide()
	
func take_damage(amount):
	health -= amount
	$health_bar.value = health
	if health <= 0:
		dead = true
	
func _on_attacking_area_body_entered(body):
	player = body
	$attack_timer.start()
	speed = 1

func _on_attacking_area_body_exited(body):
	player = body
	player_chase = false
	$attack_timer.stop()
	$damage_rate.stop()
	speed = BOSS_SPEED

func _on_attack_timer_timeout():
	player_chase = true

func _on_death_timer_timeout():
	Global.score += 50
	Global.energy += 10
	queue_free()

func _on_damage_rate_timeout():
	if !dead:
		face_player()
		stop_windup()
		swung = true
		$AnimatedSprite2D.animation = "attack_" + VIEWS[direction]
		$AnimatedSprite2D.pause()
		$AnimatedSprite2D.frame = 1 #the one with the slash
		$AudioStreamPlayer2D.play()
		randomize()
		damage = randi_range(10, 30)
		player.take_damage(damage)
