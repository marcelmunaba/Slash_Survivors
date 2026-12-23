extends Node2D
#Draws the cleave: the sword charging, the backhand slash around the hero and the crescent that flies out

const PIXEL = 6.0 #size of the crescent's pixels
const SPARK = 4.0 #size of the pixels around the sword

var tinted: bool = false
@onready var cleave: Cleave = get_parent()
@onready var hero: Hero = $"../../hero"

func _process(_delta: float) -> void:
	if cleave.charging():
		tint()
	elif tinted:
		clear_tint()
	if cleave.visible:
		queue_redraw()

#the sword turns golden while charging, the hero glows
func tint() -> void:
	tinted = true
	var done: float = minf(cleave.charge / Cleave.WINDUP, 1)
	var pulse: float = 0.7 + 0.3 * sin(cleave.charge * 40)
	hero.sword.modulate = Color.WHITE.lerp(Color(3, 2.2, 0.8), done)
	hero.self_modulate = Color.WHITE.lerp(Color(1.35, 1.2, 0.95), done * pulse)

func clear_tint() -> void:
	tinted = false
	hero.sword.modulate = Color.WHITE
	hero.self_modulate = Color.WHITE

func shake() -> void:
	var camera: Camera2D = get_viewport().get_camera_2d()
	if not camera:
		return
	var tween: Tween = create_tween()
	for i in 5:
		tween.tween_property(camera, "offset", Vector2.from_angle(i * 2.4) * (6 - i), 0.03)
	tween.tween_property(camera, "offset", Vector2.ZERO, 0.03)

func _draw() -> void:
	if cleave.charging():
		draw_windup()
	elif not cleave.busy():
		draw_set_transform(Vector2.ZERO, -cleave.rotation)
		draw_sweep(self, true)
		draw_set_transform(Vector2.ZERO)
		draw_crescent()

#a square of the effect, aligned to the others
func dot(point: Vector2, color: Color) -> void:
	draw_rect(Rect2((point / SPARK).floor() * SPARK, Vector2.ONE * SPARK), color)

#sparks fly into the sword, which grows a blade of light
func draw_windup() -> void:
	var done: float = minf(cleave.charge / Cleave.WINDUP, 1)
	draw_set_transform(Vector2.ZERO, -cleave.rotation) #upright, only the cone is turned
	var hand: Vector2 = hero.grip.global_position - global_position
	var center: Vector2 = hero.sword.to_global(hero.sword.offset) - global_position #the middle of the blade
	var tip: Vector2 = center + (center - hand)
	draw_sparks(center, done)
	draw_blade(hand, tip, done)
	if done > 0.75:
		draw_star(tip, done)
	draw_set_transform(Vector2.ZERO)

#sparks with a tail, from further away and more of them as it goes on
func draw_sparks(center: Vector2, done: float) -> void:
	for i in 10 + int(done * 14):
		var part = fmod(cleave.charge * 2.6 + i * 0.37, 1.0) #0 = far away, 1 = in the sword
		var from = Vector2.from_angle(i * 2.4 + part * 1.5) * 95
		for k in 3:
			var place = clampf(part - k * 0.06, 0, 1)
			dot(center + from * (1 - place) * (1 - place), Color(1, 0.9, 0.55, (0.3 + 0.7 * part) * (1 - k * 0.3)))

#light around the blade, and beyond its tip
func draw_blade(hand: Vector2, tip: Vector2, done: float) -> void:
	var along: Vector2 = (tip - hand).normalized()
	var reach: float = hand.distance_to(tip) + 34 * done
	var across: Vector2 = along.orthogonal()
	var step: float = 0.0
	while step < reach:
		var width: float = 8 * done * (1 - step / reach) + 3
		var flicker: float = 0.75 + 0.25 * sin(cleave.charge * 60 + step)
		for side in [-1, 1]:
			dot(hand + along * step + across * width * side, Color(1, 0.75, 0.25, 0.7 * done * flicker))
		if step > hand.distance_to(tip) - 4:
			dot(hand + along * step, Color(1, 0.97, 0.8, done))
		step += 4

#a star on the tip when it is almost ready
func draw_star(tip: Vector2, done: float) -> void:
	var size = 7 * sin((done - 0.75) * 4 * PI / 2)
	for k in range(-int(size), int(size) + 1):
		var light = Color(1, 1, 0.9, 1 - absf(k) / 9.0)
		dot(tip + Vector2(k * 4, 0), light)
		dot(tip + Vector2(0, k * 4), light)

#golden trail of the backhand slash around the hero. The far half is drawn by the aura, behind him
func draw_sweep(canvas: CanvasItem, near: bool) -> void:
	if cleave.busy() or cleave.time >= Cleave.DURATION:
		return
	var sweep: Vector2 = hero.cleave_sweep()
	var turn: float = signf(sweep.y - sweep.x)
	var length: float = absf(sweep.y - sweep.x)
	var done: float = length * minf(cleave.time / 0.1, 1)
	var fade: float = 1 - clampf((cleave.time - 0.1) / 0.2, 0, 1)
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

#a crescent that flies out with a golden trail, then fades
func draw_crescent() -> void:
	var front: float = lerpf(80, Cleave.RADIUS, minf(cleave.time / Cleave.HIT_TIME, 1))
	var fade: float = 1.0 - clampf((cleave.time - Cleave.HIT_TIME) / (Cleave.DURATION - Cleave.HIT_TIME), 0, 1)
	var rows: int = ceili(Cleave.RADIUS * sin(Cleave.HALF_ANGLE) / PIXEL)
	for x in range(0, int((front + Cleave.TIP.x) / PIXEL) + 1):
		for y in range(-rows, rows):
			var point = Vector2(x + 0.5, y + 0.5) * PIXEL
			var from_tip: Vector2 = point - Cleave.TIP
			var behind: float = front - from_tip.length()
			var side: float = absf(from_tip.angle()) / Cleave.HALF_ANGLE #0 = middle, 1 = edge
			if behind < 0 or side > 1:
				continue
			var color = Color(1, 1, 1, 0.95)
			if behind > 30 * (1 - side * side) + 6:
				color = Color(1, 0.8, 0.3, 0.6 * (1 - behind / 160))
			color.a *= fade
			if color.a > 0:
				draw_rect(Rect2(point - Vector2.ONE * PIXEL / 2, Vector2.ONE * PIXEL), color)
