shader_type canvas_item;
//Draws a powerup narrower while it turns, pixel by pixel like the rest of the art, and shades its edges

uniform float width = 1.0; //1 = seen from the front
uniform vec3 color : source_color = vec3(1.0);

const float PIXEL = 31.0; //size of one drawn pixel in the pictures

//the picture at a place, nothing outside of it
#define LOOK(uv) (textureLod(TEXTURE, uv, 0.0) * step(abs((uv).x - 0.5), 0.5) * step(abs((uv).y - 0.5), 0.5))
//the place in the picture that is seen at a place of the narrower one
#define TURNED(uv) vec2((floor((((uv).x - 0.5) / width + 0.5) / cell.x) + 0.5) * cell.x, (uv).y)

float brightness(vec4 c) {
	return dot(c.rgb, vec3(0.3, 0.59, 0.11)) * c.a;
}

void fragment() {
	vec2 cell = TEXTURE_PIXEL_SIZE * PIXEL;
	vec2 uv = (floor(UV / cell) + 0.5) * cell;
	vec2 right = vec2(cell.x, 0.0);
	vec2 down = vec2(0.0, cell.y);
	vec4 here = LOOK(TURNED(uv));
	vec4 before = LOOK(TURNED(uv - right));
	vec4 after = LOOK(TURNED(uv + right));
	vec4 above = LOOK(TURNED(uv - down));
	vec4 below = LOOK(TURNED(uv + down));
	float own = brightness(here);
	//dark colors get closer to the glow, the outline stays as it is
	float colorful = max(here.r, max(here.g, here.b)) - min(here.r, min(here.g, here.b));
	vec3 drawn = mix(here.rgb, color, step(0.2, colorful) * (1.0 - own) * 0.5);
	if (before.a < 0.5 || after.a < 0.5) {
		drawn = min(drawn, here.rgb * (own > 0.35 && width < 1.0 ? 0.4 : 1.0)); //the outline that got lost in turning
	} else if (colorful > 0.2 && own - min(brightness(before), brightness(above)) > 0.08) {
		drawn = mix(drawn, vec3(1.0), 0.35); //light from the top left
	} else if (own - min(brightness(after), brightness(below)) > 0.08) {
		drawn *= 0.72;
	}
	COLOR = vec4(drawn, step(0.5, here.a));
}
