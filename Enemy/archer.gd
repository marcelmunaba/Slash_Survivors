extends CharacterBody2D

const ARROW = preload("res://Enemy/arrow.tscn")

var speed = 150
var player_chase = false
@onready var player = $"../Player"
var damage = 5
var dead = false
var facing = "side"

const RANGE = 0.8 #times the size in the scene, so that he stands on screen while he shoots

func _ready():
	$attacking_range.scale *= RANGE

func _physics_process(_delta):
	if dead:
		$CollisionShape2D.disabled = true
		if (player.position.y - position.y > 0) and (absf(player.position.x - position.x) < 30):
			$AnimatedSprite2D.play("dead_front")
		elif (player.position.y - position.y <= 0) and (absf(player.position.x - position.x) < 30):
			$AnimatedSprite2D.play("dead_back")
		elif (absf(player.position.x - position.x)) >= 30:
			$AnimatedSprite2D.play("dead_side")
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
	elif $damage_rate.is_stopped() and $cooldown.is_stopped():
		draw_bow()

#the arrow leaves the bow when damage_rate runs out, which matches the release frame
func draw_bow():
	var to_player = player.position - position
	if absf(to_player.x) >= absf(to_player.y):
		$AnimatedSprite2D.flip_h = to_player.x > 0 #the art faces left
		facing = "side"
	else:
		$AnimatedSprite2D.flip_h = false
		facing = "front" if to_player.y > 0 else "back"
	$AnimatedSprite2D.stop() #restart from the first frame
	$AnimatedSprite2D.play("attack_" + facing)
	$damage_rate.start()

func _process(_delta):
	velocity = Vector2.ZERO
	velocity = velocity.normalized() * speed
	move_and_slide()
	
func take_damage(_damage):
	$death_timer.start()
	dead = true
	$damage_rate.stop()
	$attack_timer.stop()
	speed = 0


func _on_attacking_range_body_entered(body):
	player = body
	$attack_timer.start()

func _on_death_timer_timeout():
	$AnimatedSprite2D.stop()
	$damage_rate.stop()
	$attack_timer.stop()
	Global.score += 15 #more than a soldier, he has to be chased
	Global.energy += 2
	queue_free()# Replace with function body.


func _on_damage_rate_timeout():
	var arrow = ARROW.instantiate()
	arrow.damage = damage
	arrow.aim(position, player.position)
	get_parent().add_child(arrow)
	$cooldown.start()
	if facing != "side": #only the side animation has a release frame
		$AnimatedSprite2D.play("idle_" + facing)

func _on_attack_timer_timeout():
	player_chase = true

func _on_attacking_range_body_exited(body):
	player = body
	player_chase = false
	$attack_timer.stop()
	$damage_rate.stop()
