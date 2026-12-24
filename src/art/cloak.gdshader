// Cloth in a slow draught: loose at the hem, almost still at the hood, with a breath through all of it.
shader_type canvas_item;

uniform float clock = 0.0;
uniform float top = 0.0;
uniform float tall = 300.0;

void vertex() {
	float down = clamp((VERTEX.y - top) / tall, 0.0, 1.0);
	float loose = smoothstep(0.3, 1.0, down);
	float wave = sin(clock * 1.2 + down * 9.0 + VERTEX.x * 0.018) + 0.6 * sin(clock * 2.3 + down * 17.0 - VERTEX.x * 0.03);
	VERTEX.x += tall * (0.011 * loose * wave + 0.012 * (1.0 - down) * sin(clock * 0.5));
	VERTEX.y -= tall * 0.009 * (1.0 - down) * sin(clock * 0.85);
}
