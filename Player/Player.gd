class_name Player
extends CharacterBody2D
#Moves the player, attacks with the sword and takes damage.
#How he looks is in hero.gd, the skill moves in cleave.gd, dash.gd and shockwave.gd

const ATTACK_DELAY = 0.3 #shortest time between two attacks, in seconds. Longer than a swing (hitbox_timer)
const ATTACK_COST = 5 #energy
const EARLY_PRESS = 0.2 #a press that comes this many seconds too early still counts
const SPRINT_BOOST = 1.6 #times the normal speed
const SPRINT_COST = 10.0 #energy per second
const ENERGY_REGEN = 2.0 #energy per second

var attack_wait: float = 0.0 #seconds until the next attack is allowed
var attack_queued: float = 0.0 #seconds that a press still counts
var aim_at_mouse: bool = false #the attack was a mouse click
var energy_used: float = 0.0 #by attacks and sprinting, not yet taken from the bar
var energy_gained: float = 0.0 #regained energy that is not yet added to the bar
var health_gained: float = 0.0 #the same for health, which only comes back with an upgrade
var exhausted: bool = false #ran out of energy while sprinting: let go of sprint to use it again
var hit_this_swing: Array[Node2D] = [] #bodies already damaged by the current swing
var dead: bool = false
@onready var hero: Hero = $hero
@onready var cleave: Cleave = $cleave
@onready var dash: Dash = $dash
@onready var shockwave: Shockwave = $shockwave
@onready var hitboxes: Array[CollisionShape2D] = [$swordd/sword_hitbox_side_left,
	$swordd/sword_hitbox_side_right, $swordd/sword_hitbox_up, $swordd/sword_hitbox_down]

func _ready() -> void:
	cleave.slashed.connect(_on_cleave_slashed)
	hero.add_child(BurningEyes.new())

func _process(delta: float) -> void:
	if dead:
		return
	regain_energy(delta)
	regain_health(delta)
	show_status()
	var attacking: bool = wants_attack(delta)
	turn(attacking)
	if attacking:
		attack()
	move(delta)

func wants_attack(delta: float) -> bool:
	attack_wait -= delta
	attack_queued -= delta
	if Input.is_action_just_pressed("attack") and not cleave.busy():
		attack_queued = EARLY_PRESS
		aim_at_mouse = Input.is_action_just_pressed("mouse left click") and not Global.touch_mode
	Input.action_release("attack") #so that a click also counts while space is held
	return attack_queued > 0 and attack_wait <= 0 and not cleave.busy() and not dash.active() and not shockwave.active()

#he keeps facing the way he swings until the swing is over
func turn(attacking: bool) -> void:
	if shockwave.active():
		return
	if not hero.swinging() and cleave.leads_player():
		hero.face_towards(Vector2.from_angle(cleave.rotation))
	elif not hero.swinging() or attacking:
		face_movement()

func face_movement() -> void:
	if Input.is_action_pressed("ui_down"):
		hero.face(Vector2.DOWN)
	elif Input.is_action_pressed("ui_right"):
		hero.face(Vector2.RIGHT)
	elif Input.is_action_pressed("ui_up"):
		hero.face(Vector2.UP)
	elif Input.is_action_pressed("ui_left"):
		hero.face(Vector2.LEFT)

func face_mouse() -> void:
	var to_mouse: Vector2 = get_global_mouse_position() - global_position
	if to_mouse.length() < 20: #right on top of the player
		return
	if absf(to_mouse.x) > absf(to_mouse.y):
		hero.face(Vector2(signf(to_mouse.x), 0))
	else:
		hero.face(Vector2(0, signf(to_mouse.y)))

#zero when no direction is pressed
func pressed_direction() -> Vector2:
	var input: Vector2 = Vector2.ZERO
	if Input.is_action_pressed("ui_left"):
		input.x -= 1
	if Input.is_action_pressed("ui_right"):
		input.x += 1
	if Input.is_action_pressed("ui_up"):
		input.y -= 1
	if Input.is_action_pressed("ui_down"):
		input.y += 1
	return input.normalized()

#where a dash goes
func wanted_direction() -> Vector2:
	var input: Vector2 = pressed_direction()
	return input if input != Vector2.ZERO else hero.facing()

func move(delta: float) -> void:
	if shockwave.active():
		velocity = pressed_direction() * Global.speed * 0.5 if shockwave.charging() else Vector2.ZERO
		$dust_layer/dust.emitting = false
		move_and_slide()
		hero.show_thrust(shockwave.in_ground())
		return
	if dash.active():
		velocity = dash.velocity(delta)
		$dust_layer/dust.emitting = true
		move_and_slide()
		hero.move(velocity, true)
		return
	velocity = pressed_direction() * Global.speed
	if cleave.charging():
		velocity *= 0.5
	hero.speed_scale = 3.0 if Global.speed_boosted() else 1.0
	var running: bool = sprinting(delta)
	if running:
		velocity = velocity.limit_length(1) * minf(Global.speed * SPRINT_BOOST, Global.MAX_SPEED)
		hero.speed_scale = minf(hero.speed_scale, 1.5) #the run is already fast
	elif Global.speed_boosted() and velocity != Vector2.ZERO:
		hero.speed_scale = 1.0 #he runs too, about as fast as a normal sprint
	$dust_layer/dust.emitting = running and get_real_velocity().length() > 10
	move_and_slide()
	animate(delta, running)

