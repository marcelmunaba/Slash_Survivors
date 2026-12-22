extends Control
#Shows if the cleave is ready: bright when it is, dark with the seconds left when it isn't.
#Next to it are the key (not in touch mode) and the energy it costs

const PIXELS = [
	"..####....",
	"....####..",
	"......###.",
	".......###",
	".......###",
	".......###",
	".......###",
	"......###.",
	"....####..",
	"..####....",
]
@export var framed = true
var shown = ""
var was_denied = false
@onready var home = position

func _ready():
	$bolt.visible = framed
	$cost.visible = framed

func _process(_delta):
	var left = ceili(Global.cleave_cooldown)
	var ready_to_use = left == 0 and Global.energy >= Global.cleave_cost
	$seconds.text = str(left) if left > 0 else ""
	$key.visible = framed and not Global.touch_mode
	$cost.text = str(Global.cleave_cost)
	$cost.modulate = Color(1, 1, 1) if Global.energy >= Global.cleave_cost else Color(1, 0.35, 0.3)
	var now = str(ready_to_use, left)
	#shake and turn red when it was pressed but can't be used
	var denied = Global.cleave_denied > 0
	position.x = home.x + sin(Global.cleave_denied * 45) * 8 * Global.cleave_denied
	$seconds.modulate = Color(1, 0.45, 0.4) if denied else Color.WHITE
	if now != shown or denied != was_denied:
		was_denied = denied
		shown = now
		queue_redraw()

func _draw():
	var ready_to_use = Global.cleave_cooldown == 0 and Global.energy >= Global.cleave_cost
	if framed:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.055, 0.15, 0.76))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.84, 0.64, 0.28) if ready_to_use else Color(0.9, 0.2, 0.2) if Global.cleave_denied > 0 else Color(0.557, 0.329, 0.227), false, 4)
	var color = Color(1, 0.8, 0.3) if framed else Color(0, 0, 0)
	if not ready_to_use:
		color = color.lerp(Color(0.4, 0.4, 0.4), 0.75)
		color.a = 0.6
	if Global.cleave_denied > 0:
		color = Color(0.9, 0.2, 0.2)
	var pixel = floorf(size.x * 0.6 / 10)
	var corner = (size - Vector2.ONE * pixel * 10) / 2
	for y in PIXELS.size():
		for x in PIXELS[y].length():
			if PIXELS[y][x] == "#":
				draw_rect(Rect2(corner + Vector2(x, y) * pixel, Vector2.ONE * pixel), color)
