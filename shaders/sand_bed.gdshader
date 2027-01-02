// Az óriási terem homokja: dűnék és fodrok a talajon, amit a páncélos rákszörny fölpúposít, kitúr és letapos.
// VERTEX képpontban; COLOR.rgb = a ráeső fény, COLOR.a = mennyire van a homok szélén (0 = elfogy).
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "land_mist.gdshaderinc"
#include "noise.gdshaderinc"

// A rák fölött púposodó homok: hely, félszélesség, magasság, mennyire forr (0..1).
uniform vec4 heap = vec4(0.0, 300.0, 0.0, 0.0);
// A járata a homok alatt: honnan, hova, magasság.
uniform vec4 track = vec4(0.0, 0.0, 0.0, 0.0);
// Becsapódások helye: hely, sugár, mélység.
uniform vec4 dents[6];
// A rák izzó hasa alulról megvilágítja a homokot: hely (x, y), erő.
uniform vec4 ember = vec4(0.0);
uniform vec3 sand = vec3(0.86, 0.75, 0.60);
uniform vec3 lamp = vec3(0.32, 0.41, 0.44);
global uniform vec4 figure_spot;

varying vec3 spot;
varying vec2 ground;
varying vec3 light;
varying float edge;
varying vec3 out_way;
varying float fresh;

float dome(float d) {
	return smoothstep(1.35, 0.15, abs(d));
}

// A homok vastagsága egy ponton (x, mélység).
float thick(vec2 p) {
	float front = smoothstep(64.0, 24.0, p.y);
	float h = (20.0 * grain(p * vec2(0.0065, 0.012)) + 9.0 * grain(p * vec2(0.021, 0.035) + 31.0)) * front;
	float body = smoothstep(40.0, -36.0, p.y);
	float lumps = grain(p * vec2(0.028, 0.03) + 7.0) - 0.5 + 0.5 * (grain(p * vec2(0.075, 0.08) + 50.0) - 0.5);
	float d = (p.x - heap.x) / heap.y;
	float boil = heap.w * (4.0 * sin(TIME * 31.0 + p.x * 0.09) + 3.0 * sin(TIME * 23.0 - p.x * 0.13 + p.y * 0.1));
	h += dome(d) * body * (heap.z * (1.0 + 0.55 * lumps) + boil);
	// A járat: két gerinc közt besüppedt árok, ami a feje mögött marad.
	float low = min(track.x, track.y);
	float high = max(track.x, track.y);
	float along = smoothstep(low - 60.0, low + 60.0, p.x) * smoothstep(high + 40.0, high - 60.0, p.x);
	h += along * track.z * (0.7 + 1.1 * lumps) * body;
	for (int i = 0; i < 6; i++) {
		vec4 one = dents[i];
		if (one.z > 0.01) {
			float r = length(vec2(p.x - one.x, (p.y + 110.0) * 1.6)) / one.y;
			h += one.z * (0.75 * exp(-pow((r - 1.0) * 3.2, 2.0)) * (1.0 + lumps) - 0.55 * smoothstep(0.9, 0.2, r));
		}
	}
	return max(h, 1.5);
}

void vertex() {
	ground = VERTEX.xz;
	light = COLOR.rgb;
	edge = mix(COLOR.a, 1.0, smoothstep(0.02, 0.3, dome((VERTEX.x - heap.x) / heap.y) * smoothstep(0.0, 60.0, heap.z)));
	float h = thick(ground);
	float a = thick(ground + vec2(9.0, 0.0));
	float b = thick(ground + vec2(0.0, 9.0));
	VERTEX.y += h;
	// A talaj hátrafelé emelkedik: a lejtése UV-ben jön.
	out_way = normalize(vec3((h - a) / 9.0 - UV.x, 1.0, (h - b) / 9.0 + UV.y));
	fresh = clamp(dome((ground.x - heap.x) / heap.y) * smoothstep(0.0, 60.0, heap.z), 0.0, 1.0);
	for (int i = 0; i < 6; i++) {
		fresh = max(fresh, smoothstep(1.5, 0.7, abs(ground.x - dents[i].x) / max(dents[i].y, 1.0)) * smoothstep(0.0, 20.0, dents[i].z));
	}
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 100.0;
}

void fragment() {
	// Ahol elvékonyodik, szemcsésen fogy el a sziklán.
	float speck = fract(sin(dot(floor(spot.xy * 0.55), vec2(127.1, 311.7))) * 43758.5453);
	if (edge < 0.999 && edge < 0.30 + 0.34 * grain(vec2(spot.x * 0.016, 3.0)) + 0.16 * speck) {
		discard;
	}
	vec2 p = vec2(spot.x, spot.y * 1.7 + ground.y * 0.9);
	float warp = grain(p * vec2(0.0052, 0.009)) * 7.0 + grain(p * vec2(0.02, 0.03)) * 1.3;
	// Áramlás gyúrta fodrok; a frissen kiforgatott homokon csomók ülnek helyettük.
	float phase = p.y * 0.30 + warp;
	float ripple = cos(phase) * (1.0 - 0.85 * fresh);
	float clod_x = grain(p * 0.10 + vec2(0.35, 0.0)) - grain(p * 0.10);
	float clod_y = grain(p * 0.10 + vec2(0.0, 0.35)) - grain(p * 0.10);
	vec3 out_ = normalize(normalize(out_way) + vec3(-1.5 * clod_x * (0.35 + fresh), 0.15 * ripple, 0.45 - 1.3 * clod_y * (0.35 + fresh)));
	float key = smoothstep(-0.35, 1.0, dot(out_, vec3(-0.2995, 0.7988, 0.5192)));
	vec3 color = sand * mix(vec3(0.80, 0.86, 1.0), vec3(1.08, 1.0, 0.90), grain(p * 0.007 + 90.0));
	color *= mix(1.0, 0.76, fresh) * (0.90 + 0.20 * speck);
	// Helyenként elsimulnak a fodrok.
	float calm = smoothstep(0.35, 0.65, grain(p * vec2(0.006, 0.016) + 40.0));
	color *= 1.0 - 0.12 * smoothstep(0.2, 1.0, sin(phase)) * (1.0 - fresh) * calm;
	vec3 to = figure_spot.xyz * vec3(100.0, 100.0, 0.0) + vec3(0.0, 20.0, 70.0) - spot;
	float far = length(to);
	float near = exp(-far * far / 90000.0) * (0.45 + 0.55 * max(dot(out_, to / max(far, 1.0)), 0.0));
	vec3 hot = vec3(ember.xy, -40.0) - spot;
	float heat = ember.z * exp(-dot(hot, hot) / 26000.0) * (0.4 + 0.6 * max(dot(out_, normalize(hot)), 0.0));
	vec3 lit = light * (0.34 + 1.10 * key) + lamp * near + vec3(1.0, 0.38, 0.12) * heat;
	color *= lit;
	// Néhány csillámló szem.
	color += step(0.9965, speck) * (0.10 + 0.5 * near) * vec3(0.8, 0.9, 1.0);
	ALBEDO = to_screen(color, OUTPUT_IS_SRGB);
}
