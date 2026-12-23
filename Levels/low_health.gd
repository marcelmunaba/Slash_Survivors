extends TextureRect
#Red edges of the screen that pulse while the health is low. The lower it is, the stronger and faster

const LOW = 0.3 #share of the full health
const WEAK = 0.45 #opacity at LOW
const STRONG = 0.85 #opacity just before he dies
const FADE_SPEED = 2.0 #per second

var time: float = 0.0
var shown: float = 0.0 #0 = hidden, 1 = fully there

func _ready() -> void:
	modulate.a = 0

func _process(delta: float) -> void:
	var health: float = float(Global.health) / Global.max_health
	var low: bool = health <= LOW and health > 0
	shown = move_toward(shown, 1.0 if low else 0.0, FADE_SPEED * delta)
	visible = shown > 0
	if not visible:
		return
	var danger: float = 1 - clampf(health / LOW, 0, 1)
	time += delta * lerpf(4, 8, danger)
	modulate.a = shown * lerpf(WEAK, STRONG, danger) * (0.8 + 0.2 * sin(time))
