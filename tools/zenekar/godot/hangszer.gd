# Hangszerek. A fúvósok a szájnál kezdődnek (origó = fúvóka), +z előre, +y fel, +x a zenész bal keze felé.
const H:=preload("res://h.gd"); const E:=preload("res://ember.gd")
static func rez()->Material: return E.an(Color(.93,.66,.27),.20,1.0)
static func ezust()->Material: return E.an(Color(.86,.87,.90),.20,1.0)
static func fekete()->Material: return E.an(Color(.025,.022,.022),.28)
static func t(p,m,a,x:=Transform3D.IDENTITY): return E.tesz(p,m,a,x)
static func V(a,b,c)->Vector3: return Vector3(a,b,c)
static func trombita()->Dictionary:
	var n:=Node3D.new(); var r=rez(); var s=ezust()
	t(n,H.csop([V(0,0,-.004),V(0,0,.004),V(0,0,.012),V(0,0,.025),V(0,0,.085)],[.0125,.0137,.0120,.0062,.0050],18),s)
	t(n,H.cso([[V(0,0,.07),.0054],[V(0,0,.36),.0058],[V(0,0,.395),.0060],[V(0,-.012,.420),.0061],[V(0,-.036,.430),.0062],[V(0,-.060,.420),.0061],[V(0,-.072,.395),.0060],[V(0,-.072,.262),.0060]],8,14),r)
	t(n,H.cso([[V(.004,-.072,.205),.0062],[V(.010,-.072,.115),.0063],[V(.016,-.066,.088),.0064],[V(.020,-.040,.070),.0066],[V(.022,-.012,.086),.0068],[V(.022,-.002,.115),.0070],[V(.022,0,.30),.0085],[V(.022,0,.39),.0125],[V(.022,0,.445),.0215],[V(.022,0,.475),.036],[V(.022,0,.492),.056],[V(.022,0,.498),.0625]],9,30,false),r)
	t(n,H.cso([[V(.022,0,.496),.0615],[V(.022,0,.474),.033],[V(.022,0,.43),.017],[V(.022,0,.38),.010]],6,30,false,true),E.an(Color(.75,.50,.18),.32,1.0)); var to:=TorusMesh.new(); to.inner_radius=.0600; to.outer_radius=.0642; t(n,to,r,E.hely(.022,0,.497,PI/2))
	var g:=[]
	for i in 3:
		var z:=.206+i*.0265; t(n,H.forg([Vector2(0,-.098),Vector2(.0095,-.098),Vector2(.0098,-.088),Vector2(.0118,-.086),Vector2(.0118,.026),Vector2(.0098,.030),Vector2(.004,.032)],18),r,E.hely(.011,0,z)); var b:=Node3D.new(); n.add_child(b); b.position=V(.011,.046,z); t(b,H.forg([Vector2(0,-.016),Vector2(.0032,-.016),Vector2(.0032,-.002),Vector2(.0098,-.002),Vector2(.0102,.0015),Vector2(0,.003)],16),s); g.append(b)
	t(n,H.cso([[V(.011,-.020,.255),.0052],[V(.011,-.020,.315),.0052],[V(.011,-.030,.328),.0052],[V(.011,-.042,.315),.0052],[V(.011,-.042,.255),.0052]],5,12),r); t(n,H.cso([[V(-.001,.004,.262),.0018],[V(-.012,.022,.262),.0018],[V(-.012,.030,.274),.0018],[V(-.004,.018,.284),.0018]],5,8),s)
	var d:=Node3D.new(); n.add_child(d); t(d,H.forg([Vector2(.012,-.055),Vector2(.030,-.020),Vector2(.041,.012),Vector2(.042,.030),Vector2(.034,.044),Vector2(.016,.050),Vector2(.014,.046)],28),E.an(Color(.80,.81,.84),.26,1.0),E.hely(.022,0,.485,PI/2)); d.name="dampfer"
	return {"n":n,"gomb":g,"d":d}
