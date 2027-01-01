// Az életcsík: fényes bevonatú cső, sötét vaskeret vékony, kopott arany vonallal és két végén rombusszal; benne mélyvörös, lassan áramló
// festett folyadék. A halvány osztások a parts szerint.
shader_type canvas_item;

// A rajzlap mérete képpontban, és mennyivel nagyobb a csíknál körben.
uniform vec2 box = vec2(400.0, 50.0);
uniform vec2 rim = vec2(20.0, 16.0);
// Mennyi van meg, és honnan fogy éppen (0..1).
uniform float fill = 1.0;
uniform float ghost = 1.0;
uniform float parts = 10.0;

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice(i), dice(i + vec2(1, 0)), f.x), mix(dice(i + vec2(0, 1)), dice(i + vec2(1, 1)), f.x), f.y);
}

float slab(vec2 p, vec2 half_, float round_) {
	vec2 q = abs(p) - half_ + round_;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - round_;
}

float gem(vec2 p, float size) {
	p = abs(p);
	return (p.x + p.y - size) * 0.7071;
}

void fragment() {
	vec2 half_ = box * 0.5 - rim;
	vec2 p = UV * box - box * 0.5;
	float pixel = max(fwidth(p.x), 0.001);
	float tube = slab(p, half_, 4.5);
	vec2 tip = vec2(abs(p.x) - half_.x - 2.5, p.y);
	float caps = gem(tip, 10.5);
	float whole = min(tube - 4.0, caps);
	// Keret: fölül kicsit világosabb vas, kovácsolt foltokkal; alatta lágy árnyék.
	float shadow = (1.0 - smoothstep(-1.0, 7.0, whole + max(0.0, -p.y) * 0.18)) * 0.42;
	float frame = 1.0 - smoothstep(-pixel, 0.0, whole);
	float lift = 0.5 - p.y / (2.0 * half_.y + 8.0);
	vec3 iron = mix(vec3(0.050, 0.036, 0.042), vec3(0.155, 0.118, 0.120), clamp(lift, 0.0, 1.0)) * (0.86 + 0.28 * soft(p * 0.55));
	// Kopott arany vonal a keretben és a rombuszok szélén.
	float wear = 0.45 + 0.55 * smoothstep(0.25, 0.75, soft(p * vec2(0.09, 0.3) + 7.0));
	float thread = 1.0 - smoothstep(0.35, 0.35 + pixel, abs((caps < tube - 4.0 ? caps + 2.4 : tube - 2.2)));
	vec3 gold = mix(vec3(0.27, 0.175, 0.085), vec3(0.62, 0.45, 0.235), clamp(lift, 0.0, 1.0));
	vec3 color = mix(iron, gold, thread * wear);
	// A rombuszok közepén egy-egy kis vörös kő.
	float stone = gem(tip, 4.6);
	vec3 ruby = mix(vec3(0.20, 0.010, 0.022), vec3(0.60, 0.060, 0.060), clamp(0.55 - tip.y * 0.16 - tip.x * 0.05, 0.0, 1.0));
	color = mix(color, ruby, 1.0 - smoothstep(-pixel, 0.0, stone));

	// A cső belseje.
	float x = (p.x + half_.x) / (2.0 * half_.x);
	float y = (p.y + half_.y) / (2.0 * half_.y);
	vec3 empty = mix(vec3(0.030, 0.008, 0.012), vec3(0.085, 0.022, 0.028), y);
	// Festett áramlás: hosszan elnyúló, lassú örvények.
	vec2 flow = vec2(p.x * 0.030 - TIME * 0.10, p.y * 0.16);
	float swirl = soft(flow + 1.7 * vec2(soft(flow * 1.9 + TIME * 0.05), soft(flow * 1.6 - TIME * 0.04 + 9.0)));
	float fine = soft(vec2(p.x * 0.085 - TIME * 0.16 + swirl * 2.0, p.y * 0.42 + 4.0));
	float body = 1.0 - pow(abs(y - 0.36) / 0.64, 1.6);
	float tone = clamp(0.16 + 0.66 * body + 0.42 * (swirl - 0.5) + 0.16 * (fine - 0.5), 0.0, 1.0);
	vec3 blood = mix(vec3(0.165, 0.006, 0.020), vec3(0.415, 0.017, 0.036), smoothstep(0.0, 0.55, tone));
	blood = mix(blood, vec3(0.610, 0.050, 0.055), smoothstep(0.50, 1.0, tone));
	// A vége enyhén hullámzik, előtte sötétebb, a peremén vékony világosabb vonal.
	float wave = 0.9 * sin(p.y * 0.55 + TIME * 1.3) + 0.5 * sin(p.y * 1.1 - TIME * 1.9);
	float left = (fill - x) * 2.0 * half_.x + wave * step(fill, 0.999) * step(0.001, fill);
	float inside = smoothstep(0.0, pixel, left);
	blood *= 1.0 - 0.34 * (1.0 - smoothstep(1.5, 9.0, left)) * step(fill, 0.999);
	blood = mix(blood, vec3(0.80, 0.20, 0.155), (1.0 - smoothstep(0.9, 0.9 + pixel, abs(left - 1.0))) * 0.65 * step(fill, 0.999));
	float trail = smoothstep(0.0, pixel, (ghost - x) * 2.0 * half_.x) * (1.0 - inside);
	vec3 lost = mix(vec3(0.34, 0.105, 0.085), vec3(0.60, 0.265, 0.205), body);
	vec3 core = mix(mix(empty, lost, trail), blood, inside);
	// Osztások: vékony vésett vonalak, a közepük felé elhalványodnak.
	float at = x * parts;
	float gap = (at - round(at)) * 2.0 * half_.x / parts;
	float real = step(0.5, at) * step(at, parts - 0.5);
	float deep = 0.55 + 0.45 * smoothstep(0.1, 0.5, abs(y - 0.5));
	core = mix(core, vec3(0.045, 0.004, 0.010), (1.0 - smoothstep(0.45, 0.45 + pixel, abs(gap))) * 0.36 * deep * real);
	core += vec3(0.16, 0.05, 0.045) * (1.0 - smoothstep(0.35, 0.35 + pixel, abs(gap - 1.1))) * 0.34 * inside * real;
	// A keret árnyéka a cső peremén.
	core *= 0.42 + 0.58 * smoothstep(0.0, 4.2, -tube + 1.6 * (y - 0.35));
	// Fényes bevonat: üvegcső domború teteje. Fölül puha fénysáv, ami alul élesen ér véget és középen kicsit leereszkedik,
	// benne vékony csúcsfény, alul halvány visszatükröződés.
	float ends = smoothstep(0.0, 9.0, half_.x - abs(p.x));
	float sag = 0.43 + 0.045 * cos(p.x / half_.x * 1.57) + 0.012 * sin(p.x * 0.035);
	float sheet = smoothstep(0.06, 0.17, y) * (1.0 - smoothstep(sag - 0.5 * pixel / half_.y, sag + 0.5 * pixel / half_.y, y));
	float gloss = sheet * mix(0.34, 0.10, smoothstep(0.10, sag, y));
	float crest = exp(-pow((y - 0.185) / 0.050, 2.0)) * (0.46 + 0.16 * sin(p.x * 0.021 + 0.8));
	float floor_ = exp(-pow((y - 0.90) / 0.055, 2.0)) * 0.15;
	core += (vec3(0.95, 0.50, 0.46) * gloss + vec3(1.0, 0.82, 0.78) * crest + vec3(1.0, 0.42, 0.34) * floor_) * ends * mix(0.42, 1.0, max(inside, trail));
	color = mix(color, core, 1.0 - smoothstep(-pixel, 0.0, tube));
	COLOR = vec4(color, max(frame, shadow)) * vec4(vec3(frame > 0.0 ? 1.0 : 0.0), 1.0) * COLOR;
}
