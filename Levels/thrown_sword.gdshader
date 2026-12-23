shader_type canvas_item;
//Turns the sword in whole pixels, like a hand-drawn animation

uniform float angle = 0.0;
uniform vec2 pivot = vec2(40.0, 40.0); //pixel of the picture that it turns around

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 from = floor(UV * size) + 0.5 - pivot;
	vec2 at = vec2(from.x * cos(angle) + from.y * sin(angle), from.y * cos(angle) - from.x * sin(angle)) + pivot;
	bool inside = at.x >= 0.0 && at.y >= 0.0 && at.x < size.x && at.y < size.y;
	COLOR = inside ? textureLod(TEXTURE, (floor(at) + 0.5) / size, 0.0) : vec4(0.0);
}
