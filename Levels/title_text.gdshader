shader_type canvas_item;
//Colors white letters in bands from top to bottom, like the logo in the main menu. The shadow keeps its own color

uniform vec4 colors[4] : source_color;
const float TOP = 2.0; //of the letters in the label
const float BOTTOM = 27.0;
varying float height;

void vertex() {
	height = VERTEX.y;
}

void fragment() {
	int band = clamp(int((height - TOP) / (BOTTOM - TOP) * 4.0), 0, 3);
	if (COLOR.g > 0.9)
		COLOR.rgb = colors[band].rgb;
}
