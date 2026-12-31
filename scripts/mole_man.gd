class_name MoleMan
extends ShopFolk
## A vakondember: zömök kőműves sárga sisakban, láthatósági mellényben, a bontócsákányára támaszkodva.
## Magától lélegzik, súlypontot vált, nézelődik, megvakarja a sisakját, megkocogtatja a sziklát vagy a fejét csóválja;
## beszéd közben mondatonként más mozdulattal magyaráz. Csak látvány.
## Méret: képpont. A talpa a (0, 0, 0) pontban van; a jobb keze (a képen a bal) fogja a szerszámot.

enum Act { REST, SCRATCH, KNOCK, SHAKE }

const FUR := Color(0.27, 0.23, 0.26)
const GREY := Color(0.66, 0.63, 0.62)
const PINK := Color(0.9, 0.6, 0.57)
const CLAW := Color(0.93, 0.87, 0.75)
const HAT := Color(0.98, 0.76, 0.13)
const DENIM := Color(0.3, 0.4, 0.54)
const SHIRT := Color(0.8, 0.74, 0.62)
const VEST := Color(0.95, 0.45, 0.14)
const BAND := Color(0.88, 0.9, 0.86)
const STEEL := Color(0.36, 0.37, 0.42)
const EDGE := Color(0.82, 0.85, 0.89)
const ASH := Color(0.79, 0.6, 0.39)
const PENCIL := Color(0.76, 0.24, 0.2)
# A kovácsolt fej metszete: letört sarkú négyszög.
const OCTAGON: Array[Vector2] = [Vector2(1, 0.45), Vector2(0.62, 1), Vector2(-0.62, 1), Vector2(-1, 0.45), Vector2(-1, -0.45), Vector2(-0.62, -1), Vector2(0.62, -1), Vector2(1, -0.45)]

# Kicsit balra fordulva áll, arra, amerről az út jön.
const STANCE := -0.22
# A dereka: innen dől és fordul a felsőteste.
const WAIST := 24.0
const NECK := Vector3(0, 63, 3)
const SHOULDER := Vector3(20.5, 54, 1)
const UPPER := 16.0
const FORE := 15.0
# A csákány nyelének alja és hossza; a feje HEAD magasan van rajta.
const TOOL_AT := Vector3(-50, 0, 15)
const TOOL_TALL := 56.0
const HEAD := 50.5
# Ilyen magasan fogja, és a fogó keze csuklója ide esik a nyélhez képest.
const GRIP := 35.0
const WRIST := Vector3(8.5, -1.5, -3)
# A csuklójától a karma hegyéig.
const PAW := 19.0
# Meddig tart egy-egy mozdulat (másodperc).
const LASTS: Array[float] = [0.0, 2.9, 2.6, 2.2]
# Ennyi ideig mozog a szája egy új mondatnál.
const SAYS := 2.8

var _bust := Node3D.new()
var _tool := Node3D.new()
var _jaw := Node3D.new()
# Karonként (a képen bal, jobb): felkar, alkar, kéz.
var _arms: Array[Node3D] = []
var _fores: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _act := Act.REST
var _last := Act.REST
var _act_time := 0.0
var _pause := 2.5
var _said := -1
var _say_time := 0.0
# A szabad keze most hol van és merre áll (a figurához képest).
var _paw_at := Vector3(31, 30, 9)
var _paw_turn := Quaternion.IDENTITY
# A szikla felszínének egy pontja, amit megkocogtat.
var _knock_at := Vector3(60, 47, 20)
var _twist := 0.0
var _yaw := 0.0
var _pitch := 0.0
var _roll := 0.0


## Felépíti a figurát. A rock: milyen messze van tőle jobbra a szikla.
func stand(rock: float) -> void:
	_tall = 32.0
	_head_at = NECK
	rotation.y = STANCE
	_knock_at = Vector3(rock, 47, 20).rotated(Vector3.UP, -STANCE)
	_legs()
	_bust.position.y = WAIST
	add_child(_bust)
	_body()
	_build_head()
	for side: float in [-1.0, 1.0]:
		_arm(side)
	_tool.position = TOOL_AT
	add_child(_tool)
	_pickaxe()
	_paw_turn = _aim(Vector3(0.1, -1, 0.1), Vector3(-1, 0, 0.3))
	_pose(0.0)


## Elkezd egy mozdulatot (magától is teszi, amikor nem beszél).
func play(which: Act) -> void:
	_act = which
	_act_time = 0.0


