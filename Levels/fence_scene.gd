class_name FenceScene
extends Node2D
#The game freezes, the camera moves to the fence and shows how it breaks, then it moves back to the player

signal finished

const ZOOM = Vector2(2, 2)
const THERE = 0.9 #seconds
const WAIT = 0.35 #before it breaks
const LOOK = 1.1 #afterwards
const BACK = 0.7

var playing: bool = false
@onready var changes: MapChanges = $"../map_changes"
@onready var view: Camera2D = $"../ysort/Player/Camera2D"
@onready var hud: CanvasLayer = $"../CanvasLayer"

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS

func play() -> void:
	playing = true
	Global.freeze(true)
	hud.hide()
	changes.process_mode = PROCESS_MODE_ALWAYS #for the bits of wood, the sound and the light
	var camera: Camera2D = view.duplicate()
	add_child(camera)
	var start: Vector2 = view.get_screen_center_position()
	camera.global_position = start
	camera.make_current()
	var tween: Tween = create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(camera, "global_position", closest(camera, MapChanges.GAP.get_center(), ZOOM), THERE)
	tween.parallel().tween_property(camera, "zoom", ZOOM, THERE)
	tween.tween_interval(WAIT)
	tween.tween_callback(changes.break_fence)
	for i in 6:
		tween.tween_property(camera, "offset", Vector2.from_angle(i * 2.4) * (6 - i), 0.04)
	tween.tween_property(camera, "offset", Vector2.ZERO, 0.04)
	tween.tween_interval(LOOK)
	tween.tween_property(camera, "global_position", start, BACK)
	tween.parallel().tween_property(camera, "zoom", view.zoom, BACK)
	tween.tween_callback(end.bind(camera))

func end(camera: Camera2D) -> void:
	view.make_current()
	camera.queue_free()
	changes.process_mode = PROCESS_MODE_INHERIT
	hud.show()
	Global.freeze(false)
	playing = false
	finished.emit()

#the camera stops at the edges of the map. Its place has to be inside, or it would wait there on the way back
func closest(camera: Camera2D, place: Vector2, zoom: Vector2) -> Vector2:
	var half: Vector2 = get_viewport_rect().size / zoom / 2
	return place.clamp(Vector2(camera.limit_left, camera.limit_top) + half, Vector2(camera.limit_right, camera.limit_bottom) - half)
