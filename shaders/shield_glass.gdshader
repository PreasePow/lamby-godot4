// A pajzs: egyetlen tükör. Üresen a darabjai szétcsúszva, elfordulva, halványkéken lebegnek, mind másfelé tükröz; töltéskor
// balról jobbra a helyükre csúsznak, a repedések beforrnak, és a tükörképük egyetlen képpé áll össze. Ütéstől megreped,
// és amikor elfogy, egyszerre törik szét az egész.
// A csúcsokban: UV = a darab közepe (képpont), COLOR = (véletlen, véletlen, hányadikként ér a helyére, 1 a darab szélén).
shader_type canvas_item;
#include "canvas_tone.gdshaderinc"

uniform vec2 span = vec2(108.0, 32.0);
// Honnan indultak a repedések, mennyire van feltöltve (0..1), és épp most változik-e (0..1).
uniform vec2 blow = vec2(40.0, 14.0);
uniform float charge = 0.0;
uniform float flare = 0.0;
// Épp most rakódik-e össze (0..1): csak ilyenkor ég fehér fény a törésekben.
uniform float heat = 0.0;
// Mennyire futottak szét a repedések az ép tükrön, és hol tart a széttörés (0..1).
uniform float cracks = 0.0;
uniform float fall = 0.0;
// Egy darab útja a töltöttségnek ekkora részén tart (lásd a life_bar.gdshaderben is).
const float WAY = 0.24;

varying float home;
varying float crack;
varying float mend;
varying vec2 rest;
varying vec2 luck;
varying vec2 turned;

void vertex() {
	rest = VERTEX;
	luck = COLOR.rg;
	float reach = charge * (1.0 + WAY);
	home = smoothstep(COLOR.b, COLOR.b + WAY, reach);
	// A végén puhán koppan a helyére.
	float away = 1.0 - home;
	away = away * away * (1.0 + 0.5 * home);
	vec2 mid = UV;
	// Széttörés: az egész egyszerre pattan szét, kicsit túllendül, aztán megáll a levegőben.
	float burst = clamp(fall * 1.12 - 0.12 * length(mid - blow) / span.x, 0.0, 1.0);
	burst = 1.0 - pow(1.0 - burst, 4.0);
	away = max(away, burst * (1.0 + 1.1 * sin(burst * 3.14159)));
	mend = home;
	home *= 1.0 - burst;
	// A repedés az ütés helyétől fut kifelé.
	float far = length((mid - blow) / vec2(span.x * 0.66, span.y * 1.5)) * 0.92;
	crack = smoothstep(far - 0.10, far + 0.10, cracks * 1.25) * step(0.001, cracks);
	vec2 out_ = mid - blow;
	out_ = out_ / max(length(out_), 1.0) * vec2(1.0, 0.75);
	float drift = TIME * (0.5 + 0.5 * luck.x) + luck.y * 40.0;
	vec2 slip = out_ * (1.6 + 3.4 * luck.x) + (luck - 0.5) * vec2(3.0, 4.6) + vec2(sin(drift), cos(drift * 0.83)) * 0.55;
	float angle = ((luck.y - 0.5) * 0.62 + sin(drift * 0.7) * 0.035) * away;
	float c = cos(angle);
	float s = sin(angle);
	vec2 arm = (VERTEX - mid) * mix(1.0, 0.90, away);
	turned = vec2(c, s);
	VERTEX = mid + slip * away + vec2(arm.x * c - arm.y * s, arm.x * s + arm.y * c);
}

