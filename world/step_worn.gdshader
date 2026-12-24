shader_type spatial;
// Бетонные ступени: кромка и середина протёрты ногами, в углу у подступенка и по бокам грязь.
// Один материал на марш. Координаты мировые, марш идёт вдоль X.
uniform sampler2D tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform float tile_m = 2.0;
uniform float x0 = 0.35;          // начало марша, м
uniform float run = 0.3;          // глубина ступени, м
uniform float y0 = 8.4;           // высота площадки, от неё считаются подступенки, м
uniform float rise = 0.155556;    // высота ступени, м
uniform float nose = -1.0;        // -1 кромка со стороны меньшего X, +1 большего
uniform vec2 side = vec2(-3.35, -1.95);  // края марша по Z
uniform float dirt : hint_range(0.0, 1.0) = 0.0;
uniform vec3 dirt_tint = vec3(0.15, 0.14, 0.11);
uniform float wear = 1.5;         // во сколько раз светлее протёртая кромка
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
	vec3 n = abs(wnrm);
	bool tread = n.y > 0.7;
	vec2 uv = tread ? wpos.xz : (n.x > n.z ? vec2(wpos.z, -wpos.y) : vec2(wpos.x, -wpos.y));
	vec2 px = floor(uv * 128.0) / 128.0;
	vec3 c = texture(tex, uv / tile_m).rgb;
	float r = 0.4 + 0.9 * noise(px * 3.1) + 0.4 * noise(px * 13.0);
	float s = min(wpos.z - side.x, side.y - wpos.z);              // до края марша
	float mid = smoothstep(0.1, 0.5, s);
	float w = clamp(1.0 - s / (0.22 * r), 0.0, 1.0);
	float edge = 0.0;
	if (tread) {
		float p = fract((wpos.x - x0) / run + 0.0001) * run;
		float d = nose < 0.0 ? p : run - p;                       // от кромки вглубь
		w = max(w, clamp(1.0 - (run - d) / (0.10 * r), 0.0, 1.0));
		edge = step(d, 0.022 * r) * mid;
		w *= 1.0 - 0.4 * mid;
	} else if (n.x > n.z) {
		float h = mod(wpos.y - y0 + 0.0005, rise);                // от нижней ступени вверх
		w = max(w, clamp(1.0 - h / (0.06 * r), 0.0, 1.0));
		edge = step(rise - h, 0.012 * r) * mid;
	}
	w = floor(sqrt(w) * 6.0 + 0.5) / 6.0 * dirt;
	c *= mix(vec3(1.0), dirt_tint, w);
	c *= mix(1.0, wear, edge * step(0.001, dirt));
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.0;
}
