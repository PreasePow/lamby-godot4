# A koncert: színpad, tizenhárom zenész, és minden mozdulat a zene hangjaiból (adat.json)
extends SceneTree
const H:=preload("res://h.gd"); const E:=preload("res://ember.gd"); const HA:=preload("res://hangszer.gd")
var A:Dictionary; var Z:={}; var t:=0.0; var t0:=0.0; var t1:=4.0; var kep:=[]; var var_:=0; var kepk:=0; var cam:Camera3D; var U:Array; var fix:=[]; var ora:={}; var fokusz:SpotLight3D; var fokp:=Vector3.ZERO; var nez:=Vector3(0,1.5,8); var allo:=false; var fpsz:=30.0; var ny:=0
func V(a,b,c)->Vector3: return Vector3(a,b,c)
func arg(n:String,d:="")->String:
	for a in OS.get_cmdline_user_args(): if a.begins_with(n+"="): return a.substr(n.length()+1)
	return d
func _initialize()->void:
	A=JSON.parse_string(FileAccess.get_file_as_string("res://adat.json")); U=A.utem; t0=float(arg("t0","0")); t1=float(arg("t1","4")); allo=arg("allo")=="1"
	for k in arg("kep").split("+",false): kep.append(k)
	E.nyug=arg("nyug")=="1"; E.proba=arg("proba")=="1"; szinpad(); zenekar(); cam=Camera3D.new(); root.add_child(cam); cam.current=true; cam.near=.05; cam.far=40
	t=t0
	if arg("msaa")!="": root.msaa_3d=int(arg("msaa"))
	if arg("fxaa")=="1": root.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	if arg("arny")=="0": for l in root.find_children("*","SpotLight3D",true,false): l.shadow_enabled=false
	if arg("arny")=="1": fokusz.shadow_enabled=false
	if arg("atl")!="": root.positional_shadow_atlas_size=int(arg("atl"))
	if arg("glow")=="0": for w in root.find_children("*","WorldEnvironment",true,false): w.environment.glow_enabled=false
	if arg("lista")=="1":
		var o:={}; var db:={}
		for m in root.find_children("*","MeshInstance3D",true,false):
			var tr:=0
			tr=m.mesh.get_faces().size()/3 if not m.mesh is BoxMesh else 12
			var p:Node=m; var nm:="szinpad"
			for n in Z: if Z[n].root.is_ancestor_of(m): nm=n+("/ember" if m.get_parent() is Skeleton3D else "/hangszer")
			o[nm]=o.get(nm,0)+tr; db[nm]=db.get(nm,0)+1
		for k in o: print("LL ",o[k]," ",db[k]," ",k)
	if arg("nincs")=="1": for n in Z: Z[n].root.visible=false
func ub(x:float)->float:                                    # hányadik negyednél járunk
	var a:=0; var b:=U.size()-1
	while b-a>1:
		var m:=(a+b)/2
		if U[m]<=x: a=m
		else: b=m
	return (a+(x-U[a])/(U[b]-U[a]))*4.0
func idx(N:Array,x:float)->int:                             # az utolsó hang, ami x-ig elkezdődött
	var a:=-1; var b:=N.size()
	while b-a>1:
		var m:=(a+b)/2
		if N[m][0]<=x: a=m
		else: b=m
	return a
func akt(N:Array,x:float,el:=1.0,ut:=.8)->float:             # játszik-e épp (0–1): előbb fölemeli, később engedi le
	var i:=idx(N,x); var w:=0.0
	if i>=0: w=1.0-E.sm((x-(N[i][0]+N[i][1])-ut)/.9)
	if i+1<N.size(): w=maxf(w,E.sm((x-(N[i+1][0]-el-.7))/.8))
	return w
func most(N:Array,x:float)->Array:                          # [hang, mióta szól, szól-e]
	var i:=idx(N,x+.03); if i<0: return [N[0][2],-1.0,false]
	return [N[i][2],x-N[i][0],x<N[i][0]+N[i][1]]
func ut(N:Array,x:float,le:=.10,fel:=.14)->float:            # ütés íve: 0 = érinti, 1 = fent
	var i:=idx(N,x); var h:=1.0
	if i>=0: h=minf(h,1-exp(-(x-N[i][0])/fel))
	if i+1<N.size(): var d:float=N[i+1][0]-x; h=minf(h,E.sm(d/le)*1.0)
	return h
func anyag(kod:String)->ShaderMaterial: var s:=Shader.new(); s.code="shader_type spatial;\n"+kod; var m:=ShaderMaterial.new(); m.shader=s; return m
func szinpad()->void:
	var w:=WorldEnvironment.new(); var e:=Environment.new(); w.environment=e; root.add_child(w); var sky:=Sky.new(); var sm:=Shader.new()
	sm.code="shader_type sky;\nvoid sky(){vec3 d=EYEDIR; vec3 c=mix(vec3(.235,.165,.115),vec3(.24,.185,.145),smoothstep(-.5,.35,d.y)); float a=smoothstep(.90,.97,dot(d,normalize(vec3(-.55,.62,.65)))); float b=smoothstep(.93,.98,dot(d,normalize(vec3(.75,.45,.55)))); float k=smoothstep(.95,.99,dot(d,normalize(vec3(.1,.8,-.5)))); float s=smoothstep(.10,.02,abs(d.y-.32))*smoothstep(.0,.5,d.z); c+=vec3(1.0,.82,.60)*a*4.0+vec3(.75,.80,1.0)*b*2.2+vec3(1.0,.7,.45)*k*2.5+vec3(1.0,.74,.50)*s*1.1; COLOR=c;}"
	var sma:=ShaderMaterial.new(); sma.shader=sm; sky.sky_material=sma; sky.radiance_size=Sky.RADIANCE_SIZE_256; e.background_mode=Environment.BG_COLOR; e.background_color=Color(.012,.009,.008); e.sky=sky; e.ambient_light_source=Environment.AMBIENT_SOURCE_SKY; e.ambient_light_sky_contribution=1.0; e.ambient_light_energy=.62; e.reflected_light_source=Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode=Environment.TONE_MAPPER_AGX; e.tonemap_exposure=1.35; e.tonemap_white=6.0; e.adjustment_enabled=true; e.adjustment_saturation=1.0; e.adjustment_contrast=1.06; e.glow_enabled=true; e.glow_intensity=.5; e.glow_bloom=.02; e.glow_hdr_threshold=1.1
	for q in [[V(-4.2,5.6,6.2),V(-.4,.9,-.2),Color(1,.90,.77),7.4,true,34.0],[V(4.6,5.2,5.4),V(.4,.9,-.3),Color(1,.82,.66),4.6,false,36.0],[V(1.0,5.8,-2.4),V(0,1.0,1.4),Color(1,.76,.54),8.5,false,52.0],[V(-3.4,5.4,-2.2),V(-1.0,1.1,1.2),Color(1,.84,.70),5.5,false,46.0]]: lampa(q)
	var o:=OmniLight3D.new(); root.add_child(o); o.position=V(-3.4,2.6,2.2); o.light_color=Color(1,.80,.58); o.light_energy=1.3; o.omni_range=4.2; o.shadow_enabled=false
	lampa([V(.6,1.9,9.6),V(0,1.2,0),Color(1,.86,.72),1.5,false,38.0]).spot_attenuation=.6          # puha szemből jövő derítés, hogy a szemek ne legyenek sötétben
	fokusz=lampa([V(.8,5.4,6.4),V(0,1,0),Color(1,.90,.76),0.0,false,10.0])
	var g:=Node3D.new(); root.add_child(g)
	var pad:=anyag("render_mode cull_back; varying vec3 w; void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;} float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);} void fragment(){vec2 p=w.xz; float s=floor(p.y/.115); float o=h(vec2(s,3.0))*2.2; float q=floor((p.x+o)/1.9); float r=h(vec2(s,q)); float gr=.5+.5*sin(p.x*9.0+sin(p.y*70.0+r*30.0)*1.6+r*50.0); vec3 c=mix(vec3(.30,.150,.062),vec3(.46,.25,.115),r*.65+gr*.25); float f=min(abs(fract(p.y/.115)-.5)*-1.0+.5,min(fract((p.x+o)/1.9),1.0-fract((p.x+o)/1.9))*16.5); c*=mix(.35,1.0,smoothstep(.0,.035,f)); ALBEDO=c*.62; ROUGHNESS=.30+.10*gr; SPECULAR=.55;}")
	var fal:=anyag("varying vec3 w; void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;} void fragment(){float s=floor(w.x/.16); float r=fract(sin(s*91.7)*4375.5); float g=.5+.5*sin(w.y*3.2+sin(w.x*60.0+r*20.0)*1.2+r*40.0); ALBEDO=mix(vec3(.17,.075,.032),vec3(.27,.13,.058),r*.55+g*.35)*.85; ROUGHNESS=.42;}")
	E.tesz(g,H.doboz(V(13,.3,7.2)),pad,E.hely(0,-.15,.35)); E.tesz(g,H.doboz(V(13.2,.9,.12)),fal,E.hely(0,-.46,3.98)); E.tesz(g,H.doboz(V(7.2,.22,1.75)),pad,E.hely(-.35,.11,.0)); E.tesz(g,H.doboz(V(8.4,.50,1.75)),pad,E.hely(0,.25,-1.72))
	for q in [[V(7.24,.05,.03),0,.20,.89],[V(8.44,.05,.03),0,.48,-.835]]: E.tesz(g,H.doboz(q[0]),E.an(Color(.16,.08,.035),.4),E.hely(-.35 if q[2]<.3 else 0.0,q[2],q[3]))
	E.tesz(g,H.doboz(V(13,6.5,.1)),fal,E.hely(0,3.2,-2.86))
	for i in 33: E.tesz(g,H.doboz(V(.075,5.2,.07)),fal,E.hely(-6.4+i*.40,3.1,-2.78))
	for y in [.95,4.6]: E.tesz(g,H.doboz(V(13,.10,.14)),fal,E.hely(0,y,-2.76))
	var fg:=anyag("render_mode cull_disabled; void fragment(){float s=.5+.5*sin(UV.x*6.2831*30.0+sin(UV.y*5.0)*1.4); ALBEDO=mix(vec3(.085,.007,.009),vec3(.30,.025,.026),s*s); ROUGHNESS=.82; SPECULAR=.25; RIM=.3; RIM_TINT=.8;}")
	for s in [-1,1]: E.tesz(g,H.racs(func(u,v): var a:float=u*TAU*7; return V(s*(4.6+1.9*u),lerpf(-.0,6.2,v),(1.2-2.6*u if s<0 else 1.2-2.6*u)-1.0+.085*sin(a)+.03*sin(a*2.3)) if s>0 else V(-(6.5-1.9*u),lerpf(0,6.2,v),(-1.4+2.6*u)-1.0+.085*sin(a)+.03*sin(a*2.3)),180,8,null,false),fg)
	for s in [-1,1]:                                              # oldalsó takarófüggönyök
		for i in 3: E.tesz(g,H.racs(func(u,v): var a:float=u*TAU*6; return V(s*(5.0+.55*i)+.07*sin(a)*s,lerpf(0,6.2,v),lerpf(-2.7,1.6,u)+i*1.5+.05*cos(a*1.7)),120,6,null,false),fg)
	oraepit(g); nezok(g)
