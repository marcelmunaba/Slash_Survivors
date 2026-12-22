extends Node2D
#Skill move: a slash that flies out in a cone and goes through everything in it.
#Q shows the cone, which follows the mouse. A click charges and fires it, Q again cancels.
#On the touch pad letting go fires it

const COST = 30 #energy, 30% of the full bar
const COOLDOWN = 30.0
const WINDUP = 0.7 #seconds of charging before the slash
const NOTE_TIME = 0.9 #seconds the reason why it can't be used stays visible
const DAMAGE_TIMES = 3 #times the sword's damage
const TIP = Vector2(-50, 0) #the cone starts a bit behind the player, so that it is as wide as him where he stands
const RADIUS = 250.0 #from the tip, so 200 pixels in front of the player
const HALF_ANGLE = 0.61 #radians, 35 degrees
const HIT_TIME = 0.15
const DURATION = 0.35 #hitting and fading out
const PIXEL = 6.0 #size of the effect's pixels
const TARGETS = 194 #physics layers: enemy, mini_boss and archer

var aiming = false #showing the cone, nothing is paid yet
var with_pad = false #aiming with the touch pad
var charge = -1.0 #seconds spent charging, -1 = not charging
var time = DURATION #since the slash started
var no_energy_time = 0.0 #seconds left to show the no energy icon over the player
var hit = [] #bodies already damaged by this cleave
var query = PhysicsShapeQueryParameters2D.new()
@onready var player = get_parent()
@onready var aura = player.get_node("dust_layer/cleave_aura")
@onready var note = player.get_node("cleave_note")
@onready var grip = player.get_node("swordd/grip")
@onready var hero = player.get_node("hero")
@onready var sword = player.get_node("swordd/grip/sword")

func _ready():
	Global.cleave_cooldown = 0.0
	Global.cleave_cost = COST
	Global.cleave_denied = 0.0
	Global.cleave_aim = Vector2.ZERO
	global_scale = Vector2.ONE #the player is scaled down, the reach shouldn't be
	#the same shape that is drawn
	var points = PackedVector2Array([Vector2(0, TIP.x * tan(HALF_ANGLE)), Vector2(0, -TIP.x * tan(HALF_ANGLE))])
	for i in 9:
		points.append(TIP + Vector2.from_angle(lerpf(HALF_ANGLE, -HALF_ANGLE, i / 8.0)) * RADIUS)
	query.shape = ConvexPolygonShape2D.new()
	query.shape.points = points
	query.collision_mask = TARGETS

func _process(delta):
	no_energy_time -= delta
	show_note(delta)
	if not charging(): #the cooldown starts with the slash
		Global.cleave_cooldown = maxf(Global.cleave_cooldown - delta, 0)
	if charging():
		charge += delta
		aura.show_charge(minf(charge / WINDUP, 0.999))
		if charge >= WINDUP:
			slash()
	elif aiming:
		rotation = aim().angle()
		if with_pad:
			if not Global.cleave_held:
				start()
		elif Input.is_action_just_pressed("cleave"):
			stop_aiming()
		elif Input.is_action_just_pressed("attack") and not over_button():
			start()
	elif Input.is_action_just_pressed("cleave"):
		if Global.cleave_cooldown > 0:
			deny("READY IN " + str(ceili(Global.cleave_cooldown)), -100)
		elif Global.energy < COST:
			no_energy()
		else:
			start_aiming()
	elif visible:
		time += delta
		visible = time < DURATION
	if visible:
		queue_redraw()

#the player died
func stop():
	sword.modulate = Color.WHITE
	hero.self_modulate = Color.WHITE
	visible = false
	note.visible = false
	aura.visible = false
	set_process(false)
	set_physics_process(false)

#the player is slow and can't attack or sprint meanwhile, see Player.gd
func charging():
	return charge >= 0

#the attack button fires the cleave then
func busy():
	return aiming or charging()

#a click on the pause button shouldn't fire
func over_button():
	return Input.is_action_just_pressed("mouse left click") and get_viewport().gui_get_hovered_control() is BaseButton

