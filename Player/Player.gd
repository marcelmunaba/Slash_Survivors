extends CharacterBody2D

const ATTACK_DELAY = 0.3 #shortest time between two attacks, in seconds. Longer than a swing (hitbox_timer)
const SPRINT_BOOST = 1.6 #times the normal speed
const SPRINT_COST = 10.0 #energy per second
var speed = Global.speed
var attack_wait = 0.0 #seconds until the next attack is allowed
var attack_queued = 0.0 #a press that comes a bit too early still counts for this many seconds
var aim_at_mouse = false #the attack was a mouse click
var sprint_used = 0.0 #energy used by sprinting that is not yet taken from the bar
var exhausted = false #ran out of energy while sprinting: let go of sprint to use it again
var attack_type = 0 #0 = slash
var direction = 0 #0 = side 1 = up 2 = down
var hit_this_swing = [] #bodies already damaged by the current swing
				
func _process(delta):
	velocity = Vector2.ZERO
	if Input.is_action_pressed("ui_left"):
		$"hero".flip_h = false
		$"swordd/sword".flip_h = false
		$"swordd/sword".flip_v = false
		if $swordd/hitbox_timer.time_left > 0:
			$"hero".play("attack_side_slash")
			if $"hero".flip_h == true:
				$"swordd/sword".flip_h = false
				$"swordd/sword".position = Vector2(-7, 3)
			else:
				$"swordd/sword".flip_h = true
				$"swordd/sword".position = Vector2(8, 3)
		else:
			$"swordd/sword".play("side")
			$"swordd/sword".position = Vector2(-50, 0)
		direction = 0
		velocity.x -= 1
	if Input.is_action_pressed("ui_up"):
		$"hero".flip_h = false
		$"swordd/sword".play("up")
		$"swordd/sword".flip_h = false
		$"swordd/sword".flip_v = false
		velocity.y -= 1
		direction = 1
		$"swordd/sword".position = Vector2(30, 10)
	if Input.is_action_pressed("ui_right"):
		$"hero".flip_h = true
		$"swordd/sword".flip_h = true
		$"swordd/sword".flip_v = false
		if $swordd/hitbox_timer.time_left > 0:
			$"hero".play("attack_side_slash")
			if $"hero".flip_h == true:
				$"swordd/sword".flip_h = false
				$"swordd/sword".position = Vector2(-7, 3)
			else:
				$"swordd/sword".flip_h = true
				$"swordd/sword".position = Vector2(8, 3)
		else:
			$"swordd/sword".play("side")
			$"swordd/sword".position = Vector2(59, 2)
		direction = 0
		velocity.x += 1
	if Input.is_action_pressed("ui_down"):
		$"hero".flip_h = false
		$"swordd/sword".play("up")
		$"swordd/sword".flip_h = false
		$"swordd/sword".flip_v = true
		velocity.y += 1
		direction = 2
		$"swordd/sword".position = Vector2(-29, 37)
	attack_wait -= delta
	attack_queued -= delta
	if Input.is_action_just_pressed("attack") and not $cleave.charging():
		attack_queued = 0.2
		aim_at_mouse = Input.is_action_just_pressed("mouse left click")
	if attack_queued > 0 and attack_wait <= 0 and not $cleave.charging():
		attack_queued = 0.0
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
	if sprinting(delta):
		velocity = velocity.limit_length(1) * minf(Global.speed * SPRINT_BOOST, Global.MAX_SPEED)
		if $swordd/hitbox_timer.is_stopped():
			$hero.speed_scale = maxf($hero.speed_scale, 2)
	move_and_slide() #in godot 4 does not have arguments!
	move_animation(velocity)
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

func move_animation(_velocityy):
	if $swordd/hitbox_timer.is_stopped():
		if velocity.y == 0 and velocity.x == 0 and direction == 0:
			$"hero".play("idle_side")
		elif velocity.y == 0 and velocity.x == 0 and direction == 1:
			$"hero".play("idle_back")
		elif velocity.y == 0 and velocity.x == 0 and direction == 2:
			$"hero".play("idle_front")
		elif direction == 0:
			$"hero".play("walk_side")
		elif direction == 1:
			$"hero".play("walk_up")
		elif direction == 2: 
			$"hero".play("walk_down")
			
