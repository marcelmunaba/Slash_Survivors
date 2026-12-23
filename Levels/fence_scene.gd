class_name FenceScene
extends Node2D
#The game freezes, the camera moves to the fence and shows how it breaks
#and soldiers march in. Then it moves back to the player

signal finished

const ZOOM = Vector2(2, 2)
const THERE = 0.9 #seconds
const WAIT = 0.35 #before it breaks
const LOOK = 0.4 #before the soldiers come, and after they are in
const SOLDIERS = [Vector2(1045, -50), Vector2(1099, -50), Vector2(1045, -100), Vector2(1099, -100)] #where they stop
const MARCH = 170.0 #pixels, from above the edge of the map
const MARCH_TIME = 2.0
const PLAYER_ROOM = Vector2(90, 75) #they stop before him if he stands in the way
const BACK = 0.7

var playing: bool = false
var marching: Array[Enemy] = []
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
	tween.tween_callback(march)
	tween.tween_interval(MARCH_TIME + LOOK)
	tween.tween_property(camera, "global_position", start, BACK)
	tween.parallel().tween_property(camera, "zoom", view.zoom, BACK)
	tween.tween_callback(end.bind(camera))

#moved from here, because the enemies stand still while the game is frozen. Afterwards they fight like all others
func march() -> void:
	var player: Player = view.get_parent()
	var back: float = 0.0
	if absf(player.position.x - MapChanges.GAP.get_center().x) < PLAYER_ROOM.x:
		back = maxf(SOLDIERS[0].y + PLAYER_ROOM.y - player.position.y, 0)
	for place: Vector2 in SOLDIERS:
		var soldier: Enemy = $"../spawner".add_soldier(place - Vector2(0, MARCH + back))
		soldier.sprite.process_mode = PROCESS_MODE_ALWAYS
		soldier.sprite.play("walk_front")
		marching.append(soldier)
		create_tween().tween_property(soldier, "position:y", place.y - back, MARCH_TIME)

func end(camera: Camera2D) -> void:
	view.make_current()
	camera.queue_free()
	changes.process_mode = PROCESS_MODE_INHERIT
	for soldier in marching:
		soldier.sprite.process_mode = PROCESS_MODE_INHERIT
	marching.clear()
	hud.show()
	Global.freeze(false)
	playing = false
	finished.emit()

#the camera stops at the edges of the map. Its place has to be inside, or it would wait there on the way back
func closest(camera: Camera2D, place: Vector2, zoom: Vector2) -> Vector2:
	var half: Vector2 = get_viewport_rect().size / zoom / 2
	return place.clamp(Vector2(camera.limit_left, camera.limit_top) + half, Vector2(camera.limit_right, camera.limit_bottom) - half)
