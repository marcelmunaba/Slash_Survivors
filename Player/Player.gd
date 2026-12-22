extends CharacterBody2D

const ATTACK_DELAY = 0.3 #shortest time between two attacks, in seconds. Longer than a swing (hitbox_timer)
const SPRINT_BOOST = 1.6 #times the normal speed
const SPRINT_COST = 10.0 #energy per second

#Where the hero's sword hand is in each frame of the sprite sheets: x and y in sprite pixels
#(a frame is 36x36), then the sword's rotation in degrees. Measured with the sword arm on the
#left; the view from behind is mirrored
const HANDS = {
	"side": [Vector3(4, 21.5, 0), Vector3(4, 21.5, -4), Vector3(4, 22.5, 0), Vector3(4, 22.5, 4), Vector3(4, 21.5, 0), Vector3(4, 22.5, 0), Vector3(4, 21.5, 0), Vector3(4, 21.5, 0), Vector3(5, 11, 55), Vector3(4, 20.5, -45), Vector3(4, 24.5, -95), Vector3(29, 20.5, 110), Vector3(29, 22.5, 118), Vector3(29, 22.5, 126), Vector3(29, 22.5, 118), Vector3(4, 21.5, 0), Vector3(4, 22.5, 0), Vector3(4, 22.5, 0), Vector3(4, 21.5, 0), Vector3(4, 21.5, 0), Vector3(4, 22.5, 0), Vector3(4, 22.5, 0), Vector3(4, 21.5, 0), Vector3(4, 21.5, 0)],
	"front": [Vector3(5, 23.3, -80), Vector3(5, 23.3, -84), Vector3(5, 24.3, -80), Vector3(5, 24.3, -76), Vector3(5, 23.3, -80), Vector3(5, 23.3, -80), Vector3(5, 24.3, -80), Vector3(5, 23.3, -80), Vector3(5, 11, 40), Vector3(5, 26, -95), Vector3(12, 23.5, -165), Vector3(5, 21.3, -90), Vector3(5, 24.3, -80), Vector3(5, 25.3, -70), Vector3(5, 24.3, -80)],
	"back": [Vector3(4.5, 22, 0), Vector3(4.5, 22, -4), Vector3(4.5, 23, 0), Vector3(4.5, 23, 4), Vector3(4.5, 22, 0), Vector3(4.5, 23, 0), Vector3(4.5, 22, 0), Vector3(4.5, 22, 0), Vector3(4.5, 21, -50), Vector3(5, 11, 25), Vector3(5, 11, 80), Vector3(4.5, 20, -10), Vector3(4.5, 23, 0), Vector3(4.5, 24, 10), Vector3(4.5, 23, 0)],
}
#first sheet frame of each kind of animation, matching the frames in Player.tscn
const FIRST_FRAME = {"idle": 0, "walk": 4, "attack": 8, "run": 11}
#The cleave is a quick draw: the sword is held back at the far hip while charging, then slashes backhand.
#Sword hand in each frame (0 to 2 charging, 3 to 5 the slash), then the direction the sword points in,
#in degrees clockwise from the right. Side is facing left
const CLEAVE_HANDS = {
	"side": [Vector3(17, 23, 10), Vector3(20, 24, 18), Vector3(20, 24, 18), Vector3(9, 23.5, 110), Vector3(3.5, 19.5, 180), Vector3(4, 14, 225)],
	"front": [Vector3(17, 23, -10), Vector3(20.5, 24, -18), Vector3(20.5, 24, -18), Vector3(13, 25, 100), Vector3(5.5, 23, 155), Vector3(3.5, 18.5, 195)],
	"back": [Vector3(13, 22, 170), Vector3(7.5, 23.5, 162), Vector3(7.5, 23.5, 162), Vector3(19, 13, 290), Vector3(27, 15.5, 335), Vector3(28.5, 19.5, 370)],
}
const CLEAVE_POSES = [0.04, 0.1, 0.32] #end time of each frame of the slash
const SWORD_ANGLE = 130 #degrees from where the sword art points to the right
const SIDE_WALK = 16 #walking sideways has more frames, in a row of its own
const STEP_SPEED = 150.0 #the walking speed that row was drawn for
const VIEWS = ["side", "back", "front"] #by direction
const SPRITE_PIXEL = 10 #size of one sprite pixel in the sheets
const FRAME_SIZE = 360