func _process(delta: float) -> void:
	_time += delta
	heed = lerpf(heed, 1.0 if listening else 0.0, 1.0 - exp(-4.0 * delta))
	_blink -= delta
	if _blink < 0.0:
		_blink = randf_range(1.6, 4.6)
	_eyes.scale.y = clampf(absf(_blink - 0.08) / 0.08, 0.08, 1.0) if _blink < 0.16 else 1.0
	if phrase != _said:
		_said = phrase
		_say_time = 0.0
		_act = Act.REST
		_pause = 2.0
	_say_time += delta
	if _act != Act.REST:
		_act_time += delta
		if _act_time > LASTS[_act]:
			_act = Act.REST
			_pause = randf_range(2.4, 5.5)
	elif phrase < 0:
		_pause -= delta
		if _pause < 0.0:
			var next := (_last + randi_range(0, 1)) % 3 + 1
			_last = next as Act
			play(_last)
	_pose(delta)


# Egy pillanat testtartása.
func _pose(delta: float) -> void:
	var ease_ := 1.0 - exp(-7.0 * delta)
	var talk := phrase >= 0
	# Lassan az egyik lábáról a másikra helyezi a súlyát, közben lélegzik.
	var sway := sin(_time * 0.55) * 0.75 + sin(_time * 0.23 + 1.0) * 0.45
	var breath := sin(_time * 1.9)
	var side := wrapf(atan2(gaze.x, gaze.z) - STANCE, -PI, PI)
	var look := clampf(side, -0.95, 1.1)
	# Amíg senki sincs itt, hol a sziklát, hol az utat nézi.
	var bored := 0.5 * sin(_time * 0.37) + 0.35 * sin(_time * 0.9 + 2.0)
	var yaw := lerpf(bored, look, heed)
	var pitch := lerpf(0.03 + 0.05 * sin(_time * 0.6), 0.1, heed)
	var roll := 0.025 * sway
	var lean := 0.0
	var shrug := 0.0
	var at := Vector3(31, 30 + 0.4 * breath, 9)
	var turn := _aim(Vector3(0.1, -1, 0.1), Vector3(-1, 0, 0.3))
	if talk:
		# Az eleje mozgalmasabb, aztán megtartja a mozdulatot, amíg a mondat kint van.
		var live := exp(-0.55 * _say_time)
		var beat := sin(_say_time * 5.4) * live
		match phrase % 3:
			0:
				# A sziklára mutat, és ingatja a fejét.
				at = Vector3(40, 47 + 2.4 * beat, 15)
				turn = _aim(Vector3(1, 0.16 + 0.1 * beat, 0.12), Vector3(0.1, 0.35, 1))
				yaw += 0.2 * sin(_say_time * 6.6) * live
				lean = 0.03
			1:
				# Széttárja a karját, felhúzza a vállát.
				shrug = 2.4 * smoothstep(0.0, 0.35, _say_time) * (0.35 + 0.65 * live)
				at = Vector3(38, 43 + 2.0 * beat, 17)
				turn = _aim(Vector3(0.75, 0.3, 0.6), Vector3(-0.15, 1, 0.3))
				roll += 0.1 + 0.04 * beat
			2:
				# A levegőbe vág, mintha pecsétet ütne.
				at = Vector3(26, 41 - 5.0 * absf(beat), 25)
				turn = _aim(Vector3(0.05, 0.12 - 0.3 * absf(beat), 1), Vector3(-1, 0.25, 0))
				pitch += 0.09 * absf(beat)
				lean = 0.045
	elif _act == Act.SCRATCH:
		var hold := smoothstep(0.0, 0.5, _act_time) * (1.0 - smoothstep(2.3, 2.7, _act_time))
		if hold > 0.1:
			at = Vector3(39.5, 75 + 1.7 * sin(_act_time * 15.0), 4.0 + 2.2 * sin(_act_time * 15.0 + 0.8))
			turn = _aim(Vector3(-1, 0.42, 0.1), Vector3(-0.2, -1, 0.2))
		yaw = lerpf(yaw, 0.12, hold)
		pitch = lerpf(pitch, 0.1, hold)
		roll = lerpf(roll, -0.07, hold)
	elif _act == Act.KNOCK:
		var hold := smoothstep(0.0, 0.4, _act_time) * (1.0 - smoothstep(2.0, 2.4, _act_time))
		if hold > 0.05:
			# Háromszor koppint: lassan emel, gyorsan üt.
			var beat := fposmod(_act_time - 0.7, 0.42) / 0.42 if _act_time > 0.7 and _act_time < 1.96 else 0.5
			var off := 7.0 * sin(PI * pow(beat, 0.7))
			at = _knock_at - Vector3(PAW + 0.6 + off, 0, 0)
			turn = _aim(Vector3(1, -0.05 + off * 0.03, 0), Vector3(0, -1, 0.35))
		yaw = lerpf(yaw, 0.95, hold)
		pitch = lerpf(pitch, 0.02, hold)
	elif _act == Act.SHAKE:
		var hold := smoothstep(0.0, 0.3, _act_time) * (1.0 - smoothstep(1.7, 2.2, _act_time))
		yaw += 0.24 * sin(_act_time * 7.5) * hold
		pitch += 0.13 * hold
		shrug = -1.2 * hold
	_twist = lerpf(_twist, clampf(yaw * 0.3, -0.24, 0.3), ease_)
	_yaw = lerpf(_yaw, yaw, 1.0 - exp(-9.0 * delta))
	_pitch = lerpf(_pitch, pitch, ease_)
	_roll = lerpf(_roll, roll, ease_)
	_bust.position = Vector3(1.5 * sway, WAIST - 0.25 * absf(sway), 0)
	_bust.rotation = Vector3(lean, _twist, -0.02 * sway)
	_trunk.scale = Vector3(1.0 + 0.007 * breath, 1.0 + 0.006 * breath, 1.0 + 0.016 * breath)
	_head.position = NECK + Vector3(0, 0.5 * breath - WAIST - 0.4 * shrug, 0)
	_head.rotation = Vector3(_pitch, _yaw - _twist, _roll)
	# Beszéd közben jár a szája.
	var open := absf(sin(_say_time * 9.5)) * (0.6 + 0.4 * sin(_say_time * 4.1)) if talk and _say_time < SAYS else 0.0
	_jaw.rotation.x = 0.03 + 0.24 * open
	# A csákányt egy helyben tartja, csak alig billen vele.
	_tool.rotation = Vector3(0, 0.3, 0.02 * sway - 0.015)
	var hand := 1.0 - exp(-8.5 * delta) if delta > 0.0 else 1.0
	if _act == Act.KNOCK and _act_time > 0.65 or _act == Act.SCRATCH and _act_time > 0.75:
		# Az apró, gyors mozdulatokat pontosan követi.
		hand = maxf(hand, 0.5)
	_paw_at = _paw_at.lerp(at, hand)
	_paw_turn = _paw_turn.slerp(turn, hand)
	var into := _bust.transform.affine_inverse()
	var grip := _tool.transform * Transform3D(Basis(Vector3.UP, -0.3), Vector3(0, GRIP, 0))
	_reach(0, into * (grip * WRIST), into * grip, shrug)
	_reach(1, into * _paw_at, into * Transform3D(Basis(_paw_turn), _paw_at), shrug)


