class_name MeleeEnemy
extends Enemy
#An enemy with a sword. The attack itself is in melee_swing.gd

var swing: MeleeSwing = MeleeSwing.new()

func _ready() -> void:
	swing.sprite = sprite
	swing.reach = $attacking_area
	swing.landed.connect(_on_swing_landed)
	add_child(swing)

func attacking() -> bool:
	return swing.busy()

func attack() -> void:
	swing.start(player)

func stop_attack() -> void:
	swing.stop()

func die() -> void:
	swing.stop()
	super()

func step_back() -> void:
	if not dead:
		swing.stop()
		swing.set_physics_process(false)
	super()

func _on_swing_landed() -> void:
	player.take_damage(damage)