#the slash: wind up, swing, follow through (end time of each pose in seconds)
const SWING_POSES = [0.04, 0.11, 0.22]
#end time of each frame of the white arc, which starts together with the swing
const ARC_FRAMES = [0.07, 0.14, 0.19]

var speed = Global.speed
var attack_wait = 0.0 #seconds until the next attack is allowed
var attack_queued = 0.0 #a press that comes a bit too early still counts for this many seconds
var aim_at_mouse = false #the attack was a mouse click
var uses_mouse = false #false for touch and gamepad
var sprint_used = 0.0 #energy used by sprinting that is not yet taken from the bar
var exhausted = false #ran out of energy while sprinting: let go of sprint to use it again
var attack_type = 0 #0 = slash
var direction = 0 #0 = side 1 = up 2 = down
var hit_this_swing = [] #bodies already damaged by the current swing
var swing_time = -1.0 #seconds since the current swing started, -1 = not swinging
var dead = false
var cleaving = false #the current swing belongs to a cleave, which draws its own slash

func _ready():
	#keep the sword in the hand whenever the hero's frame changes
	$hero.frame_changed.connect(place_sword)
	place_sword()

func _process(delta):
	if dead:
		return
	velocity = Vector2.ZERO
	if Input.is_action_pressed("ui_left"):
		velocity.x -= 1
	if Input.is_action_pressed("ui_up"):
		velocity.y -= 1
	if Input.is_action_pressed("ui_right"):
		velocity.x += 1
	if Input.is_action_pressed("ui_down"):
		velocity.y += 1
	attack_wait -= delta
	attack_queued -= delta
	if Input.is_action_just_pressed("attack") and not $cleave.busy():
		attack_queued = 0.2
		aim_at_mouse = Input.is_action_just_pressed("mouse left click") and not Global.touch_mode
	var attacking = attack_queued > 0 and attack_wait <= 0 and not $cleave.busy()
	#the hero keeps facing the way he swings until the swing is over
	if swing_time < 0 and $cleave.leads_player():
		face_towards(Vector2.from_angle($cleave.rotation))
	elif swing_time < 0 or attacking:
		face_movement()
	if attacking:
		attack_queued = 0.0
		if $swordd/hitbox_timer.time_left > 0:
			$swordd/hitbox_timer.stop()
			_on_hitbox_timer_timeout() #end the current swing cleanly before starting a new one
		attack_animation(attack_type) #energy will be checked in the method
	
	if Global.no_energy:
		$no_energy_icon.visible = true
		Global.no_energy = false
	else:
		$no_energy_icon.visible = $cleave.no_energy_time > 0
	
	if (Global.on_powerup and Global.speed > Global.STARTING_SPD and Global.damage > Global.STARTING_DMG):
		$hero.speed_scale = 3
		$powerup_icon.visible = true
		$powerup_icon/both.visible = true
	elif (Global.on_powerup and Global.powerupid() == 3) or Global.speed > Global.STARTING_SPD:
		$hero.speed_scale = 3
		$powerup_icon.visible = true
		$powerup_icon.play("speed")
	elif (Global.on_powerup and Global.powerupid() == 0):
		$hero.speed_scale = 1
		$powerup_icon.visible = true
		$powerup_icon.play("attack")
	else:
		$hero.speed_scale = 1
		$powerup_icon.visible = false
		$powerup_icon/both.visible = false

	checkDmgPowerup()
	
	velocity = velocity.normalized() * Global.speed
	if $cleave.charging():
		velocity *= 0.5
	var running = sprinting(delta)
	if running:
		velocity = velocity.limit_length(1) * minf(Global.speed * SPRINT_BOOST, Global.MAX_SPEED)
		$hero.speed_scale = minf($hero.speed_scale, 1.5) #the run is already fast
	$dust_layer/dust.emitting = running and get_real_velocity().length() > 10
	move_and_slide() #in godot 4 does not have arguments!
	if swing_time >= 0:
		update_swing(delta)
	elif $cleave.charging():
		show_stance()
	else:
		move_animation(running)
	if Global.energy > 100: #avoid energy overload
		Global.energy = 100