func lampa(q:Array)->SpotLight3D:
	var l:=SpotLight3D.new(); root.add_child(l); l.look_at_from_position(q[0],q[1]); l.light_color=q[2]; l.light_energy=q[3]; l.spot_range=15; l.spot_angle=q[5]; l.spot_attenuation=1.0; l.spot_angle_attenuation=1.2; l.shadow_enabled=q[4]; l.shadow_bias=.05; l.shadow_normal_bias=2.0; l.shadow_blur=1.7; l.light_specular=.6; return l
func nezok(g:Node3D)->void:                                 # az első sorok sötét sziluettjei
	var a:=E.an(Color(.018,.014,.013),.95); var r:=RandomNumberGenerator.new(); r.seed=4
	for s in 2:
		for i in 11: var x:=-5.2+i*1.04+s*.5+r.randf_range(-.08,.08); var z:=5.4+s*.95; var y:=.26-.03*s+r.randf_range(-.05,.05); E.tesz(g,H.racs(func(u,v): var d:=E.gd(u,v); return V(d.x*.098,d.y*.128,d.z*.112),20,14),a,E.hely(x,y,z)); E.tesz(g,H.racs(func(u,v): var d:=E.gd(u,v); return V(signf(d.x)*pow(absf(d.x),.7)*.25,d.y*.26,d.z*.15),20,14),a,E.hely(x,y-.40,z))
func oraepit(g:Node3D)->void:
	var n:=Node3D.new(); g.add_child(n); n.position=V(-.05,3.05,-2.60); var fa:=E.an(Color(.20,.085,.035),.3); var re:=HA.rez()
	E.tesz(n,H.doboz(V(.62,1.30,.22)),fa,E.hely(0,-.24,0)); E.tesz(n,H.doboz(V(.70,.06,.28)),fa,E.hely(0,.42,.01)); E.tesz(n,H.doboz(V(.70,.06,.28)),fa,E.hely(0,-.90,.01)); E.tesz(n,H.forg([Vector2(.30,0),Vector2(.27,.14),Vector2(.10,.20),Vector2(0,.21)],4),fa,Transform3D(Basis(Vector3.UP,PI/4).scaled(V(1,1,.5)),V(0,.45,0)))
	E.tesz(n,H.forg([Vector2(0,0),Vector2(.235,0),Vector2(.235,.012),Vector2(0,.012)],48),E.an(Color(.93,.89,.78),.5),E.hely(0,.12,.115,PI/2)); var to:=TorusMesh.new(); to.inner_radius=.225; to.outer_radius=.255; to.rings=56; E.tesz(n,to,re,E.hely(0,.12,.13,PI/2)); E.tesz(n,H.doboz(V(.40,.62,.01)),E.an(Color(.03,.015,.01),.2),E.hely(0,-.52,.108))
	for i in 12: E.tesz(n,H.doboz(V(.010 if i%3 else .017,.042,.006)),E.an(Color(.08,.05,.03),.5),Transform3D(Basis(Vector3.BACK,-i*TAU/12),V(0,.12,.130)+V(sin(i*TAU/12),cos(i*TAU/12),0)*.192))
	for q in [["m",.170,.010],["h",.115,.016]]: var k:=Node3D.new(); n.add_child(k); k.position=V(0,.12,.138); E.tesz(k,H.doboz(V(q[2],q[1],.005)),E.an(Color(.05,.03,.02),.4),E.hely(0,q[1]*.42,0)); ora[q[0]]=k
	var p:=Node3D.new(); n.add_child(p); p.position=V(0,-.16,.135); E.tesz(p,H.csop([V(0,0,0),V(0,-.52,0)],[.005,.005],8),re); E.tesz(p,H.forg([Vector2(0,-.012),Vector2(.078,-.006),Vector2(.082,0),Vector2(.078,.006),Vector2(0,.012)],36),re,E.hely(0,-.54,0,PI/2)); ora["p"]=p
func szek(p:Node3D,y:=.46)->void:
	var f:=E.an(Color(.05,.04,.04),.4); E.tesz(p,H.racs(func(u,v): var d:=E.gd(u,v); return V(signf(d.x)*pow(absf(d.x),.6)*.20,d.y*.035,signf(d.z)*pow(absf(d.z),.6)*.19),32,12),E.an(Color(.16,.04,.035),.7),E.hely(0,y-.03,-.02))
	for a in [-1,1]: for b in [-1,1]: E.tesz(p,H.csop([V(a*.14,y-.05,b*.13-.02),V(a*.19,0,b*.18-.02)],[.011,.011],8),f)
func uj(n:String,pos:Vector3,yaw:float,ul:bool,p:Dictionary)->E:
	var z:=E.new(); root.add_child(z.root); z.epit(n,pos,yaw,ul,p); Z[n]=z
	if A.has(n) and A[n][0] is Array: z.N=A[n]
	if ul: szek(z.root)
	return z
func zenekar()->void:
	var B:=[Color(.70,.46,.34),Color(.58,.36,.25),Color(.34,.19,.12),Color(.76,.54,.43),Color(.46,.28,.18),Color(.24,.13,.085)]; var fek:=Color(.045,.042,.048); var fh:=Color(.60,.575,.53); var z:E
	z=uj("szax",V(-.45,0,1.75),.10,false,{"bor":B[2],"haj":Color(.03,.022,.02),"hajt":4,"ing":fh,"mell":Color(.12,.035,.045),"nad":fek,"szak":1,"nyak":Color(.05,.04,.05)}); z.inst=Node3D.new(); z.fel.add_child(z.inst); z.ad=HA.szax(); z.inst.add_child(z.ad.n)
	z=uj("trombita",V(.85,0,1.70),-.12,false,{"bor":B[0],"haj":Color(.32,.13,.05),"hajt":0,"ing":Color(.16,.23,.32),"mell":fek,"nad":Color(.07,.065,.07),"nyak":Color(.70,.50,.18),"szemsz":Color(.18,.33,.42)}); z.inst=Node3D.new(); z.fel.add_child(z.inst); z.ad=HA.trombita(); z.inst.add_child(z.ad.n)
	z=uj("klarinet",V(-1.75,0,1.45),.28,false,{"bor":B[3],"haj":Color(.55,.33,.13),"hajt":2,"ing":Color(.60,.15,.13),"mell":fek,"nad":fek,"no":true,"szemuveg":true,"szemsz":Color(.25,.40,.30)}); z.inst=Node3D.new(); z.fel.add_child(z.inst); z.ad=HA.klari(); z.inst.add_child(z.ad.n)
	z=uj("harsona",V(2.10,0,1.30),-.34,false,{"bor":B[4],"haj":Color(.05,.035,.03),"hajt":1,"ing":fh,"mell":Color(.07,.13,.10),"nad":fek,"szak":2,"nyak":Color(.35,.08,.07)}); z.inst=Node3D.new(); z.fel.add_child(z.inst); z.ad=HA.puzon(); z.inst.add_child(z.ad.n)
	z=uj("tuba",V(-.10,.22,.05),.02,true,{"bor":B[3],"haj":Color(.42,.40,.38),"hajt":5,"ing":Color(.70,.62,.50),"mell":Color(.10,.075,.055),"nad":Color(.06,.05,.045),"szak":1,"nyak":Color(.45,.10,.08),"labak":1.35}); z.inst=Node3D.new(); z.fel.add_child(z.inst); z.ad=HA.tuba(); z.inst.add_child(z.ad.n)
	z=uj("kfag",V(-1.45,.22,.05),.16,true,{"bor":B[0],"haj":Color(.10,.065,.045),"hajt":3,"ing":fh,"mell":Color(.08,.09,.17),"nad":fek,"no":true}); z.inst=Node3D.new(); z.root.add_child(z.inst); z.ad=HA.kfagott(); z.inst.add_child(z.ad.n); z.inst.transform=Transform3D(Basis(Vector3.UP,-.25)*Basis(Vector3.RIGHT,-.10)*Basis(Vector3.BACK,.06),V(-.115,0,.44))
	var kor:=[[0,0],[.03,.13],[.09,.262],[.17,.325],[.25,.322],[.33,.268],[.38,.222],[.395,.236],[.42,.196],[.50,.176],[.57,.186],[.62,.226],[.635,.214],[.70,.246],[.77,.252],[.84,.222],[.90,.160],[.95,.080],[.985,.040],[1.0,0]]
	z=uj("bogo",V(3.05,0,.62),.02,false,{"bor":B[5],"haj":Color(.03,.02,.02),"hajt":6,"ing":Color(.75,.55,.22),"mell":fek,"nad":Color(.08,.07,.075),"szemuveg":true}); z.inst=Node3D.new(); z.root.add_child(z.inst); z.ad=HA.vonos(1.12,kor,.19,.035,1.50,.44,.72,1.50,.175,Color(.40,.19,.075)); z.inst.add_child(z.ad.n); E.tesz(z.ad.n,H.csop([V(0,-.17,0),V(0,.02,0)],[.006,.009],10),HA.ezust()); z.inst.transform=Transform3D(Basis(Vector3.UP,-.42)*Basis(Vector3.RIGHT,-.15)*Basis(Vector3.BACK,-.10),V(.235,.17,.36))
	var kh:=[[0,0],[.02,.13],[.07,.245],[.15,.298],[.23,.300],[.31,.255],[.37,.212],[.385,.232],[.41,.180],[.49,.155],[.57,.166],[.62,.206],[.635,.192],[.70,.224],[.78,.238],[.87,.226],[.94,.165],[.985,.075],[1.0,0]]
	z=uj("hegedu",V(-3.05,0,1.05),.50,false,{"bor":B[1],"haj":Color(.035,.025,.022),"hajt":2,"ing":Color(.09,.20,.19),"mell":Color(.09,.20,.19),"ruha":1,"nad":fek,"no":true,"szemsz":Color(.10,.06,.04)}); z.inst=Node3D.new(); z.fel.add_child(z.inst); z.ad=HA.vonos(.356,kh,.032,.012,.487,.195,.255,.487,.058,Color(.46,.20,.07)); z.inst.add_child(z.ad.n); E.tesz(z.ad.n,H.racs(func(u,v): var d:=E.gd(u,v); return V(d.x*.045,d.z*.030,d.y*.010),20,10),HA.fekete(),E.hely(-.045,.035,.040))
	z=uj("zongora",V(-4.35,0,.35),PI*.80,true,{"bor":B[4],"haj":Color(.06,.04,.035),"hajt":1,"ing":fh,"mell":fek,"nad":fek,"nyak":Color(.05,.05,.06),"labz":.9}); zongora(z)
	z=uj("marimba",V(-2.35,.50,-2.05),.0,false,{"bor":B[2],"haj":Color(.03,.02,.02),"hajt":3,"ing":Color(.86,.80,.70),"mell":Color(.10,.17,.23),"nad":fek,"no":true}); marimba(z)
	z=uj("dob",V(1.55,.22,-.22),-.10,true,{"bor":B[0],"haj":Color(.16,.09,.05),"hajt":0,"ing":Color(.10,.10,.115),"mell":Color(.10,.10,.115),"ruha":1,"nad":fek,"szak":1,"labak":1.6}); dob(z)
	z=uj("cint",V(.05,.50,-1.75),.0,false,{"bor":B[3],"haj":Color(.62,.44,.20),"hajt":0,"ing":Color(.30,.32,.36),"mell":fek,"nad":fek,"nyak":Color(.40,.09,.09),"szemsz":Color(.2,.36,.5)}); cint(z)
	z=uj("uto",V(2.15,.50,-1.80),-.08,false,{"bor":B[1],"haj":Color(.10,.06,.04),"hajt":5,"ing":Color(.50,.13,.10),"mell":Color(.06,.055,.06),"nad":fek,"szak":2,"nyak":Color(.05,.05,.06)}); uto(z)
