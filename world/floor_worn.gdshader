shader_type spatial;
// Пол площадки: у стен копится грязь, посередине протёрто ногами. Прямоугольник в мировых координатах.
uniform sampler2D tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform float tile_m = 2.0;
uniform vec4 room = vec4(-3.04, -3.35, 1000.0, -0.55);  // x0, z0, x1, z1; открытый край унеси на 1000
uniform float edge_m = 0.45;
uniform float dirt : hint_range(0.0, 1.0) = 0.0;
uniform vec3 dirt_tint = vec3(0.15, 0.14, 0.11);
varying vec3 wpos;
varying vec3 wnrm;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = MODEL_NORMAL_MATRIX * NORMAL;
}
void fragment() {
	vec2 p = wpos.xz;
	vec2 px = floor(p * 128.0) / 128.0;
	float d = min(min(px.x - room.x, room.z - px.x), min(px.y - room.y, room.w - px.y));
	float w = clamp(1.0 - d / (edge_m * (0.4 + 0.9 * noise(px * 3.1) + 0.4 * noise(px * 13.0))), 0.0, 1.0);
	w = floor(sqrt(w) * 6.0 + 0.5) / 6.0 * dirt;
	vec3 n = abs(wnrm);                                 // торец плиты: своя развёртка и без грязи
	vec2 uv = n.y > 0.7 ? p : (n.x > n.z ? vec2(wpos.z, -wpos.y) : vec2(wpos.x, -wpos.y));
	w *= step(0.7, n.y);
	ALBEDO = texture(tex, uv / tile_m).rgb * mix(vec3(1.0), dirt_tint, w);
	ROUGHNESS = 0.9;
	SPECULAR = 0.0;
}
