class_name MapScene
extends Node2D
#The game freezes, the camera moves to a place where the map changes and then back to the player

signal finished

const ZOOM = Vector2(2, 2)
const THERE = 0.9 #seconds
const BACK = 0.7

var playing: bool = false
var camera: Camera2D
var start: Vector2 #of the camera
@onready var view: Camera2D = $"../ysort/Player/Camera2D"
@onready var hud: CanvasLayer = $"../CanvasLayer"

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS

#what happens there is added to the tween
func go_to(place: Vector2) -> Tween:
	playing = true
	Global.freeze(true)
	hud.hide()
	camera = view.duplicate()
	add_child(camera)
	start = view.get_screen_center_position()
	camera.global_position = start
	camera.make_current()
	var tween: Tween = create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(camera, "global_position", closest(place), THERE)
	tween.parallel().tween_property(camera, "zoom", ZOOM, THERE)
	return tween

func go_back(tween: Tween) -> void:
	tween.tween_property(camera, "global_position", start, BACK)
	tween.parallel().tween_property(camera, "zoom", view.zoom, BACK)
	tween.tween_callback(end)

func shake(tween: Tween, strength: int) -> void:
	for i in strength:
		tween.tween_property(camera, "offset", Vector2.from_angle(i * 2.4) * (strength - i), 0.04)
	tween.tween_property(camera, "offset", Vector2.ZERO, 0.04)

func end() -> void:
	view.make_current()
	camera.queue_free()
	hud.show()
	Global.freeze(false)
	playing = false
	finished.emit()

#the camera stops at the edges of the map. Its place has to be inside, or it would wait there on the way back
func closest(place: Vector2) -> Vector2:
	var half: Vector2 = get_viewport_rect().size / ZOOM / 2
	return place.clamp(Vector2(camera.limit_left, camera.limit_top) + half, Vector2(camera.limit_right, camera.limit_bottom) - half)
