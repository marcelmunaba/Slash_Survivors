extends MeleeEnemy

func _init() -> void:
	speed = 60
	health = 15 #one hit at the start, level.gd raises it
	damage = 4

func _ready() -> void:
	swing.windup = 0.6
	swing.recover = 0.5
	swing.windup_frame = 1
	swing.strike_frame = 2
	swing.rest_frame = 0
	super()

func die() -> void:
	super()
	flash()
	$skull.visible = true
