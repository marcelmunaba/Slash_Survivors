class_name Hero
extends AnimatedSprite2D
#How the hero looks: which way he faces, his animations and the sword in his hand.
#Player.gd decides what he does

var view: String = "side" #side, back or front. For side, flip_h means that he looks right
var swing_time: float = -1.0 #seconds since the current swing started, -1 = not swinging
var cleaving: bool = false #the current swing belongs to a cleave, which draws its own slash
@onready var grip: Node2D = $"../swordd/grip"
@onready var sword: Sprite2D = $"../swordd/grip/sword"
@onready var arc: Sprite2D = $"../swordd/arc"

func _ready() -> void:
	#keep the sword in the hand whenever the frame changes
	frame_changed.connect(place_sword)
	place_sword()

func face(side: Vector2) -> void:
	view = "back" if side == Vector2.UP else "front" if side == Vector2.DOWN else "side"
	flip_h = side == Vector2.RIGHT

#the side he looks at
func facing() -> Vector2:
	match view:
		"back":
			return Vector2.UP
		"front":
			return Vector2.DOWN
	return Vector2.RIGHT if flip_h else Vector2.LEFT

func face_towards(aim: Vector2) -> void:
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		#has to be clearly closer, or he would flicker when aiming at a diagonal
		if aim.dot(side) > aim.dot(facing()) + 0.15:
			face(side)

#standing, walking or running
func move(velocity: Vector2, running: bool = false) -> void:
	var action: String = "idle"
	if running:
		action = "run"
	elif velocity != Vector2.ZERO:
		action = "walk"
	#moving backwards plays the steps in reverse
	var backwards: bool = velocity.dot(facing()) < 0
	var speed_factor: float = 1.0
	if action == "walk" and view == "side":
		speed_factor = velocity.length() / HeroPoses.STEP_SPEED / speed_scale #steps as fast as he moves
	play(action + "_" + view, -speed_factor if backwards else speed_factor, backwards)
	place_sword()

func start_swing(with_cleave: bool = false) -> void:
	cleaving = with_cleave
	swing_time = 0.0
	update_swing(0)

func swinging() -> bool:
	return swing_time >= 0

#show the pose for this moment of the swing. Timed here and not by the sprite's own speed,
#so the slash always lines up with the hitbox, also during a speed powerup
func update_swing(delta: float) -> void:
	swing_time += delta
	var poses: Array = HeroPoses.CLEAVE_POSES if cleaving else HeroPoses.SWING_POSES
	var pose: int = frame_at(swing_time, poses)
	if pose == poses.size():
		swing_time = -1.0
		arc.visible = false
	elif cleaving:
		show_cleave(3 + pose)
	else:
		show_frame("attack_" + view + "_slash", pose)
		place_sword()
		var arc_frame: int = frame_at(swing_time, HeroPoses.ARC_FRAMES)
		arc.visible = pose > 0 and arc_frame < HeroPoses.ARC_FRAMES.size()
		if arc.visible:
			arc.frame = arc_frame
			place_arc()

#the first frame that has not ended yet, or the number of frames when all are over
func frame_at(time: float, end_times: Array) -> int:
	var index: int = 0
	while index < end_times.size() and time >= end_times[index]:
		index += 1
	return index

func show_frame(animation_name: String, index: int) -> void:
	animation = animation_name
	pause()
	frame = index

#charging the cleave: low, the sword held back at the far hip. Shuffles his feet while moving
func show_stance(charge: float, moving: bool) -> void:
	if charge < 0.07:
		show_cleave(0)
	else:
		show_cleave(1 + int(charge * 8) % 2 if moving else 1)

func show_cleave(index: int) -> void:
	show_frame("cleave_" + view, index)
	var hand: Vector3 = HeroPoses.CLEAVE_HANDS[view][index]
	put_grip(hand, false)
	grip.rotation_degrees = (180 - hand.z if flip_h else hand.z) + HeroPoses.SWORD_ANGLE
	sword.scale.x = absf(sword.scale.x)
	#behind him at the hip, in front of him while it slashes
	grip.z_index = 1 if index > 2 and view != "back" else 0

func stop_swing() -> void:
	swing_time = -1.0
	arc.visible = false

#the shockwave: the sword high over him with the tip down, then in the ground before him
func show_thrust(in_ground: bool) -> void:
	face(Vector2.DOWN)
	show_frame("cleave_front" if in_ground else "attack_front_slash", 1 if in_ground else 0)
	put_grip(HeroPoses.THRUST_DOWN if in_ground else HeroPoses.THRUST_UP, false)
	grip.rotation_degrees = 90 + HeroPoses.SWORD_ANGLE
	sword.scale.x = absf(sword.scale.x)
	grip.z_index = 1

#start and end direction of the backhand slash, in radians
func cleave_sweep() -> Vector2:
	var hands: Array = HeroPoses.CLEAVE_HANDS[view]
	var sweep: Vector2 = Vector2(deg_to_rad(hands[1].z), deg_to_rad(hands[5].z))
	return Vector2(PI, PI) - sweep if flip_h else sweep

#put the sword's grip in his hand for the frame that is showing
func place_sword() -> void:
	var action: String = animation.get_slice("_", 0)
	if not action in HeroPoses.FIRST_FRAME:
		return
	var first: int = HeroPoses.SIDE_WALK if animation == &"walk_side" else HeroPoses.FIRST_FRAME[action]
	var hand: Vector3 = HeroPoses.HANDS[view][first + frame]
	var side: int = -1 if view == "back" or flip_h else 1
	put_grip(hand, view == "back")
	grip.rotation_degrees = hand.z * side
	sword.scale.x = absf(sword.scale.x) * side
	#a slash downwards ends with the sword in front of him
	grip.z_index = 1 if view == "front" and action == "attack" and frame == 2 else 0

#mirrored: the hand was measured on the other side of the sprite
func put_grip(hand: Vector3, mirrored: bool) -> void:
	var point: Vector2 = Vector2(hand.x + 0.5, hand.y + 0.5) * HeroPoses.SPRITE_PIXEL
	if mirrored:
		point.x = 32 * HeroPoses.SPRITE_PIXEL - point.x
	point -= Vector2.ONE * HeroPoses.FRAME_SIZE / 2.0
	if flip_h:
		point.x = -point.x
	grip.position = position + point * scale

#the arc is drawn bulging to the left and sweeping from top to bottom
func place_arc() -> void:
	var size: Vector2 = scale
	if Global.damage_boosted():
		size *= 1.3 #DAMAGE UP also gives more reach
	match view:
		"back":
			arc.rotation_degrees = 90
			arc.scale = Vector2(size.x, -size.y)
		"front":
			arc.rotation_degrees = -90
			arc.scale = size
		_:
			arc.rotation_degrees = 0
			arc.scale = Vector2(-size.x if flip_h else size.x, size.y)

#falls to his knees, then on his back. His sword drops and stays stuck in the ground next to him
func die() -> void:
	arc.visible = false
	speed_scale = 1
	play("death")
	var side: int = -1 if flip_h else 1
	grip.z_index = 0
	sword.scale.x = absf(sword.scale.x)
	var place: Vector2 = position + Vector2(-19 * side, 0) * HeroPoses.SPRITE_PIXEL * scale
	var fall: Tween = create_tween()
	fall.tween_property(grip, "position", place - Vector2(0, 45), 0.12).set_ease(Tween.EASE_OUT)
	fall.parallel().tween_property(grip, "rotation_degrees", 90.0 + HeroPoses.SWORD_ANGLE - 8 * side, 0.2)
	fall.tween_property(grip, "position", place, 0.08).set_ease(Tween.EASE_IN)