static func puzon()->Dictionary:
	var n:=Node3D.new(); var r=rez(); var s=ezust(); var y2:=-.088
	t(n,H.csop([V(0,0,-.005),V(0,0,.005),V(0,0,.018),V(0,0,.035),V(0,0,.10)],[.0175,.019,.016,.0078,.0066],18),s)
	t(n,H.csop([V(0,0,.09),V(0,0,.74)],[.0070,.0070],14),s); t(n,H.csop([V(0,y2,.075),V(0,y2,.74)],[.0070,.0070],14),s); t(n,H.csop([V(0,0,.095),V(0,y2,.095)],[.0050,.0050],10),r); t(n,H.csop([V(0,0,.085),V(0,0,.135)],[.0100,.0095],14),r); t(n,H.csop([V(0,y2,.070),V(0,y2,.135)],[.0105,.0095],14),r)
	var k:=Node3D.new(); n.add_child(k)                 # a tolóka
	t(k,H.cso([[V(0,0,.150),.0083],[V(0,0,.70),.0083],[V(0,-.004,.738),.0083],[V(0,-.022,.762),.0083],[V(0,y2/2,.770),.0083],[V(0,y2+.022,.762),.0083],[V(0,y2+.004,.738),.0083],[V(0,y2,.70),.0083],[V(0,y2,.150),.0083]],7,14),r)
	t(k,H.csop([V(0,0,.158),V(0,y2,.158)],[.0048,.0048],10),s); for y in [0.0,y2]: t(k,H.csop([V(0,y,.146),V(0,y,.186)],[.0100,.0100],14),s)
	t(n,H.cso([[V(0,y2,.08),.0085],[V(.004,y2,.03),.0088],[V(.020,y2+.004,-.02),.0090],[V(.052,-.072,-.09),.0092],[V(.080,-.055,-.20),.0095],[V(.092,-.045,-.38),.0100],[V(.100,-.036,-.440),.0102],[V(.112,0,-.466),.0105],[V(.124,.040,-.440),.0110],[V(.128,.050,-.38),.0115],[V(.128,.050,-.10),.0140],[V(.128,.048,.12),.0195],[V(.128,.044,.24),.0290],[V(.128,.041,.31),.0440],[V(.128,.039,.352),.0660],[V(.128,.037,.376),.0930],[V(.128,.036,.384),.1080]],9,34,false),r)
	t(n,H.cso([[V(.128,.036,.382),.1065],[V(.128,.039,.350),.063],[V(.128,.043,.29),.036],[V(.128,.046,.20),.022]],6,34,false,true),E.an(Color(.75,.50,.18),.32,1.0)); var to:=TorusMesh.new(); to.inner_radius=.1055; to.outer_radius=.1100; to.rings=48; t(n,to,r,E.hely(.128,.036,.383,PI/2+.02))
	t(n,H.csop([V(.030,-.080,-.04),V(.127,.050,-.04)],[.0045,.0045],8),s); t(n,H.cso([[V(.060,-.070,-.10),.0085],[V(.070,-.105,-.16),.0085],[V(.078,-.120,-.26),.0085],[V(.085,-.110,-.33),.0085],[V(.088,-.075,-.30),.0085],[V(.080,-.060,-.18),.0085]],6,12),r)
	return {"n":n,"k":k}
