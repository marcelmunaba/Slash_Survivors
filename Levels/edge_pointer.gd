class_name EdgePointer
extends Control
#A small arrow at the edge of the screen that shows the way to something outside of it

const PIXEL = 5.0
const SIZE = 5 #pixels from the tip to the back
const FREE = Rect2(40, 190, 1200, 490) #where the arrow can be, below the bars, score and messages
const COLOR = Color(1, 0.8, 0.38)
const DARK = Color(0.11, 0.05, 0.16)

var target: Vector2 #in the level
var time: float = 0.0

func point_at(place: Vector2) -> void:
	target = place
	show()

func clear() -> void:
	hide()

func _process(delta: float) -> void:
	if visible:
		time += delta
		queue_redraw()

func _draw() -> void:
	var place: Vector2 = get_viewport().get_canvas_transform() * target
	if Rect2(Vector2.ZERO, size).has_point(place) or fmod(time, 0.6) > 0.42: #in sight, or blinking
		return
	var tip: Vector2 = place.clamp(FREE.position, FREE.end)
	var way: Vector2 = place - tip
	var forward: Vector2 = Vector2(signf(way.x), 0) if absf(way.x) > absf(way.y) else Vector2(0, signf(way.y))
	for grow: float in [PIXEL, 0.0]: #the dark edge first
		for i in SIZE:
			var middle: Vector2 = tip - forward * i * PIXEL
			var half: Vector2 = (forward.abs() + forward.orthogonal().abs() * (2 * i + 1)) * PIXEL / 2
			draw_rect(Rect2(middle - half, half * 2).grow(grow), DARK if grow > 0 else COLOR)
