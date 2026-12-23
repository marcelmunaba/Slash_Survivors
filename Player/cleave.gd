class_name Cleave
extends Node2D
#Skill move: a slash that flies out in a cone and goes through everything in it.
#Q shows the cone, which follows the mouse. A click charges and fires it, Q again cancels.
#On the touch pad letting go fires it. How it looks is in cleave_effect.gd and cleave_aura.gd

signal slashed

const ENERGY_BOOST = 2 #times as fast ready again with the energy powerup
const COST = 30 #energy, 30% of the full bar
const COOLDOWN = 30.0
const WINDUP = 0.7 #seconds of charging before the slash
const NOTE_TIME = 0.9 #seconds the reason why it can't be used, or the healing, stays visible
const DAMAGE_TIMES = 3 #times the sword's damage
const LIFESTEAL = 0.1 #share of the health that the enemies lose
const HEAL_COLOR = Color(0.5, 0.95, 0.45)
const DENY_COLOR = Color(1, 0.42, 0.36)
const TIP = Vector2(-50, 0) #the cone starts a bit behind the player, so that it is as wide as him where he stands
const RADIUS = 250.0 #from the tip, so 200 pixels in front of the player
const HALF_ANGLE = 0.61 #radians, 35 degrees
const HIT_TIME = 0.15
const DURATION = 0.35 #hitting and fading out
const TARGETS = 194 #physics layers: enemy, mini_boss and archer

var cooldown: float = 0.0 #seconds until it can be used again
var note_time: float = 0.0 #seconds left to show the note over the player
var denied_time: float = 0.0 #seconds left to show that it could not be used
var no_energy_time: float = 0.0 #seconds left to show the no energy icon over the player
var aiming: bool = false #showing the cone, nothing is paid yet
var with_pad: bool = false #aiming with the touch pad
var pad_aim: Vector2 = Vector2.ZERO #direction from the touch pad, zero when it isn't used
var pad_held: bool = false #a finger is on the touch pad
var uses_mouse: bool = false #false for touch and gamepad
var charge: float = -1.0 #seconds spent charging, -1 = not charging
var time: float = DURATION #since the slash started
var hit: Array[Node2D] = [] #bodies already damaged by this cleave
var drained: int = 0 #health the enemies lost to this cleave
var healed: int = 0 #part of it the player got so far
var cone: PackedVector2Array #the area that is hit, the same shape that is drawn
var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
@onready var hero: Hero = $"../hero"
@onready var aura: Node2D = $"../dust_layer/cleave_aura"
@onready var note: Label = $"../cleave_note"

func _ready() -> void:
	global_scale = Vector2.ONE #the player is scaled down, the reach shouldn't be
	var half_width: float = TIP.x * tan(HALF_ANGLE)
	cone = PackedVector2Array([Vector2(0, half_width), Vector2(0, -half_width)])
	for i in 9:
		cone.append(TIP + Vector2.from_angle(lerpf(HALF_ANGLE, -HALF_ANGLE, i / 8.0)) * RADIUS)
	query.shape = ConvexPolygonShape2D.new()
	query.shape.points = cone
	query.collision_mask = TARGETS

func _input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION: #a finger, not a mouse
		return
	if event is InputEventMouseButton or (event is InputEventMouseMotion and event.relative != Vector2.ZERO):
		uses_mouse = true
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		uses_mouse = false

func _process(delta: float) -> void:
	no_energy_time -= delta
	show_note(delta)
	if charging(): #the cooldown starts with the slash
		charge += delta
		aura.show_charge(minf(charge / WINDUP, 0.999))
		if charge >= WINDUP:
			slash()
		return
	cooldown = maxf(cooldown - delta * (ENERGY_BOOST if Global.energy_boosted() else 1), 0)
	if aiming:
		update_aim()
	elif Input.is_action_just_pressed("cleave") and not $"../shockwave".active():
		try_to_aim()
	elif visible:
		time += delta
		visible = time < DURATION

#the player is slow and can't attack or sprint meanwhile, see Player.gd
func charging() -> bool:
	return charge >= 0

#the attack button fires the cleave then
func busy() -> bool:
	return aiming or charging()

#it is there from the start, the others are not
func locked() -> bool:
	return false

func ready_to_use() -> bool:
	return cooldown == 0 and Global.energy >= COST

#the player looks at the cone until the slash is over. Without mouse or pad it is the other way round
func leads_player() -> bool:
	return charging() or time < DURATION or (aiming and (pad_aim != Vector2.ZERO or aims_with_mouse()))