func attack_animation(type):
	if Global.energy_suff():
		if type == 0:
			#if Input.is_action_just_pressed("attack"):
			if type == 0:	
				if aim_at_mouse:
					var mouse_pos = get_global_mouse_position()
					var distance = (mouse_pos - position).normalized()
					if (distance.x >= 0.5 and (absf(distance.y)) <= 0.5): #mouse clicked on right
						direction = 0
						$"hero".flip_h = true
						$"swordd/sword".play("side")
						$"swordd/sword".position = Vector2(8, 3)
						$"swordd/sword".flip_h = true
						$"swordd/sword".flip_v = false
						
						$swordd/sword_hitbox_side_right.disabled = false
						$"swordd/sword".flip_h = false
						$"swordd/sword".position = Vector2(-7, 3)
					elif (distance.x < 0.5 and (absf(distance.y)) <= 0.5): #mouse clicked on left
						direction = 0
						$"hero".flip_h = false
						$"swordd/sword".play("side")
						$"swordd/sword".position = Vector2(-50, 0)
						$"swordd/sword".flip_h = false
						$"swordd/sword".flip_v = false
						
						$swordd/sword_hitbox_side_left.disabled = false
						$"swordd/sword".flip_h = true
						$"swordd/sword".position = Vector2(8, 3)
						$swordd/sword.z_index = 3
					elif 0.5 > distance.y and distance.y < 0: #mouse clicked on top
						direction = 1
						$"hero".flip_h = false
						$"swordd/sword".play("up")
						$"swordd/sword".flip_h = false
						$"swordd/sword".flip_v = false
						$"swordd/sword".position = Vector2(30, 10)
						
						$swordd/sword_hitbox_up.disabled = false
						$swordd/sword.z_index = 0
						$"hero".flip_h = false
						$"hero".play("attack_back_slash")
						$slash_sound.play()
						$"swordd/sword".position = Vector2(28, -2)
					elif distance.y >= 0: #mouse clicked on bottom
						direction = 2
						$"hero".flip_h = false
						$"swordd/sword".play("up")
						$"swordd/sword".flip_h = false
						$"swordd/sword".flip_v = true
						$"swordd/sword".position = Vector2(-29, 37)
						
						$swordd/sword_hitbox_down.disabled = false
						$"hero".flip_h = false
						$"hero".play("attack_front_slash")
						$slash_sound.play()
						$"swordd/sword".position = Vector2(-13, 37)

				if direction == 0 :
					$"hero".play("attack_side_slash")
					$slash_sound.play()
					if $"hero".flip_h == true:
						$swordd/sword_hitbox_side_right.disabled = false
						$"swordd/sword".flip_h = false
						$"swordd/sword".position = Vector2(-7, 3)
					elif $"hero".flip_h == false:
						$swordd/sword_hitbox_side_left.disabled = false
						$"swordd/sword".flip_h = true
						$"swordd/sword".position = Vector2(8, 3)
						$swordd/sword.z_index = 3

				elif direction == 1:
					$swordd/sword_hitbox_up.disabled = false
					$swordd/sword.z_index = 0
					$"hero".flip_h = false
					$"hero".play("attack_back_slash")
					$slash_sound.play()
					$"swordd/sword".position = Vector2(28, -2)
				else:
					$swordd/sword_hitbox_down.disabled = false
					$"hero".flip_h = false
					$"hero".play("attack_front_slash")
					$slash_sound.play()
					$"swordd/sword".position = Vector2(-13, 37)
				hit_this_swing.clear()
				attack_wait = ATTACK_DELAY
				$swordd/hitbox_timer.start(0)									
				if Global.energy-5 >= 0:    
					Global.energy -= 5
				$swordd/sword.z_index = 0
	else:
		Global.no_energy = true #send signal to label
		$AudioStreamPlayer.play()							

#the side the player looks at
func facing():
	if direction == 1:
		return Vector2.UP
	if direction == 2:
		return Vector2.DOWN
	return Vector2.RIGHT if $hero.flip_h else Vector2.LEFT

#swing the sword along with the cleave, without the normal sword hit
func cleave_pose():
	_on_hitbox_timer_timeout() #end the current swing
	if direction == 1:
		$hero.play("attack_back_slash")
		$swordd/sword.position = Vector2(28, -2)
	elif direction == 2:
		$hero.play("attack_front_slash")
		$swordd/sword.position = Vector2(-13, 37)
	else:
		$hero.play("attack_side_slash")
		$swordd/sword.flip_h = not $hero.flip_h
		$swordd/sword.position = Vector2(-7, 3) if $hero.flip_h else Vector2(8, 3)
	attack_wait = ATTACK_DELAY
	$swordd/hitbox_timer.start()

func _on_energy_timer_timeout(): #energy regen. Add regen rate(?)
	Global.energy += 3*Global.rate

func _on_hitbox_timer_timeout():
	$"swordd/hit damage".text = ""
	$"swordd/hit damage".z_index = 0
	$swordd/sword_hitbox_side_left.disabled = true
	$swordd/sword_hitbox_side_right.disabled = true
	$swordd/sword_hitbox_up.disabled = true
	$swordd/sword_hitbox_down.disabled = true
	if direction == 0:
		if $"hero".flip_h == true:
			$"swordd/sword".position = Vector2(50, 0)
			$"swordd/sword".flip_h = true
			$"swordd/hit damage".position = Vector2(50, 0)
		else:
			$"swordd/sword".flip_h = false
			$"swordd/sword".position = Vector2(-50, 0)	
	elif direction == 1:
		$"swordd/sword".position = Vector2(30, 10)
	else:
		$"swordd/sword".position = Vector2(-26, 37)
	
func take_damage(damage):
	Global.health -= damage
	#flash red so it is clear that you were hit
	$hero.modulate = Color(1, 0.25, 0.25)
	create_tween().tween_property($hero, "modulate", Color.WHITE, 0.25)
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
