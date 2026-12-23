class_name MapChanges
extends Node2D
#The map gets darker with the difficulty: from the third tier on each one changes something for the rest of the run.
#Nothing has to be put back, a new run loads the level again

signal announced(text: String)

const Dirt = preload("res://Levels/dirt.gd")
const COLD_FIRE = preload("res://Levels/cold_campfire.tres")
#shown when the tier with the same index starts. The fence has its own scene, the red sky comes without a text
const MESSAGES = ["", "", "Fog", "", ""]
#color of the light, by tier. Enemies and powerups are lit too, so it never gets too dark to see them
const LIGHTS = [Color.WHITE, Color.WHITE, Color(0.86, 0.87, 0.98), Color(0.86, 0.87, 0.98), Color(1, 0.76, 0.72)]
const LAST_LIGHT = Color(1, 0.7, 0.65) #reached after ENDLESS_LEVELS
const ENDLESS_LEVELS = 5
const FADE_TIME = 2.5 #seconds
#the part of the fence that breaks, in cells of the objects tile map
const FENCE = Rect2i(63, -8, 8, 3)
const PLANKS = {Vector2i(63, -8): Rect2i(10, 13, 2, 2), Vector2i(66, -6): Rect2i(15, 14, 2, 2), Vector2i(69, -7): Rect2i(10, 10, 2, 2)}
const GAP = Rect2(1008, -124, 128, 20) #where the way opens, in pixels
#what is left of the invisible wall on both sides of it
const WALL_LEFT = [Vector2(-4, -2), Vector2(183, -3), Vector2(183, 5), Vector2(-8, 2)]
const WALL_RIGHT = [Vector2(303, -3), Vector2(376, -3), Vector2(450, 26), Vector2(459, 57), Vector2(456, 331),
	Vector2(381, 341), Vector2(448, 316), Vector2(453, 242), Vector2(450, 60), Vector2(434, 28), Vector2(376, 9), Vector2(303, 8)]

var foggy: bool = false
var fence_broken: bool = false
@onready var level: Node = get_parent()

#the fog is drawn invisibly once: the web build stops for a moment when it sees a new shader
func _ready() -> void:
	#all runs share the material
	$fog.material.set_shader_parameter("amount", 0.0)
	$fog.material.set_shader_parameter("time", 0.0)
	$fog.show()
	await get_tree().process_frame
	await get_tree().process_frame
	$fog.visible = foggy

func _process(delta: float) -> void:
	if $fog.visible:
		$fog.material.set_shader_parameter("time", $fog.material.get_shader_parameter("time") + delta)

func start_tier(index: int) -> void:
	match index:
		2: bring_fog()
		3: $"../fence_scene".play() #calls break_fence
		4: put_out_fires()
	fade_light(LIGHTS[index])
	if MESSAGES[index] != "":
		announced.emit(MESSAGES[index])

func start_endless(endless_level: int) -> void:
	fade_light(LIGHTS[-1].lerp(LAST_LIGHT, minf(float(endless_level) / ENDLESS_LEVELS, 1)))

func fade_light(color: Color) -> void:
	create_tween().tween_property($light, "color", color, FADE_TIME)

func put_out_fires() -> void:
	for fire: String in ["campfire", "campfire2"]:
		var picture: AnimatedSprite2D = level.get_node("ysort/" + fire)
		var cold: Sprite2D = Sprite2D.new()
		cold.texture = COLD_FIRE
		cold.texture_filter = TEXTURE_FILTER_NEAREST
		cold.modulate = level.get_node("objects").modulate
		cold.position = picture.position + Vector2(0, 14 if fire == "campfire2" else 34)
		picture.get_parent().add_child(cold)
		picture.stop()
		picture.hide()
	for glow: String in ["glow0", "glow1"]: #the lamp stays on
		create_tween().tween_property(level.get_node("glows/" + glow), "self_modulate:a", 0.0, 0.6)

func bring_fog() -> void:
	foggy = true
	$fog.show()
	create_tween().tween_method(func(amount: float) -> void: $fog.material.set_shader_parameter("amount", amount), 0.0, 1.0, FADE_TIME)

#opens a new way in behind the house. Only enemies can use it, see player_wall
func break_fence() -> void:
	fence_broken = true
	var tiles: TileMap = level.get_node("objects")
	for y in range(FENCE.position.y, FENCE.end.y):
		for x in range(FENCE.position.x, FENCE.end.x):
			tiles.erase_cell(0, Vector2i(x, y))
	for cell: Vector2i in PLANKS:
		var plank: Rect2i = PLANKS[cell]
		for y in plank.size.y:
			for x in plank.size.x:
				tiles.set_cell(0, cell + Vector2i(x, y), 0, plank.position + Vector2i(x, y))
	var wall: CollisionPolygon2D = level.get_node("invis_wall/CollisionPolygon2D")
	var left: CollisionPolygon2D = CollisionPolygon2D.new()
	left.position = wall.position
	left.polygon = PackedVector2Array(WALL_LEFT)
	wall.polygon = PackedVector2Array(WALL_RIGHT)
	wall.get_parent().add_child(left)
	for x: float in [0.2, 0.5, 0.8]:
		burst(self, GAP.position + GAP.size * Vector2(x, 1))
	$crash.play()
	#the routes can only see the gap once the physics know about it, and those stand still while the game is frozen
	while get_tree().paused:
		await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	level.get_node("ysort/routes").update(GAP.grow(80))

#bits of earth and wood that fly up
static func burst(parent: Node, place: Vector2) -> void:
	var dirt: Node2D = Dirt.new()
	dirt.position = place
	dirt.scale = Vector2(3, 3)
	parent.add_child(dirt)
	dirt.burst()
	parent.get_tree().create_timer(Dirt.LIFETIME + 0.2, false).timeout.connect(dirt.queue_free)