func aims_with_mouse() -> bool:
	return uses_mouse and not Global.touch_mode

#where the slash will go: the touch pad, else the mouse, else where the player looks
func aim() -> Vector2:
	if pad_aim != Vector2.ZERO:
		return pad_aim
	if aims_with_mouse():
		var to_mouse: Vector2 = get_global_mouse_position() - global_position
		if to_mouse.length() > 20:
			return to_mouse.normalized()
	return hero.facing()

func try_to_aim() -> void:
	if cooldown > 0:
		deny("READY IN " + str(ceili(cooldown)), -100)
	elif Global.energy < COST:
		deny_energy()
	else:
		start_aiming()

func start_aiming() -> void:
	aiming = true
	with_pad = pad_held
	if not with_pad:
		pad_aim = Vector2.ZERO #left over from the pad
	rotation = aim().angle()
	visible = true

func update_aim() -> void:
	rotation = aim().angle()
	if with_pad:
		if not pad_held:
			start_charging()
	elif Input.is_action_just_pressed("cleave"):
		stop_aiming()
	elif Input.is_action_just_pressed("attack") and not over_button():
		start_charging()

func stop_aiming() -> void:
	aiming = false
	visible = false

#a click on the pause button shouldn't fire
func over_button() -> bool:
	return Input.is_action_just_pressed("mouse left click") and get_viewport().gui_get_hovered_control() is BaseButton

#the direction is fixed from here on
func start_charging() -> void:
	aiming = false
	if Global.energy < COST: #used up while aiming
		stop_aiming()
		deny_energy()
		return
	Global.energy -= COST
	cooldown = Upgrades.cooldown(Upgrades.count("cooldown"))
	charge = 0.0
	$charge_sound.play() #as long as WINDUP

func slash() -> void:
	charge = -1.0
	time = 0.0
	pad_aim = Vector2.ZERO
	hit.clear()
	drained = 0
	healed = 0
	aura.release()
	$effect.shake()
	$slash.play()
	slashed.emit()

func _physics_process(_delta: float) -> void:
	if time >= HIT_TIME:
		return
	#ask directly: an Area2D would still report the previous direction right after turning
	query.transform = global_transform
	for result in get_world_2d().direct_space_state.intersect_shape(query, 64):
		var body: Node2D = result.collider
		if body in hit or not body is Enemy or body.dead:
			continue
		hit.append(body)
		var before: int = body.health
		body.take_damage(Global.damage * DAMAGE_TIMES)
		drained += before - maxi(body.health, 0)
		if body.dead:
			$kill.play()
	for crate: SupplyCrate in get_tree().get_nodes_in_group("crates"):
		if Geometry2D.is_point_in_polygon(to_local(crate.global_position), cone):
			crate.take_hit(SupplyCrate.HITS)
	heal()

#counts all enemies together, so that no part of a point gets lost
func heal() -> void:
	var amount: int = roundi(drained * LIFESTEAL) - healed
	if amount <= 0 or Global.health <= 0: #too late when he is dead
		return
	healed += amount
	if Global.health < Global.max_health:
		Global.health += amount
		show_text("+" + str(healed), -100, HEAL_COLOR)

func deny_energy() -> void:
	no_energy_time = NOTE_TIME
	deny("NEEDS " + str(COST) + " ENERGY", -122) #above the no energy icon

#tell why it can't be used, over the player. The icon on the screen shakes too
func deny(reason: String, height: float) -> void:
	show_text(reason, height, DENY_COLOR)
	denied_time = NOTE_TIME
	$no_energy.play()

func show_text(text: String, height: float, color: Color) -> void:
	note.text = text
	note.position.y = height
	note.add_theme_color_override("font_color", color)
	note_time = NOTE_TIME

func show_note(delta: float) -> void:
	denied_time = maxf(denied_time - delta, 0)
	note_time = maxf(note_time - delta, 0)
	var left: float = note_time / NOTE_TIME
	note.visible = left > 0
	note.modulate.a = minf(left * 3, 1)
	#shakes when it could not be used
	note.position.x = -112 + sin(left * 40) * 6 * maxf(denied_time / NOTE_TIME - 0.5, 0)

#the player died
func stop() -> void:
	$charge_sound.stop()
	charge = -1.0
	stop_aiming()
	note.visible = false
	aura.visible = false
	set_process(false)
	set_physics_process(false)