func bot(z:E,s:int,h:float,m:Mesh,a:Material,r:=.0052)->void:       # verő a kézben: a nyél a kéz +z irányában áll ki
	var n:=Node3D.new(); z.K[s].k.add_child(n); n.position=z.fogas_(s); E.tesz(n,H.csop([V(0,0,-.10),V(0,0,h)],[r,r*.8],10),E.an(Color(.70,.50,.28),.45)); E.tesz(n,m,a,E.hely(0,0,h)); z.ad["bot%d"%s]=h
func zongora(z:E)->void:
	var n:=Node3D.new(); z.root.add_child(n); n.position=V(0,0,.0); var f:=E.an(Color(.018,.014,.014),.10); z.ad={"bil":{},"n":n}
	E.tesz(n,H.doboz(V(1.50,1.26,.34)),f,E.hely(0,.65,.83)); E.tesz(n,H.doboz(V(1.54,.035,.40)),f,E.hely(0,1.295,.82)); E.tesz(n,H.doboz(V(1.50,.085,.34)),f,E.hely(0,.655,.55)); for s in [-1,1]: E.tesz(n,H.doboz(V(.095,.16,.32)),f,E.hely(s*.70,.735,.54)); E.tesz(n,H.csop([V(s*.68,.62,.43),V(s*.68,.05,.43)],[.032,.026],16),f); E.tesz(n,H.doboz(V(.10,.06,.62)),f,E.hely(s*.68,.03,.66))
	E.tesz(n,H.doboz(V(1.31,.30,.02)),f,Transform3D(Basis(Vector3.RIGHT,.16),V(0,.95,.655))); var lap_:=anyag("void fragment(){vec2 p=(UV-.5)*vec2(1.0,1.0); float y=UV.y*7.0; float f=fract(y); float v=0.0; if(f>.25&&f<.70){float k=fract((f-.25)/.45*5.0); v=smoothstep(.16,.06,min(k,1.0-k));} float s=floor(y); float n=floor(UV.x*13.0); float h=fract(sin(n*12.9+s*78.2)*43758.5); vec2 q=vec2(fract(UV.x*13.0)-.5,(f-.30-h*.35)*6.0); float k=step(.12,UV.x)*step(UV.x,.94)*step(.25,h); v=max(v,k*smoothstep(.30,.20,length(q*vec2(1.0,.9)))); v=max(v,k*step(abs(q.x-.20),.045)*step(-1.6,q.y)*step(q.y,.0)); v*=step(.06,UV.x)*step(UV.x,.94)*step(.04,UV.y)*step(UV.y,.96); ALBEDO=mix(vec3(.80,.76,.66),vec3(.05),v*.9); ROUGHNESS=.85;}"); for i in 2: E.tesz(n,H.doboz(V(.22,.30,.003)),lap_,Transform3D(Basis(Vector3.RIGHT,.20),V(-.115+i*.23,1.00,.625)))
	var fe:=0; for m in range(21,109): if [0,2,4,5,7,9,11].has(m%12): fe+=1
	var w:=0
	for m in range(21,109):
		var k:=Node3D.new(); n.add_child(k); var feh:=[0,2,4,5,7,9,11].has(m%12); var x:=(fe/2.0-w-(.5 if feh else 0.0))*.0236; k.position=V(x,.722,.700)
		if feh: E.tesz(k,H.doboz(V(.0222,.020,.150)),E.an(Color(.93,.91,.86),.22),E.hely(0,0,-.235)); w+=1
		else: E.tesz(k,H.doboz(V(.0118,.024,.095)),HA.fekete(),E.hely(0,.012,-.205))
		z.ad.bil[m]={"k":k,"p":V(x,.733 if feh else .746,.415 if feh else .465)}
	z.N=A.zongora; var cs:=[]
	for q in z.N:
		if cs.size()>0 and q[0]-cs[-1][0]<.045: cs[-1][2].append(int(q[2])); cs[-1][1]=maxf(cs[-1][1],q[1])
		else: cs.append([q[0],q[1],[int(q[2])]])
	var bal:=[]; var jobb:=[]
	for c in cs:
		c[2].sort(); var q:Array=c[2]
		if q.size()>=4: bal.append([c[0],c[1],q.slice(0,2)]); jobb.append([c[0],c[1],q.slice(2)])
		elif q[0]<58: bal.append(c)
		else: jobb.append(c)
	z.ad["k"]=[jobb,bal]
func rud(p:Node3D,a:Vector3,b:Vector3,r:=.010,an_=null)->void: E.tesz(p,H.csop([a,b],[r,r],10),HA.ezust() if an_==null else an_)
func allvany(p:Node3D,x:float,z:float,y:float)->void:
	rud(p,V(x,.22,z),V(x,y,z)); for i in 3: var a:=i*TAU/3+.5; rud(p,V(x,.30,z),V(x+sin(a)*.24,.012,z+cos(a)*.24),.008)
func marimba(z:E)->void:
	var n:=Node3D.new(); z.root.add_child(n); n.position=V(0,0,.34); z.ad={"n":n,"b":{}}; var fa:=E.an(Color(.34,.095,.045),.24); var r:=HA.rez(); var j:=0
	for m in range(36,85):
		var fh:=[0,2,4,5,7,9,11].has(m%12); var k:=float(m-36)/48; var x:=1.14-j*.0795-(-.040 if not fh else 0.0); var h:=lerpf(.46,.235,k); var sz:=lerpf(.066,.050,k); var zz:=lerpf(.12,.16,k) if fh else lerpf(.12,.16,k)+lerpf(.385,.27,k); var y:=.90 if fh else .935
		var b:=E.tesz(n,H.racs(func(u,v): var q:float=u*TAU; var c:=cos(q); var s:=sin(q); return V(signf(s)*pow(absf(s),.35)*sz/2,signf(c)*pow(absf(c),.35)*.010-.004*(1-pow(v*2-1,2.0)) if c<0 else signf(c)*pow(absf(c),.35)*.010,(.5-v)*h),20,10),fa,E.hely(x,y,zz)); for e in [-1,1]: E.tesz(n,H.gomb(.006,8),r,E.hely(x,y+.011,zz+e*h*.28)); z.ad.b[m]={"p":V(x,y+.012,zz-h*.06*(1 if fh else -1)),"m":b}
		var rl:=lerpf(.62,.16,pow(k,.75)); if fh or true: E.tesz(n,H.forg([Vector2(.0,-rl),Vector2(.020,-rl),Vector2(.0255,-rl+.012),Vector2(.0255,-.03),Vector2(.0235,-.03)],18),r,E.hely(x,y,zz+(.10 if fh else .02)))
		if fh: j+=1
	for q in [.0,.60]: rud(n,V(1.22,.872,q-.02),V(-1.20,.872,q*.80+.04),.013,E.an(Color(.10,.06,.04),.4))
	for s in [-1,1]: for q in [.02,.56]: rud(n,V(s*1.20,.87,q),V(s*1.20,.03,q),.018,E.an(Color(.10,.06,.04),.4)); E.tesz(n,H.gomb(.03,12),E.an(Color(.05,.05,.05),.5),E.hely(s*1.20,.03,q))
	var ut_:=[[],[]]; var el:=1; var i:=0; var N:Array=A.marimba
	while i<N.size():
		if i+1<N.size() and N[i+1][0]-N[i][0]<.03:
			var a:Array=N[i]; var b:Array=N[i+1]; ut_[1].append(a if a[2]<b[2] else b); ut_[0].append(b if a[2]<b[2] else a); i+=2; el=1
		else:
			var pm:float=N[i-1][2] if i>0 else 60.0; var s:=el
			if N[i][2]>pm: s=0
			elif N[i][2]<pm: s=1
			if N[i][2]<52: s=1
			if ut_[s].size()>0 and N[i][0]-ut_[s][-1][0]<.13: s=1-s
			ut_[s].append(N[i]); el=1-s; i+=1
	z.ad["ut"]=ut_; z.N=[]; for q in N: z.N.append([q[0],.35,q[2]])
	for s in 2: bot(z,s,.30,H.gomb(.0195,18),E.an(Color(.12,.20,.42),.95))
