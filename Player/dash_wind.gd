extends Node2D
#Wind that whirls around the hero while he dashes, in pixels. One of these draws the half behind him, one the half in front

const PIXEL = 4.0
const TURNS = 16.0 #radians per second
const LENGTH = 20 #pixels of a streak
#height over his feet and radius
const RINGS = [Vector2(2, 54), Vector2(20, 44), Vector2(38, 50), Vector2(86, 34)] #none across his face

@export var in_front: bool = false
@export var dash_path: NodePath
var turn: float = 0.0
var blowing: bool = false
@onready var dash: Dash = get_node(dash_path)

func _ready() -> void:
	global_scale = Vector2.ONE

func _process(delta: float) -> void:
	if dash.wind > 0 or blowing:
		blowing = dash.wind > 0
		turn += TURNS * delta
		queue_redraw()

func _draw() -> void:
	if dash.wind <= 0:
		return
	for r in RINGS.size():
		var radius: float = RINGS[r].y * (1.3 - 0.3 * dash.wind) #flies apart at the end
		for streak in 2:
			for i in LENGTH:
				var angle: float = turn + r * 1.3 + streak * PI - i * 0.1
				if (sin(angle) > 0) != in_front:
					continue
				var point: Vector2 = Vector2(cos(angle) * radius, sin(angle) * radius * 0.35 - RINGS[r].x)
				var fade: float = (1 - float(i) / LENGTH) * dash.wind
				draw_rect(Rect2((point / PIXEL).floor() * PIXEL, Vector2.ONE * PIXEL), Color(0.8, 0.96, 1, fade))
