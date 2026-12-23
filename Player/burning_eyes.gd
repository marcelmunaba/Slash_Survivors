class_name BurningEyes
extends Node2D
#While DAMAGE UP lasts, his eyes burn and the sword glows red. Drawn in the pixels of the hero, who is the parent

const CELL = 10.0 #a pixel of the hero, HeroPoses.SPRITE_PIXEL
const CORE = Color(1, 0.95, 0.3)
const COLORS = [Color(1, 0.4, 0.05), Color(1, 0.55, 0.1), Color(1, 0.3, 0.08), Color(0.85, 0.12, 0.08)] #from the eye upwards
const SWORD = Color(2.4, 0.75, 0.4)
const FADE_SPEED = 4.0 #per second
const FLICKER = 12.0 #times per second

var strength: float = 0.0 #0 to 1
var time: float = 0.0
@onready var hero: Hero = get_parent()
@onready var player: Player = hero.get_parent()

func _process(delta: float) -> void:
	var before: float = strength
	strength = move_toward(strength, 1.0 if Global.damage_boosted() and not player.dead else 0.0, FADE_SPEED * delta)
	time += delta
	if strength > 0 or before > 0:
		hero.sword.self_modulate = Color.WHITE.lerp(SWORD, strength * (0.8 + 0.2 * sin(time * 9))) #not modulate, the cleave uses that
		queue_redraw()

func cell(x: int, y: int, color: Color) -> void:
	color.a *= strength
	var left: float = x * CELL - HeroPoses.FRAME_SIZE / 2.0
	if hero.flip_h:
		left = -left - CELL
	draw_rect(Rect2(left, y * CELL - HeroPoses.FRAME_SIZE / 2.0, CELL, CELL), color)

#nothing to see from behind
func _draw() -> void:
	if strength <= 0 or not hero.animation in HeroPoses.EYES:
		return
	var eyes: Vector3i = HeroPoses.EYES[hero.animation][hero.frame]
	var side: bool = hero.animation.contains("side")
	draw_eye(eyes.x, eyes.z, 1 if side else -1, not side)
	draw_eye(eyes.y, eyes.z, 1, true)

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