# A kéz állása: merre mutatnak az ujjai, és merre néz a tenyere.
static func _aim(fingers: Vector3, palm: Vector3) -> Quaternion:
	var y := -fingers.normalized()
	var z := (palm - y * palm.dot(y)).normalized()
	return Basis(y.cross(z), y, z).get_rotation_quaternion()


# Vállból és könyökből úgy hajlítja a kart, hogy a csuklója a wrist pontba érjen (a felsőtesthez képest).
func _reach(which: int, wrist: Vector3, hand: Transform3D, shrug: float) -> void:
	var side := -1.0 if which == 0 else 1.0
	var from := Vector3(SHOULDER.x * side, SHOULDER.y - WAIST + shrug, SHOULDER.z)
	var way := wrist - from
	var far := clampf(way.length(), 6.0, UPPER + FORE - 0.2)
	way = way.normalized()
	# A könyöke kifelé, hátra és lefelé hajlik.
	var hint := Vector3(side * 0.9, -0.55, -0.5)
	var bend := (hint - way * hint.dot(way)).normalized()
	var along := (UPPER * UPPER + far * far - FORE * FORE) / (2.0 * far)
	var elbow := from + way * along + bend * sqrt(maxf(0.0, UPPER * UPPER - along * along))
	var end := from + way * far
	_arms[which].transform = Transform3D(_bone(from - elbow), from)
	_fores[which].transform = Transform3D(_bone(elbow - end), elbow)
	hand.origin += end - wrist
	_hands[which].transform = hand


# Olyan elforgatás, aminek a függőleges tengelye ebbe az irányba néz.
static func _bone(up: Vector3) -> Basis:
	var y := up.normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))


