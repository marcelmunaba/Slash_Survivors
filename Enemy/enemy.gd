class_name Enemy
extends CharacterBody2D
#What all enemies share: walking to the player, taking damage and dying.
#Each enemy sets its numbers in _init and says how it attacks in attack()

const SIDE_HEIGHT = 70.0 #less than this above or below the player: he is seen from the side
const FRONT_WIDTH = 30.0 #less than this to the side when he dies: he is seen from the front or back

var speed: float = 60.0 #pixels per second
var health: int = 15
var damage: int = 5
var points: int = 10 #score for killing him
var kill_energy: int = 2 #energy for killing him
var dead: bool = false
var in_reach: bool = false #close enough for long enough to attack
@onready var player: Node2D = $"../Player"
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _physics_process(delta: float) -> void:
	if dead or attacking():
		return
	if in_reach:
		attack()
	else:
		walk(delta)

#only pushes enemies out of each other and out of obstacles, walk() does the walking
func _process(_delta: float) -> void:
	velocity = Vector2.ZERO
	move_and_slide()

#true while an attack has to be finished, even if the player is gone
func attacking() -> bool:
	return false

func attack() -> void:
	pass

func walk(delta: float) -> void:
	position += position.direction_to(player.position) * speed * delta
	var to_player: Vector2 = player.position - position
	var view: String = "side"
	if absf(to_player.y) >= SIDE_HEIGHT:
		view = "back" if to_player.y < 0 else "front"
	sprite.flip_h = view == "side" and to_player.x >= 0 #the art faces left
	sprite.play("walk_" + view)

func take_damage(amount: int) -> void:
	if dead:
		return
	health -= amount
	if health > 0:
		flash()
	else:
		die()

#flash red so it is clear that the hit counted
func flash() -> void:
	sprite.modulate = Color(1, 0.25, 0.25)
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.2)

#he disappears when death_timer runs out
func die() -> void:
	dead = true
	$attack_timer.stop()
	$CollisionShape2D.set_deferred("disabled", true)
	$death_timer.start()
	play_death()

func play_death() -> void:
	var to_player: Vector2 = player.position - position
	var view: String = "side"
	if absf(to_player.x) < FRONT_WIDTH:
		view = "front" if to_player.y > 0 else "back"
	sprite.play("dead_" + view)

func _on_reach_body_entered(_body: Node2D) -> void:
	if not dead:
		$attack_timer.start()

func _on_reach_body_exited(_body: Node2D) -> void:
	in_reach = false
	$attack_timer.stop()

func _on_attack_timer_timeout() -> void:
	in_reach = true

func _on_death_timer_timeout() -> void:
	Global.score += points
	Global.energy += kill_energy
	queue_free()

#the player died: stop fighting and make room, so that he can be seen
func step_back() -> void:
	if dead:
		return
	set_physics_process(false)
	set_process(false)
	var away: Vector2 = position - player.position
	if absf(away.x) < 40: #to the sides, he lies in the middle
		away.x = 40.0 if away.x >= 0 else -40.0
	away.y *= 0.5
	var step: Tween = create_tween()
	if away.length() < 130:
		var place: Vector2 = player.position + away.normalized() * randf_range(125, 150)
		step.tween_property(self, "position", place, 0.5).set_ease(Tween.EASE_OUT)
	else:
		step.tween_interval(0.2)
	if sprite.animation.begins_with("windup") or sprite.animation.begins_with("attack"):
		sprite.play("walk_side")
		sprite.flip_h = away.x < 0 #looks at him
	step.tween_callback(sprite.pause)
