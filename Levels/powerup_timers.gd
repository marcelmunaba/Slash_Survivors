class_name PowerupTimers
extends Control
#The running powerups in the middle of the top. Each is a box of sand that runs out, like an hourglass

const Powerup = preload("res://Levels/powerups.gd")
const PICTURES = {
	Powerup.Kind.DAMAGE: [
		"........###",
		".......####",
		"......####.",
		".....####..",
		"....####...",
		"#..####....",
		"##.###.....",
		".####......",
		"..###......",
		".##.##.....",
		"##...#.....",
	],
	Powerup.Kind.ENERGY: [
		".....####..",
		"....####...",
		"...####....",
		"..####.....",
		".########..",
		".#######...",
		"....###....",
		"...###.....",
		"...##......",
		"..##.......",
		"..#........",
	],
	Powerup.Kind.SPEED: [
		"......####.",
		"##....####.",
		"......####.",
		".###..####.",
		"......####.",
		"##...#####.",
		"...#######.",
		"..########.",
		"..########.",
		"...........",
		"..########.",
	],
}
const LIGHT = Color(1, 0.96, 0.88)
const OUTLINE = Color(0.11, 0.05, 0.16)
const BOX = 72.0
const GAP = 16.0
const BORDER = 4.0
const CELL = 4.0 #size of a grain
const SOON = 3.0 #seconds left when it starts to blink
const DARK = Color(0.1, 0.055, 0.15, 0.76)
const FRAME = Color(0.557, 0.329, 0.227)

var time: float = 0.0

func _process(delta: float) -> void:
	time += delta
	queue_redraw()

#seconds left by kind, of the one that lasts longest
func running() -> Dictionary:
	var left: Dictionary = {}
	for powerup: Powerup in get_tree().get_nodes_in_group("running_powerups"):
		left[powerup.id] = maxf(left.get(powerup.id, 0.0), powerup.time_left())
	return left

func _draw() -> void:
	var left: Dictionary = running()
	var kinds: Array = left.keys()
	kinds.sort() #so that they don't change places
	var x: float = (size.x - kinds.size() * (BOX + GAP) + GAP) / 2
	for kind: int in kinds:
		draw_timer(Vector2(roundf(x), 0), kind, left[kind])
		x += BOX + GAP

func draw_picture(corner: Vector2, kind: int, color: Color) -> void:
	draw_set_transform(corner)
	SkillIcon.draw_pixels(self, PICTURES[kind], Vector2.ONE * BOX, CELL, color)
	draw_set_transform(Vector2.ZERO)

func draw_timer(corner: Vector2, kind: int, left: float) -> void:
	var color: Color = Powerup.COLORS[kind]
	var bright: bool = left > SOON or int(time * 6) % 2 == 0
	draw_rect(Rect2(corner, Vector2.ONE * BOX), DARK)
	#the sand sinks in the middle first
	var columns: int = int((BOX - 2 * BORDER) / CELL)
	var height: float = left / Powerup.DURATION * columns
	for column in columns:
		var from_middle: float = absf(column - (columns - 1) / 2.0)
		var grains: int = clampi(roundi(height - 2 + from_middle * 0.5), 0, columns)
		var top: float = corner.y + BOX - BORDER - grains * CELL
		var place: float = corner.x + BORDER + column * CELL
		draw_rect(Rect2(place, top, CELL, grains * CELL), Color(color.darkened(0.35), 0.85 if bright else 0.4))
		if grains > 0:
			draw_rect(Rect2(place, top, CELL, CELL), color if bright else color.darkened(0.35))
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_picture(corner + way * CELL, kind, OUTLINE)
	draw_picture(corner, kind, LIGHT)
	draw_rect(Rect2(corner, Vector2.ONE * BOX).grow(-BORDER / 2), color if bright else FRAME, false, BORDER)
	#grains that fall out at the bottom
	for i in 3:
		var fall: float = fmod(time * 1.6 + i / 3.0, 1.0)
		var grain: Vector2 = Vector2(BOX / 2 - CELL / 2 + (i - 1) * CELL * int(fall > 0.5), BOX + floorf(fall * 5) * CELL)
		draw_rect(Rect2(corner + grain, Vector2.ONE * CELL), Color(color, 1 - fall))
