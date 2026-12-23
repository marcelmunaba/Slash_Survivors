class_name HouseFire
extends Node2D
#The flames on the house. Every arrow lights one, and the fire spreads from there.
#Part of the house, so that characters in front of it are drawn over the flames

const ART = preload("res://assets/tileSets/Level_Objects/flames.png")
const FRAMES = 8
const SPEED = 11.0 #pictures per second
const PIXEL = 3.0 #size of the art's pixels
enum {SMALL, MEDIUM, LARGE}
#where the arrows hit, from the middle of the house, and the seconds between them
const HITS = [Vector2(-88, -128), Vector2(62, -88), Vector2(-160, -60), Vector2(178, -118), Vector2(-20, -46), Vector2(128, -34)]
const PACE = 0.22
const LAST_HIT = PACE * 5 + FallingArrow.FALL_TIME #seconds
#the flames: place of the foot, size, and the seconds after the first hit
const FLAMES = [
	[Vector2(-88, -122), LARGE, 0.0], [Vector2(62, -82), LARGE, 0.22], [Vector2(-160, -52), LARGE, 0.44],
	[Vector2(178, -112), LARGE, 0.66], [Vector2(-20, -40), MEDIUM, 0.88], [Vector2(128, -28), LARGE, 1.1],
	[Vector2(-126, -124), MEDIUM, 0.7], [Vector2(-46, -122), MEDIUM, 0.9], [Vector2(20, -120), LARGE, 1.3],
	[Vector2(98, -122), MEDIUM, 1.2], [Vector2(-196, -118), MEDIUM, 1.5], [Vector2(212, -44), MEDIUM, 1.7],
	[Vector2(-82, -24), MEDIUM, 1.4], [Vector2(84, -24), MEDIUM, 1.6], [Vector2(-206, -20), SMALL, 1.9],
	[Vector2(-122, 48), SMALL, 2.2], [Vector2(-192, 50), MEDIUM, 2.0], [Vector2(168, 38), SMALL, 2.1],
]
const GROW_TIME = 0.5
const CHARRED = Color(0.62, 0.52, 0.52)
const CHAR_TIME = 4.0
const SMOKE = [Color(0.2, 0.14, 0.2, 0.55), Color(0.3, 0.22, 0.27, 0.4)]
const SMOKE_FROM = [Vector2(-120, -60), Vector2(20, -70), Vector2(150, -55)]
const PUFFS = 7 #from each place
const PUFF_TIME = 2.8
const PUFF_RISE = 130.0

var burning: bool = false
var time: float = 0.0 #since the first hit

func _ready() -> void:
	set_process(false)

func shoot() -> void:
	for i in HITS.size():
		var arrow: FireArrow = FireArrow.new()
		arrow.position = HITS[i]
		arrow.angle = -0.75 if i % 2 == 0 else 0.75 #from both sides
		arrow.wait = i * PACE
		arrow.landed.connect(hit)
		add_child(arrow)

func hit() -> void:
	$hit.play()
	if burning:
		return
	burning = true
	set_process(true)
	create_tween().tween_property($"../Sprite2D", "self_modulate", CHARRED, CHAR_TIME)
	for glow: Node2D in $glows.get_children():
		glow.show()
		glow.self_modulate.a = 0
		create_tween().tween_property(glow, "self_modulate:a", 1.0, 2.0)

func _process(delta: float) -> void:
	time += delta
	queue_redraw()

func _draw() -> void:
	if not burning:
		return
	draw_smoke()
	for i in FLAMES.size():
		draw_flame(i)

func draw_flame(index: int) -> void:
	var age: float = time - FLAMES[index][2]
	if age < 0:
		return
	var kind: int = FLAMES[index][1]
	if age < GROW_TIME: #starts small
		kind = mini(kind, int(age / GROW_TIME * 3))
	var size: Vector2 = Vector2(ART.get_width() / FRAMES, ART.get_height() / 3)
	var picture: int = int(time * SPEED + index * 3) % FRAMES
	var place: Vector2 = FLAMES[index][0] - Vector2(size.x / 2, size.y) * PIXEL
	draw_texture_rect_region(ART, Rect2(place, size * PIXEL), Rect2(Vector2(picture, kind) * size, size))

#square clouds that rise, get bigger and drift to the right
func draw_smoke() -> void:
	for i in SMOKE_FROM.size() * PUFFS:
		var from: Vector2 = SMOKE_FROM[i % SMOKE_FROM.size()]
		var age: float = time - 0.6 - i * PUFF_TIME / (SMOKE_FROM.size() * PUFFS)
		if age < 0:
			continue
		var done: float = fmod(age, PUFF_TIME) / PUFF_TIME
		var place: Vector2 = from + Vector2(done * 34 + sin(i * 5.1 + done * 4) * 12, -PUFF_RISE * done)
		var size: float = snappedf(12 + 20 * done, PIXEL)
		var color: Color = SMOKE[i % SMOKE.size()]
		color.a *= 1 - done
		draw_rect(Rect2(place.snapped(Vector2(PIXEL, PIXEL)) - Vector2(size, size) / 2, Vector2(size, size)), color)
