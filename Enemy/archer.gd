extends Enemy
#Stops at a distance and shoots arrows

const ARROW = preload("res://Enemy/arrow.tscn")
const RANGE = 0.8 #times the size in the scene, so that he stands on screen while he shoots

var facing: String = "side"

func _init() -> void:
	speed = 60
	health = 1 #any hit kills him
	damage = 5
	points = 15 #more than a soldier, he has to be chased

func _ready() -> void:
	$attacking_range.scale *= RANGE

#draws the bow. The arrow leaves it when damage_rate runs out, which matches the release frame
func attack() -> void:
	if not $damage_rate.is_stopped() or not $cooldown.is_stopped():
		return
	var to_player: Vector2 = player.position - position
	if absf(to_player.x) >= absf(to_player.y):
		sprite.flip_h = to_player.x > 0 #the art faces left
		facing = "side"
	else:
		sprite.flip_h = false
		facing = "front" if to_player.y > 0 else "back"
	sprite.stop() #restart from the first frame
	sprite.play("attack_" + facing)
	$damage_rate.start()

func die() -> void:
	$damage_rate.stop()
	super()

func _on_damage_rate_timeout() -> void:
	var arrow: Arrow = ARROW.instantiate()
	arrow.damage = damage
	arrow.aim(position, player.position)
	get_parent().add_child(arrow)
	$cooldown.start()
	if facing != "side": #only the side animation has a release frame
		sprite.play("idle_" + facing)

func _on_reach_body_exited(body: Node2D) -> void:
	super(body)
	$damage_rate.stop()
