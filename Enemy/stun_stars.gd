class_name StunStars
extends Node2D
#Stars that circle over the head of a stunned enemy, who is the parent

const PIXEL = 3.0
const SHAPE = [Vector2(0, -1), Vector2(-1, 0), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)]
const STARS = 3
const RADIUS = Vector2(20, 7)
const COLOR = Color(1, 0.88, 0.35)
const EDGE = Color(0.3, 0.16, 0.1)

var time: float = 0.0
@onready var enemy: Enemy = get_parent()

func _ready() -> void:
	z_index = 3
	global_scale = Vector2.ONE #the enemies are scaled

func _process(delta: float) -> void:
	time += delta
	queue_redraw()
	if enemy.stunned <= 0 or enemy.dead:
		queue_free()

func _draw() -> void:
	for i in STARS:
		var angle: float = time * 5 + i * TAU / STARS
		var middle: Vector2 = (Vector2(cos(angle), sin(angle)) * RADIUS / PIXEL).round() * PIXEL
		for color: Color in [EDGE, COLOR]:
			for part: Vector2 in SHAPE:
				draw_rect(Rect2(middle + part * PIXEL, Vector2.ONE * PIXEL).grow(PIXEL / 2 if color == EDGE else 0.0), color)
