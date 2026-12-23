shader_type canvas_item;
//Flat fog in whole pixels that drifts over the ground. It lies under the characters, so they stay easy to see

uniform float amount = 0.0;
uniform float time = 0.0;
uniform vec4 color : source_color = vec4(0.62, 0.6, 0.74, 1.0);

const float PIXEL = 4.0;
const float STEPS = 3.0;

varying vec2 place;

void vertex() {
	place = VERTEX;
}

float random(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = smoothstep(0.0, 1.0, fract(at));
	return mix(mix(random(cell), random(cell + vec2(1.0, 0.0)), part.x),
		mix(random(cell + vec2(0.0, 1.0)), random(cell + vec2(1.0, 1.0)), part.x), part.y);
}

void fragment() {
	vec2 at = floor(place / PIXEL) * PIXEL;
	float thick = noise(at / vec2(190.0, 75.0) + vec2(time * 0.11, 0.0)) * 0.65
		+ noise(at / vec2(70.0, 30.0) + vec2(time * 0.2, 7.0)) * 0.35;
	COLOR = vec4(color.rgb, floor(smoothstep(0.3, 0.7, thick) * (STEPS + 0.99)) / STEPS * 0.5 * amount);
}
