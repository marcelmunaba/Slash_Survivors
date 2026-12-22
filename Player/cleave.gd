extends Node2D
#Skill move: a slash that flies out in a cone and goes through everything in it.
#Q shows the cone, which follows the mouse. A click charges and fires it, Q again cancels.
#On the touch pad letting go fires it

const COST = 30 #energy, 30% of the full bar
const COOLDOWN = 30.0
const WINDUP = 0.7 #seconds of charging before the slash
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
@onready var sword = player.get_node("swordd/grip/sword")

func _ready():
	Global.cleave_cooldown = 0.0
	Global.cleave_cost = COST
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
	if not charging(): #the cooldown starts with the slash
		Global.cleave_cooldown = maxf(Global.cleave_cooldown - delta, 0)
	if charging():
		charge += delta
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
		if Global.energy < COST:
			no_energy()
		elif Global.cleave_cooldown == 0:
			start_aiming()
	elif visible:
		time += delta
		visible = time < DURATION
	if visible:
		queue_redraw()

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
	no_energy_time = 0.8
	$no_energy.play()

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

#the area that will be hit, filling up while charging
func draw_preview():
	var done = clampf(charge / WINDUP, 0, 1)
	draw_colored_polygon(query.shape.points, Color(1, 1, 1, 0.15))
	var filled = PackedVector2Array()
	for point in query.shape.points:
		filled.append(point * Vector2(done, 1) if point.x == 0 else point * done)
	if done > 0.05:
		draw_colored_polygon(filled, Color(1, 0.8, 0.3, 0.25))
	var outline = query.shape.points
	outline.append(outline[0])
	draw_polyline(outline, Color(1, 0.8, 0.3) if charging() else Color(1, 1, 1, 0.6), 3)

#sparks fly into the sword, which turns more and more golden
func draw_windup():
	var done = minf(charge / WINDUP, 1)
	sword.modulate = Color.WHITE.lerp(Color(3, 2.2, 0.8), done)
	var center = to_local(sword.global_position)
	for i in 12:
		var part = fmod(charge * 3 + i * 0.37, 1.0) #0 = far away, 1 = in the sword
		var point = center + Vector2.from_angle(i * TAU / 12 + part) * 50 * (1 - part)
		draw_rect(Rect2((point / PIXEL).floor() * PIXEL, Vector2.ONE * PIXEL), Color(1, 1, 0.75, 0.5 + part / 2))

func _draw():
	if busy():
		draw_preview()
		if charging():
			draw_windup()
		return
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
