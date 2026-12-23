class_name BurningEyes
extends Node2D
#Flames in the eyes of a character, whose picture is the parent. Drawn in the pixels of that picture

const CORE = Color(1, 0.95, 0.3)
const COLORS = [Color(1, 0.4, 0.05), Color(1, 0.55, 0.1), Color(1, 0.3, 0.08), Color(0.85, 0.12, 0.08)] #from the eye upwards
const FADE_SPEED = 4.0 #per second
const FLICKER = 12.0 #times per second

var eyes: Dictionary #by animation and frame, like HeroPoses.EYES
var pixel: float #size of one pixel in the picture
var frame_size: Vector2
var burning: bool = true
var strength: float = 0.0 #0 to 1
var time: float = randf() * 10 #so that not all flicker alike
@onready var picture: AnimatedSprite2D = get_parent()

func _init(all_eyes: Dictionary, pixel_size: float, size: Vector2) -> void:
	eyes = all_eyes
	pixel = pixel_size
	frame_size = size

func _process(delta: float) -> void:
	var before: float = strength
	strength = move_toward(strength, 1.0 if burning else 0.0, FADE_SPEED * delta)
	time += delta
	if strength > 0 or before > 0:
		queue_redraw()

func cell(x: int, y: int, color: Color) -> void:
	color.a *= strength
	var left: float = x * pixel - frame_size.x / 2
	if picture.flip_h:
		left = -left - pixel
	draw_rect(Rect2(left, y * pixel - frame_size.y / 2, pixel, pixel), color)

#nothing to see from behind
func _draw() -> void:
	if strength <= 0 or not picture.animation in eyes:
		return
	var place: Vector3i = eyes[picture.animation][picture.frame]
	var side: bool = picture.animation.contains("side")
	draw_eye(place.x, place.z, 1 if side else -1, not side)
	draw_eye(place.y, place.z, 1, true)

#the flames lean outwards, or back from the side. The far eye is only one pixel wide from the side
func draw_eye(x: int, y: int, outwards: int, wide: bool) -> void:
	cell(x, y, CORE)
	if wide:
		cell(x + outwards, y, CORE)
	var now: int = int(time * FLICKER) + x
	var tall: int = 3 + int(now * 7 % 5 > 1) + int(now * 3 % 4 == 0)
	for i in tall:
		var color: Color = COLORS[mini(i, COLORS.size() - 1)]
		var lean: int = outwards * int((i + 1 + now % 2) / 2.0)
		cell(x + lean, y - 1 - i, color)
		if wide and i < 2: #broad at the bottom
			cell(x + lean + outwards, y - 1 - i, color)
