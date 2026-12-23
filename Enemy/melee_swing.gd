class_name MeleeSwing
extends Node
#A sword attack that can be dodged. Once it starts the enemy stands still and keeps its direction:
#it raises its sword, which heats up, then strikes. The strike misses if the player left the reach
#or got around the enemy by then

signal landed #the strike hit the player
signal struck #the sword came down, hit or miss

const GLOW = Color(2.6, 2.0, 1.2) #brightest right before the strike
const MAX_ANGLE = 1.05 #radians to either side of the direction, 60 degrees

var windup: float = 0.6 #seconds to react
var recover: float = 0.5 #seconds after the strike, a chance to hit back
#frames of the attack_ animations
var windup_frame: int = 0
var strike_frame: int = 1
var rest_frame: int = 0 #after the slash
var windup_art: bool = false #has windup_ animations that show the heat. Without them the whole enemy lights up
var view: String = "side"
var sprite: AnimatedSprite2D
var reach: Area2D
var time: float = -1.0 #seconds since the attack started, -1 = not attacking
var aim: Vector2 = Vector2.LEFT
var rest_position: Vector2

func busy() -> bool:
	return time >= 0

func start(player: Node2D) -> void:
	time = 0.0
	rest_position = sprite.position
	aim = (player.global_position - reach.global_position).normalized()
	sprite.speed_scale = 1
	if absf(aim.x) >= absf(aim.y):
		view = "side"
		sprite.flip_h = aim.x > 0 #the art faces left
	else:
		view = "front" if aim.y > 0 else "back"
		sprite.flip_h = false
	if windup_art:
		show_frame("windup_", 0)
	else:
		show_frame("attack_", windup_frame)

func show_frame(kind: String, frame: int) -> void:
	sprite.animation = kind + view
	sprite.pause()
	sprite.frame = frame

func stop() -> void:
	if busy():
		time = -1.0
		sprite.position = rest_position
		sprite.offset.x = 0
		sprite.self_modulate = Color.WHITE

func _physics_process(delta: float) -> void:
	if not busy():
		return
	var before: float = time
	time += delta
	if time < windup:
		var done: float = time / windup
		sprite.position = rest_position - aim * 5 * done
		if windup_art:
			show_frame("windup_", int(done * 4))
			#trembles just before the strike
			sprite.offset.x = 10 * (Engine.get_physics_frames() / 3 % 2) if done > 0.7 else 0
		else:
			sprite.self_modulate = Color.WHITE.lerp(GLOW, done * done)
	elif before < windup:
		sprite.position = rest_position + aim * 6
		sprite.offset.x = 0
		sprite.self_modulate = Color.WHITE
		show_frame("attack_", strike_frame)
		struck.emit()
		for body in reach.get_overlapping_bodies():
			if absf(aim.angle_to(body.global_position - reach.global_position)) <= MAX_ANGLE:
				landed.emit()
				break
	elif time >= windup + recover:
		stop()
	elif time >= windup + 0.2: #slash is over
		sprite.position = rest_position
		sprite.frame = rest_frame