func no_energy():
	no_energy_time = NOTE_TIME
	deny("NEEDS " + str(COST) + " ENERGY", -122) #above the no energy icon

#tell why it can't be used, over the player. The icon on the screen shakes too
func deny(reason, height):
	note.text = reason
	note.position.y = height
	Global.cleave_denied = NOTE_TIME
	$no_energy.play()

func show_note(delta):
	Global.cleave_denied = maxf(Global.cleave_denied - delta, 0)
	var left = Global.cleave_denied / NOTE_TIME
	note.visible = left > 0
	note.modulate.a = minf(left * 3, 1)
	note.position.x = -112 + sin(left * 40) * 6 * maxf(left - 0.5, 0)

#the player looks at the cone until the slash is over. Without mouse or pad it is the other way round
func leads_player():
	return charging() or time < DURATION or (aiming and (Global.cleave_aim != Vector2.ZERO or (player.uses_mouse and not Global.touch_mode)))

#where the slash will go: the touch pad, else the mouse, else where the player looks
func aim():
	if Global.cleave_aim != Vector2.ZERO:
		return Global.cleave_aim
	if player.uses_mouse and not Global.touch_mode:
		var to_mouse = get_global_mouse_position() - global_position
		if to_mouse.length() > 20:
			return to_mouse.normalized()
	return player.facing()

func start_aiming():
	aiming = true
	with_pad = Global.cleave_held
	if not with_pad:
		Global.cleave_aim = Vector2.ZERO #left over from the pad
	rotation = aim().angle()
	visible = true

func stop_aiming():
	aiming = false
	visible = false

#the direction is fixed from here on
func start():
	aiming = false
	if Global.energy < COST: #used up while aiming
		stop_aiming()
		no_energy()
		return
	Global.energy -= COST
	Global.cleave_cooldown = COOLDOWN
	charge = 0.0

func slash():
	sword.modulate = Color.WHITE
	hero.self_modulate = Color.WHITE
	aura.release()
	shake()
	charge = -1.0
	time = 0.0
	Global.cleave_aim = Vector2.ZERO
	hit.clear()
	$slash.play()
	player.cleave_pose()

func _physics_process(_delta):
	if time >= HIT_TIME:
		return
	#ask directly: an Area2D would still report the previous direction right after turning
	query.transform = global_transform
	for result in get_world_2d().direct_space_state.intersect_shape(query, 64):
		var body = result.collider
		if body in hit or not body.has_method("take_damage") or ("dead" in body and body.dead):
			continue
		hit.append(body)
		body.take_damage(Global.damage * DAMAGE_TIMES)
		if "dead" in body and body.dead:
			$kill.play()

func shake():
	var camera = get_viewport().get_camera_2d()
	if not camera:
		return
	var tween = create_tween()
	for i in 5:
		tween.tween_property(camera, "offset", Vector2.from_angle(i * 2.4) * (6 - i), 0.03)
	tween.tween_property(camera, "offset", Vector2.ZERO, 0.03)

#a square of the effect. The cone is turned, the squares shouldn't be
func dot(point, size, color):
	draw_rect(Rect2((point / size).floor() * size, Vector2.ONE * size), color)

