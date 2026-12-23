class_name SupplyCrate
extends Area2D
#A crate that falls from the sky. The sword has to break it before the time is up. A cleave does it at once

signal opened

const FALL_TIME = 0.6 #seconds
const HEIGHT = 400.0
const BLINK_TIME = 4.0 #blinks before it disappears
const HITS = 3 #with the sword
const SHAKE_TIME = 0.25

var lifetime: float = 20.0
var time: float = 0.0
var landed: bool = false
var hits_left: int = HITS
var shake: float = 0.0 #seconds left

func _ready() -> void:
	$picture.position.y = -HEIGHT
	$glow.visible = false

func _process(delta: float) -> void:
	time += delta
	if not landed:
		$picture.position.y = -HEIGHT * maxf(1 - pow(time / FALL_TIME, 2), 0)
		if time >= FALL_TIME:
			land()
		return
	$glow.modulate.a = 0.75 + 0.25 * sin(time * 4)
	shake = maxf(shake - delta, 0)
	$picture.position.x = roundf(sin(shake * 60) * 5 * shake / SHAKE_TIME)
	$picture.visible = lifetime - time > BLINK_TIME or fmod(time, 0.4) < 0.25

func land() -> void:
	landed = true
	$glow.visible = true
	$CollisionShape2D.disabled = false
	$thud.play()
	MapChanges.burst(get_parent(), position + Vector2(0, 20))

#only sees the sword, and only while it swings
func _on_area_entered(_area: Area2D) -> void:
	take_hit(1)

func take_hit(strength: int) -> void:
	if not landed or hits_left <= 0:
		return
	hits_left -= strength
	shake = SHAKE_TIME
	$hit.play()
	MapChanges.burst.call_deferred(get_parent(), position + Vector2(0, 16))
	if hits_left <= 0:
		var sound: AudioStreamPlayer = $hit
		sound.reparent(get_parent()) #goes on without the crate
		sound.play()
		sound.finished.connect(sound.queue_free)
		opened.emit.call_deferred()
		queue_free()
