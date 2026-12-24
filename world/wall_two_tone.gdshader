shader_type spatial;
// Стена подъезда: светлый верх и крашеный низ двумя тайлами 128 px/м, линия по высоте.
// Координаты мировые, как у стен квартиры с world triplanar. Высоты повторяются по этажам.
// Сырость у пола: рваный край по пикселям тайла, сила 0 выключает.

uniform sampler2D top_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D low_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform float tile_m = 2.0;         // метров в тайле: 256 px / 128
uniform float floor_y = 0.0;        // высота пола первого этажа, м
uniform float floor_h = 2.75;       // высота этажа, м
uniform float split_h = 1.6;        // линия над полом, м
uniform float line_m = 0.03;        // толщина линии, м
uniform vec3 line_color : source_color = vec3(0.13, 0.16, 0.12);
uniform float roughness = 0.9;
uniform float damp : hint_range(0.0, 1.0) = 0.0;   // сила сырости, утверждается на кадрах
uniform float damp_h = 0.5;        // средняя высота сырости, м
uniform vec3 damp_tint = vec3(0.13, 0.12, 0.08);   // во сколько раз темнеет в самом низу
uniform vec2 damp_x = vec2(-1000.0, 1000.0);       // где у стены есть пол: на марше сырости нет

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
	vec2 uv = n.x > n.z ? wpos.zy : wpos.xy;
	if (n.y > max(n.x, n.z)) uv = wpos.xz;
	uv = vec2(uv.x, -uv.y) / tile_m;
	float h = mod(wpos.y - floor_y, floor_h);
	// производные берутся от непрерывных координат: на линии нет шва мипмапов
	vec3 top = texture(top_tex, uv).rgb;
	vec3 low = texture(low_tex, uv).rgb;
	vec3 c = h > split_h ? top : (h > split_h - line_m ? line_color : low);
	if (damp > 0.0) {
		vec2 px = floor(uv * tile_m * 128.0) / 128.0;      // шаг в один пиксель тайла
		float px_x = floor(wpos.x * 128.0) / 128.0;
		float edge = damp_h * (0.35 + 0.9 * noise(px * vec2(2.3, 0.7)) + 0.4 * noise(px * vec2(11.0, 5.0)));
		edge *= smoothstep(0.0, 0.7, min(px_x - damp_x.x, damp_x.y - px_x));  // к краю пола сходит на нет
		float w = clamp(1.0 - h / max(edge, 0.001), 0.0, 1.0);
		w = floor(sqrt(w) * 6.0 + 0.5) / 6.0;              // ступени вместо гладкого градиента
		w *= damp;
		c *= mix(vec3(1.0), damp_tint, w);
	}
	ALBEDO = c;
	ROUGHNESS = roughness;
	SPECULAR = 0.0;
}
