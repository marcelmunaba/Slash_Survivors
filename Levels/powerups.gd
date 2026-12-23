extends Area2D

enum Kind {DAMAGE, ENERGY, HP, SPEED}
const ICONS = ["damage", "energy", "hp", "speed"] #by kind
const COLORS = [Color(1, 0.3, 0.2), Color(1, 0.88, 0.3), Color(0.3, 1, 0.55), Color(0.25, 0.65, 1)]
const DURATION = 10.0 #seconds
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
			var before: int = Global.health
			Global.health += HP_BONUS
			Global.healed.emit(before)
		Kind.SPEED:
			Global.speed += SPEED_BONUS
	$CollisionShape2D.set_deferred("disabled", true)
	$icon.visible = false
	$shadow.visible = false
	if id != Kind.HP: #that one is over at once
		add_to_group("running_powerups")
	$buff_timer.start(DURATION)

func time_left() -> float:
	return $buff_timer.time_left

#others of the same kind go on
func _on_buff_timer_timeout() -> void:
	remove_from_group("running_powerups")
	var left: int = get_tree().get_nodes_in_group("running_powerups").filter(func(other: Node) -> bool: return other.id == id).size()
	match id:
		Kind.DAMAGE:
			Global.damage = Global.base_damage + left * DAMAGE_BONUS
		Kind.ENERGY:
			Global.rate = ENERGY_RATE if left > 0 else 1
		Kind.SPEED:
			Global.speed = Global.base_speed + left * SPEED_BONUS
	queue_free()
