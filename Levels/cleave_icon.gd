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
@export var framed: bool = true
var shown: String = "" #what was drawn last
var cleave: Cleave: #the player's, looked up when it is first needed
	get:
		if cleave == null:
			cleave = get_tree().get_first_node_in_group("cleave")
		return cleave
@onready var home: Vector2 = position

func _ready() -> void:
	$bolt.visible = framed
	$cost.visible = framed

func _process(_delta: float) -> void:
	var left: int = ceili(cleave.cooldown)
	var affordable: bool = Global.energy >= Cleave.COST
	var denied: bool = cleave.denied_time > 0
	$seconds.text = str(left) if left > 0 else ""
	$seconds.modulate = Color(1, 0.45, 0.4) if denied else Color.WHITE
	$key.visible = framed and not Global.touch_mode
	$cost.text = str(Cleave.COST)
	$cost.modulate = Color.WHITE if affordable else Color(1, 0.35, 0.3)
	#shake and turn red when it was pressed but can't be used
	position.x = home.x + sin(cleave.denied_time * 45) * 8 * cleave.denied_time
	var now: String = str(cleave.ready_to_use(), denied)
	if now != shown:
		shown = now
		queue_redraw()

func _draw() -> void:
	var usable: bool = cleave.ready_to_use()
	var denied: bool = cleave.denied_time > 0
	if framed:
		var border: Color = Color(0.557, 0.329, 0.227)
		if usable:
			border = Color(0.84, 0.64, 0.28)
		elif denied:
			border = Color(0.9, 0.2, 0.2)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.055, 0.15, 0.76))
		draw_rect(Rect2(Vector2.ZERO, size), border, false, 4)
	var color: Color = Color(1, 0.8, 0.3) if framed else Color.BLACK
	if denied:
		color = Color(0.9, 0.2, 0.2)
	elif not usable:
		color = color.lerp(Color(0.4, 0.4, 0.4), 0.75)
		color.a = 0.6
	draw_slash(color)

func draw_slash(color: Color) -> void:
	var pixel: float = floorf(size.x * 0.6 / 10)
	var corner: Vector2 = (size - Vector2.ONE * pixel * 10) / 2
	for y in PIXELS.size():
		for x in PIXELS[y].length():
			if PIXELS[y][x] == "#":
				draw_rect(Rect2(corner + Vector2(x, y) * pixel, Vector2.ONE * pixel), color)