func dobtest(n:Node3D,r:float,h:float,x:Transform3D)->void:
	var kr:=HA.ezust(); var la:=E.an(Color(.33,.035,.035),.22); var bor:=E.an(Color(.90,.87,.80),.62)
	E.tesz(n,H.forg([Vector2(0,-h/2),Vector2(r*.985,-h/2),Vector2(r,-h/2+.004),Vector2(r,h/2-.004),Vector2(r*.985,h/2)],48),la,x); E.tesz(n,H.forg([Vector2(r*.985,h/2),Vector2(r*.98,h/2+.004),Vector2(0,h/2+.005)],48),bor,x); E.tesz(n,H.forg([Vector2(r*.98,-h/2-.004),Vector2(0,-h/2-.005)],48),bor,x)
	for e in [-1,1]: var to:=TorusMesh.new(); to.inner_radius=r*.985; to.outer_radius=r+.014; to.rings=48; to.ring_segments=8; E.tesz(n,to,kr,x*E.hely(0,e*(h/2-.002),0))
	for i in 8: var a:=i*TAU/8; E.tesz(n,H.csop([V(cos(a)*(r+.009),-h/2+.01,sin(a)*(r+.009)),V(cos(a)*(r+.009),h/2-.01,sin(a)*(r+.009))],[.0045,.0045],8),kr,x)
func dob(z:E)->void:
	var n:=Node3D.new(); z.root.add_child(n); var kr:=HA.ezust(); var ci:=E.an(Color(.90,.68,.30),.30,1.0); z.ad={"n":n}
	dobtest(n,.178,.14,Transform3D(Basis(Vector3.RIGHT,.06),V(.06,.655,.46))); dobtest(n,.265,.36,Transform3D(Basis(Vector3.RIGHT,PI/2),V(-.08,.29,.86))); dobtest(n,.20,.34,E.hely(-.52,.42,.42)); allvany(n,.06,.46,.57)
	for i in 3: rud(n,V(-.52+sin(i*2.1)*.205,.40,.42+cos(i*2.1)*.205),V(-.52+sin(i*2.1)*.225,.01,.42+cos(i*2.1)*.225),.007)
	var cy:=func(r:float,p:Vector3,rx:float,rz:float)->Node3D: var k:=Node3D.new(); n.add_child(k); k.position=p; k.rotation=V(rx,0,rz); E.tesz(k,H.forg([Vector2(r,-.012),Vector2(r*.55,.002),Vector2(r*.20,.010),Vector2(r*.13,.026),Vector2(0,.031)],56),ci); E.tesz(k,H.forg([Vector2(0,.029),Vector2(r*.13,.024),Vector2(r*.20,.008),Vector2(r*.55,.000),Vector2(r,-.014)],56),ci); E.tesz(k,H.gomb(.010,10),kr,E.hely(0,.040,0)); return k
	allvany(n,.46,.50,.92); z.ad["hh"]=cy.call(.168,V(.46,.875,.50),0,0); (cy.call(.168,V(.46,.845,.50),PI,0) as Node3D); allvany(n,-.56,.80,.98); z.ad["ride"]=cy.call(.245,V(-.56,1.0,.76),-.22,-.12)
	for s in 2:                                             # seprűk: vékony drótok legyezője
		var k:=Node3D.new(); z.K[s].k.add_child(k); k.position=z.fogas_(s); E.tesz(k,H.csop([V(0,0,-.075),V(0,0,.085)],[.0075,.0065],12),E.an(Color(.05,.05,.055),.5)); for i in 19: var a:=(i-9)/9.0; E.tesz(k,H.cso([[V(0,0,.08),.0009],[V(a*.018,.002*cos(i*2.0),.15),.0009],[V(a*.050,.004*cos(i*2.0),.235),.0009]],3,5),E.an(Color(.80,.80,.82),.3,.8))
	var je:=[]; var be:=[]                                      # jobb: ride, és a pergő, ha ráér; bal: simítás és a többi pergő
	for q in A.ride: je.append([q[0],q[1],1])
	for q in A.pergo: var i:=idx(A.ride,q[0]+.06); var sz:bool=i>=0 and absf(A.ride[i][0]-q[0])<.09; (be if sz else je).append([q[0],q[1],0])
	je.sort_custom(func(a,b): return a[0]<b[0]); z.ad["je"]=je; z.ad["be"]=be; z.N=[]; for q in A.simit+A.pergo+A.ride: z.N.append([q[0],.4,0])
	z.N.sort_custom(func(a,b): return a[0]<b[0])
func cint(z:E)->void:
	var n:=Node3D.new(); z.root.add_child(n); allvany(n,0,.46,1.00); z.ad={"n":n}; var k:=Node3D.new(); n.add_child(k); k.position=V(0,1.03,.46); var r:=.235; E.tesz(k,H.forg([Vector2(r,-.012),Vector2(r*.55,.002),Vector2(r*.20,.010),Vector2(r*.13,.026),Vector2(0,.031)],56),E.an(Color(.93,.72,.33),.24,1.0)); E.tesz(k,H.forg([Vector2(0,.029),Vector2(r*.13,.024),Vector2(r*.20,.008),Vector2(r*.55,.0),Vector2(r,-.014)],56),E.an(Color(.93,.72,.33),.24,1.0)); E.tesz(k,H.gomb(.011,10),HA.ezust(),E.hely(0,.045,0)); z.ad["c"]=k
	for s in 2: bot(z,s,.25,H.gomb(.026,18),E.an(Color(.90,.86,.78),.98))
func uto(z:E)->void:
	var n:=Node3D.new(); z.root.add_child(n); var fa:=E.an(Color(.30,.12,.05),.3); var bor:=E.an(Color(.88,.83,.74),.65); var ac:=E.an(Color(.16,.165,.18),.38,.9); var kr:=HA.ezust(); z.ad={"n":n}
	var x:=Transform3D(Basis(Vector3.UP,-.60)*Basis(Vector3.BACK,PI/2),V(.68,.80,.64)); E.tesz(n,H.forg([Vector2(0,-.21),Vector2(.415,-.21),Vector2(.42,-.20),Vector2(.42,.20),Vector2(.415,.21)],60),fa,x); E.tesz(n,H.forg([Vector2(.415,.21),Vector2(0,.215)],60),bor,x); E.tesz(n,H.forg([Vector2(0,-.216),Vector2(.415,-.211)],60),bor,x); for e in [-1,1]: var to:=TorusMesh.new(); to.inner_radius=.410; to.outer_radius=.442; to.rings=60; E.tesz(n,to,E.an(Color(.12,.05,.03),.3),x*E.hely(0,e*.205,0))
	for s in [-1,1]: rud(n,V(.68+s*.14,.42,.44),V(.68+s*.18,.0,.34),.014,ac); rud(n,V(.68+s*.14,.42,.84),V(.68+s*.18,.0,.94),.014,ac); rud(n,V(.68+s*.14,.42,.44),V(.68+s*.14,.42,.84),.012,ac)
	E.tesz(n,H.forg([Vector2(0,-.15),Vector2(.165,-.15),Vector2(.17,-.145),Vector2(.17,.145),Vector2(.165,.15)],44),fa,E.hely(-.04,.76,.46)); E.tesz(n,H.forg([Vector2(.165,.15),Vector2(0,.153)],44),bor,E.hely(-.04,.76,.46)); allvany(n,-.04,.46,.62)
	E.tesz(n,H.forg([Vector2(.15,0),Vector2(.17,.05),Vector2(.17,.62),Vector2(.15,.66),Vector2(0,.66)],28),E.an(Color(.22,.12,.06),.75),E.hely(-.52,0,.42))
	E.tesz(n,H.racs(func(u,v): var q:float=u*TAU; var c:=cos(q); var s:=sin(q); var b:=lerpf(.055,.060,v) if v>.62 else lerpf(.075,.035,E.sm(v/.45)) ; var h:=.155 if v>.62 else lerpf(.12,.07,E.sm(v/.45)); return V(signf(s)*pow(absf(s),.3)*h+(.05*pow(maxf(0,s),6.0) if v>.62 else 0.0),v*.17,signf(c)*pow(absf(c),.3)*b),40,24),ac,E.hely(-.52,.66,.42)); E.tesz(n,H.doboz(V(.31,.012,.118)),ac,E.hely(-.52,.832,.42))
	E.tesz(n,H.forg([Vector2(.13,0),Vector2(.135,.004),Vector2(.135,.045),Vector2(.095,.050),Vector2(.080,.085),Vector2(.035,.088),Vector2(.033,.080)],40),E.an(Color(.30,.27,.25),.42,.9),E.hely(-.30,.86,.72)); allvany(n,-.30,.72,.86)
	z.ad["cel"]={"nagydob":x*V(.04,.218,.03),"fadob":V(-.04,.915,.44),"ullo":V(-.50,.842,.40),"vasdob":V(-.30,.950,.70)}
	bot(z,1,.27,H.gomb(.040,20),E.an(Color(.88,.84,.76),.98),.008); bot(z,0,.24,H.forg([Vector2(0,-.045),Vector2(.016,-.045),Vector2(.018,-.040),Vector2(.018,.040),Vector2(.016,.045),Vector2(0,.045)],20),E.an(Color(.30,.18,.09),.4),.0065)
	var q:=[]; for k in ["fadob","ullo","vasdob"]: for e in A[k]: q.append([e[0],e[1],k])
	q.sort_custom(func(a,b): return a[0]<b[0]); z.ad["je"]=q; z.N=[]; for e in q+A.nagydob: z.N.append([e[0],.4,0])
	z.N.sort_custom(func(a,b): return a[0]<b[0])
