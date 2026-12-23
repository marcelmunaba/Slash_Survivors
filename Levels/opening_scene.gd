class_name OpeningScene
extends Node2D
#The start of a run from the menu: the hero comes out of his house and draws his sword.
#The game waits until it is over. Any key or tap skips it

const DOOR = Vector2(611, 64)
const PLACE = Vector2(606, 128) #at the foot of the stairs, where the run starts
const DOOR_SIZE = 0.6 #the door is small, so he is further away there
const INSIDE = Color(0.03, 0.02, 0.05)
const ZOOM = Vector2(2.7, 2.7)
const LOOK_AT = Vector2(606, 95)
const WAIT = 0.5 #seconds, at the empty door
const WALK = 1.5
const GRAB = 0.4 #his hand is at the sword
const DRAW_POSES = {3: 0.05, 4: 0.06, 5: 0.14} #of the cleave, in seconds
const RAISED = 0.8
const BACK = 0.8
const TIP = Vector2(0.1, 0.13) #of the blade, in the picture of the sword
const GLINT = 4.0 #size of its pixels, before the zoom

var playing: bool = false
var glint: float = -1.0 #0 to 1, -1 = none
var camera: Camera2D
var tween: Tween
@onready var player: Player = $"../ysort/Player"
@onready var hero: Hero = player.get_node("hero")
@onready var view: Camera2D = player.get_node("Camera2D")
@onready var hud: CanvasLayer = $"../CanvasLayer"
@onready var hero_size: Vector2 = hero.scale

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	z_index = 5

func play() -> void:
	playing = true
	Global.freeze(true)
	hud.hide()
	camera = view.duplicate()
	add_child(camera)
	camera.zoom = ZOOM
	camera.global_position = LOOK_AT
	camera.make_current()
	player.position = DOOR
	hero.process_mode = PROCESS_MODE_ALWAYS
	hero.grip.hide()
	hero.face(Vector2.DOWN)
	hero.play("walk_front")
	come_closer(0)
	tween = create_tween()
	tween.tween_interval(WAIT)
	tween.tween_method(come_closer, 0.0, 1.0, WALK)
	tween.tween_callback(grab)
	tween.tween_interval(GRAB)
	tween.tween_callback($sword_draw.play)
	for pose: int in DRAW_POSES:
		tween.tween_callback(hero.show_cleave.bind(pose))
		tween.tween_interval(DRAW_POSES[pose])
	tween.tween_callback(raise_sword)
	tween.tween_property(self, "glint", 1.0, RAISED).from(0.0)
	tween.tween_callback(stand)
	tween.tween_property(camera, "zoom", view.zoom, BACK).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(camera, "global_position", PLACE, BACK).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(end)

func _process(_delta: float) -> void:
	if playing:
		queue_redraw()

func _input(event: InputEvent) -> void:
	if playing and event.is_pressed() and not event.is_echo() and not event is InputEventMouseMotion:
		tween.kill()
		playing = false
		#the press was only for the scene, it still counts as new in this frame
		await get_tree().process_frame
		await get_tree().physics_frame
		await get_tree().process_frame
		end()

#from the dark doorway down the stairs
func come_closer(way: float) -> void:
	player.position = DOOR.lerp(PLACE, way)
	hero.scale = hero_size * lerpf(DOOR_SIZE, 1, way)
	hero.modulate = INSIDE.lerp(Color.WHITE, smoothstep(0.05, 0.6, way))
	hero.modulate.a = smoothstep(0, 0.12, way)

func grab() -> void:
	hero.grip.show()
	hero.show_cleave(1)

func raise_sword() -> void:
	hero.show_frame("attack_front_slash", 0)
	hero.place_sword()

func stand() -> void:
	glint = -1
	hero.move(Vector2.ZERO)

#a star that runs up the blade
func _draw() -> void:
	if glint < 0 or glint > 0.7:
		return
	var way: float = glint / 0.7
	var blade: Sprite2D = hero.sword
	var tip: Vector2 = blade.global_transform * (blade.get_rect().position + blade.get_rect().size * TIP)
	var place: Vector2 = blade.global_position.lerp(tip, minf(way * 1.6, 1)).round()
	var arm: int = roundi(sin(way * PI) * 3)
	var pixel: float = GLINT / 2
	for i in range(-arm, arm + 1):
		var color: Color = Color(1, 1, 1, 1.0 - absf(i) / (arm + 1.0) * 0.6)
		draw_rect(Rect2(place + Vector2(i, 0) * pixel, Vector2.ONE * pixel), color)
		draw_rect(Rect2(place + Vector2(0, i) * pixel, Vector2.ONE * pixel), color)

func end() -> void:
	playing = false
	come_closer(1)
	hero.grip.show()
	stand()
	queue_redraw()
	hero.process_mode = PROCESS_MODE_INHERIT
	view.make_current()
	view.reset_smoothing()
	view.force_update_scroll()
	camera.queue_free()
	hud.show()
	Global.freeze(false)
