class_name ArrowMark
extends Node2D
#A red mark on the ground that fills up. Then arrows land in it and hurt the player if he still stands there

const ARROW = preload("res://assets/Enemy/arrow_fly_top.PNG")
const WARNING = 1.3 #seconds until the arrows land
const FALL_TIME = 0.3 #of that the arrows can be seen
const STAY_TIME = 0.8 #the arrows stick in the ground
const FEET = Vector2(0, 34) #of the player, from his position
const RADIUS = Vector2(44, 26)
const PIXEL = 4.0
const HEIGHT = 330.0 #the arrows fall from here
const ARROWS = [Vector2(0, 0), Vector2(-20, -7), Vector2(18, 6)]
const COLOR = Color(1, 0.25, 0.2)

static var ring: ImageTexture
static var disc: ImageTexture
var player: Player #null on the information page
var damage: int = 0
var time: float = 0.0
var landed: bool = false
var fill: Sprite2D
var arrows: Array[Sprite2D] = []

func _ready() -> void:
	add_to_group("arrow_marks")
	if not ring:
		ring = draw_ellipse(true)
		disc = draw_ellipse(false)
	fill = add_picture(disc)
	add_picture(ring)
	for place: Vector2 in ARROWS:
		var arrow: Sprite2D = Sprite2D.new()
		arrow.texture = ARROW
		arrow.region_enabled = true
		arrow.region_rect = Rect2(320, 0, 320, 320)
		arrow.scale = Vector2(0.1875, 0.1875)
		arrow.rotation = PI #the art points up
		arrow.texture_filter = TEXTURE_FILTER_NEAREST
		arrow.z_index = 3 #over the characters while it falls
		arrow.visible = false
		add_child(arrow)
		arrows.append(arrow)

func _process(delta: float) -> void:
	time += delta
	fill.modulate.a = snappedf(0.15 + 0.4 * minf(time / WARNING, 1), 0.1)
	var fall: float = clampf((time - WARNING + FALL_TIME) / FALL_TIME, 0, 1)
	for i in arrows.size():
		arrows[i].visible = fall > 0
		arrows[i].position = ARROWS[i] + Vector2(0, -26 - HEIGHT * (1 - fall))
	if not landed and time >= WARNING:
		land()
	if time > WARNING + STAY_TIME:
		queue_free()

func land() -> void:
	landed = true
	for picture in get_children():
		picture.visible = picture in arrows
		picture.z_index = 0 #stuck in the ground, under the characters
	if player and not player.dead and covers(player.position + FEET):
		player.take_damage(damage)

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
