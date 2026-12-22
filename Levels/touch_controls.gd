extends Control
#Explains the touch controls in the settings, the pause menu and the loading screen. Only shown on mobile

const CleaveIcon = preload("res://Levels/cleave_icon.gd")
const MOON_PIXEL = 5 #size of one pixel of the moon

func _ready() -> void:
	$cleave/button.draw.connect(draw_moon)

#the same moon as on the cleave button
func draw_moon() -> void:
	var button: Control = $cleave/button
	var corner: Vector2 = (button.size - Vector2.ONE * MOON_PIXEL * 10) / 2
	for y in CleaveIcon.PIXELS.size():
		for x in CleaveIcon.PIXELS[y].length():
			if CleaveIcon.PIXELS[y][x] == "#":
				button.draw_rect(Rect2(corner + Vector2(x, y) * MOON_PIXEL, Vector2.ONE * MOON_PIXEL), Color.BLACK)
