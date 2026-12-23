class_name Enemy
extends CharacterBody2D
#What all enemies share: walking to the player, taking damage and dying.
#Each enemy sets its numbers in _init and says how it attacks in attack()

const SIDE_HEIGHT = 70.0 #less than this above or below the player: he is seen from the side
const FRONT_WIDTH = 30.0 #less than this to the side when he dies: he is seen from the front or back
const ROUTE_TIME = 0.25 #seconds between two looks for a route
const CORNER_REACHED = 4.0 #pixels
const PUSH_TIME = 0.3 #seconds that he slides after a push
const ELITE_SPEED = 110.0 #the player walks at 150
const GUARD_RANGE = 230.0 #a guard attacks when the player is closer

var speed: float = 60.0 #pixels per second
var health: int = 15
var damage: int = 5
var points: int = 10 #score for killing him
var kill_energy: int = 2 #energy for killing him
var dead: bool = false
var in_reach: bool = false #close enough for long enough to attack
var route: PackedVector2Array = [] #corners on the way around obstacles, empty = straight at the player
var route_time: float = randf() * ROUTE_TIME #until the next look. Random, so that not all look in the same frame
var looked_from: Vector2 = Vector2.INF #where he was at the last look
var waiting: bool = false #behind other enemies
var guarding: bool = false #stands still until the player comes close or hits him
var stunned: float = 0.0 #seconds left
var push: Vector2 = Vector2.ZERO #speed after a shockwave, gets slower
var push_slowdown: float = 0.0
var weight: float = 1.0 #heavier ones slide less far
var head: float = 42.0 #how high over the middle of the picture the stars are
#an elite is faster, with burning eyes and a glowing weapon, like the hero with DAMAGE UP
var elite: bool = false
var elite_pictures: SpriteFrames
var eye_places: Dictionary #like HeroPoses.EYES
var pixel: float = 10.0 #size of one pixel in his pictures
var frame_size: Vector2
var step_speed: float = 1.0 #how fast his legs move
var eyes: BurningEyes #only of an elite
@onready var routes: EnemyRoutes = $"../routes"
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var player: Node2D = $"../Player"
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _physics_process(delta: float) -> void:
	if dead:
		return
	velocity = Vector2.ZERO
	if stunned > 0:
		stunned -= delta
		velocity = push
		push = push.move_toward(Vector2.ZERO, push_slowdown * delta)
	elif guarding:
		sprite.play("idle_front")
		guarding = position.distance_to(player.position) > GUARD_RANGE
	elif not attacking():
		if in_reach:
			attack()
		else:
			walk(delta)
	move_and_slide() #also pushes him out of others while he stands still

#can be called before he is in the scene
func become_elite() -> void:
	elite = true
	step_speed = ELITE_SPEED / speed
	speed = ELITE_SPEED
	var picture: AnimatedSprite2D = $AnimatedSprite2D
	picture.sprite_frames = elite_pictures
	eyes = BurningEyes.new(eye_places, pixel, frame_size)
	picture.add_child(eyes)

#true while an attack has to be finished, even if the player is gone
func attacking() -> bool:
	return false

func attack() -> void:
	pass

#thrown back by way, then he can't do anything until the time is over
func stun(seconds: float, way: Vector2) -> void:
	if dead:
		return
	if stunned <= 0:
		var stars: StunStars = StunStars.new()
		stars.position = sprite.position - Vector2(0, head) / scale
		add_child(stars)
	stunned = seconds
	guarding = false
	waiting = false
	push = way / weight * 2 / PUSH_TIME #slows down evenly, so twice as fast at first
	push_slowdown = push.length() / PUSH_TIME
	stop_attack()
	var view: String = sprite.animation.get_slice("_", 1)
	sprite.play("walk_" + view)
	sprite.pause()

func stop_attack() -> void:
	pass

#straight at the player, or along the route if something is in the way
func walk(delta: float) -> void:
	route_time -= delta
	if route_time <= 0:
		#stuck behind the others: wait for a gap instead of pushing from side to side
		waiting = not waiting and in_queue()
		route_time = ROUTE_TIME * (randf_range(2, 4) if waiting else 1.0)
		looked_from = position
		route = routes.find(self, player.position)
	while not route.is_empty() and position.distance_to(route[0]) < CORNER_REACHED:
		route.remove_at(0)
	var target: Vector2 = player.position if route.is_empty() else route[0]
	if not waiting:
		velocity = position.direction_to(target) * speed
	show_walk(target - position, SIDE_HEIGHT if route.is_empty() else absf(target.x - position.x))

#he touches another enemy and hardly moved since the last look
func in_queue() -> bool:
	if position.distance_to(looked_from) > speed * ROUTE_TIME * 0.2:
		return false
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_collider() is Enemy:
			return true
	return false

#less than side_height above or below the target: he is seen from the side
func show_walk(to_target: Vector2, side_height: float) -> void:
	var view: String = "side"
	if absf(to_target.y) >= side_height:
		view = "back" if to_target.y < 0 else "front"
	sprite.flip_h = view == "side" and to_target.x >= 0 #the art faces left
	sprite.speed_scale = step_speed
	sprite.play("walk_" + view)

func take_damage(amount: int) -> void:
	if dead:
		return
	guarding = false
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
	sprite.speed_scale = 1
	if elite:
		eyes.burning = false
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
	stunned = 0.0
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
