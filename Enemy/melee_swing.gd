extends Node
#A sword attack that can be dodged. Once it starts the enemy stands still and keeps its direction:
#it leans back and lights up, then strikes. The strike misses if the player left the reach
#or got around the enemy by then

signal landed #the strike hit the player
signal struck #the sword came down, hit or miss

const MAX_ANGLE = 1.05 #radians to either side of the direction, 60 degrees

var windup = 0.6 #seconds to react
var recover = 0.5 #seconds after the strike, a chance to hit back
var glow = Color(2.6, 2.0, 1.2) #brightest right before the strike
var strike_frames = {} #frame of each attack animation that shows the slash. The frame to wait in is the other one
var sprite
var reach #Area2D
var time = -1.0 #seconds since the attack started, -1 = not attacking
var aim = Vector2.LEFT
var rest_position

func busy():
	return time >= 0

func winding_up():
	return time >= 0 and time < windup

func start(player):
	time = 0.0
	rest_position = sprite.position
	aim = (player.global_position - reach.global_position).normalized()
	sprite.speed_scale = 1
	if absf(aim.x) >= absf(aim.y):
		sprite.animation = "attack_side"
		sprite.flip_h = aim.x > 0 #the art faces left
	else:
		sprite.animation = "attack_front" if aim.y > 0 else "attack_back"
		sprite.flip_h = false
	sprite.pause()
	sprite.frame = 1 - strike_frames[sprite.animation]

func stop():
	if busy():
		time = -1.0
		sprite.position = rest_position
		sprite.self_modulate = Color.WHITE

func _physics_process(delta):
	if not busy():
		return
	var before = time
	time += delta
	if time < windup:
		var done = time / windup
		sprite.position = rest_position - aim * 5 * done
		sprite.self_modulate = Color.WHITE.lerp(glow, done * done)
	elif before < windup:
		sprite.position = rest_position + aim * 6
		sprite.self_modulate = Color.WHITE
		sprite.frame = strike_frames[sprite.animation]
		struck.emit()
		for body in reach.get_overlapping_bodies():
			if absf(aim.angle_to(body.global_position - reach.global_position)) <= MAX_ANGLE:
				landed.emit()
				break
	elif time >= windup + recover:
		stop()
	elif time >= windup + 0.2: #slash is over
		sprite.position = rest_position
		sprite.frame = 1 - strike_frames[sprite.animation]