void fragment() {
	float edge = COLOR.a;
	float pixel = max(fwidth(edge), 0.001);
	float inner = (1.0 - edge) / pixel;
	float broken = 1.0 - home;
	float y = rest.y / span.y;
	// Amit a tükör mutat: ferde fénysávok. Törötten minden darab máshonnan veszi, összeállva egybefüggő.
	float apart = max(broken, crack * 0.16);
	vec2 look = rest + (luck - 0.5) * vec2(90.0, 30.0) * apart;
	float slant = look.x * (0.055 + 0.03 * (luck.x - 0.5) * apart) + look.y * (0.075 - 0.10 * (luck.y - 0.5) * apart) - TIME * 0.05 * home;
	float streak = 0.5 + 0.5 * sin(slant * 1.9 + 0.6);
	float sheen = smoothstep(0.62, 0.95, 0.5 + 0.5 * sin(slant * 0.95 + 2.2));
	vec3 faint = mix(vec3(0.27, 0.40, 0.52), vec3(0.62, 0.77, 0.87), clamp(0.18 + 0.50 * streak + 0.42 * (luck.x - 0.35), 0.0, 1.0));
	float body = 1.0 - pow(abs(y - 0.38) / 0.62, 1.7);
	vec3 full = mix(vec3(0.045, 0.130, 0.300), vec3(0.150, 0.390, 0.680), clamp(0.15 + 0.72 * body + 0.26 * (streak - 0.5), 0.0, 1.0));
	vec3 color = mix(faint, full, home);
	color += vec3(0.60, 0.74, 0.82) * sheen * mix(0.16, 0.14, home);
	// Az üveg vastagsága a törésnél: világos él a fény felőli oldalon, sötét a túloldalon.
	float lit = clamp(0.5 - (rest.y - UV.y) * 0.09 - (rest.x - UV.x) * 0.05, 0.0, 1.0);
	float rim = 1.0 - smoothstep(0.6, 1.9, inner);
	color = mix(color, mix(vec3(0.07, 0.14, 0.22), vec3(0.88, 0.96, 1.0), lit), rim * broken * 0.85);
	// Fehér fény a törésben: élesen fölvillan, amikor a darab elindul, és ahogy a helyére ül, elhalványul, aztán elalszik.
	// Ugyanígy ég, ahol egy repedés éppen beforr.
	float weld = (smoothstep(0.0, 0.07, mend) * (1.0 - smoothstep(0.35, 1.0, mend)) + 4.0 * crack * (1.0 - crack)) * heat;
	color += vec3(1.0, 1.0, 1.0) * weld * (1.35 * exp(-inner * 0.75) + 0.30 * exp(-inner * 0.16));
	color += vec3(0.20, 0.38, 0.52) * flare * home * (0.25 + 0.75 * body);
	// Összeállva ugyanaz a fényes bevonat, mint az életen.
	float fine_y = 0.5 * fwidth(rest.y) / span.y;
	float sheet = smoothstep(0.05, 0.15, y) * (1.0 - smoothstep(0.40 - fine_y, 0.40 + fine_y, y));
	float crest = exp(-pow((y - 0.155) / 0.034, 2.0)) * 0.50;
	float below = exp(-pow((y - 0.92) / 0.040, 2.0)) * 0.16;
	color += (vec3(0.52, 0.72, 0.92) * sheet * mix(0.34, 0.09, smoothstep(0.08, 0.40, y)) + vec3(0.86, 0.95, 1.0) * crest + vec3(0.40, 0.66, 0.95) * below) * home;
	// Repedés az ép tükrön: sötét vonal, mellette vékony fénylő éllel.
	float split = crack * home * (1.0 - clamp(weld, 0.0, 1.0));
	color = mix(color, vec3(0.70, 0.86, 1.0), (1.0 - smoothstep(0.8, 1.9, inner)) * lit * 0.55 * split);
	color = mix(color, vec3(0.010, 0.025, 0.060), (1.0 - smoothstep(0.25, 1.0, inner)) * 0.85 * split);
	// A széttörés pillanatában megcsillan az ütés helye.
	color += vec3(0.75, 0.88, 1.0) * exp(-length(rest - blow) / 16.0) * exp(-fall * 11.0) * step(0.0005, fall);
	float seal = smoothstep(0.0, 1.0, inner);
	COLOR = vec4(canvas_tone(color), max(mix(0.66 * seal, 1.0, home), weld * 0.9));
}
