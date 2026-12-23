extends MeleeEnemy

const DEATH_SCALE = 10 #the death sheets have one pixel per art pixel, the others ten
const SPREAD = 0.4 #a hit does up to 40% more or less than damage

func _init() -> void:
	speed = 45
	health = 150
	damage = 15
	points = 50
	kill_energy = 20
	weight = 2.0
	head = 58.0

func _ready() -> void:
	swing.windup = 0.8
	swing.recover = 0.7
	swing.windup_art = true
	swing.strike_frame = 1
	swing.rest_frame = 0
	swing.struck.connect($AudioStreamPlayer2D.play)
	super()
	$health_bar.max_value = health
	$health_bar.value = health

func take_damage(amount: int) -> void:
	super(amount)
	$health_bar.value = health

#drops his sword, falls over and burns away. The animation is as long as death_timer
func play_death() -> void:
	#keeps looking the way he walked or attacked: the animations are named like walk_side
	var view: String = sprite.animation.get_slice("_", 1)
	$health_bar.visible = false
	sprite.scale *= DEATH_SCALE
	sprite.texture_filter = TEXTURE_FILTER_NEAREST
	sprite.speed_scale = 1
	sprite.play("dead_" + view)

func _on_swing_landed() -> void:
	player.take_damage(roundi(damage * randf_range(1 - SPREAD, 1 + SPREAD)))