func animate(delta: float, running: bool) -> void:
	if hero.swinging():
		hero.update_swing(delta)
		if not hero.swinging(): #just ended
			hero.move(velocity, Global.speed_boosted() and velocity != Vector2.ZERO)
	elif cleave.charging():
		hero.show_stance(cleave.charge, velocity != Vector2.ZERO)
	else:
		hero.move(velocity, running or (Global.speed_boosted() and velocity != Vector2.ZERO))

#one by one instead of several at once, so the bar rises steadily
func regain_energy(delta: float) -> void:
	energy_gained += (ENERGY_REGEN + Upgrades.ENERGY * Upgrades.count("energy")) * Global.rate * delta
	if energy_gained >= 1:
		Global.energy += int(energy_gained)
		energy_gained -= int(energy_gained)

func regain_health(delta: float) -> void:
	health_gained += Upgrades.HEALTH * Upgrades.count("health") * delta
	if health_gained >= 1:
		health_gained -= 1
		if Global.health > 0: #too late when he is dead
			Global.health += 1

#less with an upgrade. Parts of a point are kept until they are a whole one
func use_energy(amount: float) -> void:
	energy_used += amount * Upgrades.energy_cost(Upgrades.count("saver"))
	var whole: int = int(energy_used + 0.0001) #0.85 can't be stored exactly
	Global.energy -= whole
	energy_used -= whole

#uses energy and returns true while the player is sprinting
func sprinting(delta: float) -> bool:
	if not Input.is_action_pressed("sprint"):
		exhausted = false
		return false
	if exhausted or velocity == Vector2.ZERO or cleave.charging():
		return false
	if Global.energy <= 0:
		exhausted = true
		$AudioStreamPlayer.play() #no energy sound
		return false
	if get_real_velocity().length() > 10: #free while stuck behind something
		use_energy(SPRINT_COST * delta)
	return true

#the icons over the player and the reach that comes with DAMAGE UP
func show_status() -> void:
	$no_energy_icon.visible = Global.energy < ATTACK_COST or cleave.no_energy_time > 0
	var stronger: bool = Global.damage_boosted()
	var faster: bool = Global.speed_boosted()
	$powerup_icon.visible = stronger or faster
	$powerup_icon/both.visible = stronger and faster
	if stronger != faster:
		$powerup_icon.play("attack" if stronger else "speed")
	for hitbox in hitboxes:
		if not stronger:
			hitbox.scale = Vector2.ONE
		elif hitbox == $swordd/sword_hitbox_up or hitbox == $swordd/sword_hitbox_down:
			hitbox.scale = Vector2(2, 3)
		else:
			hitbox.scale = Vector2(3, 1.5)

func attack() -> void:
	attack_queued = 0.0
	end_swing()
	if Global.energy < ATTACK_COST:
		$AudioStreamPlayer.play()
		return
	if aim_at_mouse:
		face_mouse()
	active_hitbox().disabled = false
	hit_this_swing.clear()
	attack_wait = ATTACK_DELAY
	use_energy(ATTACK_COST)
	$slash_sound.play()
	$swordd/hitbox_timer.start()
	hero.start_swing()

func active_hitbox() -> CollisionShape2D:
	match hero.view:
		"back":
			return $swordd/sword_hitbox_up
		"front":
			return $swordd/sword_hitbox_down
	return $swordd/sword_hitbox_side_right if hero.flip_h else $swordd/sword_hitbox_side_left

#from here on the sword does no damage, the animation can go on
func end_swing() -> void:
	$swordd/hitbox_timer.stop()
	$"swordd/hit damage".text = ""
	$"swordd/hit damage".z_index = 0
	for hitbox in hitboxes:
		hitbox.disabled = true

#swing the sword along with the cleave, without the normal sword hit
func _on_cleave_slashed() -> void:
	end_swing()
	attack_wait = ATTACK_DELAY
	hero.start_swing(true)

func _physics_process(_delta: float) -> void:
	if dead:
		return
	#body_entered only fires when an enemy enters the area, so an enemy that is
	#already inside (spam clicks, a boss standing in range) would never be hit again
	if not $swordd/hitbox_timer.is_stopped():
		for body: Node2D in $swordd.get_overlapping_bodies():
			hit(body)

func hit(body: Node2D) -> void:
	if body in hit_this_swing or not body is Enemy or body.dead:
		return
	hit_this_swing.append(body)
	$"swordd/hit damage".text = str(Global.damage)
	$"swordd/hit damage".position = active_hitbox().position
	$"swordd/hit damage".z_index = 5
	body.take_damage(Global.damage)
	if body.dead:
		$kill.play()

func take_damage(amount: int) -> void:
	if dead or dash.active():
		return
	Global.health -= amount
	$ough.play(0.1)

#like take_damage, but easy to notice, because nobody stands next to him
func take_arrow(amount: int, direction: Vector2) -> void:
	if dead or dash.active():
		return
	take_damage(amount)
	ArrowHit.show_on(self, amount, direction)

func die() -> void:
	dead = true
	end_swing()
	cleave.stop()
	dash.stop()
	shockwave.stop()
	$dust_layer/dust.emitting = false
	$no_energy_icon.visible = false
	$powerup_icon.visible = false
	hero.die()

func _on_swordd_body_entered(body: Node2D) -> void:
	hit(body)

func _on_hitbox_timer_timeout() -> void:
	end_swing()
