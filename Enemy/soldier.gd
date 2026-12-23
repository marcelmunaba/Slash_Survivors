class_name Soldier
extends MeleeEnemy

const HOT_PICTURES = preload("res://Enemy/soldier_hot.tres") #with a glowing sword and eyes
const PIXEL = 8.0
const FRAME_SIZE = Vector2(416, 368)
const WALK_SPEED = 60.0 #that the pictures are made for
#where his eyes are, like HeroPoses.EYES
const EYES = {
	"walk_front": [Vector3i(22, 29, 17), Vector3i(22, 29, 18), Vector3i(22, 29, 17), Vector3i(22, 29, 18)],
	"attack_front": [Vector3i(22, 29, 18), Vector3i(22, 29, 17), Vector3i(22, 29, 18)],
	"walk_side": [Vector3i(20, 26, 17), Vector3i(20, 26, 18), Vector3i(20, 26, 17), Vector3i(20, 26, 18)],
	"attack_side": [Vector3i(20, 26, 18), Vector3i(20, 26, 17), Vector3i(20, 26, 18)],
}

var eyes: BurningEyes #only of the soldiers in an ambush

func _init() -> void:
	speed = 60
	health = 15 #one hit at the start, level.gd raises it
	damage = 4

func _ready() -> void:
	swing.windup = 0.6
	swing.recover = 0.5
	swing.windup_frame = 1
	swing.strike_frame = 2
	swing.rest_frame = 0
	super()

#burning eyes and a glowing sword, like the hero with DAMAGE UP
static func heat(picture: AnimatedSprite2D) -> BurningEyes:
	picture.sprite_frames = HOT_PICTURES
	var flames: BurningEyes = BurningEyes.new(EYES, PIXEL, FRAME_SIZE)
	picture.add_child(flames)
	return flames

func rush(new_speed: float) -> void:
	speed = new_speed
	eyes = heat(sprite)
	sprite.speed_scale = speed / WALK_SPEED

func die() -> void:
	sprite.speed_scale = 1
	super()
	if eyes:
		eyes.burning = false
	flash()
	$skull.visible = true
