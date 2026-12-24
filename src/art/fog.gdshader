// Smoke in the dark: two layers of one tiling noise slide past and bend each other. It is thickest round the
// reaper and thin below the blanket, so the words there stay easy to read.
shader_type canvas_item;

uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec4 smoke : source_color;
uniform vec4 smoke_light : source_color;
uniform vec2 rect_size = vec2(390.0, 844.0);
uniform vec2 foot_at = vec2(195.0, 500.0);
uniform float tall = 300.0;
uniform float words_at = 700.0; // where the words begin
uniform float grain = 620.0; // pixels before the noise repeats
uniform float speed = 0.012; // repeats per second
uniform float clock = 0.0;

void fragment() {
	vec2 px = UV * rect_size;
	vec2 p = px / grain * vec2(0.75, 1.15); // banks lie flatter than they are tall
	float t = clock * speed;
	float bend = texture(noise, p * 0.6 + vec2(-t * 0.7, t * 0.4)).r - 0.5;
	float bank = texture(noise, p + vec2(t, -t * 0.5) + bend * 0.35).r;
	float wisp = texture(noise, p * 2.1 + vec2(-t * 1.6, -t * 1.2) + bend * 0.6).r;
	float thick = 0.14 + 0.86 * smoothstep(0.24, 0.88, bank * 0.7 + wisp * 0.3);
	vec2 away = (px - foot_at + vec2(0.0, tall * 0.4)) / (tall * vec2(1.25, 1.1));
	float near = exp(-dot(away, away));
	vec3 col = mix(smoke.rgb, smoke_light.rgb, thick) * thick * (0.35 + 0.85 * near);
	col *= 1.0 - 0.6 * smoothstep(words_at - 60.0, words_at + 20.0, px.y);
	col += (fract(sin(dot(px, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 255.0; // hides banding
	COLOR = vec4(col, COLOR.a); // the alpha is the page fading in
}