# ---- A testrészei

# Kiteszi a hálót a sosem látszó hátulja nélkül; a turn: ennyire fordulhat el.
func _show(ink: SolidMesh, parent: Node3D, turn: float, inked := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = ink.front(turn) if turn < 1.0 else ink.mesh()
	node.material_override = _inked if inked else _plain
	parent.add_child(node)
	return node


# Gyűrűkből húzott, sima test a mélység mentén. A sorai: (z, y, fél szélesség, fél magasság, szín), hátulról előre.
func _loft(ink: SolidMesh, rows: Array, sides := 18) -> void:
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		for k in sides:
			var u := TAU * k / sides
			var v := TAU * (k + 1) / sides
			ink.quad(Vector3(cos(u) * a[2], a[1] + sin(u) * a[3], a[0]), Vector3(cos(v) * a[2], a[1] + sin(v) * a[3], a[0]),
				Vector3(cos(v) * b[2], b[1] + sin(v) * b[3], b[0]), Vector3(cos(u) * b[2], b[1] + sin(u) * b[3], b[0]), a[4], a[4], b[4], b[4])
	ink.done()


# Bakancs és rövid, vastag nadrágszár.
func _legs() -> void:
	var ink := SolidMesh.new()
	ink.smooth = true
	var boot := Color(0.4, 0.27, 0.2)
	for side: float in [-1.0, 1.0]:
		var x := side * 12.5
		ink.place = Transform3D(Basis.IDENTITY, Vector3(x, 0, 0))
		_loft(ink, [[-9.0, 5.0, 0.0, 0.0, boot], [-8.4, 5.4, 5.4, 4.6, boot], [-2.0, 6.6, 7.4, 6.4, boot], [5.0, 5.4, 7.8, 5.0, boot.lightened(0.04)], [12.0, 4.4, 7.4, 4.2, boot.lightened(0.07)], [16.0, 3.8, 5.0, 3.2, boot.lightened(0.07)], [17.2, 3.4, 0.0, 0.0, boot]], 14)
		ink.place = Transform3D.IDENTITY
		# Talp.
		_turned(ink, Vector3(x, 0, 4.0), [[0.0, 0.0, boot.darkened(0.55)], [0.05, 8.0, boot.darkened(0.55)], [2.6, 8.2, boot.darkened(0.5)], [2.8, 6.0, boot.darkened(0.5)]], 1.62, 14)
		_rod(ink, [Vector3(x, 8, -1.5), Vector3(x, 10.5, -1.5), Vector3(x, 11.5, -1.5), Vector3(x * 0.96, 18, -0.5), Vector3(x * 0.8, 28, 0)], [8.6, 9.6, 9.4, 11.0, 12.0], DENIM.darkened(0.3), DENIM.darkened(0.08), 14)
	_show(ink, self, 0.1)


func _body() -> void:
	var ink := SolidMesh.new()
	ink.smooth = true
	ink.place = Transform3D(Basis.IDENTITY, Vector3(0, -WAIST, 0))
	var deep := 0.92
	_turned(ink, Vector3.ZERO, [[17.0, 12.0, DENIM.darkened(0.3)], [19.0, 21.0, DENIM.darkened(0.22)], [25.0, 26.0, DENIM.darkened(0.08)], [32.0, 27.6, DENIM], [38.0, 27.4, DENIM.lightened(0.03)]], deep, 20)
	_turned(ink, Vector3.ZERO, [[37.0, 26.6, SHIRT.darkened(0.16)], [46.0, 26.0, SHIRT.darkened(0.05)], [54.0, 22.8, SHIRT], [60.0, 17.5, SHIRT.lightened(0.05)], [64.0, 10.0, SHIRT]], deep, 20)
	# Kantáros nadrág mellrésze, zsebbel és pántokkal.
	_apron(ink, [[36.0, 27.3, 0.8], [45.0, 26.3, 0.66], [54.0, 23.0, 0.6]], deep, DENIM.lightened(0.04), 1.0)
	_apron(ink, [[43.6, 26.4, 0.3], [44.4, 26.6, 0.32], [51.0, 24.4, 0.34], [51.6, 24.0, 0.33]], deep, DENIM.lightened(0.14), 1.7)
	for side: float in [-1.0, 1.0]:
		_rod(ink, [Vector3(side * 11.6, 51.5, 20.8), Vector3(side * 11.8, 57, 17.4), Vector3(side * 11, 61.5, 9), Vector3(side * 9, 63, 0)], [1.8, 1.8, 1.8, 1.8], DENIM.darkened(0.06), DENIM.darkened(0.06), 6)
		ink.ball(Vector3(side * 11.6, 51.8, 22.4), Vector3(3.8, 3.8, 1.8), Color(0.88, 0.74, 0.4), 8, 5)
	_vest(ink, deep)
	# Szerszámöv: csat, zseb a colstokkal, tokban egy kis kalapács.
	var hide_ := LEATHER.lightened(0.04)
	_turned(ink, Vector3.ZERO, [[30.6, 27.2, hide_.darkened(0.3)], [31.0, 29.4, hide_.darkened(0.2)], [36.0, 29.4, hide_.darkened(0.1)], [36.4, 27.2, hide_.darkened(0.2)]], deep, 20)
	ink.smooth = false
	ink.box(Vector3(0, 30.2, 27.4), Vector3(8.4, 6.8, 1.8), Color(0.86, 0.72, 0.4), Color(0.7, 0.55, 0.28))
	ink.box(Vector3(0, 31.7, 28.0), Vector3(5.0, 3.8, 1.8), hide_.darkened(0.3), hide_.darkened(0.3))
	var pouch := Basis(Vector3.UP, 0.62)
	ink.box(Vector3(15.8, 20.5, 23.0), Vector3(12.4, 12.6, 5.0), hide_.lightened(0.1), hide_.darkened(0.08), pouch)
	ink.box(Vector3(16.1, 29.0, 23.4), Vector3(13.2, 4.6, 5.6), hide_, hide_.darkened(0.08), pouch)
	ink.box(Vector3(14.4, 30.0, 24.2), Vector3(3.0, 8.6, 2.0), Color(0.94, 0.8, 0.42), Color(0.86, 0.7, 0.32), pouch)
	ink.box(Vector3(18.0, 30.0, 21.8), Vector3(1.8, 7.2, 1.8), PENCIL, PENCIL, pouch)
	ink.place = Transform3D.IDENTITY
	_trunk = _show(ink, _bust, 0.5)


# Elöl nyitott láthatósági mellény fényvisszaverő csíkokkal.
func _vest(ink: SolidMesh, deep: float) -> void:
	var rows: Array = [[38.4, 27.0, VEST.darkened(0.14)], [41.4, 27.7, VEST.darkened(0.04)], [41.5, 28.0, BAND], [46.0, 27.6, BAND], [46.1, 27.3, VEST], [52.0, 25.0, VEST.lightened(0.03)], [57.0, 21.6, VEST.lightened(0.05)], [61.0, 16.8, VEST.lightened(0.05)]]
	const COLUMNS := 18
	var before := ink.place
	ink.place = before * Transform3D(Basis.from_scale(Vector3(1, 1, deep)), Vector3.ZERO)
	for i in rows.size() - 1:
		var low: Array = rows[i]
		var high: Array = rows[i + 1]
		for k in COLUMNS:
			var corners: Array[Vector3] = []
			for part: Array in [[low, k], [low, k + 1], [high, k + 1], [high, k]]:
				var row: Array = part[0]
				# Fölfelé kicsit szélesebb a nyílása: V alakú kivágás.
				var open := lerpf(0.72, 0.86, (float(row[0]) - 38.0) / 26.0)
				var a := lerpf(open, TAU - open, float(part[1]) / COLUMNS)
				corners.append(Vector3(sin(a) * (row[1] + 1.2), row[0], cos(a) * (row[1] + 1.2)))
			# A szegélye és a két függőleges csík.
			var edge := k == 0 or k == COLUMNS - 1
			var stripe := (k == 1 or k == COLUMNS - 2) and i > 3
			var ca: Color = BAND if stripe else (low[2] as Color).darkened(0.16) if edge else low[2]
			var cb: Color = BAND if stripe else (high[2] as Color).darkened(0.16) if edge else high[2]
			ink.quad(corners[0], corners[1], corners[2], corners[3], ca, ca, cb, cb)
	ink.place = before
	ink.done()


func _build_head() -> void:
	_bust.add_child(_head)
	var ink := SolidMesh.new()
	ink.smooth = true
	var soft := FUR.lightened(0.05)
	var muzzle := FUR.lerp(Color(0.56, 0.46, 0.44), 0.45)
	# A fejéből töretlen vonallal nyúlik ki az ormánya.
	_loft(ink, [[-16.0, 7.0, 0.0, 0.0, FUR], [-13.5, 7.0, 10.0, 9.5, FUR], [-7.0, 6.6, 16.2, 14.8, FUR], [1.0, 5.8, 18.8, 16.6, FUR], [8.0, 5.0, 17.6, 15.2, soft], [13.0, 4.2, 14.6, 12.8, soft],
		[18.0, 3.4, 11.2, 9.8, soft.lerp(muzzle, 0.3)], [23.0, 2.8, 8.4, 7.4, muzzle], [28.0, 2.6, 6.5, 5.7, muzzle], [32.0, 2.8, 5.4, 4.6, muzzle.lerp(PINK, 0.35)], [34.6, 3.0, 4.2, 3.7, PINK], [35.8, 3.0, 0.0, 0.0, PINK]], 20)
	# Pofaszőr: kétoldalt kiálló pamacsok, hogy a körvonala ne legyen sima gömb.
	for side: float in [-1.0, 1.0]:
		for k in 4:
			var at := Vector3(side * (17.0 - k * 0.8), 2.0 - k * 3.0, 3.0 - k * 0.6)
			_rod(ink, [at - Vector3(side * 4, 0, 0), at + Vector3(side * 1.6, -2.6, 1.2), at + Vector3(side * 3.0, -6.6, 1.0)], [3.4, 2.6, 0.2], FUR, soft, 6)
	_show(ink, _head, 0.95)
	var marks := SolidMesh.new()
	marks.smooth = true
	marks.ball(Vector3(0, 3.6, 35.4), Vector3(9.6, 7.4, 6.4), PINK, 14, 9)
	for side: float in [-1.0, 1.0]:
		marks.ball(Vector3(side * 2.0, 3.0, 38.0), Vector3(1.8, 1.5, 1.2), Color(0.42, 0.2, 0.22), 8, 5)
		marks.ball(Vector3(side * 1.6, 5.6, 37.4), Vector3(2.2, 1.2, 1.2), Color(1.0, 0.82, 0.78), 6, 4)
		# Világosabb bőr a pici szeme körül, fölötte őszes, bozontos szemöldök.
		marks.ball(Vector3(side * 9.8, 8.9, 13.7), Vector3(7.8, 7.8, 5.8), muzzle.lightened(0.16), 12, 8)
		_rod(marks, [Vector3(side * 5.4, 13.0, 17.4), Vector3(side * 9.2, 14.4, 16.4), Vector3(side * 13.4, 12.8, 12.6), Vector3(side * 15.4, 10.4, 10.2)], [1.0, 2.1, 1.7, 0.3], GREY, GREY.lightened(0.08), 7)
		# Lekonyuló ősz bajusz az orra alatt.
		_rod(marks, [Vector3(side * 0.4, -1.6, 32.4), Vector3(side * 3.8, -2.8, 31.0), Vector3(side * 7.6, -6.2, 27.4), Vector3(side * 9.4, -10.4, 24.4)], [1.8, 2.9, 2.3, 0.3], GREY.lightened(0.1), GREY, 9)
		for k in 3:
			var root := Vector3(side * 5.0, 1.6 - k * 1.4, 30.0)
			_rod(marks, [root, root + Vector3(side * 8, 1.6 - k * 1.8, 1.4), root + Vector3(side * 14, 0.2 - k * 3.0, 0.4)], [0.32, 0.26, 0.1], GREY.lightened(0.2), GREY.lightened(0.2), 3)
	_show(marks, _head, 0.95, false)
	_jaw.position = Vector3(0, -2.4, 14)
	_head.add_child(_jaw)
	var jaw := SolidMesh.new()
	jaw.smooth = true
	jaw.ball(Vector3(0, -1.6, 6.4), Vector3(10.5, 6.0, 19), muzzle, 12, 8)
	jaw.ball(Vector3(0, 0.0, 7.4), Vector3(8.4, 3.6, 15.4), Color(0.42, 0.17, 0.19), 10, 6)
	_show(jaw, _jaw, 0.95, false)
	var eyes := SolidMesh.new()
	eyes.smooth = true
	for side: float in [-1.0, 1.0]:
		eyes.ball(Vector3(side * 10.4, 0, 15.9), Vector3(4.2, 4.8, 3.6), EYE, 12, 8)
		eyes.ball(Vector3(side * 10.4 + 0.5, 1.2, 17.3), Vector3(1.5, 1.6, 1.0), Color(1, 1, 1, 0), 7, 5)
	_eyes = _show(eyes, _head, 0.95, false)
	_eyes.position.y = 8.7
	_helmet()


# Építkezési sisak: kupola három merevítő bordával, körben perem, elöl hosszabb ellenző.
func _helmet() -> void:
	var ink := SolidMesh.new()
	ink.smooth = true
	ink.place = Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0, 13.6, -1.0))
	const SIDES := 24
	const LONG := 1.12
	var dome := func(up: float) -> Vector2: return Vector2(19.6 * pow(cos(up), 0.72), 16.4 * sin(up))
	var rows: Array = []
	for i in 7:
		var p: Vector2 = dome.call(PI * 0.5 * i / 6.0)
		rows.append([p.y, maxf(0.0, p.x), HAT.darkened(0.1 * (1.0 - i / 6.0))])
	_turned(ink, Vector3.ZERO, rows, LONG, SIDES)
	# Bordák elölről hátrafelé, a kupola felszínén; körvonal nélkül.
	var ribs := SolidMesh.new()
	ribs.smooth = true
	ribs.place = ink.place
	for x: float in [-6.4, 0.0, 6.4]:
		var line: Array = []
		var radii: Array = []
		# Itt fut át a borda a kupola tetején.
		var crest := acos(pow(absf(x) / 19.6, 1.0 / 0.72))
		for k in 11:
			var u := k / 5.0 - 1.0
			var up := lerpf(crest, 0.32, pow(absf(u), 1.3))
			var p: Vector2 = dome.call(up)
			line.append(Vector3(x, p.y, -signf(u) * sqrt(maxf(0.0, p.x * p.x - x * x)) * LONG))
			radii.append((1.7 if x == 0.0 else 1.35) * (0.5 if k == 0 or k == 10 else 1.0))
		_rod(ribs, line, radii, HAT.lightened(0.16), HAT.lightened(0.1), 6)
	_show(ribs, _head, 0.95, false)
	var before: Array[Vector3] = []
	for k in SIDES + 1:
		var a := TAU * k / SIDES
		var out := 2.2 + 8.2 * pow(maxf(0.0, cos(a)), 2.2)
		var way := Vector3(sin(a), 0, cos(a))
		var foot := Vector3(way.x * 19.4, 0.7, way.z * 19.4 * LONG)
		var tip := foot + way * out - Vector3(0, 0.5 + out * 0.16, 0)
		var row: Array[Vector3] = [foot, tip, tip - Vector3(0, 1.5, 0), foot - Vector3(0, 1.9, 0) - way * 1.5]
		if k > 0:
			for n in 3:
				var tone := HAT.lightened(0.05) if n == 0 else HAT.darkened(0.1 if n == 1 else 0.38)
				ink.quad(before[n + 1], row[n + 1], row[n], before[n], tone, tone, tone, tone)
		before = row
	ink.done()
	_show(ink, _head, 0.95)


