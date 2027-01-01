// Az életcsík: vastag üvegcső kovácsolt vaskeretben, kopott arany vonallal, két végén rombusszal; benne mélyvörös, festett vér,
// apró felszálló buborékokkal. Ha nincs teli, a vér jobb széle hullámzik. A csík folytatása a pajzs helye; a szilánkokat a ShieldGlass rajzolja.
shader_type canvas_item;
#include "canvas_tone.gdshaderinc"

// A rajzlap mérete képpontban, mennyivel nagyobb a csíknál körben, és milyen hosszú a pajzs része.
uniform vec2 box = vec2(516.0, 64.0);
uniform vec2 rim = vec2(24.0, 16.0);
uniform float shield = 108.0;
// Mennyi van meg, honnan fogy éppen (0..1), és mennyire kavarta föl az ütés.
uniform float fill = 1.0;
uniform float ghost = 1.0;
uniform float stir = 0.0;
uniform float parts = 10.0;
// A vér mozgása a LifeBar rugóiból: a széle dőlése (képpont), sebessége (-1..1), az eddigi áramlás, a beömlő adag helye és ereje, a szél hullámai.
uniform float lean = 0.0;
uniform float rush = 0.0;
uniform float drift = 0.0;
uniform float pour = -1.0;
uniform float pour_force = 0.0;
uniform float wave[9];
// A pajzs töltöttsége, és épp most rakódik-e össze: ilyenkor fehér fény süt ki a darabjai közül.
uniform float charge = 0.0;
uniform float heat = 0.0;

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

// Milyen messze van a vér szélétől (képpont, belül pozitív). Az edge a nyugalmi helye, a q.y a cső közepétől mér.
float shore(vec2 q, float edge, float tall) {
	float v = q.y / tall;
	float power = 1.0 + 2.6 * stir;
	float swash = power * (1.5 * sin(q.y * 0.17 + TIME * 1.9) + 1.0 * sin(q.y * 0.34 - TIME * 2.7 + 1.0) + 0.6 * sin(q.y * 0.66 + TIME * 4.1));
	// Lassan ide-oda billen, a falhoz tapadva pedig előrébb kúszik.
	swash += v * sin(TIME * 1.25) * 3.2 * power + 2.6 * v * v * v * v;
	// A rugók: dőlés és hullám. Hátrafelé húzódva a fal mentén elmarad, előrefutva kidomborodik.
	float at = clamp(v * 0.5 + 0.5, 0.0, 1.0) * 8.0;
	int low = int(min(floor(at), 7.0));
	float u = smoothstep(0.0, 1.0, at - float(low));
	swash += mix(wave[low], wave[low + 1], u) + lean * v;
	swash += rush < 0.0 ? -rush * 15.0 * pow(abs(v), 2.6) : rush * 9.0 * (1.0 - v * v);
	float far = edge + swash - q.x;
	// A szélétől le-leszakadó, aztán visszaolvadó cseppek.
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float beat = TIME * (0.34 + 0.11 * k) + k * 0.37;
		float t = fract(beat);
		float high = (dice(vec2(floor(beat), k)) - 0.5) * 1.3 * tall;
		vec2 spot = vec2(edge + 1.0 + 10.0 * sin(PI * t) * (0.7 + stir), high + 3.0 * t * t);
		float drop = (1.0 + 1.25 * dice(vec2(k, floor(beat) + 4.0))) * sin(PI * t) - length(q - spot);
		float mix_ = clamp(0.5 + 0.5 * (drop - far) / 2.6, 0.0, 1.0);
		far = mix(far, drop, mix_) + 2.6 * mix_ * (1.0 - mix_);
	}
	return far;
}

