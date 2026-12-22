class_name PowerupIcon
extends AnimatedSprite2D
#The picture of a powerup: spins, floats up and down and glows in its color

const WIDTHS = [1.0, 1.0, 1.0, 0.8, 0.5, 0.2, 0.5, 0.8] #one turn, frame by frame
const FRAMES_PER_SECOND = 8.0
const PIXEL = 31.0 #size of one drawn pixel in the pictures

var time: float = 0.0

func show_kind(kind: String, color: Color) -> void:
	play(kind)
	material.set_shader_parameter("color", color)
	$glow.self_modulate = color

func _process(delta: float) -> void:
	time += delta
	material.set_shader_parameter("width", WIDTHS[int(time * FRAMES_PER_SECOND) % WIDTHS.size()])
	offset.y = roundf(sin(time * 2.5) * 1.5) * PIXEL
	$glow.position.y = offset.y
	$glow.modulate.a = 0.75 + 0.25 * sin(time * 4)