# ---- mozgás
const MARK:=[.55,1.15,.75]
func fg(a:float)->Array: return [.25+.9*a,.35+1.1*a,.2+.7*a]
func ny_(lista:Array,i:int)->bool: return lista.has(i)
const REZF:=[[],[2],[1],[1,2],[2,3],[1,3],[1,2,3]]
func rezf(m:int,par:Array,negy:=false)->Array:
	for p in par:
		if p>=m:
			var k:int=p-m
			if negy and k>=5: return [[4],[2,4],[1,4],[1,2,4],[2,3,4],[1,3,4],[1,2,3,4],[1,2,3,4],[1,2,3,4],[1,2,3,4],[1,2,3,4],[1,2,3,4]][mini(k-5,11)]
			return REZF[mini(k,6)]
	return []
func fafog(n:String,m:int)->Array:                          # hány lyuk van fogva fentről: 1–3 bal kéz, 4–6 jobb kéz
	if n=="szax": return [[1,2,3,4,5,6],[],[1,2,3,4,5,6],[1,2,3,4,5,6],[1,2,3,4,5],[1,2,3,4],[1,2,3,5],[1,2,3],[1,2,3],[1,2],[1,4],[1]][(m+14)%12]
	if n=="klarinet":
		var w:=m+2
		if w>84: w-=28
		elif w>70: w-=19
		return [[1,2,3,4,5,6],[1,2,3,4,5,6],[1,2,3,4,5],[1,2,3,4,5],[1,2,3,4],[1,2,3,5],[1,2,3],[1,2,3],[1,2],[1,2],[1],[],[1],[],[],[1],[1]][clampi(w-54,0,16)]
	var q:=m+12; if q>54: q-=12
	return [[1,2,3,4,5,6],[1,2,3,4,5,6],[1,2,3,4,5],[1,2,3,4,5],[1,2,3,4],[1,2,3,4],[1,2,3],[1,2,3],[1,2],[1,2],[1],[1],[]][clampi(q-41,0,12)]
func fukez(z:E,X:Transform3D,gy:Array,f:Vector3,d:Vector3,le:Array,tav:=.0)->void:     # két kéz egy álló csövön, hat lyukkal
	for s in [1,0]:
		var o:=0 if s==1 else 3; var k:float=z.K[s].x; var c:Vector3=(gy[o]+gy[o+1]+gy[o+2])/3.0; var old:=(d.cross(f)).normalized()*-1.0
		if old.x*k<0: old=-old
		var fd:=(-old*.80-f*.10+d*-.12).normalized(); var dn:=(-f*.92-old*.38).normalized(); var w:=Transform3D(E.bz(fd,-dn),c+old*(.098+tav)+f*.030-d*.004); var u:=[]
		u.append(c-f*(.034+.02*tav)-d*.012+old*.004)
		for i in 3: u.append(X*(gy[o+i]+f*lerpf(.011,.0015,nyom(z,o+i,1.0 if le.has(o+i+1) else 0.0))))
		u[0]=X*u[0]; u.append(X*(gy[o+2]+d*.036+old*.020+f*(.006))); z.kez(s,X*w,u,V(k*.9,-.75,-.15) if z.nev!="kfag" else V(k*1.0,-.5,-.2))
func leveg(N:Array,x:float)->float:                         # belégzés a frázis előtt
	var i:=idx(N,x); if i+1>=N.size(): return 0.0
	var h:float=N[i+1][0]-x; var g:float=N[i+1][0]-(N[i][0]+N[i][1] if i>=0 else -9.0); return E.g(h-.16,.16)*E.sm((g-.10)/.25)
func alap(z:E,b:float,w:float)->void:                       # közös élet: ringás, légzés, lábdobogás
	var p:=b*PI/2+z.faz*.15; var f:float=1.0 if z.nev in ["szax","trombita","klarinet"] else .7; var e:=.60+.40*w
	var tu:=1.0+.55*sin(b*PI/16+z.faz*2.0); var rz:=.034*sin(p)*e*f*tu; var rx:=(.022*sin(b*PI-.5)+.012*sin(b*TAU-.9))*e*f+.022*w*f; var ry:=.055*sin(p*.5+z.faz)*e*f; var le:=leveg(z.N,t) if z.nev in ["szax","trombita","klarinet","harsona","tuba","kfag"] else 0.0
	var B:=Basis.from_euler(V(rx-le*.035,ry,rz)); var c:=V(0,.95,0); z.fel.transform=Transform3D(B,c-B*c+V(.018*sin(p)*e*f,-z.uld-(.010*absf(sin(b*PI/2))*e if not z.ul else 0.0),0)); z.tor.scale=V(1+.018*le,1+.012*le,1+.05*le); z.tor.position=V(0,.92+.004*le,0)
	z.fej.rotation=V(0,0,0); var l:=1 if z.nev!="klarinet" else 0; var lp:=pow(maxf(0,cos(b*TAU*.5)),6.0); if z.labf.size()>1: z.labf[l].rotation.x=-.16*lp*(.4+.6*w)
func atmen(z:E,j:int,cel:float,k:float)->float:             # kézváltás: mindig onnan indul, ahol a kéz épp van
	if z.ad.get("jj",-9)!=j: z.ad["y0"]=z.ad.get("yy",cel) if kep.size()==0 else cel; z.ad["jj"]=j
	var y:float=lerpf(z.ad.y0,cel,E.sm(k)); z.ad["yy"]=y; return y
func sima(z:E,k:String,cel:float,r:float)->float:           # lágy követés
	var v:float=z.ad.get(k,cel) if kep.size()==0 else cel; var s:float=z.ad.get(k+"_s",0.0); s=lerpf(s,(cel-v)*r,.35); v+=s; z.ad[k]=v; z.ad[k+"_s"]=s; return v
func nyom(z:E,i:int,cel:float)->float:                      # a billentyű nem ugrik, hanem lemegy (kb. 40 ezredmásodperc)
	var k:="ny%d"%i; var v:float=z.ad.get(k,cel); if kep.size()>0: v=cel
	v=lerpf(v,cel,.62); z.ad[k]=v; return v