// Egy réteg buborék: minden oszlopban egy száll föl, imbolyogva, aztán a tetején megül és elpattan.
// x = takarás, y = a pereme, z = a fénye.
vec3 fizz(vec2 q, float tall, float cell, float seed, vec2 sizes, float share) {
	float id = floor(q.x / cell);
	float luck = dice(vec2(id, seed));
	float beat = TIME * mix(0.16, 0.34, dice(vec2(id, seed + 3.0))) + luck * 17.0;
	float turn = floor(beat);
	float t = fract(beat);
	float small = dice(vec2(id + turn * 7.0, seed + 5.0));
	float size = mix(sizes.x, sizes.y, small * small);
	// Alul lassan indul, fölfelé gyorsul; a végén pattan el.
	float rise = smoothstep(0.0, 0.86, t);
	float high = mix(tall + size, -tall + size + 2.2, rise * rise * 0.35 + rise * 0.65);
	float mid = (id + 0.5 + 0.34 * (dice(vec2(id + turn * 3.0, seed + 8.0)) - 0.5) * 1.6) * cell + sin(t * 21.0 + luck * 9.0) * 0.55;
	vec2 to = (q - vec2(mid, high)) / (size * (1.0 + 0.5 * smoothstep(0.96, 1.0, t)));
	float far = length(to);
	float soft_ = max(fwidth(q.x) / size, 0.05);
	float cover = (1.0 - smoothstep(1.0 - soft_, 1.0 + soft_, far)) * step(luck, share) * (1.0 - smoothstep(0.95, 1.0, t)) * smoothstep(0.0, 0.05, t);
	float ring = smoothstep(0.45, 0.95, far);
	float shine = exp(-dot(to - vec2(-0.36, -0.42), to - vec2(-0.36, -0.42)) * 11.0) + 0.38 * ring * smoothstep(0.1, 0.9, dot(to, vec2(0.45, 0.72)));
	return vec3(cover, ring, shine);
}

