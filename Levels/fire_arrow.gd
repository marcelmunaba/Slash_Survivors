class_name FireArrow
extends FallingArrow
#A burning arrow that sticks in the house until it is burnt

signal landed

const FIRE_TRAIL = [Color(1, 0.96, 0.84), Color(1, 0.76, 0.29), Color(0.97, 0.59, 0.23, 0.85), Color(0.91, 0.39, 0.18, 0.6), Color(0.55, 0.14, 0.25, 0.35)] #from the head to the end
const SPARKS = [Color(1, 0.96, 0.84), Color(1, 0.76, 0.29), Color(0.91, 0.39, 0.18)]
const PART = 15.0 #length of each part of the trail

func _ready() -> void:
	super()
	stay_time = 1.6

func land() -> void:
	stuck = true
	z_index = 0
	picture.region_rect = STUCK
	picture.position.y = -STUCK.size.y * ART_SCALE / 2
	var sparks: Dirt = Dirt.new()
	sparks.colors = SPARKS
	sparks.scale = Vector2(3, 3)
	sparks.rotation = -angle
	add_child(sparks)
	sparks.burst()
	queue_redraw()
	landed.emit()

func _draw() -> void:
	if stuck:
		return
	var head: float = picture.position.y + TIP
	for i in FIRE_TRAIL.size():
		var width: float = 15.0 - 3 * i
		var sway: float = roundf(sin(time * 40 + i * 1.7) * i)
		draw_rect(Rect2(sway - width / 2, head - PART * (i + 1), width, PART), FIRE_TRAIL[i])