func bizt(N:Array)->Array: var m:=most(N,t); return m
func mozog(z:E)->void:
	var b:=ub(t); var n:=z.nev; var w:=akt(z.N,t); alap(z,b,w); var X:Transform3D; var sz:=z.M+V(0,0,.006); var dy:=V(0,z.M.y-1.567,z.M.z-.118); z.pucc=w if n in ["trombita","harsona","tuba","szax","klarinet","kfag"] else 0.0
	match n:
		"trombita":
			var m:=most(z.N,t); var le:=rezf(m[0],[58,65,70,74,77,82,86]) if w>.5 else []; X=Transform3D(Basis(Vector3.RIGHT,.13),sz); var X0:=Transform3D(Basis(Vector3.UP,-.55)*Basis(Vector3.RIGHT,1.02),V(.02,1.27,.225)+dy); X=X0.interpolate_with(X,E.sm(w)); z.inst.transform=X; z.ad.d.visible=t<122.5
			var ny:=[]; for i in 3: ny.append(nyom(z,i,1.0 if le.has(i+1) else 0.0)); z.ad.gomb[i].position.y=.046-.0145*ny[i]
			var u:=[X*V(-.012,-.030,.219)]; for i in 3: u.append(X*(V(.011,.0540-.0145*ny[i],.206+i*.0265)))
			u.append(X*V(-.010,.030,.292)); z.kez(0,X*Transform3D(E.bz(V(.74,.20,.50),V(-.30,.92,.10)),V(-.078,.012,.168)),u,V(-.75,-1.0,.05))
			z.kez(1,X*Transform3D(E.bz(V(-.10,.30,.95),V(.95,.05,.1)),V(.049,-.078,.125)),[X*V(-.004,-.010,.196),X*V(-.004,-.026,.262),X*V(-.006,-.046,.262),X*V(-.006,-.066,.260),X*V(-.004,-.084,.250)],V(.85,-.7,-.1))
			z.fej.rotation.x=.05
		"harsona":
			var i:=idx(z.N,t); var a:=poz(z.N[maxi(i,0)][2]); var c:=a
			if i+1<z.N.size(): var k:=poz(z.N[i+1][2]); var h:float=z.N[i+1][0]-t; c=lerpf(a,k,E.sm(1-h/.13))
			X=Transform3D(Basis(Vector3.RIGHT,.17),sz); var X0:=Transform3D(Basis(Vector3.UP,-.10)*Basis(Vector3.RIGHT,.62),V(-.01,1.38,.17)+dy); X=X0.interpolate_with(X,E.sm(w)); z.inst.transform=X; var ki:=c*w; z.ad.k.position.z=ki; var bz_:=.158+ki; z.tor.rotation.y=.16*ki/.45; z.fel.rotation.x+=.10*ki
			z.kez(0,X*Transform3D(E.bz(V(.50,.42,.55),V(-.75,.25,.55)),V(-.062,-.092,bz_-.062)),[X*V(.012,-.030,bz_-.010),X*V(.006,-.020,bz_+.011),X*V(.006,-.046,bz_+.011),fg(.75),fg(.85)],V(-.8,-.75,.0))
			z.kez(1,X*Transform3D(E.bz(V(-.25,.62,.70),V(.80,.10,-.45)),V(.052,-.125,.022)),[X*V(.012,-.040,.030),X*V(.002,.014,.060),fg(.85),fg(.9),fg(.95)],V(.95,-.55,-.2))
		"szax":
			X=Transform3D(Basis(Vector3.RIGHT,.02),sz); var X0:=Transform3D(Basis(Vector3.RIGHT,.16)*Basis(Vector3.BACK,.05),V(-.03,1.42,.165)+dy); X=X0.interpolate_with(X,E.sm(w)); z.inst.transform=X; fukez(z,X,z.ad.gy,z.ad.f,z.ad.dir,fafog(n,most(z.N,t)[0]) if w>.5 else [1,2,4])
		"klarinet":
			X=Transform3D(Basis.IDENTITY,sz); var X0:=Transform3D(Basis(Vector3.RIGHT,.42),V(0,1.33,.16)+dy); X=X0.interpolate_with(X,E.sm(w)); z.inst.transform=X; fukez(z,X,z.ad.gy,z.ad.f,z.ad.dir,fafog(n,most(z.N,t)[0]) if w>.5 else [1,2,3]); z.fej.rotation.x=.04
		"tuba":
			X=Transform3D(Basis(Vector3.RIGHT,-.02),sz+V(0,0,.004)); z.inst.transform=X; var le:=rezf(most(z.N,t)[0],[22,34,41,46,50,53,58],true) if w>.5 else []; var u:=[X*V(.074,-.295,.262)]
			for i in 4: var v:=nyom(z,i,1.0 if le.has(i+1) else 0.0); z.ad.gomb[i].position.y=-.158-.018*v; u.append(X*V(.046-i*.028,-.2570-.018*v,.274))
			z.kez(0,X*Transform3D(E.bz(V(.10,-.30,.95),V(0,.95,.3)),V(.004,-.192,.170)),u,V(-1.0,-.35,.1)); z.kez(1,X*Transform3D(E.bz(V(-.55,.25,.75),V(.75,.1,.6)),V(.262,-.24,.170)),[fg(.5),fg(.75),fg(.8),fg(.85),fg(.9)],V(1,-.5,-.1))
		"kfag":
			X=z.fel.transform.affine_inverse()*z.inst.transform; fukez(z,X,z.ad.gy,z.ad.f,z.ad.dir,fafog(n,most(z.N,t)[0]) if w>.5 else [1,2,3]); esz(z,X)
		"bogo": bogo(z,w)
		"hegedu": hegedu(z,w)
		"zongora": zong(z,w)
		"marimba": mar(z,w)
		"dob": dobos(z)
		"cint": cinto(z)
		"uto": utos(z)
	var c:Vector3=nez
	if n in ["tuba","kfag"]: c=z.root.global_transform*V(.1,.9,1.2)
	if n in ["marimba","uto","dob","cint"]: c=z.root.global_transform*V(.0,.85,.55)
	if n=="bogo" or n=="hegedu": c=z.root.global_transform*V(.35,1.35,.7)
	if n=="zongora": c=z.root.global_transform*V(.0,.75,.5)
	if n in ["szax","trombita","klarinet","harsona"]: c=z.root.global_transform*V(.0,1.0,2.6)
	if n!="zongora": z.fej.rotation.x+=.040*pow(maxf(0,cos(b*PI)),3.0)*(1.0 if w<.5 or n in ["bogo","dob","marimba","uto","cint"] else .25)
	var sol:="" ; for v in VAGAS: if v[0]<=t+.001: sol=v[7]
	if n in ["szax","trombita","klarinet","harsona","hegedu","kfag","cint","uto"]:
		var fy:=0.0
		if sol!="" and sol!=n and w<.3 and Z.has(sol): var d:Vector3=z.root.global_transform.affine_inverse()*(Z[sol].root.global_position+V(0,1.45,0))-V(0,1.5,0); fy=clampf(atan2(d.x,maxf(d.z,-.2)),-1.0,1.0)*.62; c=Z[sol].root.global_position+V(0,1.35,.2)
		z.fej.rotation.y+=sima(z,"fy",fy,.10)
	z.arc(t,c)
func esz(z:E,X:Transform3D)->void:                          # a kontrafagott vékony fém csöve a hangszertől a szájig
	if not z.ad.has("es"): var m:=MeshInstance3D.new(); m.material_override=HA.ezust(); z.fel.add_child(m); z.ad["es"]=m
	var a:=X*V(.034,1.155,0); var c:=z.M; z.ad.es.mesh=H.cso([[a,.0062],[a+V(0,.055,.004),.0056],[a.lerp(c,.45)+V(.012,.040,.060),.0050],[a.lerp(c,.80)+V(0,.012,.055),.0042],[c+V(0,-.004,.028),.0036],[c+V(0,0,-.004),.0034]],6,10)
func poz(m:int)->float:                                     # harsona: a tolóka valódi állása a hanghoz (méter); a legtávolabbiakat a kvartváltóval fújja
	for p in [46,53,58,62,65]:
		if p>=m:
			var k:int=p-m
			if k>=5: k-=5
			return [0.0,.080,.165,.255,.350][k]
	return 0.0
func gorb(a:float,b:float,k:float)->float: return lerpf(a,b,E.sm(k))
func hurok(z:E,h:int,y:float,rez:float,vil:float)->void:    # négy húr; a megpendített széles, elmosódott
	for s in 4:
		var m:MeshInstance3D=z.ad.hur[s]; var a:Vector3=HA.hurp(z.ad,s,z.ad.labz); var b:Vector3=HA.hurp(z.ad,s,z.ad.men); var r:=(.0016 if z.ad.h>1 else .0005)*(1.35-.2*s); if s==h: b=HA.hurp(z.ad,s,y) if y<z.ad.men-.001 else b
		m.transform=Transform3D(E.bz(b-a,Vector3.UP)*Basis(Vector3.RIGHT,PI/2),(a+b)/2); m.scale=V(r+(rez if s==h else 0.0),(b-a).length(),r)
func bogo(z:E,w:float)->void:
	var X:=z.fel.transform.affine_inverse()*z.inst.transform; var N:Array=z.N; var i:=idx(N,t+.11); var j:=maxi(i,0); var f:=fogas(N[j][2],[28,33,38,43],1.06,z.ad); var k:=clampf((t+.11-N[j][0])/.12,0,1); var y:=atmen(z,j,f[1] if f[2]>0 else z.ad.get("yy",1.30),k); i=idx(N,t+.05); j=maxi(i,0); f=fogas(N[j][2],[28,33,38,43],1.06,z.ad); var kez:=clampf(y,.86,1.47); var dt:float=t-N[j][0]; var sz:=dt>=0
	hurok(z,f[0],f[1] if f[2]>0 else 9.0,.0075*exp(-dt/.45)*(1.0 if sz else 0.0),0)
	var c:=V(0,kez+.012,z.ad.zm); var u:=[X*V(-.004,kez-.012,.045)]
	for q in 4: var yy:=kez+.040-q*.034; var le:bool=(q==3 or q==1) and f[2]>0; var hp:Vector3=HA.hurp(z.ad,clampi(f[0],0,3),yy); u.append(X*(hp+V(0,0,.004 if le and k>.7 else .016)))
	z.kez(1,X*Transform3D(E.bz(V(-.86,-.02,.42),V(.45,.10,.88)),c+V(.088,-.012,.004)),u,V(1.0,-.15,-.25))
	var pi_:=i+1 if i+1<N.size() and N[i+1][0]-t<.30 else j; var hs:int=fogas(N[pi_][2],[28,33,38,43],1.06,z.ad)[0]; var e:=ut(N,t,.16,.10); var P:Vector3=HA.hurp(z.ad,hs,.80); var le2:=P+V(-.016-.020*(1-e) if dt<.12 and sz else .014*(1-e)+.008*e-.010,.0,.003+.018*e)
	var wr:=P+V(-.135,.085,.045+.012*e); z.kez(0,X*Transform3D(E.bz(V(.80,-.52,-.05),V(-.15,.10,.98)),wr),[X*(P+V(-.055,.045,.006)),X*le2,X*(le2+V(-.004,-.020,.006)),fg(.45),fg(.5)],V(-1.0,-.05,.15)); z.fej.rotation=V(.10,.24,.04)
func fogas(m:int,h:Array,L:float,b:Dictionary)->Array:       # melyik húr, hol kell lefogni: [húr, y, hány félhang]
	var s:=0
	for i in 4: if h[i]<=m: s=i
	if s>0 and m==h[s] and false: s-=1
	return [s,b.men-(b.men-b.labz)*(1-pow(2.0,-(m-h[s])/12.0)),m-h[s]]
