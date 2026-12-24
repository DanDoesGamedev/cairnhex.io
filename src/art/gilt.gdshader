// Text that shades from one colour at the top to another at the bottom.
shader_type canvas_item;

uniform vec4 top : source_color;
uniform vec4 bottom : source_color;
varying float y;

void vertex() {
	y = VERTEX.y;
}

void fragment() {
	COLOR = vec4(mix(top.rgb, bottom.rgb, smoothstep(16.0, 52.0, y)), COLOR.a);
}
