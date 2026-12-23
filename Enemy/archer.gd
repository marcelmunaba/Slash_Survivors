extends Enemy
#Stops at a distance and shoots arrows. His range is wider than high, like the screen,
#so that he can be seen while he shoots

const ARROW = preload("res://Enemy/arrow.tscn")
const ELITE_PICTURES = preload("res://Enemy/archer_hot.tres")
const EYES = {
	"walk_front": [Vector3i(13, 17, 7), Vector3i(13, 17, 8), Vector3i(13, 17, 7), Vector3i(13, 17, 7)],
	"attack_front": [Vector3i(13, 17, 7), Vector3i(13, 17, 7), Vector3i(13, 17, 7)],
	"idle_front": [Vector3i(13, 17, 7), Vector3i(13, 17, 8)],
	"walk_side": [Vector3i(15, 19, 7), Vector3i(15, 19, 8), Vector3i(15, 19, 7), Vector3i(15, 19, 7)],
	"attack_side": [Vector3i(15, 19, 7), Vector3i(15, 19, 7), Vector3i(15, 19, 7), Vector3i(15, 19, 7)],
	"idle_side": [Vector3i(15, 19, 7), Vector3i(15, 19, 8)],
}

var facing: String = "side"

func _init() -> void:
	speed = 60
	health = 1 #any hit kills him
	damage = 5
	points = 15 #more than a soldier, he has to be chased
	elite_pictures = ELITE_PICTURES
	eye_places = EYES
	frame_size = Vector2(320, 320)

#draws the bow. The arrow leaves it when damage_rate runs out, which matches the release frame
func attack() -> void:
	if not $damage_rate.is_stopped() or not $cooldown.is_stopped():
		return
	var to_player: Vector2 = player.position - position
	if absf(to_player.x) >= absf(to_player.y):
		sprite.flip_h = to_player.x > 0 #the art faces left
		facing = "side"
	else:
		sprite.flip_h = false
		facing = "front" if to_player.y > 0 else "back"
	sprite.speed_scale = 1 #the release has to match the arrow
	sprite.stop() #restart from the first frame
	sprite.play("attack_" + facing)
	$damage_rate.start()

#once he draws the bow he shoots, also if the player gets out of his range
func attacking() -> bool:
	return not $damage_rate.is_stopped()

func stop_attack() -> void:
	$damage_rate.stop()

func die() -> void:
	$damage_rate.stop()
	super()

func _on_damage_rate_timeout() -> void:
	var arrow: Arrow = ARROW.instantiate()
	arrow.damage = damage
	arrow.aim(position, player.position)
	if elite:
		arrow.glow()
	get_parent().add_child(arrow)
	$cooldown.start()
	if facing != "side": #only the side animation has a release frame
		sprite.play("idle_" + facing)