func hegedu(z:E,w:float)->void:
	var a:=V(.66,-.10,.74).normalized(); var fl:=V(-.30,.92,.24); fl=(fl-a*fl.dot(a)).normalized(); var X:=Transform3D(Basis(a.cross(fl),a,fl),V(.050,z.M.y-.095,.075)); var ah:=V(-.10,.985,.12).normalized(); var nh:=V(-.30,.10,.95); nh=(nh-ah*nh.dot(ah)).normalized(); var X0:=Transform3D(Basis(ah.cross(nh),ah,nh),V(.17,.93,.17)); X=X0.interpolate_with(X,E.sm(w)); z.inst.transform=X
	var N:Array=z.N; var i:=idx(N,t+.12); var j:=maxi(i,0); var f:=fogas(N[j][2],[55,62,69,76],.292,z.ad); var y:=atmen(z,j,clampf(f[1],.345,.470),(t+.12-N[j][0])/.13); i=idx(N,t+.05); j=maxi(i,0); f=fogas(N[j][2],[55,62,69,76],.292,z.ad); var dt:float=t-N[j][0]; hurok(z,f[0],f[1] if f[2]>0 else 9.0,.0022*exp(-dt/.18)*(1.0 if dt>=0 else 0.0),0); var u:=[X*V(.018 if false else -.020,y+.010,z.ad.zm-.016)]
	for q in 4: var yy:=y+.026-q*.018; var hp:Vector3=HA.hurp(z.ad,f[0],yy); u.append(X*(hp+V(0,0,.004 if q==1 and dt>-.05 else .013)))
	z.kez(1,X*Transform3D(E.bz(V(-.62,-.25,.74),V(.80,-.10,.55)),V(.056,y+.022,z.ad.zm-.062)),u,V(.10,-1.0,.10)); var e:=ut(N,t,.12,.08); var P:Vector3=HA.hurp(z.ad,f[0],.262); var wr:=P+V(-.050,-.052,.075); var W:=X*Transform3D(E.bz(V(.50,.42,-.42),V(-.35,.25,.90)),wr); var W0:=Transform3D(E.bz(V(.15,-.95,.25),V(-.9,0,.1)),V(-.235,.93,.10)); var ww:=E.sm(w); W=W0.interpolate_with(W,ww)
	z.kez(0,W,[fg(.3) if ww<.9 else X*(P+V(-.030,.030,.002)),fg(.35) if ww<.9 else X*(P+V(.006*(1-e)-.004,0,.002+.016*e)),fg(.4),fg(.5),fg(.55)],V(-.9,-.6,-.1)); z.fej.rotation=V(.10*ww,.34*ww,-.10*ww)
func zong(z:E,w:float)->void:
	for m in z.ad.bil: z.ad.bil[m].k.rotation.x=0.0
	for s in 2:
		var N:Array=z.ad.k[s]; var i:=idx(N,t); var kv:=mini(i+1,N.size()-1); var a:Array=N[maxi(i,0)]; var b:Array=N[kv]; var h:float=b[0]-t; var ho:=t-float(a[0]); var tart:bool=i>=0 and ho<minf(a[1],.9); var k:=E.sm(1-(h-.03)/.22) if not tart or h<.25 else 0.0; var pa:=kozep(z,a[2]); var pb:=kozep(z,b[2]); var c:=pa.lerp(pb,k); var fel:=.0 if tart and h>.10 else .032*sin(PI*clampf((h if h<.3 else .15)/.3,0,1))+.006
		if h>1.5 and not tart: fel=.02
		var cel:Array=b[2] if k>.5 else a[2]; var X:=z.fel.transform.affine_inverse(); var kx:float=z.K[s].x; var u:=[null,null,null,null,null]; var uj_:Array=[[0,4],[0,2,4],[0,1,2,4]][clampi(cel.size()-2,0,2)] if cel.size()>1 else [1]; var so:=cel.duplicate(); if s==1: so.reverse()
		for q in 5: var x:=c.x-kx*(q-2)*-.0225; u[q]=X*V(c.x+kx*(2-q)*.0225,.748+fel,.405+(.0 if q in [1,2,3] else -.028))
		for q in mini(so.size(),uj_.size()): var bi:Dictionary=z.ad.bil[so[q]]; u[uj_[q]]=X*(bi.p+V(0,(-.006 if tart and k<.5 else .010)+fel*.8,0))
		if tart and k<.5: for m in a[2]: z.ad.bil[m].k.rotation.x=.030
		z.kez(s,X*Transform3D(E.bz(V(kx*.05,-.10,1),Vector3.UP),V(c.x+kx*.004,.800+fel,.262)),u,V(kx*.9,-.5,-.2))
	z.fej.rotation=V(.16,.1,0)
func kozep(z:E,l:Array)->Vector3:
	var c:=Vector3.ZERO; for m in l: c+=z.ad.bil[m].p
	return c/l.size()
func utes(z:E,s:int,N:Array,cel:Callable,mag:float,pih:Vector3,dolt:=.20,kony:=.0)->void:     # verő: a feje pontosan a leütéskor ér le
	var i:=idx(N,t); var L:float=z.ad["bot%d"%s]; var a:Vector3=cel.call(N[i]) if i>=0 else pih; var b:Vector3=cel.call(N[i+1]) if i+1<N.size() else pih; var h:float=N[i+1][0]-t if i+1<N.size() else 9.0; var el:float=t-N[i][0] if i>=0 else 9.0
	if el>1.3: a=a.lerp(pih,E.sm((el-1.3)/.6))
	var kk:=minf(.45,h+el); var k:=E.sm(1-h/maxf(kk,.05)); var p:=a.lerp(b,k); var ke:=ut(N,t,.13,.07); var iv:=mag*ke*(minf(1.0,(h+el)/.30)) if h<1.2 or el<1.3 else mag*.5
	p.y+=iv; var x:float=z.K[s].x; var ny_:=dolt+iv*1.6; var ir:=V(-x*.22,-sin(ny_*.55)-.05+iv*1.4,1).normalized(); ir=V(-x*.22,-.30+iv*2.4,1).normalized(); var fogp:=p-ir*L; var X:=z.fel.transform.affine_inverse(); var B:=E.bz(ir,V(x*.35,1,0)); z.kez(s,X*Transform3D(B,fogp-B*z.fogas_(s)),[[.35,.55,.2,-x*.35],fg(.55),fg(.72),fg(.80),fg(.86)],V(x*1.0,-.55,-.25))
func mar(z:E,w:float)->void:
	var X:Vector3=z.ad.n.position; var c:=0.0; var n:=0.0
	for s in 2: var N:Array=z.ad.ut[s]; var i:=idx(N,t+.25); for q in range(maxi(i-2,0),mini(i+3,N.size())): var g:=E.g(N[q][0]-t-.15,.7); c+=z.ad.b[int(N[q][2])].p.x*g; n+=g
	var x:=(c/n if n>.05 else 0.1); x=clampf(x*.85,-.8,.8); if n<=.05: x=z.ad.get("cx",.1)
	z.ad["cx"]=x; x=sima(z,"x",x,.16); z.fel.position.x+=x*.6; z.root.position.x=z.ad.get("rx",z.root.position.x)
	for s in 2: utes(z,s,z.ad.ut[s],func(q): return z.ad.b[int(q[2])].p+X,.115,V(x+(.17 if s==1 else -.17),1.06,X.z+.10))
	z.fej.rotation=V(.24,0,0)
func dobos(z:E)->void:
	var X:=z.fel.transform.affine_inverse(); var b:=ub(t); var P:=V(.06,.735,.46); var i:=idx(A.simit,t); var a:=E.sm(1.4-minf(t-(A.simit[i][0] if i>=0 else -9.0),9.0)); var B:=Basis(Vector3.RIGHT,.06)
	for s in 2:
		var x:float=z.K[s].x; var p:Vector3; var ir:Vector3
		if s==1: var fi:=b*PI; var N:Array=z.ad.be; var u:=1-ut(N,t,.10,.07); var r:=.075*(1-.6*u); p=P+B*V(.045+cos(fi)*r,.006+.0*u,sin(fi)*r+.010); var fel:=.05*(1-a)+.055*ut2(N,t); p.y+=fel; ir=V(-.52,-.30,.62).normalized()
		else:
			var N:Array=z.ad.je; var j:=idx(N,t)
			var c:=func(q): return V(-.40,1.035,.66) if q[2]==1 else P+B*V(-.050,.006,.02)
			var q0:Vector3=c.call(N[j]) if j>=0 else V(-.26,.86,.50); var q1:Vector3=c.call(N[j+1]) if j+1<N.size() else V(-.26,.86,.50); var h:float=N[j+1][0]-t if j+1<N.size() else 9.0; var e:float=t-N[j][0] if j>=0 else 9.0; var k:=E.sm(1-h/clampf(h+e,.05,.40)); p=q0.lerp(q1,k); p.y+=.075*ut(N,t,.11,.07)*minf(1.0,(h+e)/.28); ir=V(.10,-.26,.95).lerp(V(.42,-.30,.75),clampf((1.0-p.y)/.25,0,1)).normalized()
		var fogp:=p-ir*.215; var BB:=E.bz(ir,V(x*.3,1,0)); z.kez(s,X*Transform3D(BB,fogp-BB*z.fogas_(s)),[[.35,.55,.2,-x*.35],fg(.55),fg(.72),fg(.80),fg(.86)],V(x*1.0,-.6,-.2))
	var hh:=1-ut(A.lab,t,.09,.12); z.ad.hh.position.y=.905-.030*hh; z.labf[1].rotation.x=-.20*(1-hh); z.labf[0].rotation.x=-.20*ut(A.dob,t,.09,.10); var ri:=idx(A.ride,t); var rt:float=t-A.ride[ri][0] if ri>=0 else 9.0; z.ad.ride.rotation=V(-.22+.050*exp(-rt/.35)*sin(rt*21),0,-.12+.03*exp(-rt/.35)*sin(rt*17)); z.fej.rotation=V(.14,-.10+.10*sin(b*PI/4),0)
func ut2(N:Array,x:float)->float:                           # emelés közvetlenül az ütés előtt
	var i:=idx(N,x); if i+1>=N.size(): return 0.0
	var h:float=N[i+1][0]-x; return E.sm(h/.07)*E.sm((.26-h)/.14)
