extends Area2D

enum Kind {DAMAGE, ENERGY, HP, SPEED}
const ICONS = ["damage", "energy", "hp", "speed"] #by kind
const COLORS = [Color(1, 0.3, 0.2), Color(1, 0.88, 0.3), Color(0.3, 1, 0.55), Color(0.25, 0.65, 1)]
const DAMAGE_BONUS = 20
const ENERGY_RATE = 3 #times the normal energy rate
const HP_BONUS = 15
const SPEED_BONUS = 100

var id: Kind #set before it is added to the level
var used: bool = false

func _ready() -> void:
	$icon.show_kind(ICONS[id], COLORS[id])

func _on_area_entered(_area: Area2D) -> void:
	if used:
		return
	used = true
	match id:
		Kind.DAMAGE:
			Global.damage += DAMAGE_BONUS
		Kind.ENERGY:
			Global.rate = ENERGY_RATE
		Kind.HP:
			Global.health += HP_BONUS
		Kind.SPEED:
			Global.speed += SPEED_BONUS
	$CollisionShape2D.set_deferred("disabled", true)
	$icon.visible = false
	$shadow.visible = false
	$buff_timer.start()

func _on_buff_timer_timeout() -> void:
	match id:
		Kind.DAMAGE:
			Global.damage = Global.base_damage
		Kind.ENERGY:
			Global.rate = 1
		Kind.SPEED:
			Global.speed = Global.base_speed
	queue_free()
