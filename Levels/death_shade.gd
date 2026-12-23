extends TextureRect
#Darkens the game around the player when he dies

const SIZE = Vector2(3000, 2000)
var amount: float = 0.0 #0 to 1
var player: Node2D

func _ready() -> void:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.06, 0.32, 1.0])
	gradient.colors = PackedColorArray([Color(0.05, 0.03, 0.08, 0.1), Color(0.05, 0.03, 0.08, 0.25), Color(0.05, 0.03, 0.08, 0.86), Color(0.05, 0.03, 0.08, 0.92)])
	texture = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1, 0.5)
	texture.width = 750
	texture.height = 500
	expand_mode = EXPAND_IGNORE_SIZE
	size = SIZE
	mouse_filter = MOUSE_FILTER_IGNORE
	_process(0)

func _process(_delta: float) -> void:
	modulate.a = amount
	position = player.get_global_transform_with_canvas().origin - SIZE / 2
