class_name Dirt
extends Node2D
#Bits of earth that fly up when the sword lands, drawn in whole pixels of the background

const COLORS = [Color(0.54, 0.31, 0.24), Color(0.33, 0.2, 0.21), Color(0.44, 0.25, 0.25)]
const GRAVITY = 110.0 #background pixels per second, every second
const AMOUNT = 20
const LIFETIME = 0.7 #seconds

var colors: Array = COLORS
var speeds: Array[Vector2] = []
var time: float = 0.0

func _ready() -> void:
	set_process(false)

func burst() -> void:
	for i in AMOUNT:
		speeds.append(Vector2(randf_range(12, 48) * [-1, 1].pick_random(), randf_range(-50, -15)))
	set_process(true)

func _process(delta: float) -> void:
	time += delta
	queue_redraw()
	if time > LIFETIME:
		speeds.clear()
		set_process(false)

func _draw() -> void:
	for i in speeds.size():
		var place: Vector2 = Vector2(4 * signf(speeds[i].x), 0) + speeds[i] * time + Vector2(0, GRAVITY * time * time / 2)
		draw_rect(Rect2(place.round(), Vector2.ONE), colors[i % colors.size()])
