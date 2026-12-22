extends Sprite2D
#Warm light around a lamp or campfire, flickering a little

var time = randf() * 10

func _process(delta):
	time += delta
	modulate.a = 0.85 + 0.1 * sin(time * 7) * sin(time * 2.3)
