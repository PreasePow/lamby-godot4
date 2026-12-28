// A pálya körülötte: a haja, a füle és a szablyája a platformokhoz és a falakhoz simul.
// A nézet egysége a képpont, a kamera LOOK_UP-pal néz feljebb a figura közepénél.
const float LOOK_UP = 14.0;
const int ROOF_LAST = 12;
const float ROOF_STEP = 4.0;

uniform bool confined = false;
uniform float roof[13];
uniform vec2 walls = vec2(-200.0, 200.0);
// Ennyivel dől oldalra a haja teteje, amikor végighúzza valamin, vagy utána kileng.
uniform float hair_sway = 0.0;
uniform float hair_ruffle = 0.0;

float roof_at(float x) {
	float f = clamp(x / ROOF_STEP + float(ROOF_LAST) * 0.5, 0.0, float(ROOF_LAST));
	int i = int(min(f, float(ROOF_LAST) - 1.0));
	return mix(roof[i], roof[i + 1], f - float(i));
}

// Puhán megállít a határnál: közeledve egyre jobban összenyomódik, de sosem ér át rajta.
float stop_at(float value, float limit, float soft) {
	float start = limit - soft;
	return value <= start ? value : limit - soft * exp((start - value) / soft);
}

// A "hair" mondja meg, mennyire hajszál (0 a bőrön, 1 a tincsek végén).
vec3 fit_space(vec3 view, float hair, float margin) {
	view.x += hair * (hair_sway + hair_ruffle * sin(view.x * 0.9));
	if (!confined) {
		return view;
	}
	view.y = stop_at(view.y, roof_at(view.x) - LOOK_UP - margin, 7.0);
	view.x = stop_at(view.x, walls.y - margin, 3.0);
	view.x = -stop_at(-view.x, -walls.x - margin, 3.0);
	return view;
}

// A bunda a koponya tetejétől számít hajnak.
float hair_weight(vec3 local, float wool) {
	float tall = clamp((local.y - 8.0) / 9.0, 0.0, 1.0);
	return tall * tall * smoothstep(0.3, 0.8, wool);
}
