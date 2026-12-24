shader_type canvas_item;
// Dungeon stone: two octaves of value noise under a pool of light around the board.

uniform vec4 bg : source_color;
uniform vec4 backdrop : source_color;
uniform vec4 backdrop_light : source_color;
uniform vec2 rect_size = vec2(390.0, 844.0);
uniform vec2 light_at = vec2(195.0, 368.0);
uniform float light_radius = 420.0;

float hash(vec2 p) {
	p = fract(p * vec2(0.3183, 0.3679) + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * (p.x + p.y));
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 px = UV * rect_size;
	float n = noise(px / 46.0) * 0.65 + noise(px / 11.0) * 0.35;
	float cracks = smoothstep(0.035, 0.0, abs(n - 0.5));
	float light = 1.0 - smoothstep(0.15, 1.0, distance(px, light_at) / light_radius);
	vec3 col = mix(backdrop.rgb, backdrop_light.rgb, n * n * 1.5) * (0.8 - 0.16 * cracks);
	COLOR = vec4(mix(bg.rgb, col, 0.12 + 0.88 * light), 1.0);
}
