class_name SkillIcon
extends Control
#Shows if a skill move is ready: bright when it is, dark with the seconds left when it isn't, with a padlock while it is locked.
#Next to it are the key (not in touch mode) and the energy it costs

const PIXELS = {
	"cleave": [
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
	],
	"dash": [
		".....##...",
		"....#..#..",
		".......#..",
		"#######...",
		"..........",
		"#########.",
		".........#",
		"#####....#",
		".....#.##.",
		"...##.....",
	],
	"shockwave": [
		"....##....",
		"...####...",
		"....##....",
		"....##....",
		"....##....",
		"#...##...#",
		"#.#.##.#.#",
		"#.#....#.#",
		".#.####.#.",
		"..#....#..",
	],
}
const PADLOCK = [
	"..####..",
	".#....#.",
	".#....#.",
	"########",
	"########",
	"###..###",
	"###..###",
	"########",
	"########",
]
const COLORS = {"cleave": Color(1, 0.8, 0.3), "dash": Color(0.6, 0.9, 1), "shockwave": Color(0.8, 0.66, 1)}

@export var framed: bool = true
@export var skill_name: String = "cleave" #also the group of its node
@export var key: String = "Q"
var shown: String = "" #what was drawn last
var skill: Node: #the player's Cleave, Dash or Shockwave, looked up when it is first needed
	get:
		if skill == null:
			skill = get_tree().get_first_node_in_group(skill_name)
		return skill
@onready var home: Vector2 = position

func _ready() -> void:
	$key.text = key

func _process(_delta: float) -> void:
	var left: int = ceili(skill.cooldown)
	var affordable: bool = Global.energy >= skill.COST
	var denied: bool = skill.denied_time > 0
	var locked: bool = skill.locked()
	$seconds.text = str(left) if left > 0 else ""
	$seconds.modulate = Color(1, 0.45, 0.4) if denied else Color.WHITE
	$key.visible = framed and not Global.touch_mode
	$key.modulate.a = 0.45 if locked else 1.0
	$bolt.visible = framed and not locked
	$cost.visible = framed and not locked
	$cost.text = str(skill.COST)
	$cost.modulate = Color.WHITE if affordable else Color(1, 0.35, 0.3)
	#shake and turn red when it was pressed but can't be used
	position.x = home.x + sin(skill.denied_time * 45) * 8 * skill.denied_time
	var now: String = str(skill.ready_to_use(), denied, locked)
	if now != shown:
		shown = now
		queue_redraw()

func _draw() -> void:
	var usable: bool = skill.ready_to_use()
	var denied: bool = skill.denied_time > 0
	if framed:
		var border: Color = Color(0.557, 0.329, 0.227)
		if usable:
			border = Color(0.84, 0.64, 0.28)
		elif denied:
			border = Color(0.9, 0.2, 0.2)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.055, 0.15, 0.76))
		draw_rect(Rect2(Vector2.ZERO, size), border, false, 4)
	var color: Color = COLORS[skill_name] if framed else Color.BLACK
	if denied:
		color = Color(0.9, 0.2, 0.2)
	elif not usable:
		color = color.lerp(Color(0.4, 0.4, 0.4), 0.75)
		color.a = 0.6
	var pixel: float = floorf(size.x * 0.6 / 10)
	if skill.locked():
		draw_pixels(self, PIXELS[skill_name], size, pixel, Color(color, 0.25))
		var metal: Color = Color(0.9, 0.3, 0.3) if denied else Color(0.8, 0.78, 0.84) if framed else Color(0.15, 0.13, 0.18)
		draw_pixels(self, PADLOCK, size, pixel, metal)
	else:
		draw_pixels(self, PIXELS[skill_name], size, pixel, color)

#a picture made of # in the middle of a box
static func draw_pixels(on: CanvasItem, rows: Array, box: Vector2, pixel: float, color: Color) -> void:
	var corner: Vector2 = ((box - Vector2(rows[0].length(), rows.size()) * pixel) / 2).floor()
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "#":
				on.draw_rect(Rect2(corner + Vector2(x, y) * pixel, Vector2.ONE * pixel), color)