# Egy kar: feltűrt ingujj, szőrös alkar, lapátmancs öt erős karommal. A side = -1 a csákányt fogja.
func _arm(side: float) -> void:
	var upper := Node3D.new()
	_bust.add_child(upper)
	_arms.append(upper)
	var ink := SolidMesh.new()
	ink.smooth = true
	ink.ball(Vector3(side * 1.4, -0.6, 0), Vector3(14, 14.5, 14), SHIRT.lightened(0.03), 12, 8)
	_rod(ink, [Vector3(0, 0, 0), Vector3(0, -9, 0), Vector3(0, -14, 0)], [7.0, 6.7, 6.5], SHIRT, SHIRT.darkened(0.05), 11)
	_rod(ink, [Vector3(0, -12.4, 0), Vector3(0, -13, 0), Vector3(0, -16.2, 0), Vector3(0, -16.8, 0)], [6.8, 7.7, 7.6, 6.2], SHIRT.darkened(0.1), SHIRT.darkened(0.04), 11)
	_show(ink, upper, 9.0)
	var fore := Node3D.new()
	_bust.add_child(fore)
	_fores.append(fore)
	ink = SolidMesh.new()
	ink.smooth = true
	ink.ball(Vector3.ZERO, Vector3(11, 11, 11), FUR, 10, 7)
	_rod(ink, [Vector3.ZERO, Vector3(0, -7, 0), Vector3(0, -FORE - 1.0, 0)], [5.6, 6.2, 4.8], FUR, FUR.lightened(0.06), 11)
	_show(ink, fore, 9.0)
	var hand := Node3D.new()
	_bust.add_child(hand)
	_hands.append(hand)
	ink = SolidMesh.new()
	ink.smooth = true
	# A vékony karmokat a körvonal elnyelné, ezért külön hálóba kerülnek.
	var claws := SolidMesh.new()
	claws.smooth = true
	if side < 0.0:
		# Marokra fog: a tenyere a nyél mellett, az ujjai elölről körbeérik. A nyél a saját függőleges tengelye.
		ink.ball(Vector3(6.2, 0, -1.2), Vector3(8.4, 16.5, 12.5), PINK, 12, 8)
		for k in 5:
			var y := 6.4 - k * 3.2
			_rod(ink, [Vector3(6.0, y, 3.6), Vector3(2.2, y, 5.3), Vector3(-2.4, y, 4.8), Vector3(-4.6, y, 1.9)], [1.9, 1.9, 1.8, 1.5], PINK, PINK.lightened(0.06), 7)
			_rod(claws, [Vector3(-4.5, y, 2.3), Vector3(-5.0, y - 0.2, -0.8), Vector3(-3.8, y - 0.4, -4.6)], [1.5, 1.2, 0.2], CLAW.darkened(0.1), CLAW, 6)
	else:
		ink.ball(Vector3(0, -5.6, 0), Vector3(16.5, 14.5, 6.6), PINK, 14, 9)
		for k in 5:
			var a := (k - 2) * 0.36
			var way := Vector3(sin(a), -cos(a), 0)
			var root := Vector3(0, -4.6, 0) + way * Vector3(7.0, 5.4, 0).length() * 0.62
			_rod(ink, [root, root + way * 3.8], [2.2, 1.9], PINK, PINK.lightened(0.05), 7)
			_rod(claws, [root + way * 3.0, root + way * 6.0 + Vector3(0, 0, 0.4), root + way * 9.0 + Vector3(0, 0, 1.6)], [1.7, 1.3, 0.2], CLAW.darkened(0.1), CLAW, 6)
	_show(ink, hand, 9.0)
	_show(claws, hand, 9.0, false)