void fragment() {
	vec2 half_ = box * 0.5 - rim;
	vec2 p = UV * box - box * 0.5;
	float pixel = max(fwidth(p.x), 0.001);
	float tube = slab(p, half_, 7.0);
	vec2 tip = vec2(abs(p.x) - half_.x - 2.0, p.y);
	float caps = gem(tip, half_.y + 2.0);
	float whole = min(tube - 5.0, caps);
	// Hol ér véget az élet és kezdődik a pajzs: ott egy vékony vaspánt fogja össze a csövet.
	float seam = p.x - (half_.x - shield);
	float band = abs(seam) - 2.6;
	float lozenge = gem(vec2(seam, p.y), 7.0);

	// Keret: fölül kicsit világosabb vas, kovácsolt foltokkal; alatta lágy árnyék.
	float shadow = (1.0 - smoothstep(-1.0, 8.0, whole + max(0.0, -p.y) * 0.16)) * 0.42;
	float frame = 1.0 - smoothstep(-pixel, 0.0, whole);
	float lift = clamp(0.5 - p.y / (2.0 * half_.y + 10.0), 0.0, 1.0);
	vec3 iron = mix(vec3(0.050, 0.036, 0.042), vec3(0.160, 0.122, 0.124), lift) * (0.84 + 0.32 * soft(p * 0.45));
	float wear = 0.45 + 0.55 * smoothstep(0.25, 0.75, soft(p * vec2(0.09, 0.3) + 7.0));
	float thread = 1.0 - smoothstep(0.45, 0.45 + pixel, abs(caps < tube - 5.0 ? caps + 2.8 : tube - 2.7));
	vec3 gold = mix(vec3(0.27, 0.175, 0.085), vec3(0.62, 0.45, 0.235), lift);
	vec3 color = mix(iron, gold, thread * wear);
	// A bal rombuszban vörös, a pajzs végén kék kő.
	float stone = gem(tip, half_.y * 0.46);
	vec3 deep = p.x < 0.0 ? vec3(0.20, 0.010, 0.022) : vec3(0.030, 0.070, 0.150);
	vec3 high = p.x < 0.0 ? vec3(0.62, 0.060, 0.060) : vec3(0.230, 0.420, 0.620);
	color = mix(color, mix(deep, high, clamp(0.5 - tip.y * 0.11 - tip.x * 0.04, 0.0, 1.0)), 1.0 - smoothstep(-pixel, 0.0, stone));

	// A cső belseje.
	float x = (p.x + half_.x) / (2.0 * half_.x - shield);
	float y = (p.y + half_.y) / (2.0 * half_.y);
	float long_ = 2.0 * half_.x - shield;
	vec3 core;
	float wet = 0.0;
	float lamp = 0.0;
	if (seam < 0.0) {
		vec3 empty = mix(vec3(0.030, 0.008, 0.012), vec3(0.088, 0.022, 0.028), y);
		// A cső közepén gyorsabban folyik, mint a falánál; fölkavarva örvények gyűrik.
		float mid = 1.0 - 0.55 * pow(abs(y - 0.5) * 2.0, 2.0);
		float run = p.x - drift * mid;
		float curl = 1.7 + 1.5 * stir;
		vec2 flow = vec2(run * 0.026 - TIME * 0.10 * mid, p.y * 0.10);
		float swirl = soft(flow + curl * vec2(soft(flow * 1.9 + TIME * (0.05 + 0.25 * stir)), soft(flow * 1.6 - TIME * 0.04 + 9.0)));
		float fine = soft(vec2(run * 0.075 - TIME * 0.16 + swirl * (2.0 + 2.0 * stir), p.y * 0.26 + 4.0));
		float body = 1.0 - pow(abs(y - 0.38) / 0.62, 1.7);
		float tone = clamp(0.16 + 0.64 * body + 0.46 * (swirl - 0.5) + 0.18 * (fine - 0.5), 0.0, 1.0);
		vec3 blood = mix(vec3(0.160, 0.006, 0.020), vec3(0.410, 0.017, 0.036), smoothstep(0.0, 0.55, tone));
		blood = mix(blood, vec3(0.610, 0.050, 0.055), smoothstep(0.50, 1.0, tone));
		// Gyógyuláskor friss, világosabb vér fut végig balról, gomolygó orral.
		if (pour >= 0.0) {
			float nose = pour * (fill * long_ + 30.0) - half_.x - 26.0 * pow(abs(y - 0.5) * 2.0, 2.0) + 22.0 * (swirl - 0.5) - p.x;
			float fresh = smoothstep(-5.0, 9.0, nose) * exp(-max(nose, 0.0) / 85.0) * (0.35 + 0.65 * pour_force);
			blood = mix(blood, vec3(0.80, 0.085, 0.075) * (0.62 + 0.62 * tone), fresh * 0.85);
			blood += vec3(0.24, 0.045, 0.035) * exp(-pow(nose / 4.5, 2.0)) * (0.3 + 0.7 * pour_force);
		}
		float left = 99.0;
		if (fill < 0.999) {
			left = fill > 0.001 ? shore(p, fill * long_ - half_.x, half_.y) : -99.0;
		}
		wet = smoothstep(0.0, pixel, left);
		// A széle felé vastagabbnak látszik, a peremén fényes hártya feszül.
		blood *= 1.0 - 0.36 * (1.0 - smoothstep(2.0, 12.0, left));
		blood = mix(blood, vec3(0.78, 0.17, 0.14), (1.0 - smoothstep(0.8, 0.8 + pixel * 1.5, abs(left - 1.2))) * 0.75);
		blood += vec3(0.20, 0.030, 0.026) * exp(-pow((left - 4.2) / 1.7, 2.0));
		// Buborékok: két réteg a vérben, és sűrű, apró szemek a mozgó széle mögött.
		if (left > 0.6) {
			vec3 a = fizz(p, half_.y, 12.0, 1.0, vec2(1.0, 3.0), 0.92);
			vec3 b = fizz(p + vec2(6.0, 0.0), half_.y, 6.5, 12.0, vec2(0.6, 1.6), 0.88);
			vec3 c = fizz(p + vec2(2.0, 0.0), half_.y, 4.6, 23.0, vec2(0.45, 1.15), 0.9) * (1.0 - smoothstep(6.0, 22.0 + 46.0 * stir, left));
			vec3 bead = a.x > max(b.x, c.x) ? a : (b.x > c.x ? b : c);
			vec3 air = blood * (1.22 - 0.72 * bead.y) + vec3(0.040, 0.004, 0.006) + vec3(0.98, 0.52, 0.46) * bead.z * 0.62;
			blood = mix(blood, air, bead.x * smoothstep(0.6, 2.0, left) * 0.92);
		}
		// Ahonnan elfogyott, ott hártya marad az üvegen: fölülről szárad és szakadozik, erekben csorog le, az alján összegyűlik.
		float span = max((ghost - fill) * long_, 0.001);
		float old = clamp((ghost - x) * long_ / span, 0.0, 1.0);
		float vein = soft(vec2(p.x * 0.19, 3.0)) * 0.6 + soft(vec2(p.x * 0.47, 8.0)) * 0.4;
		float drop = soft(vec2(p.x * 0.42, p.y * 0.16 - TIME * 1.9 * (0.5 + vein)));
		float film = smoothstep(0.0, pixel * 2.0, (ghost - x) * long_) * smoothstep(0.0, 0.4, old + 0.15) * (1.0 - wet);
		float thick = clamp(0.20 + 0.75 * old + 0.55 * (vein - 0.5) + 0.45 * (drop - 0.5) + 0.55 * (y - 0.45), 0.0, 1.0);
		float trail = film * smoothstep(0.12, 0.42, thick);
		vec3 lost = mix(vec3(0.17, 0.016, 0.022), vec3(0.47, 0.050, 0.048), thick * (0.55 + 0.45 * body));
		lost += vec3(0.30, 0.10, 0.09) * smoothstep(0.62, 0.72, drop) * (1.0 - smoothstep(0.72, 0.82, drop)) * thick;
		core = mix(mix(empty, lost, trail * 0.92), blood, wet);
		// Osztások: halvány, vésett vonalak.
		float at = x * parts;
		float gap = (at - round(at)) * long_ / parts;
		float real = step(0.5, at) * step(at, parts - 0.5);
		float carved = 0.5 + 0.5 * smoothstep(0.1, 0.5, abs(y - 0.5));
		core = mix(core, vec3(0.045, 0.004, 0.010), (1.0 - smoothstep(0.45, 0.45 + pixel, abs(gap))) * 0.36 * carved * real);
		core += vec3(0.16, 0.05, 0.045) * (1.0 - smoothstep(0.35, 0.35 + pixel, abs(gap - 1.1))) * 0.34 * wet * real;
		wet = max(wet, trail);
	} else {
		// A pajzs üres ágya: sötétkék mélység, ebben ülnek a tükör darabjai.
		core = mix(vec3(0.012, 0.020, 0.036), vec3(0.030, 0.056, 0.090), y) * (0.9 + 0.2 * soft(p * 0.2));
		float order = clamp((seam - 6.0) / (shield - 9.0), 0.0, 1.0) * 0.86 + 0.06 + 0.05 * (soft(p * 0.16) - 0.5);
		float home = smoothstep(order, order + 0.24, charge * 1.24);
		lamp = smoothstep(0.0, 0.07, home) * (1.0 - smoothstep(0.35, 1.0, home)) * heat;
		lamp *= 0.90 + 0.10 * sin(TIME * 47.0 + p.x * 0.3);
	}
	core *= 0.42 + 0.58 * smoothstep(0.0, 5.0, -tube + 1.8 * (y - 0.35));
	if (seam < 0.0) {
		// Fényes bevonat az üvegcsövön: puha sáv fölül, vékony csúcsfény, alul halvány visszatükröződés.
		float ends = smoothstep(0.0, 11.0, min(half_.x - abs(p.x), -seam + 2.0));
		float sag = 0.40 + 0.04 * cos(p.x / half_.x * 1.57) + 0.012 * sin(p.x * 0.035);
		float fine_y = pixel / (2.0 * half_.y);
		float sheet = smoothstep(0.05, 0.15, y) * (1.0 - smoothstep(sag - fine_y, sag + fine_y, y));
		float gloss = sheet * mix(0.30, 0.08, smoothstep(0.08, sag, y));
		float crest = exp(-pow((y - 0.155) / 0.034, 2.0)) * (0.46 + 0.16 * sin(p.x * 0.021 + 0.8));
		float below = exp(-pow((y - 0.92) / 0.040, 2.0)) * 0.15;
		core += (vec3(0.95, 0.50, 0.46) * gloss + vec3(1.0, 0.82, 0.78) * crest + vec3(1.0, 0.42, 0.34) * below) * ends * mix(0.40, 1.0, wet);
	}
	core = mix(core, vec3(1.0), clamp(lamp * 1.15, 0.0, 1.0));
	color = mix(color, core, 1.0 - smoothstep(-pixel, 0.0, tube));
	// A fény a keretre is rásüt.
	color += vec3(0.55, 0.62, 0.70) * lamp * exp(-max(tube, 0.0) * 0.42) * step(0.0, tube) * frame;
	// A vaspánt és rajta a kis arany rombusz.
	float strap = (1.0 - smoothstep(-pixel, 0.0, max(band, tube - 3.0)));
	color = mix(color, iron * 1.05, strap);
	color = mix(color, gold * 0.8, strap * (1.0 - smoothstep(0.3, 0.3 + pixel, abs(band + 0.7))) * wear);
	float boss = 1.0 - smoothstep(-pixel, 0.0, lozenge);
	color = mix(color, mix(iron, gold, 1.0 - smoothstep(0.35, 0.35 + pixel, abs(lozenge + 1.3))), boss);
	COLOR = vec4(canvas_tone(mix(vec3(0.0), color, frame)), max(frame, shadow)) * COLOR;
}