#uses energy and returns true while the player is sprinting
func sprinting(delta):
	if not Input.is_action_pressed("sprint"):
		exhausted = false
		return false
	if exhausted or velocity == Vector2.ZERO or $cleave.charging():
		return false
	if Global.energy <= 0:
		exhausted = true
		$AudioStreamPlayer.play() #no energy sound
		return false
	if get_real_velocity().length() > 10: #free while stuck behind something
		sprint_used += SPRINT_COST * delta
	Global.energy = maxi(Global.energy - int(sprint_used), 0)
	sprint_used -= int(sprint_used)
	return true

func _input(event):
	if event.device == InputEvent.DEVICE_ID_EMULATION: #a finger, not a mouse
		return
	if event is InputEventMouseButton or (event is InputEventMouseMotion and event.relative != Vector2.ZERO):
		uses_mouse = true
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		uses_mouse = false

func face_movement():
	if Input.is_action_pressed("ui_down"):
		face(Vector2.DOWN)
	elif Input.is_action_pressed("ui_right"):
		face(Vector2.RIGHT)
	elif Input.is_action_pressed("ui_up"):
		face(Vector2.UP)
	elif Input.is_action_pressed("ui_left"):
		face(Vector2.LEFT)

func face(side):
	direction = 1 if side == Vector2.UP else 2 if side == Vector2.DOWN else 0
	$hero.flip_h = side == Vector2.RIGHT

func face_mouse():
	var to_mouse = get_global_mouse_position() - global_position
	if to_mouse.length() < 20: #right on top of the player
		return
	if absf(to_mouse.x) > absf(to_mouse.y):
		face(Vector2(signf(to_mouse.x), 0))
	else:
		face(Vector2(0, signf(to_mouse.y)))

func face_towards(aim):
	for side in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		#has to be clearly closer, or the player would flicker when aiming at a diagonal
		if aim.dot(side) > aim.dot(facing()) + 0.15:
			face(side)

func move_animation(running = false):
	var action = "idle"
	if running:
		action = "run"
	elif velocity != Vector2.ZERO:
		action = "walk"
	#moving backwards plays the steps in reverse
	var backwards = velocity.dot(facing()) < 0
	var speed_factor = 1.0
	if action == "walk" and direction == 0:
		speed_factor = velocity.length() / STEP_SPEED / $hero.speed_scale #steps as fast as he moves
	$hero.play(action + "_" + VIEWS[direction], -speed_factor if backwards else speed_factor, backwards)
	place_sword()

func attack_animation(type):
	if not Global.energy_suff():
		Global.no_energy = true #send signal to label
		$AudioStreamPlayer.play()
		return
	if type == 0:
		if aim_at_mouse:
			face_mouse()
		active_hitbox().disabled = false
		hit_this_swing.clear()
		attack_wait = ATTACK_DELAY
		$slash_sound.play()
		$swordd/hitbox_timer.start(0)
		Global.energy -= 5
		cleaving = false
		swing_time = 0.0
		update_swing(0)

func active_hitbox():
	if direction == 1:
		return $swordd/sword_hitbox_up
	elif direction == 2:
		return $swordd/sword_hitbox_down
	elif $hero.flip_h:
		return $swordd/sword_hitbox_side_right
	return $swordd/sword_hitbox_side_left

#show the pose for this moment of the swing. Timed here and not by the sprite's own speed,
#so the slash always lines up with the hitbox, also during a speed powerup
func update_swing(delta):
	swing_time += delta
	var poses = CLEAVE_POSES if cleaving else SWING_POSES
	var pose = 0
	while pose < poses.size() and swing_time >= poses[pose]:
		pose += 1
	if pose == poses.size():
		swing_time = -1.0
		$swordd/arc.visible = false
		move_animation()
		return
	if cleaving:
		show_cleave(3 + pose)
		return
	show_pose(pose)
	var arc_frame = 0
	while arc_frame < ARC_FRAMES.size() and swing_time >= ARC_FRAMES[arc_frame]:
		arc_frame += 1
	$swordd/arc.visible = pose > 0 and arc_frame < ARC_FRAMES.size()
	if $swordd/arc.visible:
		$swordd/arc.frame = arc_frame
		place_arc()

