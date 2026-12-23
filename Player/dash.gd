class_name Dash
extends Node2D
#Skill move: a quick dash through enemies. Nothing can hurt the player until it is over, but walls still stop him.
#Locked until it is chosen as an upgrade. The wind around him is in dash_wind.gd

const COST = 15 #energy
const COOLDOWN = 8.0
const TIME = 0.2 #seconds
const SPEED = 900.0 #so 180 pixels far
const FADE = 0.25 #seconds until the wind is gone afterwards
const TRAIL_STEP = 0.04 #seconds between two copies of him
const NOTE_TIME = 0.9
const ENEMIES = 194 #physics layers: enemy, mini_boss and archer
const ARROWS = 256 #physics layer of the arrow_hitbox
const TINT = Color(0.75, 0.95, 1.15, 0.8)

var cooldown: float = 0.0 #seconds until it can be used again
var denied_time: float = 0.0 #seconds left to show that it could not be used
var left: float = 0.0 #seconds of the dash that are left
var wind: float = 0.0 #how strong it blows, 0 to 1
var direction: Vector2 = Vector2.RIGHT
var trail_wait: float = 0.0
var passing: Array = [] #enemies that he and they can walk through: all during the dash, then those he still touches
@onready var player: Player = get_parent()

func _process(delta: float) -> void:
	denied_time = maxf(denied_time - delta, 0)
	cooldown = maxf(cooldown - delta * (Cleave.ENERGY_BOOST if Global.energy_boosted() else 1), 0)
	show_wind(delta)
	if Input.is_action_just_pressed("dash") and not active() and not player.cleave.charging() and not player.shockwave.active():
		try_to_start()

func active() -> bool:
	return left > 0

func locked() -> bool:
	return Upgrades.count("dash") == 0

func ready_to_use() -> bool:
	return not locked() and cooldown == 0 and Global.energy >= COST

func try_to_start() -> void:
	if locked():
		deny("LOCKED", -100)
	elif cooldown > 0:
		deny("READY IN " + str(ceili(cooldown)), -100)
	elif Global.energy < COST:
		player.cleave.no_energy_time = NOTE_TIME
		deny("NEEDS " + str(COST) + " ENERGY", -122) #above the no energy icon
	else:
		Global.energy -= COST
		cooldown = Upgrades.dash_cooldown(Upgrades.count("dash"))
		start(player.wanted_direction())

func start(towards: Vector2) -> void:
	direction = towards.normalized()
	left = TIME
	trail_wait = 0.0
	player.end_swing() #or the sword would cut everyone he passes
	let_through()
	player.get_node("arrow_hitbox").collision_layer = 0 #arrows fly through him
	player.hero.self_modulate = TINT
	$whoosh.play()

#how fast he moves in this frame. The last one is shorter, so that he always gets equally far
func velocity(delta: float) -> Vector2:
	var part: float = minf(delta, left) / delta
	left -= delta
	if left <= 0:
		end()
	return direction * SPEED * part

func end() -> void:
	left = 0.0
	player.get_node("arrow_hitbox").collision_layer = ARROWS
	player.hero.self_modulate = Color.WHITE

#works in both directions. Only changing his collision_mask is not enough, the enemies would be pushed away
func let_through() -> void:
	for enemy in player.get_parent().get_children():
		if enemy is Enemy and not enemy in passing:
			passing.append(enemy)
			player.add_collision_exception_with(enemy)

#they only block each other again once he is out of them, or he would get stuck
func _physics_process(_delta: float) -> void:
	if active() or passing.is_empty():
		return
	var touched: Array = touched_enemies()
	for enemy in passing:
		if is_instance_valid(enemy) and not enemy in touched:
			player.remove_collision_exception_with(enemy)
	passing = touched

func touched_enemies() -> Array:
	var body: CollisionShape2D = player.get_node("body_collision")
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = body.shape
	query.transform = body.global_transform
	query.collision_mask = ENEMIES
	var found: Array = get_world_2d().direct_space_state.intersect_shape(query, 64)
	return found.map(func(result: Dictionary) -> Node: return result.collider).filter(func(body: Node) -> bool: return body in passing)

func show_wind(delta: float) -> void:
	if not active():
		wind = maxf(wind - delta / FADE, 0)
		return
	wind = 1.0
	trail_wait -= delta
	if trail_wait <= 0:
		trail_wait = TRAIL_STEP
		leave_copy()

#a pale copy of him that stays behind and fades
func leave_copy() -> void:
	var hero: Hero = player.hero
	var copy: Sprite2D = Sprite2D.new()
	copy.texture = hero.sprite_frames.get_frame_texture(hero.animation, hero.frame)
	copy.flip_h = hero.flip_h
	copy.texture_filter = TEXTURE_FILTER_NEAREST
	copy.modulate = Color(0.6, 0.9, 1.2, 0.5)
	player.get_parent().add_child(copy)
	copy.global_transform = hero.global_transform
	var fade: Tween = copy.create_tween()
	fade.tween_property(copy, "modulate:a", 0.0, 0.3)
	fade.tween_callback(copy.queue_free)

func deny(reason: String, height: float) -> void:
	denied_time = NOTE_TIME
	player.cleave.show_text(reason, height, Cleave.DENY_COLOR)
	player.cleave.get_node("no_energy").play()

#the player died
func stop() -> void:
	if active():
		end()
	wind = 0.0
	set_process(false)