func cinto(z:E)->void:
	var k:=clampi(int(t*30),0,A.cint.size()-2); var r:float=pow(clampf(lerpf(A.cint[k],A.cint[k+1],fposmod(t*30,1.0)),0,1),.6); var kv:=0.0; for q in range(k,mini(k+45,A.cint.size())): kv=maxf(kv,A.cint[q])
	var w:=E.sm(kv*18); z.ad["w"]=lerpf(z.ad.get("w",0.0),w,.12); w=z.ad.w; var X:=z.fel.transform.affine_inverse()
	for s in 2: var x:float=z.K[s].x; var u:=absf(sin(t*PI*5.2+s*PI/2)); var p:=V(x*.165,1.028+.012,.46+.02).lerp(V(x*.20,1.12,.40),1-w); p.y+=(.012+.060*r)*u*w; var ir:=V(-x*.30,-.24+(.010+.05*r)*u*3.0,.92).normalized(); var B:=E.bz(ir,V(x*.3,1,0)); z.kez(s,X*Transform3D(B,p-ir*.25-B*z.fogas_(s)),[[.35,.55,.2,-x*.35],fg(.55),fg(.72),fg(.80),fg(.86)],V(x,-.6,-.2))
	z.ad.c.rotation=V(.030*r*sin(t*23.0),0,.040*r*sin(t*19.0)); z.fej.rotation=V(.18,0,0)
func utos(z:E)->void:
	var c:Dictionary=z.ad.cel; nagyd(z,c.nagydob); utes(z,0,z.ad.je,func(q): return c[q[2]],.17,V(-.22,1.06,.42)); z.fej.rotation=V(.16,.12 if ut2(A.nagydob,t)>0 else -.06,0)
func nagyd(z:E,P:Vector3)->void:                            # a nagydobot oldalról, vízszintes lendülettel üti
	var e:=ut(A.nagydob,t,.17,.12); var ir:=V(.80,-.14,.56).normalized(); var p:=P-ir*(.045+.15*e)+V(0,.03*e,0); var B:=E.bz(ir,V(-.1,1,0)); var X:=z.fel.transform.affine_inverse(); z.kez(1,X*Transform3D(B,p-ir*.27-B*z.fogas_(1)),[[.35,.55,.2,-.35],fg(.55),fg(.72),fg(.80),fg(.86)],V(.5,-1,-.3))
func orak()->void:
	var b:=ub(t); ora.p.rotation.z=.17*cos(b*PI); var i:=idx(A.ora,t); var k:float=t-A.ora[maxi(i,0)][0]; var f:=(i+1-exp(-k/.03))*TAU/60.0; ora.m.rotation.z=-f-.6; ora.h.rotation.z=-1.05-f/12
# ---- kamera: [kezdet, [honnan, mire], [honnan, mire], látószög]
var mt:=0; var cp:=0
# [kezdet, honnan, hova néz, a végén honnan, hova néz, látószög elöl-hátul, ki kap követőfényt]
var VAGAS:=[
	[0.0,V(-.05,2.9,.7),V(-.05,2.86,-2.6),V(-.05,2.75,1.6),V(-.05,2.55,-2.6),30.0,32.0,""],
	[109.0,V(1.75,1.58,3.30),V(.80,1.50,1.80),V(1.45,1.60,3.15),V(.82,1.52,1.80),30.0,29.0,"trombita"],
	[112.8,V(-1.70,1.50,3.75),V(-.42,1.34,1.85),V(-1.15,1.56,3.45),V(-.42,1.40,1.85),33.0,31.0,"szax"],
	[116.6,V(-1.05,1.42,2.85),V(-.50,1.20,1.95),V(-.62,1.36,2.80),V(-.50,1.26,1.95),32.0,30.0,"szax"],
	[119.5,V(1.62,1.80,1.95),V(1.50,.98,-.05),V(1.42,1.66,1.60),V(1.50,1.02,-.05),44.0,44.0,"dob"],
	[122.4,V(.75,1.50,3.35),V(-.52,1.42,1.60),V(.45,1.56,3.30),V(-.52,1.42,1.60),34.0,32.0,"szax"],
	[125.4,V(2.15,1.45,2.35),V(3.08,1.27,.85),V(2.35,1.45,2.10),V(3.08,1.27,.85),42.0,40.0,"bogo"],
	[128.2,V(.25,1.10,8.9),V(0,1.22,0),V(0,1.45,7.0),V(0,1.24,0),36.0,37.0,""],
	[132.1,V(2.75,1.10,3.70),V(1.35,1.42,1.45),V(2.35,1.15,3.60),V(1.35,1.45,1.45),37.0,35.0,"trombita"],
	[135.0,V(3.15,2.05,.75),V(2.25,1.50,-1.65),V(2.85,2.00,.65),V(2.25,1.50,-1.65),42.0,40.0,"uto"],
	[137.0,V(-1.12,1.62,2.05),V(-.72,1.15,.05),V(-1.08,1.55,1.65),V(-.74,1.18,.05),48.0,50.0,"tuba"],
	[139.5,V(-4.7,2.70,5.8),V(.25,1.05,.2),V(-3.3,2.35,5.9),V(.15,1.10,.2),40.0,40.0,""],
	[142.6,V(-2.65,1.48,3.15),V(-1.70,1.30,1.55),V(-2.30,1.52,3.00),V(-1.70,1.32,1.55),32.0,30.0,"klarinet"],
	[147.4,V(.65,1.45,3.50),V(-.40,1.38,1.85),V(.30,1.52,3.30),V(-.40,1.40,1.85),32.0,30.0,"szax"],
	[151.2,V(-.98,1.60,2.00),V(-1.36,1.18,.20),V(-1.12,1.52,1.72),V(-1.38,1.22,.20),42.0,40.0,"kfag"],
	[155.2,V(-.05,2.45,1.7),V(-.05,2.45,-2.6),V(-.05,2.97,.35),V(-.05,3.02,-2.6),34.0,29.0,""]]
func kamera()->void:
	if kep.size()>0 and kep[mini(var_,kep.size()-1)].contains("@"):
		var q:=[]
		for s in kep[mini(var_,kep.size()-1)].get_slice("@",1).split(","): q.append(float(s))
		cam.look_at_from_position(V(q[0],q[1],q[2]),V(q[3],q[4],q[5])); cam.fov=q[6]; return
	var i:=0
	for k in VAGAS.size(): if VAGAS[k][0]<=t+.001: i=k
	var v:Array=VAGAS[i]; var vege:float=VAGAS[i+1][0] if i+1<VAGAS.size() else 160.1; var u:=clampf((t-v[0])/(vege-v[0]),0,1); u=lerpf(u,E.sm(u),.35); var h:=V(sin(t*.83+i)+.5*sin(t*1.9),sin(t*.71+2+i)+.5*sin(t*1.63),0)*.0045
	cam.look_at_from_position((v[1] as Vector3).lerp(v[3],u)+h,(v[2] as Vector3).lerp(v[4],u)+h*.4); cam.fov=lerpf(v[5],v[6],u)
	if v[7]!="": var c:Vector3=Z[v[7]].root.global_position+V(0,1.15,0); fokusz.look_at_from_position(V(c.x*.6+.8,5.4,c.z+5.2),c); fokusz.light_energy=2.6
	else: fokusz.light_energy=0.0
func _process(_d)->bool:
	if kep.size()>0:
		if kepk==0: if var_>=kep.size(): return true
		if kepk==0: t=float(kep[var_].get_slice("@",0))
		frissit(); kepk+=1
		if kepk>=4: root.get_texture().get_image().save_png("res://../kepek/k_%d.png"%var_); kepk=0; var_+=1
		return false
	var m0:=Time.get_ticks_msec(); if arg("mer")=="1": print("KK ",ny," ",m0-mt," cpu ",cp," obj ",Performance.get_monitor(Performance.OBJECT_COUNT)," prim ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	mt=m0; t=t0+ny/fpsz; ny+=1; frissit(); cp=Time.get_ticks_msec()-m0; return t>=t1
var elo:={}
func ugras()->void:                                           # megkeresi, hol ugrik valami két képkocka között
	for n in Z:
		var z:E=Z[n]; var p:={}
		for s in 2: p["kez%d"%s]=(z.K[s].k as Node3D).global_position; p["kony%d"%s]=(z.K[s].b as Node3D).global_position; for i in 5: p["ujj%d%d"%[s,i]]=(z.K[s].u[i][2] as Node3D).global_position
		p["fej"]=z.fej.global_transform*V(0,.1,.1)
		if z.inst!=null: p["hsz"]=z.inst.global_transform*V(0,.1,.3)
		for k in p:
			var id:String=n+" "+k; var q:Array=elo.get(id,[p[k],V(0,0,0)]); var v:Vector3=p[k]-q[0]; var g:float=(v-(q[1] as Vector3)).length()
			if ny>3 and g>.075: print("UGR ",snappedf(t,.01)," ",id," ",snappedf(g*100,.1)," cm")
			elo[id]=[p[k],v]
func frissit()->void:
	for n in Z: mozog(Z[n])
	orak(); kamera()
	if arg("ugr")=="1": ugras()
	if kep.size()>0 and kepk==1: for n in Z: if Z[n].hiba>0: print(kep[var_].get_slice("@",0)," ",n," nem éri el: ",snappedf(Z[n].hiba,.001)); Z[n].hiba=0
	if kep.size()>0 and kepk==1: for n in Z:
		var ki:=""
		for k in Z[n].ujh: if Z[n].ujh[k]>.010: ki+=" %s:%.0f"%[k,Z[n].ujh[k]*1000]
		Z[n].ujh={}
		if ki!="": print("UJJ ",kep[var_].get_slice("@",0)," ",n,ki)
	if kep.size()>0 and kepk==1 and var_==0: for n in Z: print("CSAV ",n," jobb ",snappedf(rad_to_deg(Z[n].K[0].tk),1)," bal ",snappedf(rad_to_deg(Z[n].K[1].tk),1))
