extends Node2D
#Skill move: a slash that flies out in a cone and goes through everything in it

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

var windup_left = 0.0
var time = DURATION #since the slash started
var no_energy_time = 0.0 #seconds left to show the no energy icon over the player
var hit = [] #bodies already damaged by this cleave
var query = PhysicsShapeQueryParameters2D.new()
@onready var player = get_parent()
@onready var sword = player.get_node("swordd/grip/sword")

func _ready():
	Global.cleave_cooldown = 0.0
	Global.cleave_cost = COST
	global_scale = Vector2.ONE #the player is scaled down, the reach shouldn't be
	#the same shape that is drawn
	var points = PackedVector2Array([Vector2(0, TIP.x * tan(HALF_ANGLE)), Vector2(0, -TIP.x * tan(HALF_ANGLE))])
	for i in 9:
		points.append(TIP + Vector2.from_angle(lerpf(HALF_ANGLE, -HALF_ANGLE, i / 8.0)) * RADIUS)
	query.shape = ConvexPolygonShape2D.new()
	query.shape.points = points
	query.collision_mask = TARGETS

func _process(delta):
	Global.cleave_cooldown = maxf(Global.cleave_cooldown - delta, 0)
	no_energy_time -= delta
	if Input.is_action_just_pressed("cleave"):
		if Global.energy < COST:
			no_energy_time = 0.8
			$no_energy.play()
		elif Global.cleave_cooldown == 0:
			start()
	elif charging():
		windup_left -= delta
		if not charging():
			slash()
	elif visible:
		time += delta
		visible = time < DURATION
	if visible:
		queue_redraw()

#the player is slow and can't attack or sprint meanwhile, see Player.gd
func charging():
	return windup_left > 0

func start():
	Global.energy -= COST
	Global.cleave_cooldown = COOLDOWN
	windup_left = WINDUP
	rotation = 0
	visible = true

func slash():
	sword.modulate = Color.WHITE
	rotation = player.facing().angle()
	time = 0.0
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

#sparks fly into the sword, which turns more and more golden
func draw_windup():
	var done = 1.0 - windup_left / WINDUP
	sword.modulate = Color.WHITE.lerp(Color(3, 2.2, 0.8), done)
	var center = to_local(sword.global_position)
	for i in 12:
		var part = fmod(done * 2 + i * 0.37, 1.0) #0 = far away, 1 = in the sword
		var point = center + Vector2.from_angle(i * TAU / 12 + part) * 50 * (1 - part)
		draw_rect(Rect2((point / PIXEL).floor() * PIXEL, Vector2.ONE * PIXEL), Color(1, 1, 0.75, 0.5 + part / 2))

func _draw():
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