#sparks fly into the sword, which turns golden and grows a blade of light
func draw_windup():
	var done = minf(charge / WINDUP, 1)
	sword.modulate = Color.WHITE.lerp(Color(3, 2.2, 0.8), done)
	hero.self_modulate = Color.WHITE.lerp(Color(1.35, 1.2, 0.95), done * (0.7 + 0.3 * sin(charge * 40)))
	draw_set_transform(Vector2.ZERO, -rotation)
	var hand = grip.global_position - global_position
	var center = sword.to_global(sword.offset) - global_position #the middle of the blade
	var along = (center - hand).normalized()
	var tip = center + (center - hand)
	#sparks with a tail, from further away and more of them as it goes on
	for i in 10 + int(done * 14):
		var part = fmod(charge * 2.6 + i * 0.37, 1.0) #0 = far away, 1 = in the sword
		var from = Vector2.from_angle(i * 2.4 + part * 1.5) * 95
		for k in 3:
			var place = clampf(part - k * 0.06, 0, 1)
			dot(center + from * (1 - place) * (1 - place), 4, Color(1, 0.9, 0.55, (0.3 + 0.7 * part) * (1 - k * 0.3)))
	#light around the blade, and beyond its tip
	var reach = hand.distance_to(tip) + 34 * done
	var across = along.orthogonal()
	var step = 0.0
	while step < reach:
		var width = 8 * done * (1 - step / reach) + 3
		var flicker = 0.75 + 0.25 * sin(charge * 60 + step)
		for side in [-1, 1]:
			dot(hand + along * step + across * width * side, 4, Color(1, 0.75, 0.25, 0.7 * done * flicker))
		if step > hand.distance_to(tip) - 4:
			dot(hand + along * step, 4, Color(1, 0.97, 0.8, done))
		step += 4
	#a star on the tip when it is ready
	if done > 0.75:
		var size = 7 * sin((done - 0.75) * 4 * PI / 2)
		for k in range(-int(size), int(size) + 1):
			var light = Color(1, 1, 0.9, 1 - absf(k) / 9.0)
			dot(tip + Vector2(k * 4, 0), 4, light)
			dot(tip + Vector2(0, k * 4), 4, light)
	draw_set_transform(Vector2.ZERO)

#golden trail of the backhand slash around the hero. The far half is drawn by the aura, behind him
func draw_sweep(canvas, near):
	if busy() or time >= DURATION:
		return
	var sweep = player.cleave_sweep()
	var turn = signf(sweep.y - sweep.x)
	var length = absf(sweep.y - sweep.x)
	var done = length * minf(time / 0.1, 1)
	var fade = 1 - clampf((time - 0.1) / 0.2, 0, 1)
	for x in range(-19, 19):
		for y in range(0, 10) if near else range(-10, 0):
			var point = Vector2(x + 0.5, (y + 0.5) * 2) #a circle seen from above at an angle
			var out = point.length() * 4
			var along = fposmod((point.angle() - sweep.x) * turn, TAU) #radians since the start
			if along > done or out > 76 or out < 70 - 26 * along / length: #gets wider towards the blade
				continue
			var color = Color(1, 1, 0.9, 0.95) if done - along < 0.6 else Color(1, 0.8, 0.3, 0.85 * along / length)
			color.a *= fade
			canvas.draw_rect(Rect2(x * 4, y * 4 + 6, 4, 4), color)

func _draw():
	if busy():
		if charging():
			draw_windup()
		return
	draw_set_transform(Vector2.ZERO, -rotation)
	draw_sweep(self, true)
	draw_set_transform(Vector2.ZERO)
	#a crescent that flies out with a golden trail, then fades
	var front = lerpf(80, RADIUS, minf(time / HIT_TIME, 1))
	var fade = 1.0 - clampf((time - HIT_TIME) / (DURATION - HIT_TIME), 0, 1)
	var rows = ceili(RADIUS * sin(HALF_ANGLE) / PIXEL)
	for x in range(0, int((front + TIP.x) / PIXEL) + 1):
		for y in range(-rows, rows):
			var point = Vector2(x + 0.5, y + 0.5) * PIXEL
			var from_tip = point - TIP
			var behind = front - from_tip.length()
			var side = absf(from_tip.angle()) / HALF_ANGLE #0 = middle, 1 = edge
			if behind < 0 or side > 1:
				continue
			var color = Color(1, 1, 1, 0.95)
			if behind > 30 * (1 - side * side) + 6:
				color = Color(1, 0.8, 0.3, 0.6 * (1 - behind / 160))
			color.a *= fade
			if color.a > 0:
				draw_rect(Rect2(point - Vector2.ONE * PIXEL / 2, Vector2.ONE * PIXEL), color)