static func klap(n:Node3D,p:Vector3,f:Vector3,r:float,a)->void: t(n,H.forg([Vector2(0,0),Vector2(r,0),Vector2(r,.0035),Vector2(r*.8,.0055),Vector2(0,.006)],18),a,Transform3D(Basis(E.bz(f,V(0,1,.01)).x,f.normalized(),E.bz(f,V(0,1,.01)).x.cross(f.normalized())),p))
static func szax()->Dictionary:                              # helyben a felsőtest terében, a szájtól számítva
	var n:=Node3D.new(); var r=rez(); var s=ezust(); var bt:=[[V(-.022,-.085,.165),.0125],[V(-.040,-.25,.150),.0165],[V(-.062,-.45,.130),.0225],[V(-.084,-.66,.112),.0300]]
	t(n,H.cso([[V(0,0,-.012),.0045],[V(0,-.002,.004),.0085],[V(-.001,-.008,.030),.0118],[V(-.002,-.014,.062),.0120]],5,18),fekete()); t(n,H.csop([V(-.0005,-.006,.020),V(-.0008,-.009,.044)],[.0128,.0130],18),s)
	t(n,H.cso([[V(-.002,-.013,.055),.0090],[V(-.004,-.014,.095),.0095],[V(-.010,-.024,.140),.0105],[V(-.017,-.050,.163),.0115],[V(-.022,-.088,.165),.0125]],7,18),r); t(n,H.csop([V(-.0215,-.080,.165),V(-.024,-.105,.1625)],[.0160,.0160],18),s)
	t(n,H.cso(bt+[[V(-.090,-.735,.112),.0330],[V(-.092,-.775,.132),.0350],[V(-.092,-.792,.172),.0370],[V(-.090,-.775,.212),.0390],[V(-.088,-.735,.234),.0410],[V(-.084,-.62,.246),.0470],[V(-.078,-.48,.262),.0560],[V(-.072,-.385,.282),.0660],[V(-.069,-.335,.298),.0790],[V(-.067,-.312,.308),.0920]],7,34,false),r)
	t(n,H.cso([[V(-.0672,-.314,.307),.0900],[V(-.070,-.345,.294),.073],[V(-.075,-.42,.273),.058],[V(-.080,-.52,.257),.050]],6,34,false,true),E.an(Color(.72,.47,.16),.34,1.0))
	var f:=V(.30,.06,.95).normalized(); var P:=func(q:float)->Vector3: var a:Vector3=bt[0][0]; var b:Vector3=bt[3][0]; return a.lerp(b,q)+V(0,0,0)
	var gy:=[]
	for q in [.19,.275,.355,.60,.68,.76]: var c:Vector3=P.call(q)+f*(.0155+.012*q); klap(n,c-f*.006,f,.0125,r); t(n,H.gomb(.0068,12),E.an(Color(.93,.91,.86),.2),Transform3D(Basis.IDENTITY.scaled(V(1,1,1)),c+f*.0005)); gy.append(c+f*.004)
	for q in [.235,.43,.50,.555,.84,.92]: klap(n,P.call(q)+f.rotated(V(0,1,0),.55)*(.012+.019*q),f.rotated(V(0,1,0),.55),.011+.011*q,r)
	for z in [-.30,.42]: t(n,H.csop([P.call(.14)+f.rotated(V(0,1,0),z)*.026,P.call(.93)+f.rotated(V(0,1,0),z)*.040],[.0022,.0022],8),r)
	for q in [V(-.050,-.66,.300),V(-.055,-.55,.312)]: klap(n,q,V(.25,0,1),.026,r)
	for q in [.12,.45,.88]: t(n,H.csop([P.call(q)+f*.010,P.call(q)+f*.034],[.0025,.0025],8),r)
	return {"n":n,"gy":gy,"f":f,"dir":((bt[3][0] as Vector3)-(bt[0][0] as Vector3)).normalized()}
static func klari()->Dictionary:
	var n:=Node3D.new(); var b=fekete(); var s=ezust(); var d:=V(0,-.80,.60).normalized(); var f:=V(0,.60,.80).normalized()
	var P:=func(q:float)->Vector3: return d*q
	t(n,H.csop([d*-.010,d*.004,d*.030,d*.085],[.0035,.0070,.0105,.0115],16),b); t(n,H.csop([d*.022,d*.050],[.0120,.0122],16),s); t(n,H.csop([d*.085,d*.105,d*.150],[.0145,.0150,.0140],18),b); t(n,H.csop([d*.150,d*.59],[.0128,.0132],18),b); t(n,H.cso([[d*.59,.0135],[d*.62,.0170],[d*.655,.0250],[d*.685,.0360],[d*.692,.0385]],6,28,false),b); t(n,H.cso([[d*.691,.037],[d*.66,.0235],[d*.62,.0135]],5,28,false,true),b)
	for q in [.087,.150,.322,.342,.590,.690]: t(n,H.csop([d*(q-.004),d*(q+.004)],[.0152 if q<.6 else .0390,.0152 if q<.6 else .0392],20,false),s)
	var gy:=[]
	for q in [.200,.236,.272,.388,.423,.458]: var c:Vector3=d*q+f*.0135; var to:=TorusMesh.new(); to.inner_radius=.0058; to.outer_radius=.0085; to.rings=20; to.ring_segments=8; t(n,to,s,Transform3D(E.bz(V(1,0,0),f)*Basis.IDENTITY,c)); gy.append(c+f*.002)
	for z in [-.75,.75]:
		t(n,H.csop([d*.18+f.rotated(d,z)*.0170,d*.345+f.rotated(d,z)*.0170],[.0018,.0018],8),s); t(n,H.csop([d*.37+f.rotated(d,z)*.0170,d*.575+f.rotated(d,z)*.0170],[.0018,.0018],8),s)
		for q in [.175,.325,.545,.572]: klap(n,d*q+f.rotated(d,z*1.2)*.0125,f.rotated(d,z*1.2),.0085,s)
	return {"n":n,"gy":gy,"f":f,"dir":d}
