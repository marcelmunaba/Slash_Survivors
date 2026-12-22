class_name PowerupIcon
extends AnimatedSprite2D
#The picture of a powerup: spins, floats up and down and glows in its color

const SPIN = 2.2 #radians per second
const FLOAT_HEIGHT = 45.0 #pixels of the picture

var time: float = 0.0

func show_kind(kind: String, color: Color) -> void:
	play(kind)
	material.set_shader_parameter("color", color)
	$glow.self_modulate = color

func _process(delta: float) -> void:
	time += delta
	material.set_shader_parameter("turn", wrapf(time * SPIN, -PI / 2, PI / 2))
	offset.y = sin(time * 2.5) * FLOAT_HEIGHT
	$glow.position.y = offset.y
	$glow.modulate.a = 0.75 + 0.25 * sin(time * 4)