# Bontócsákány: kovácsolt fej, egyik vége négyélű, kicsit lefelé hajló hegy, a másik a nyéllel egy síkban álló balta.
# A nyele fölül vastagodik, a fej fölülről csúszik rá és erre szorul rá.
func _pickaxe() -> void:
	var ink := SolidMesh.new()
	ink.smooth = true
	_rod(ink, [Vector3(0, 0, 0), Vector3(0, 1.2, 0), Vector3(0, 5, 0), Vector3(0, 18, 0), Vector3(0, 38, 0), Vector3(0, 48, 0), Vector3(0, TOOL_TALL, 0)], [2.0, 2.6, 2.3, 1.9, 2.0, 2.4, 3.0], ASH.darkened(0.16), ASH, 10)
	ink.smooth = false
	_rod(ink, [Vector3(0, TOOL_TALL - 0.1, 0), Vector3(0, TOOL_TALL + 0.3, 0)], [2.9, 2.6], ASH.lightened(0.2), ASH.lightened(0.24), 10)
	# A feje: metszetek a hossza mentén (x, közepe, fél magasság, fél vastagság, szín).
	var dark := STEEL.darkened(0.1)
	var rows: Array = [
		[-20.5, -3.9, 0.15, 0.15, EDGE], [-17.0, -2.4, 1.1, 1.0, EDGE.darkened(0.1)], [-12.0, -0.9, 1.9, 1.6, STEEL.lightened(0.1)], [-6.5, 0.0, 2.7, 2.2, STEEL], [-4.4, 0.0, 4.4, 4.2, dark],
		[4.4, 0.0, 4.4, 4.2, dark], [6.5, -0.1, 3.0, 2.0, STEEL], [9.5, -0.5, 3.7, 1.5, STEEL], [12.6, -1.0, 5.4, 1.0, STEEL.lightened(0.12)], [13.0, -1.0, 5.6, 0.9, EDGE.darkened(0.06)], [15.8, -1.3, 6.9, 0.1, EDGE.lightened(0.1)],
	]
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		for k in 8:
			var p: Array[Vector3] = []
			for part: Array in [[a, k], [a, k + 1], [b, k + 1], [b, k]]:
				var row: Array = part[0]
				var spot := OCTAGON[int(part[1]) % 8]
				p.append(Vector3(row[0], HEAD + float(row[1]) + spot.x * float(row[2]), spot.y * float(row[3])))
			ink.quad(p[0], p[1], p[2], p[3], a[4], a[4], b[4], b[4])
	ink.done()
	_show(ink, _tool, 9.0)