static func tuba()->Dictionary:                             # origó: fúvóka
	var n0:=Node3D.new(); var r=rez(); var s=ezust(); var n:=Node3D.new(); n0.add_child(n); n.position.y=-.10
	t(n0,H.csop([V(0,0,-.006),V(0,0,.006),V(0,-.002,.022),V(0,-.006,.050)],[.0195,.0215,.0175,.0080],20),s)
	t(n0,H.cso([[V(0,-.006,.045),.0070],[V(-.004,-.014,.10),.0074],[V(-.030,-.045,.165),.0078],[V(-.085,-.130,.215),.0080],[V(-.105,-.250,.240),.0084],[V(-.085,-.340,.262),.0088]],7,14),r)
	t(n,H.cso([[V(.262,.560,.120),.232],[V(.262,.552,.122),.205],[V(.258,.520,.128),.160],[V(.250,.455,.138),.122],[V(.240,.34,.150),.092],[V(.228,.18,.165),.074],[V(.215,-.05,.180),.063],[V(.200,-.30,.190),.056],[V(.170,-.455,.195),.054],[V(.095,-.540,.195),.052],[V(0,-.562,.195),.050],[V(-.095,-.540,.195),.048],[V(-.170,-.455,.195),.046],[V(-.198,-.30,.190),.043],[V(-.198,-.10,.185),.040],[V(-.172,.010,.185),.038],[V(-.110,.068,.188),.036],[V(-.020,.082,.195),.034],[V(.070,.062,.205),.032],[V(.118,.0,.215),.030],[V(.128,-.12,.222),.029],[V(.118,-.32,.226),.027],[V(.075,-.415,.228),.026],[V(.0,-.440,.230),.025],[V(-.075,-.415,.232),.024],[V(-.112,-.335,.236),.022],[V(-.108,-.26,.248),.018]],7,34,false),r)
	t(n,H.cso([[V(.262,.558,.120),.229],[V(.259,.515,.129),.152],[V(.250,.44,.140),.110],[V(.24,.33,.151),.085]],6,34,false,true),E.an(Color(.72,.47,.16),.34,1.0)); var to:=TorusMesh.new(); to.inner_radius=.226; to.outer_radius=.236; to.rings=60; t(n,to,r,E.hely(.262,.560,.120,.04))
	var g:=[]
	for i in 4:
		var x:=.046-i*.028; t(n,H.forg([Vector2(0,-.375),Vector2(.0108,-.375),Vector2(.0110,-.362),Vector2(.0132,-.358),Vector2(.0132,-.190),Vector2(.0110,-.184),Vector2(.005,-.182)],20),r,E.hely(x,0,.272)); var b:=Node3D.new(); n.add_child(b); b.position=V(x,-.158,.272); t(b,H.forg([Vector2(0,-.03),Vector2(.0038,-.03),Vector2(.0038,-.003),Vector2(.0125,-.003),Vector2(.0128,.001),Vector2(0,.003)],18),s); g.append(b)
		t(n,H.cso([[V(x-.006,-.235,.285),.0068],[V(x-.006,-.235,.300),.0068],[V(x-.006,-.260-.02*i,.312),.0068],[V(x-.006,-.300-.02*i,.312),.0068],[V(x-.006,-.325-.01*i,.300),.0068],[V(x-.006,-.325-.01*i,.285),.0068]],5,12),r)
	return {"n":n0,"gomb":g}