func show_pose(pose):
	$hero.animation = "attack_" + VIEWS[direction] + "_slash"
	$hero.pause()
	$hero.frame = pose
	place_sword()

#low, the sword held back at the far hip. Shuffles his feet while moving
func show_stance():
	if $cleave.charge < 0.07:
		show_cleave(0)
	else:
		show_cleave(1 + int($cleave.charge * 8) % 2 if velocity != Vector2.ZERO else 1)

func show_cleave(frame):
	var hero = $hero
	hero.animation = "cleave_" + VIEWS[direction]
	hero.pause()
	hero.frame = frame
	var hand = CLEAVE_HANDS[VIEWS[direction]][frame]
	var point = (Vector2(hand.x, hand.y) + Vector2(0.5, 0.5)) * SPRITE_PIXEL - Vector2(FRAME_SIZE, FRAME_SIZE) / 2.0
	var angle = hand.z
	if hero.flip_h:
		point.x = -point.x
		angle = 180 - angle
	$swordd/grip.position = hero.position + point * hero.scale
	$swordd/grip.rotation_degrees = angle + SWORD_ANGLE
	$swordd/grip/sword.scale.x = absf($swordd/grip/sword.scale.x)
	#behind him at the hip, in front of him while it slashes
	$swordd/grip.z_index = 1 if frame > 2 and direction != 1 else 0

#start and end direction of the backhand slash, in radians
func cleave_sweep():
	var hands = CLEAVE_HANDS[VIEWS[direction]]
	var sweep = Vector2(deg_to_rad(hands[1].z), deg_to_rad(hands[5].z))
	return Vector2(PI, PI) - sweep if $hero.flip_h else sweep

#falls to his knees, then on his back. His sword drops and stays stuck in the ground next to him
func die():
	dead = true
	_on_hitbox_timer_timeout()
	$swordd/hitbox_timer.stop()
	$swordd/arc.visible = false
	$cleave.stop()
	$dust_layer/dust.emitting = false
	$no_energy_icon.visible = false
	$powerup_icon.visible = false
	$hero.speed_scale = 1
	$hero.play("death")
	var side = -1 if $hero.flip_h else 1
	var grip = $swordd/grip
	grip.z_index = 0
	$swordd/grip/sword.scale.x = absf($swordd/grip/sword.scale.x)
	var place = $hero.position + Vector2(-19 * side, 0) * SPRITE_PIXEL * $hero.scale
	var fall = create_tween()
	fall.tween_property(grip, "position", place - Vector2(0, 45), 0.12).set_ease(Tween.EASE_OUT)
	fall.parallel().tween_property(grip, "rotation_degrees", 90.0 + SWORD_ANGLE - 8 * side, 0.2)
	fall.tween_property(grip, "position", place, 0.08).set_ease(Tween.EASE_IN)

#put the sword's grip in the hero's hand for the frame that is showing
func place_sword():
	var hero = $hero
	var action = String(hero.animation).get_slice("_", 0)
	if not action in FIRST_FRAME:
		return
	var hand = HANDS[VIEWS[direction]][(SIDE_WALK if hero.animation == &"walk_side" else FIRST_FRAME[action]) + hero.frame]
	#the hands were measured with the sword arm on the left
	var mirrored = direction == 1
	var point = Vector2(hand.x + 0.5, hand.y + 0.5) * SPRITE_PIXEL
	if mirrored:
		point.x = 32 * SPRITE_PIXEL - point.x
	point -= Vector2(FRAME_SIZE, FRAME_SIZE) / 2.0
	if hero.flip_h:
		point.x = -point.x
		mirrored = true
	var side = -1 if mirrored else 1
	$swordd/grip.position = hero.position + point * hero.scale
	$swordd/grip.rotation_degrees = hand.z * side
	$swordd/grip/sword.scale.x = absf($swordd/grip/sword.scale.x) * side
	#a slash downwards ends with the sword in front of the hero
	$swordd/grip.z_index = 1 if direction == 2 and action == "attack" and hero.frame == 2 else 0

