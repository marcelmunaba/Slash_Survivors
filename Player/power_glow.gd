class_name PowerGlow
extends Node2D
#While DAMAGE UP lasts, the sword glows red and flames rise around the hero. One of these draws behind him, one before him

const PIXEL = 4.0
const COLORS = [Color(1, 0.72, 0.3), Color(1, 0.42, 0.15), Color(0.9, 0.18, 0.12)] #from the bottom to the top of a flame
const SWORD = Color(2.4, 0.75, 0.4)
const FADE_SPEED = 4.0 #per second
const FEET = 34.0
const FLAMES = 15 #behind him
const EMBERS = 5 #before him

var behind: bool = false
var strength: float = 0.0 #0 to 1
var time: float = 0.0
@onready var hero: Hero = owner_player().hero

static func add_to(player: Player) -> void:
	for back: bool in [true, false]:
		var glow: PowerGlow = PowerGlow.new()
		glow.behind = back
		(player.get_node("dust_layer") if back else player).add_child(glow)
		glow.global_scale = Vector2.ONE
		glow.global_position = player.global_position

func owner_player() -> Player:
	return (get_parent().get_parent() if behind else get_parent()) as Player

func _process(delta: float) -> void:
	var before: float = strength
	strength = move_toward(strength, 1.0 if Global.damage_boosted() and not owner_player().dead else 0.0, FADE_SPEED * delta)
	time += delta
	if behind and (strength > 0 or before > 0): #not modulate, the cleave uses that
		hero.sword.self_modulate = Color.WHITE.lerp(SWORD, strength * (0.8 + 0.2 * sin(time * 9)))
	if strength > 0 or before > 0:
		queue_redraw()

func dot(point: Vector2, color: Color) -> void:
	draw_rect(Rect2((point / PIXEL).floor() * PIXEL, Vector2.ONE * PIXEL), color)

func _draw() -> void:
	if strength <= 0:
		return
	if behind:
		for i in FLAMES:
			draw_flame(i)
		return
	for i in EMBERS:
		var part: float = fmod(time * 0.9 + i * 0.37, 1.0) #0 = at his feet, 1 = over his head
		var x: float = sin(i * 2.4) * 28 + sin(time * 5 + i) * 4
		dot(Vector2(x, FEET - part * 85), Color(COLORS[1 if part < 0.6 else 2], (1 - part) * strength))

#a flame that gets narrow and red at the top
func draw_flame(i: int) -> void:
	var x: float = lerpf(-40, 46, float(i) / (FLAMES - 1))
	var middle: float = 1 - absf(x) / 60
	var height: float = (30 + 75 * middle) * (0.75 + 0.25 * sin(time * 11 + i * 2.1)) * strength
	var step: float = 0.0
	while step < height:
		var part: float = step / height
		var sway: float = sin(time * 7 + i + step * 0.08) * 5 * part
		var color: Color = Color(COLORS[int(part * COLORS.size())], 0.9 * (1 - part * 0.5) * strength)
		var y: float = FEET - (1 - middle) * 8 - step
		dot(Vector2(x + sway, y), color)
		if part < 0.6:
			dot(Vector2(x + sway + PIXEL, y), color)
		step += PIXEL
