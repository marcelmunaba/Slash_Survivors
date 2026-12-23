extends Control
#Explains the touch controls in the settings, the pause menu and the loading screen. Only shown on mobile

const MOON_PIXEL = 5 #size of one pixel of the moon

func _ready() -> void:
	$cleave/button.draw.connect(draw_moon)

#the same moon as on the cleave button
func draw_moon() -> void:
	SkillIcon.draw_pixels($cleave/button, SkillIcon.PIXELS.cleave, $cleave/button.size, MOON_PIXEL, Color.BLACK)
