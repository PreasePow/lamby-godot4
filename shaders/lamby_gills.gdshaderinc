// A búvármaszk kopoltyúja: a két oldalán, a fedők alól kilógó puha, vörös lemezkék. A hálójukat a tools/kellekek.gd készíti.
// COLOR.r: hol tart a lemezke hosszában (0 a tövénél, 1 a hegyén), COLOR.g: hol áll a sorban, COLOR.b: melyik sor (0..2 / 2).
// UV és UV2.x: a lemezke töve a maszkhoz képest.
// Mennyire bomlott ki (0 a fedő alatt, 1 kint), és a hullámzásuk ideje.
uniform float gill_open = 1.0;
uniform float gill_time = 0.0;

void flutter_gills(inout vec3 point, vec4 kind, vec3 root) {
	// Elölről hátrafelé, soronként bújnak elő.
	float out_ = smoothstep(0.0, 1.0, clamp(gill_open * 1.8 - 0.4 * kind.b * 2.0, 0.0, 1.0));
	vec3 arm = (point - root) * mix(0.15, 1.0, out_);
	float tip = kind.r * kind.r;
	// Lélegzéskor elemelkednek a maszktól, közben a víz végigfodrozza a sort.
	float ripple = sin(gill_time * 5.5 - kind.g * 5.0 - kind.b * 3.0);
	arm += normalize(root) * tip * (1.25 * gill_breath + 0.32 * ripple) * out_;
	arm.y += tip * 0.3 * sin(gill_time * 3.1 - kind.g * 4.0) * out_;
	point = root + arm;
}
