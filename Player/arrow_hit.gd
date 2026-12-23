class_name ArrowHit
extends Node2D
#Shows that an arrow hit the player: he flashes red, bits fly off, the damage rises over his head and the camera shakes

const FONT = preload("res://assets/fonts/04B_30__.TTF")
const COLORS = [Color(1, 0.95, 0.85), Color(1, 0.35, 0.25), Color(0.75, 0.12, 0.18)]
const RED = Color(2.2, 0.35, 0.35)
const FLASH_TIME = 0.35 #seconds
const BITS = 14
const PIXEL = 5.0
const BIT_TIME = 0.4
const TEXT_TIME = 0.9
const TEXT_PLACE = Vector2(-40, -85)

var speeds: Array[Vector2] = []
var time: float = 0.0

#direction is where the arrow flies
static func show_on(player: Player, damage: int, direction: Vector2) -> void:
	var effect: ArrowHit = ArrowHit.new()
	effect.z_index = 5
	for i in BITS:
		effect.speeds.append(direction.rotated(randf_range(-1.1, 1.1)) * randf_range(60, 230))
	player.add_child(effect)
	effect.global_scale = Vector2.ONE
	effect.add_text("-" + str(damage))
	player.hero.modulate = RED
	effect.create_tween().tween_property(player.hero, "modulate", Color.WHITE, FLASH_TIME)
	player.get_node("cleave/effect").shake()

func add_text(text: String) -> void:
	var label: Label = Label.new()
	label.text = text
	label.position = TEXT_PLACE
	label.size.x = -2 * TEXT_PLACE.x
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", Color(1, 0.35, 0.3))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	add_child(label)
	var tween: Tween = create_tween()
	tween.tween_property(label, "position:y", TEXT_PLACE.y - 30, TEXT_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.3).set_delay(TEXT_TIME - 0.3)
	tween.tween_callback(queue_free)

func _process(delta: float) -> void:
	time += delta
	queue_redraw()

func _draw() -> void:
	if time > BIT_TIME:
		return
	for i in speeds.size():
		var place: Vector2 = (speeds[i] * time / PIXEL).floor() * PIXEL
		draw_rect(Rect2(place, Vector2.ONE * PIXEL), Color(COLORS[i % COLORS.size()], 1 - time / BIT_TIME))
