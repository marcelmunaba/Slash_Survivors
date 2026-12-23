class_name Shockwave
extends Node2D
#Skill move: he charges like for the cleave, then thrusts his sword into the ground. The wave throws enemies back and stuns them, without damage.
#Locked until it is chosen as an upgrade. The stun itself is in enemy.gd

const COST = 25 #energy
const COOLDOWN = 20.0
const WINDUP = Cleave.WINDUP #seconds of charging with the sword up
const HOLD = 0.35 #seconds with the sword in the ground
const RADIUS = 190.0 #pixels
const FLAT = 0.75 #the wave is seen at an angle: this much less far up and down
const WAVE_TIME = 0.28 #seconds until it is that big
const FADE = 0.2
const PUSH = 130.0 #pixels, how far a soldier next to him is thrown
const STUN = 1.5 #seconds
const NOTE_TIME = 0.9
const PIXEL = 5.0
const COLORS = [Color(1, 0.97, 0.9), Color(0.82, 0.68, 1), Color(0.5, 0.36, 0.78)]
const GLOW = Color(1.9, 1.5, 3) #of the sword
const HERO_GLOW = Color(1.15, 1.05, 1.35)
const SPARK = 4.0 #size of the pixels around the sword
const Dirt = preload("res://Levels/dirt.gd")

var cooldown: float = 0.0 #seconds until it can be used again
var denied_time: float = 0.0 #seconds left to show that it could not be used
var time: float = -1.0 #seconds since he raised the sword, -1 = not in use
var place: Vector2 #where the wave started
var hit: Array = [] #enemies that it already reached
@onready var player: Player = get_parent()

func _ready() -> void:
	top_level = true #the wave stays where it started

func _process(delta: float) -> void:
	denied_time = maxf(denied_time - delta, 0)
	if not charging(): #it starts with the thrust
		cooldown = maxf(cooldown - delta * (Cleave.ENERGY_BOOST if Global.energy_boosted() else 1), 0)
	advance(delta)
	if Input.is_action_just_pressed("shockwave") and time < 0 and not player.cleave.busy() and not player.dash.active():
		try_to_start()

#he is slow and can't attack, sprint or dash
func charging() -> bool:
	return time >= 0 and time < WINDUP

#charging, or standing with the sword in the ground
func active() -> bool:
	return time >= 0 and time < WINDUP + HOLD

func in_ground() -> bool:
	return time >= WINDUP

func locked() -> bool:
	return Upgrades.count("shockwave") == 0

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
		cooldown = Upgrades.shockwave_cooldown(Upgrades.count("shockwave"))
		start()

func start() -> void:
	time = 0.0
	hit.clear()
	player.end_swing()
	player.hero.stop_swing()
	$charge_sound.play() #as long as WINDUP

func advance(delta: float) -> void:
	if time < 0:
		return
	var before: float = time
	time += delta
	if charging():
		show_charge()
	if before < WINDUP and in_ground():
		strike()
	if time > WINDUP + maxf(WAVE_TIME + FADE, HOLD):
		time = -1.0
	queue_redraw()

#the sword and he glow, the light around him is in cleave_aura.gd
func show_charge() -> void:
	global_position = player.global_position
	var done: float = time / WINDUP
	player.hero.sword.modulate = Color.WHITE.lerp(GLOW, done)
	player.hero.self_modulate = Color.WHITE.lerp(HERO_GLOW, done * (0.7 + 0.3 * sin(time * 40)))
	player.cleave.aura.show_charge(done, COLORS[1])

func clear_glow() -> void:
	player.hero.sword.modulate = Color.WHITE
	player.hero.self_modulate = Color.WHITE
	player.cleave.aura.release()

func strike() -> void:
	clear_glow()
	place = player.global_position
	global_position = place + Vector2(0, 36) #his feet
	var dirt: Node2D = Dirt.new()
	dirt.scale = Vector2(3, 3)
	add_child(dirt)
	dirt.burst()
	get_tree().create_timer(Dirt.LIFETIME + 0.2, false).timeout.connect(dirt.queue_free)
	player.cleave.get_node("effect").shake()
	$boom.play()

func front() -> float:
	return RADIUS * minf((time - WINDUP) / WAVE_TIME, 1)

func _physics_process(_delta: float) -> void:
	if not in_ground():
		return
	for enemy in player.get_parent().get_children():
		if not enemy is Enemy or enemy.dead or enemy in hit:
			continue
		var way: Vector2 = enemy.collision.global_position - place
		var distance: float = (way / Vector2(1, FLAT)).length()
		if distance <= front():
			hit.append(enemy)
			if way == Vector2.ZERO:
				way = Vector2.DOWN
			enemy.stun(STUN, way.normalized() * PUSH * (1 - 0.5 * distance / RADIUS)) #less at the edge

func dot(point: Vector2, color: Color) -> void:
	draw_rect(Rect2((point / PIXEL).floor() * PIXEL, Vector2.ONE * PIXEL), color)

#light flies into the blade, more of it as it goes on
func draw_sparks() -> void:
	var done: float = time / WINDUP
	var blade: Vector2 = player.hero.sword.to_global(player.hero.sword.offset) - global_position
	for i in 10 + int(done * 14):
		var part: float = fmod(time * 2.6 + i * 0.37, 1.0) #0 = far away, 1 = in the sword
		var from: Vector2 = Vector2.from_angle(i * 2.4 + part * 1.5) * 90
		for k in 3:
			var left: float = 1 - clampf(part - k * 0.06, 0, 1)
			var point: Vector2 = ((blade + from * left * left) / SPARK).floor() * SPARK
			draw_rect(Rect2(point, Vector2.ONE * SPARK), Color(COLORS[1 if i % 2 else 0], (0.3 + 0.7 * part) * (1 - k * 0.3)))

func _draw() -> void:
	if charging():
		draw_sparks()
	if not in_ground():
		return
	var fade: float = 1 - clampf((time - WINDUP - WAVE_TIME) / FADE, 0, 1)
	#three rings, the first one white and thick
	for r in COLORS.size():
		var radius: float = front() - r * 16
		if radius < 10:
			continue
		var count: int = int(radius * TAU / PIXEL / (1.0 + 0.6 * r))
		for i in count:
			var angle: float = i * TAU / count
			var bumpy: float = radius + sin(i * 2.4) * 3
			dot(Vector2(cos(angle), sin(angle) * FLAT) * bumpy, Color(COLORS[r], fade * (1 - 0.25 * r)))
			if r == 0:
				dot(Vector2(cos(angle), sin(angle) * FLAT) * (bumpy - PIXEL), Color(COLORS[0], fade * 0.8))
	#cracks from the sword
	for i in 7:
		var angle: float = i * TAU / 7 + 0.3
		var length: float = minf(front(), 60 + 22 * (i % 3))
		var step: float = 12.0
		while step < length:
			dot(Vector2(cos(angle), sin(angle) * FLAT) * step + Vector2(0, sin(step * 0.35 + i) * 5), Color(0.12, 0.07, 0.12, fade))
			step += PIXEL

func deny(reason: String, height: float) -> void:
	denied_time = NOTE_TIME
	player.cleave.show_text(reason, height, Cleave.DENY_COLOR)
	player.cleave.get_node("no_energy").play()

#the player died
func stop() -> void:
	if charging():
		clear_glow()
	$charge_sound.stop()
	time = -1.0
	queue_redraw()
	set_process(false)
