class_name FallingArrow
extends Node2D
#One arrow of the rain: it comes down at an angle with a trail, throws up some earth and stays stuck
#in the ground. The node stands where it lands

const Dirt = preload("res://Levels/dirt.gd")
const ART = preload("res://assets/Enemy/arrow_fly_top.PNG")
const WHOLE = Rect2(0, 0, 320, 320) #the arrow without the lines of wind, pointing up
const STUCK = Rect2(0, 90, 320, 230) #without the head, that is in the ground
const ART_SCALE = 0.1875
const TIP = 28.0 #pixels from the middle of the art to the tip
const FALL_TIME = 0.26 #seconds
const HEIGHT = 420.0 #how far it flies in sight
const TRAIL = [Color(1, 1, 1, 0.5), Color(0.85, 0.87, 0.95, 0.32), Color(0.7, 0.73, 0.82, 0.16)] #from the arrow to the end
const TRAIL_LENGTH = 34.0 #of each part
const WOBBLE_TIME = 0.35
const FADE_TIME = 0.3

var wait: float = 0.0 #seconds until it can be seen
var angle: float = 0.0 #radians from straight down
var stay_time: float = 1.0 #seconds in the ground
var time: float = 0.0
var stuck: bool = false
var picture: Sprite2D = Sprite2D.new()

func _ready() -> void:
	picture.texture = ART
	picture.texture_filter = TEXTURE_FILTER_NEAREST
	picture.region_enabled = true
	picture.region_rect = WHOLE
	picture.scale = Vector2(ART_SCALE, ART_SCALE)
	picture.rotation = PI
	picture.position.y = -TIP
	add_child(picture)
	rotation = angle
	z_index = 3 #over the characters while it falls
	hide()

func _process(delta: float) -> void:
	time += delta
	var fall: float = (time - wait) / FALL_TIME
	visible = fall > 0
	if not stuck:
		picture.position.y = -TIP - HEIGHT * maxf(1 - fall, 0)
		queue_redraw()
		if fall >= 1:
			land()
		return
	var since: float = time - wait - FALL_TIME
	rotation = angle + sin(since * 45) * 0.12 * maxf(1 - since / WOBBLE_TIME, 0) #trembles
	modulate.a = clampf((stay_time - since) / FADE_TIME, 0, 1)
	if since > stay_time:
		queue_free()

func land() -> void:
	stuck = true
	z_index = 0
	picture.region_rect = STUCK
	picture.position.y = -STUCK.size.y * ART_SCALE / 2
	var dirt: Node2D = Dirt.new()
	dirt.scale = Vector2(1.6, 1.6)
	dirt.rotation = -angle
	add_child(dirt)
	dirt.burst()
	queue_redraw()

func _draw() -> void:
	if stuck: #the hole it made
		draw_rect(Rect2(-6, -2, 12, 4), Color(0.16, 0.09, 0.12))
		draw_rect(Rect2(-4, -4, 8, 8), Color(0.16, 0.09, 0.12))
		return
	var end: float = picture.position.y - 26
	for i in TRAIL.size():
		var width: float = 6.0 - 2 * i
		draw_rect(Rect2(-width / 2, end - TRAIL_LENGTH * (i + 1), width, TRAIL_LENGTH), TRAIL[i])