#the arc is drawn bulging to the left and sweeping from top to bottom
func place_arc():
	var arc = $swordd/arc
	var size = $hero.scale
	if Global.on_powerup and Global.powerupid() == 0:
		size *= 1.3 #DAMAGE UP also gives more reach
	if direction == 1:
		arc.rotation_degrees = 90
		arc.scale = Vector2(size.x, -size.y)
	elif direction == 2:
		arc.rotation_degrees = -90
		arc.scale = size
	else:
		arc.rotation_degrees = 0
		arc.scale = Vector2(-size.x if $hero.flip_h else size.x, size.y)

#the side the player looks at
func facing():
	if direction == 1:
		return Vector2.UP
	if direction == 2:
		return Vector2.DOWN
	return Vector2.RIGHT if $hero.flip_h else Vector2.LEFT

#swing the sword along with the cleave, without the normal sword hit
func cleave_pose():
	$swordd/hitbox_timer.stop()
	_on_hitbox_timer_timeout() #end the current swing
	cleaving = true
	attack_wait = ATTACK_DELAY
	swing_time = 0.0
	update_swing(0)

func _on_energy_timer_timeout(): #energy regen. Add regen rate(?)
	Global.energy += 3*Global.rate

func _on_hitbox_timer_timeout():
	$"swordd/hit damage".text = ""
	$"swordd/hit damage".z_index = 0
	$swordd/sword_hitbox_side_left.disabled = true
	$swordd/sword_hitbox_side_right.disabled = true
	$swordd/sword_hitbox_up.disabled = true
	$swordd/sword_hitbox_down.disabled = true

func take_damage(damage):
	if dead:
		return
	Global.health -= damage
	$ough.play(0.1)

func checkDmgPowerup():
	if Global.on_powerup and Global.powerupid() == 0:
		$swordd/sword_hitbox_side_left.set_scale(Vector2(3, 1.5))
		$swordd/sword_hitbox_side_right.set_scale(Vector2(3, 1.5))
		$swordd/sword_hitbox_up.set_scale(Vector2(2, 3))
		$swordd/sword_hitbox_down.set_scale(Vector2(2, 3))
	else:
		$swordd/sword_hitbox_side_left.set_scale(Vector2(1, 1))
		$swordd/sword_hitbox_side_right.set_scale(Vector2(1, 1))
		$swordd/sword_hitbox_up.set_scale(Vector2(1, 1))
		$swordd/sword_hitbox_down.set_scale(Vector2(1, 1))

func _physics_process(_delta):
	if dead:
		return
	#body_entered only fires when an enemy enters the area, so an enemy that is
	#already inside (spam clicks, a boss standing in range) would never be hit again
	if not $swordd/hitbox_timer.is_stopped():
		for body in $swordd.get_overlapping_bodies():
			hit(body)

func _on_swordd_body_entered(body):
	hit(body)

func hit(body):
	if body in hit_this_swing or not body.has_method("take_damage") or ("dead" in body and body.dead):
		return
	hit_this_swing.append(body)
	$"swordd/hit damage".text = str(Global.damage)
	#0 = side 1 = up 2 = down
	if direction == 1:
		$"swordd/hit damage".position = $swordd/sword_hitbox_up.position
	elif direction == 2:
		$"swordd/hit damage".position = $swordd/sword_hitbox_down.position
	else:
		if $hero.flip_h == true:
			$"swordd/hit damage".position = $swordd/sword_hitbox_side_right.position
		else:
			$"swordd/hit damage".position = $swordd/sword_hitbox_side_left.position
	$"swordd/hit damage".z_index = 5
	body.take_damage(Global.damage)
	if "dead" in body and body.dead:
		$kill.play()
