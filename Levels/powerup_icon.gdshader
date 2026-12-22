shader_type canvas_item;
//Turns the flat powerup pictures into thick, shaded ones that spin around their vertical axis

uniform float turn = 0.0; //radians from -PI/2 to PI/2, both sides look the same
uniform vec3 color : source_color = vec3(1.0);

const float PIXEL = 31.0; //size of one drawn pixel in the pictures
const float THICKNESS = 0.11;
const int LAYERS = 12;

float brightness(vec4 c) {
	return dot(c.rgb, vec3(0.3, 0.59, 0.11)) * c.a;
}

//the picture at a place, nothing outside of it
#define LOOK(uv) (textureLod(TEXTURE, uv, 0.0) * step(abs((uv).x - 0.5), 0.5) * step(abs((uv).y - 0.5), 0.5))

void fragment() {
	vec2 cell = TEXTURE_PIXEL_SIZE * PIXEL;
	vec2 uv = (floor(UV / cell) + 0.5) * cell;
	float facing = max(cos(turn), 0.12);
	float side = sin(turn);
	COLOR = vec4(0.0);
	//from the front to the back until something is there
	for (int i = 0; i <= LAYERS; i++) {
		float depth = (0.5 - float(i) / float(LAYERS)) * THICKNESS;
		vec2 at = vec2((uv.x - 0.5 - depth * side) / facing + 0.5, uv.y);
		at.x = (floor(at.x / cell.x) + 0.5) * cell.x;
		vec4 here = LOOK(at);
		if (here.a < 0.5) {
			continue;
		}
		if (i > 0) {
			COLOR = vec4(color * mix(0.36, 0.18, uv.y), 1.0);
			break;
		}
		//lighter at the top left edges, darker at the bottom right ones
		float own = brightness(here);
		float light = 1.15 - 0.45 * floor((at.x + at.y) * 3.0) / 5.0;
		if (own - min(brightness(LOOK(at - vec2(cell.x, 0.0))), brightness(LOOK(at - vec2(0.0, cell.y)))) > 0.08) {
			light += 0.3;
		} else if (own - min(brightness(LOOK(at + vec2(cell.x, 0.0))), brightness(LOOK(at + vec2(0.0, cell.y)))) > 0.08) {
			light -= 0.25;
		}
		//dark colors get closer to the glow, the outline stays as it is
		float colorful = max(here.r, max(here.g, here.b)) - min(here.r, min(here.g, here.b));
		here.rgb = mix(here.rgb, color, step(0.2, colorful) * (1.0 - own) * 0.6);
		light *= 0.7 + 0.3 * facing;
		//a reflection that moves over it while it turns
		float shine = abs(at.x + at.y * 0.5 - 0.75 - side * 1.3) < 0.08 ? 0.3 : 0.0;
		COLOR = vec4(mix(here.rgb * light, vec3(1.0), shine), 1.0);
		break;
	}
}
