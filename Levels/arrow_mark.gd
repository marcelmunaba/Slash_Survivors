class_name ArrowMark
extends Node2D
#A red mark on the ground that fills up. Then arrows land in it and hurt the player if he still stands there

const WARNING = 1.3 #seconds until the arrows land
const SPREAD_TIME = 0.12 #the arrows of one mark land shortly after each other
const STAY_TIME = 1.1 #the arrows stick in the ground
const FEET = Vector2(0, 34) #of the player, from his position
const RADIUS = Vector2(44, 26)
const PIXEL = 4.0
const ARROWS = [Vector2(-3, -12), Vector2(-24, 0), Vector2(22, -2), Vector2(2, 11)]
const COLOR = Color(1, 0.25, 0.2)

static var ring: ImageTexture
static var disc: ImageTexture
var player: Player #null on the information page
var damage: int = 0
var time: float = 0.0
var landed: bool = false
var fill: Sprite2D
var edge: Sprite2D

func _ready() -> void:
	add_to_group("arrow_marks")
	if not ring:
		ring = draw_ellipse(true)
		disc = draw_ellipse(false)
	fill = add_picture(disc)
	edge = add_picture(ring)
	var angle: float = randf_range(0.2, 0.34) #a volley comes from one side
	for place: Vector2 in ARROWS:
		var arrow: FallingArrow = FallingArrow.new()
		arrow.position = place + Vector2(randf_range(-4, 4), randf_range(-3, 3)).round()
		arrow.angle = angle + randf_range(-0.09, 0.09)
		arrow.wait = WARNING - FallingArrow.FALL_TIME - randf_range(0, SPREAD_TIME)
		arrow.stay_time = STAY_TIME
		add_child(arrow)

func _process(delta: float) -> void:
	time += delta
	fill.modulate.a = snappedf(0.15 + 0.4 * minf(time / WARNING, 1), 0.1)
	if not landed and time >= WARNING:
		land()
	if time > WARNING + STAY_TIME:
		queue_free()

func land() -> void:
	landed = true
	fill.hide()
	edge.modulate = Color(1, 1, 1, 0.6)
	create_tween().tween_property(edge, "modulate:a", 0.0, 0.25)
	if player and not player.dead and covers(player.position + FEET):
		player.take_arrow(damage, Vector2.DOWN)

func covers(place: Vector2) -> bool:
	return ((place - position) / RADIUS).length() <= 1

func add_picture(texture: Texture2D) -> Sprite2D:
	var picture: Sprite2D = Sprite2D.new()
	picture.texture = texture
	picture.texture_filter = TEXTURE_FILTER_NEAREST
	picture.scale = Vector2(PIXEL, PIXEL)
	add_child(picture)
	return picture

#an ellipse in whole pixels, only its edge or filled
static func draw_ellipse(edge: bool) -> ImageTexture:
	var size: Vector2i = Vector2i(RADIUS * 2 / PIXEL)
	var image: Image = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var inside: Callable = func(x: int, y: int) -> bool:
		return ((Vector2(x, y) + Vector2(0.5, 0.5)) / Vector2(size) * 2 - Vector2.ONE).length() <= 1
	for y in size.y:
		for x in size.x:
			var border: bool = not (inside.call(x - 1, y) and inside.call(x + 1, y) and inside.call(x, y - 1) and inside.call(x, y + 1))
			if inside.call(x, y) and (border or not edge):
				image.set_pixel(x, y, COLOR)
	return ImageTexture.create_from_image(image)
