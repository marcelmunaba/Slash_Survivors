extends MeleeEnemy

const ELITE_PICTURES = preload("res://Enemy/soldier_hot.tres")
const EYES = {
	"walk_front": [Vector3i(22, 29, 17), Vector3i(22, 29, 18), Vector3i(22, 29, 17), Vector3i(22, 29, 18)],
	"attack_front": [Vector3i(22, 29, 18), Vector3i(22, 29, 17), Vector3i(22, 29, 18)],
	"walk_side": [Vector3i(20, 26, 17), Vector3i(20, 26, 18), Vector3i(20, 26, 17), Vector3i(20, 26, 18)],
	"attack_side": [Vector3i(20, 26, 18), Vector3i(20, 26, 17), Vector3i(20, 26, 18)],
}

func _init() -> void:
	speed = 60
	health = 15 #one hit at the start, level.gd raises it
	damage = 4
	elite_pictures = ELITE_PICTURES
	eye_places = EYES
	pixel = 8.0
	frame_size = Vector2(416, 368)

func _ready() -> void:
	swing.windup = 0.6
	swing.recover = 0.5
	swing.windup_frame = 1
	swing.strike_frame = 2
	swing.rest_frame = 0
	super()

func die() -> void:
	super()
	flash()
	$skull.visible = true
