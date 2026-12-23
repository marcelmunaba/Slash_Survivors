class_name SupplyCrate
extends Area2D
#A crate that falls from the sky. Walk into it or hit it to open it, before the time is up

signal opened

const FALL_TIME = 0.6 #seconds
const HEIGHT = 400.0
const BLINK_TIME = 4.0 #blinks before it disappears

var lifetime: float = 20.0
var time: float = 0.0
var landed: bool = false
var used: bool = false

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
	$picture.visible = lifetime - time > BLINK_TIME or fmod(time, 0.4) < 0.25

func land() -> void:
	landed = true
	$glow.visible = true
	$CollisionShape2D.disabled = false
	$thud.play()
	MapChanges.burst(get_parent(), position + Vector2(0, 20))

func _on_area_entered(_area: Area2D) -> void:
	if used:
		return
	used = true
	MapChanges.burst.call_deferred(get_parent(), position + Vector2(0, 16))
	opened.emit.call_deferred()
	queue_free()