static func kfagott()->Dictionary:                          # a színpad terében: origó a tüske talpa, y fel
	var n:=Node3D.new(); var fa=E.an(Color(.26,.065,.040),.26); var s=ezust(); var f:=V(.30,0,.95).normalized()
	for q in [[-.034,.0,.030,.16,1.34],[.034,.0,.027,.16,1.16],[.0,-.052,.033,.12,1.42]]: t(n,H.csop([V(q[0],q[3],q[1]),V(q[0],q[4],q[1])],[q[2],q[2]*.92],24),fa); for y in [.17,.55,.95]: t(n,H.csop([V(q[0],y,q[1]),V(q[0],y+.022,q[1])],[q[2]*1.10,q[2]*1.10],24),s)
	t(n,H.cso([[V(-.034,1.33,0),.026],[V(-.034,1.40,-.004),.027],[V(-.020,1.445,-.022),.028],[V(-.004,1.44,-.045),.029],[V(0,1.40,-.052),.030]],6,20),fa); t(n,H.cso([[V(-.034,.17,0),.030],[V(-.034,.11,0),.030],[V(0,.075,0),.030],[V(.034,.11,0),.030],[V(.034,.17,0),.030]],6,20),s)
	t(n,H.cso([[V(0,.13,-.052),.034],[V(-.02,.085,-.052),.035],[V(-.065,.080,-.052),.036],[V(-.105,.12,-.050),.038],[V(-.112,.22,-.048),.040],[V(-.112,.95,-.045),.050],[V(-.112,1.18,-.044),.055],[V(-.125,1.30,-.040),.058],[V(-.165,1.36,-.034),.062],[V(-.215,1.32,-.026),.068],[V(-.235,1.22,-.020),.076],[V(-.240,1.12,-.018),.088],[V(-.241,1.07,-.018),.098]],7,28,false),E.an(Color(.80,.72,.55),.24,1.0)); t(n,H.cso([[V(-.241,1.071,-.018),.096],[V(-.240,1.12,-.018),.086],[V(-.235,1.22,-.020),.074],[V(-.215,1.31,-.026),.066]],6,28,false,true),E.an(Color(.62,.54,.40),.34,1.0)); t(n,H.csop([V(0,0,0),V(0,.10,0)],[.004,.006],10),s)
	var gy:=[]; for y in [1.02,.975,.93,.76,.715,.67]: var c:=V(.034,y,0)+f*.031; klap(n,c-f*.004,f,.0135,s); gy.append(c+f*.004)
	for y in [.30,.40,.50,.60,.84,1.07]: klap(n,V(-.034,y,0)+V(-.1,0,1).normalized()*.029,V(-.1,0,1),.021,s)
	for z in [-.6,.5]: t(n,H.csop([V(.034,.22,0)+f.rotated(Vector3.UP,z)*.036,V(.034,1.10,0)+f.rotated(Vector3.UP,z)*.036],[.0024,.0024],8),s)
	return {"n":n,"gy":gy,"f":f,"dir":V(0,-1,0)}
static func szel(c:Array,s:float)->float:
	for i in c.size()-1: if s<=c[i+1][0]: var k:float=(s-c[i][0])/(c[i+1][0]-c[i][0]); return maxf(0,cubic_interpolate(c[i][1],c[i+1][1],c[maxi(i-1,0)][1],c[mini(i+2,c.size()-1)][1],k))
	return 0.0
# vonós test: y a hossz mentén (0 = alja), z a fedlap felé
static func test(h:float,c:Array,vast:float,iv:float,a,a2)->Node3D:
	var n:=Node3D.new(); var F:=func(u:float,v:float,e:float)->Vector3: var s:=v*v*(3-2*v); var x:=(u*2-1); var w:=szel(c,s)*h; return V(x*w,s*h,e*(vast/2+iv*pow(maxf(0,1-x*x),.8)*pow(maxf(0,sin(PI*clampf(s,0,1))),.5)))
	t(n,H.racs(func(u,v): return F.call(u,v,1.0),40,70,null,false),a); t(n,H.racs(func(u,v): return F.call(1-u,v,-1.0),40,70,null,false),a)
	t(n,H.racs(func(u,v): var s:float=v*v*(3-2*v); return V(szel(c,s)*h*.985,s*h,lerpf(vast/2,-vast/2,u)),6,70,null,false),a2); t(n,H.racs(func(u,v): var s:float=v*v*(3-2*v); return V(-szel(c,s)*h*.985,s*h,lerpf(-vast/2,vast/2,u)),6,70,null,false),a2)
	return n
static func lakk(c:Color,h:float)->ShaderMaterial:            # lakkozott fa: erezet és a szélek felé sötétedő, régi hangszeres árnyalás
	var s:=Shader.new(); s.code="shader_type spatial; uniform vec3 c:source_color; uniform float h; varying vec3 p; float z(vec2 q){return fract(sin(dot(q,vec2(12.98,78.23)))*43758.5);} float n(vec2 q){vec2 i=floor(q),f=fract(q); f=f*f*(3.0-2.0*f); return mix(mix(z(i),z(i+vec2(1,0)),f.x),mix(z(i+vec2(0,1)),z(i+vec2(1,1)),f.x),f.y);} void vertex(){p=VERTEX/h;} void fragment(){float g=n(vec2(p.x*95.0+n(p.xy*vec2(6.0,2.0))*3.0,p.y*3.0)); float e=n(p.xy*vec2(9.0,2.5)); float y=p.y; float w=.335-.62*pow(abs(y-.24),1.5)*step(y,.24)-.12*smoothstep(.30,.50,y)*(1.0-smoothstep(.50,.62,y))-.09*smoothstep(.5,.75,y)-.22*smoothstep(.80,1.0,y); float sz=smoothstep(.45,1.0,abs(p.x)/w); vec3 k=mix(c*1.25,c*.62,g*.7)*(.80+.35*e); k=mix(k,c*.18,sz*.85); ALBEDO=k; ROUGHNESS=.20+.10*g; SPECULAR=.55;}"
	var m:=ShaderMaterial.new(); m.shader=s; m.set_shader_parameter("c",c); m.set_shader_parameter("h",h); return m
