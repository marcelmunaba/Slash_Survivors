extends Node2D
#Aiming and charging the cleave, and charging the shockwave in its color, the part behind the hero: the area that will be hit, a ring on the ground that closes in on him,
#light rising around him, and a shock wave at every third of the charge

const PIXEL = 4.0
const GOLD = Color(1, 0.78, 0.3)
var light: Color = GOLD
var charge: float = -1.0 #0 to 1, -1 = off
var wave: float = 1.0 #0 to 1, 1 = over
var steps: int = 0
var was_busy: bool = false
@onready var cleave: Cleave = $"../../cleave"

func _ready() -> void:
	global_scale = Vector2.ONE

func show_charge(amount: float, color: Color = GOLD) -> void:
	light = color
	if amount < charge or charge < 0:
		steps = 0
	charge = amount
	if int(charge * 3) > steps:
		steps = int(charge * 3)
		wave = 0.0

func release() -> void:
	charge = -1.0
	wave = 0.0

func _process(delta: float) -> void:
	if charge >= 0 or wave < 1 or cleave.visible or was_busy:
		was_busy = cleave.visible
		wave = minf(wave + delta * 4, 1)
		queue_redraw()

func dot(point: Vector2, color: Color) -> void:
	draw_rect(Rect2((point / PIXEL).floor() * PIXEL, Vector2.ONE * PIXEL), color)

func ring(radius: float, count: int, turn: float, color: Color) -> void:
	for i in count:
		var angle: float = turn + i * TAU / count
		dot(Vector2(cos(angle), sin(angle) * 0.45) * radius, color)

#the area that will be hit, filling up while charging
func draw_area() -> void:
	var done: float = maxf(charge, 0)
	var area: PackedVector2Array = cleave.cone.duplicate()
	draw_set_transform(cleave.global_position - global_position, cleave.rotation)
	draw_colored_polygon(area, Color(1, 1, 1, 0.15))
	var filled: PackedVector2Array = PackedVector2Array()
	for point in area:
		filled.append(point * Vector2(done, 1) if point.x == 0 else point * done)
	if done > 0.05:
		draw_colored_polygon(filled, Color(1, 0.8, 0.3, 0.25))
	area.append(area[0])
	draw_polyline(area, Color(1, 0.8, 0.3) if charge >= 0 else Color(1, 1, 1, 0.6), 3)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if cleave.busy():
		draw_area()
	draw_set_transform(cleave.global_position - global_position)
	cleave.get_node("effect").draw_sweep(self, false)
	draw_set_transform(Vector2.ZERO)
	if wave < 1:
		ring(20 + 75 * wave, 48, 0, Color(1, 0.95, 0.7, 1 - wave))
	if charge < 0:
		return
	ring(80 - 44 * charge, 40, charge * 5, Color(light, 0.35 + 0.65 * charge))
	ring(68 - 40 * charge, 10, -charge * 8, Color(1, 0.95, 0.7, 0.4 + 0.6 * charge))
	#more and taller rays the longer he charges
	var rays = 4 + int(charge * 12)
	for i in rays:
		var x = sin(i * 2.4) * 34
		var part = fmod(charge * 2.5 + i * 0.29, 1.0)
		for k in 3 + int(charge * 6):
			dot(Vector2(x, cos(i * 2.4) * 10 - part * 80 - k * PIXEL), Color(light, (1 - part) * (0.3 + 0.5 * charge)))