static func vonos(h:float,c:Array,vast:float,iv:float,men:float,labz:float,ny0:float,ny1:float,fs:float,fa:Color)->Dictionary:
	var n:=Node3D.new(); var a=lakk(fa,h); var a2=E.an(fa.darkened(.45),.3); var eb=E.an(Color(.03,.025,.022),.35); n.add_child(test(h,c,vast,iv,a,a2)); var L:=men-labz; var zt:=vast/2+iv; var zh:=zt+labz*.0+.085*L
	for s in [-1,1]: t(n,H.cso([[V(s*fs*.40,labz+.075*h,zt*.99+.001),.0045*h],[V(s*fs*.62,labz+.05*h,zt*.955+.001),.0050*h],[V(s*fs*.66,labz,zt*.93+.001),.0052*h],[V(s*fs*.80,labz-.05*h,zt*.86+.002),.0050*h],[V(s*fs*1.0,labz-.07*h,zt*.80+.002),.0045*h]],5,8),eb)
	t(n,H.cso([[V(0,h*.965,zt*.55),.030*h],[V(0,h*1.02,zt*.70),.0235*h],[V(0,men*.93,zt*.70),.0205*h],[V(0,men,zt*.66),.0200*h],[V(0,men+.10*h,zt*.52),.0210*h],[V(0,men+.17*h,zt*.36),.0200*h]],6,16),a2)
	t(n,H.racs(func(u,v): var q:float=u*TAU; var y:float=lerpf(ny0,men,v); return V(sin(q)*lerpf(.040,.022,v)*h*1.0,y,lerpf(zh*.93,zt*.86,v)+cos(q)*.0075*h),20,8),eb)
	var cs:=[]; for i in 26: var q:=i/25.0*TAU*1.6; var r:=.034*h*(1-i/32.0); cs.append([V(0,men+.17*h+sin(q)*r+.02*h,zt*.36-cos(q)*r+r*.2),.012*h])
	t(n,H.cso(cs,2,12),a2); for s in 4: var x:=(-1.0 if s%2 else 1.0); t(n,H.cso([[V(x*.004*h,men+(.045+.032*s)*h,zt*.5),.0055*h],[V(x*.055*h,men+(.045+.032*s)*h,zt*.5),.0050*h],[V(x*.070*h,men+(.045+.032*s)*h,zt*.5),.0125*h],[V(x*.088*h,men+(.045+.032*s)*h,zt*.5),.0110*h]],3,12),eb)
	t(n,H.racs(func(u,v): return V((u-.5)*fs*1.05*(1-.25*v)*1.0,labz,lerpf(zt*.95,zh-(u-.5)*(u-.5)*.03*h,v)),10,4,null,false),E.an(Color(.72,.52,.30),.6)); t(n,H.doboz(V(fs*.8,.006*h,zh-zt*.95)),E.an(Color(.72,.52,.30),.6),E.hely(0,labz,(zh+zt*.95)/2)); t(n,H.cso([[V(0,.02*h,zt*.75),.014*h],[V(0,.10*h,zt*1.02),.020*h],[V(0,labz-.10*h,zh*.96),.026*h]],4,12),eb)
	var hr:=[]; for i in 4: var m:=MeshInstance3D.new(); var cy:=CylinderMesh.new(); cy.top_radius=1; cy.bottom_radius=1; cy.height=1; cy.radial_segments=6; cy.rings=0; m.mesh=cy; m.material_override=E.an(Color(.82,.80,.76),.3,.8); n.add_child(m); hr.append(m)
	return {"n":n,"hur":hr,"labz":labz,"men":men,"zh":zh,"zm":zt*.86+.010*h,"h":h,"fs":fs}
static func hurp(b:Dictionary,s:int,y:float)->Vector3:       # a húr egy pontja: s 0 = legmélyebb
	var k:=clampf((y-b.labz)/(b.men-b.labz),0,1); var w:=lerpf(b.fs*.72,.034*b.h,k); return V((1.5-s)/1.5*w*.5,y,lerpf(b.zh+.003*b.h,b.zm,k))
