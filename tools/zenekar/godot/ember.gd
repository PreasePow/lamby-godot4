# Egy valósághű zenész: CC0-s MakeHuman-test ruhával, hajjal; lapos csontváz, amit a kiszámolt mozdulatok állítanak
const H:=preload("res://h.gd")
var nev:=""; var root:=Node3D.new(); var fel:=Node3D.new(); var fej:=Node3D.new(); var inst:Node3D; var ul:=false; var par:={}; var faz:=0.0; var N:=[]; var K:=[{},{}]; var labf:=[]; var ad:={}; var hiba:=0.0; var tor:=Node3D.new()
var I:={}; var M:=Vector3.ZERO; var uld:=0.0; var csv:Skeleton3D; var rest:=[]; var ci:={}; var alakos:=[]; var gaz:=Vector2.ZERO; var pucc:=0.0; var csuk:=0.0
static var _m:={}
static func an(c:Color,r:=.6,m:=0.0,vc:=false)->StandardMaterial3D:
	var k:=[c,r,m,vc]
	if not _m.has(k): var s:=StandardMaterial3D.new(); s.albedo_color=c; s.roughness=r; s.metallic=m; s.vertex_color_use_as_albedo=vc; s.vertex_color_is_srgb=true; s.metallic_specular=.5; _m[k]=s
	return _m[k]
static func tesz(p:Node3D,me:Mesh,a:Material,x:=Transform3D.IDENTITY)->MeshInstance3D:
	var i:=MeshInstance3D.new(); i.mesh=me; i.material_override=a; i.transform=x; p.add_child(i); return i
static var _r:Shader
static func ruha(ing:Color,mell:Color,nyak:Color,nyakk:bool,egy:bool)->ShaderMaterial:     # mellény, V-kivágás, nyakkendő: képpontra éles, mert a shader rajzolja
	if _r==null: _r=Shader.new(); _r.code="shader_type spatial; uniform vec3 ing:source_color; uniform vec3 mell:source_color; uniform vec3 nyak:source_color; uniform float nk; uniform float egy; varying vec3 p; void vertex(){p=VERTEX;} void fragment(){float y=p.y+.92; float a=abs(p.x); float w=clamp((y-1.17)*.30,0.0,.078); float e=fwidth(p.x)+.0004; vec3 c=mell; if(p.z>0.0&&egy<.5){float v=(1.0-smoothstep(w-e,w+e,a))*step(1.171,y); float sz=(1.0-smoothstep(w+.006-e,w+.006+e,a)); c=mix(c,mell*.55,sz); c=mix(c,ing,v); c*=1.0-.45*(1.0-smoothstep(.0008,.0008+e,a))*step(y,1.17); float kw=y>1.415?.017:mix(.020,.011,smoothstep(1.18,1.40,y)); c=mix(c,nyak*(y>1.40&&y<1.412?.6:1.0),(1.0-smoothstep(kw-e,kw+e,a))*nk*v);} c=mix(c,egy>.5?mell*1.08:ing,smoothstep(1.455,1.458,y)); ALBEDO=c; ROUGHNESS=.86; SPECULAR=.25;}"
	var m:=ShaderMaterial.new(); m.shader=_r; m.set_shader_parameter("ing",ing); m.set_shader_parameter("mell",mell); m.set_shader_parameter("nyak",nyak); m.set_shader_parameter("nk",1.0 if nyakk else 0.0); m.set_shader_parameter("egy",1.0 if egy else 0.0); return m
static func hely(x:float,y:float,z:float,rx:=0.0,ry:=0.0,rz:=0.0)->Transform3D: return Transform3D(Basis.from_euler(Vector3(rx,ry,rz)),Vector3(x,y,z))
static func bz(z:Vector3,up:Vector3)->Basis:
	z=z.normalized(); var x:=up.cross(z); x=x.normalized() if x.length()>1e-5 else Vector3.RIGHT; return Basis(x,z.cross(x),z)
static func sm(x:float)->float: x=clampf(x,0,1); return x*x*(3-2*x)
static func g(x:float,s:float)->float: return exp(-(x/s)*(x/s))
static func gd(u:float,v:float)->Vector3: var a:=u*TAU; var b:=(v-.5)*PI; return Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))
static func v3(a)->Vector3: return Vector3(a[0],a[1],a[2])
static var _t:={}
static func kep(n:String,lin:=false)->Texture2D:
	if n=="": return null
	if not _t.has(n): var u:=ProjectSettings.globalize_path("res://ember/")+n; var im:=Image.load_from_file(u+(".jpg" if FileAccess.file_exists(u+".jpg") else ".png")); im.generate_mipmaps(lin); _t[n]=ImageTexture.create_from_image(im)
	return _t[n]
const BOR:="""shader_type spatial; render_mode cull_back; uniform sampler2D tex:source_color,filter_linear_mipmap_anisotropic; uniform sampler2D nm:hint_normal,filter_linear_mipmap_anisotropic; uniform vec3 szin; uniform float nk=.32;
void fragment(){vec3 c=texture(tex,UV).rgb; ALBEDO=pow(c,vec3(1.05,1.22,1.32))*szin*.70; NORMAL_MAP=texture(nm,UV).rgb; NORMAL_MAP_DEPTH=nk; ROUGHNESS=.50+.10*(1.0-c.r); SPECULAR=.42;}
void light(){vec3 w=vec3(.24,.10,.06); float d=dot(NORMAL,LIGHT); vec3 k=clamp((d+w)/((1.0+w)*(1.0+w)),0.0,1.0); DIFFUSE_LIGHT+=k*ATTENUATION*LIGHT_COLOR/PI; vec3 h=normalize(LIGHT+VIEW); float nh=max(dot(NORMAL,h),0.0); float vh=max(dot(VIEW,h),0.0); float a=ROUGHNESS*ROUGHNESS; float q=nh*nh*(a*a-1.0)+1.0; float D=a*a/(PI*q*q); float a2=.09; float q2=nh*nh*(a2*a2-1.0)+1.0; D=mix(D,a2*a2/(PI*q2*q2),.18); float F=.028+.972*pow(1.0-vh,5.0); SPECULAR_LIGHT+=min(D*F*.25,1.6)*max(d,0.0)*ATTENUATION*LIGHT_COLOR;}"""
const RUHA:="""shader_type spatial; render_mode cull_disabled; uniform sampler2D tex:source_color,filter_linear_mipmap_anisotropic; uniform sampler2D nm:hint_normal,filter_linear_mipmap_anisotropic; uniform vec3 szin; uniform float erd; uniform float nk=1.0;
void fragment(){vec4 c=texture(tex,UV); if(c.a<.4) discard; ALBEDO=min(c.rgb*szin,vec3(1.0))*.86; vec2 q=UV*340.0; float sz=.5+.5*sin(q.x*6.2831)*sin(q.y*6.2831); ALBEDO*=.93+.10*sz; if(nk>.0){NORMAL_MAP=texture(nm,UV).rgb; NORMAL_MAP_DEPTH=nk;} ROUGHNESS=erd; SPECULAR=.28;}
void light(){float d=dot(NORMAL,LIGHT); float k=clamp((d+.12)/1.25,0.0,1.0); float r=pow(1.0-max(dot(NORMAL,VIEW),0.0),3.0); DIFFUSE_LIGHT+=(k+.22*r*max(d,0.0))*ATTENUATION*LIGHT_COLOR/PI; if(erd<.6){vec3 h=normalize(LIGHT+VIEW); SPECULAR_LIGHT+=pow(max(dot(NORMAL,h),0.0),60.0)*.35*ATTENUATION*LIGHT_COLOR*max(d,0.0);}}"""
const HAJ:="""shader_type spatial; render_mode cull_disabled,alpha_to_coverage; uniform sampler2D tex:source_color,filter_linear_mipmap_anisotropic; uniform vec3 szin; uniform float kusz=.42;
void fragment(){vec4 c=texture(tex,UV); ALPHA=c.a; ALPHA_SCISSOR_THRESHOLD=kusz; ALPHA_ANTIALIASING_EDGE=.3; ALPHA_TEXTURE_COORDINATE=UV*vec2(textureSize(tex,0)); float l=dot(c.rgb,vec3(.333)); ALBEDO=(.10+1.25*pow(l,1.7))*szin; ROUGHNESS=.80; SPECULAR=.10;}
void light(){float d=dot(NORMAL,LIGHT); DIFFUSE_LIGHT+=clamp((abs(d)*.35+max(d,0.0)*.65+.10)/1.1,0.0,1.0)*ATTENUATION*LIGHT_COLOR/PI; vec3 h=normalize(LIGHT+VIEW); SPECULAR_LIGHT+=pow(max(dot(NORMAL,h),0.0),22.0)*.022*ATTENUATION*LIGHT_COLOR*(.25+szin*2.0);}"""
const SZOR:="""shader_type spatial; render_mode cull_disabled,depth_draw_never; uniform sampler2D tex:source_color,filter_linear_mipmap_anisotropic; uniform vec3 szin; void fragment(){vec4 c=texture(tex,UV,-1.6); ALPHA=smoothstep(.22,.80,c.a)*.9; ALBEDO=c.rgb*szin; ROUGHNESS=.9; SPECULAR=.1;}"""
static var _s:={}
static func shad(k:String)->Shader:
	if not _s.has(k): var s:=Shader.new(); s.code=k; _s[k]=s
	return _s[k]
func epit(n:String,pos:Vector3,yaw:float,ule:bool,p:Dictionary)->void:
	nev=n; ul=ule; par=p; root.position=pos; root.rotation.y=yaw; root.add_child(fel); fel.add_child(tor); fel.add_child(fej); faz=float(hash(n)%100)/100*TAU
	var q:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://ember/%s.json"%n)); var by:=FileAccess.get_file_as_bytes("res://ember/%s.bin"%n); I=q.I; M=v3(I.szaj); csv=Skeleton3D.new(); root.add_child(csv); var skin:=Skin.new()
	for i in q.csontok.size():
		var r:Array=q.rest[i]; var x:=Transform3D(Basis(Vector3(r[0],r[1],r[2]),Vector3(r[4],r[5],r[6]),Vector3(r[8],r[9],r[10])),Vector3(r[12],r[13],r[14])); rest.append(x); csv.add_bone(q.csontok[i]); csv.set_bone_rest(i,x); skin.add_named_bind(q.csontok[i],x.affine_inverse()); ci[q.csontok[i]]=i
	uld=v3(I.R.csipo).y-.545 if ul else 0.0
	for h in q.h: halo(h,by,skin)
	fej.position=v3(I.fej); tor.position=Vector3(0,.92,0)
	for s in 2:
		var J:Dictionary=I["R" if s==0 else "L"]; var a:=Node3D.new(); var b:=Node3D.new(); var k:=Node3D.new(); fel.add_child(a); fel.add_child(b); fel.add_child(k); var F:=[]
		for i in 5:
			var j0:=Node3D.new(); var j1:=Node3D.new(); var j2:=Node3D.new(); k.add_child(j0); j0.add_child(j1); j1.add_child(j2); var l:Array=J.uj[i].l; j0.position=v3(J.uj[i].b); j1.position.z=l[0]; j2.position.z=l[1]; F.append([j0,j1,j2,float(l[0]),float(l[1])+float(l[2])*.92])
		K[s]={"a":a,"b":b,"k":k,"u":F,"x":1.0 if s==1 else -1.0,"S":v3(J.S),"V1":float(J.V1)*1.20,"V2":float(J.V2)*1.09,"J":J,"kul":v3(J.kulcs),"S2":v3(J.S)}; var c:=Node3D.new(); root.add_child(c); labf.append(c)
func halo(h:Dictionary,by:PackedByteArray,skin:Skin)->void:
	var n:int=h.vn; var f:=func(o,k): return by.slice(o,o+n*4*k)
	var ar:=[]; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX]=v3t(f.call(h.o_p,3)); ar[Mesh.ARRAY_NORMAL]=v3t(f.call(h.o_n,3)); var uv:=PackedVector2Array(); var uf:PackedFloat32Array=(f.call(h.o_uv,2) as PackedByteArray).to_float32_array(); uv.resize(n)
	for i in n: uv[i]=Vector2(uf[2*i],uf[2*i+1])
	ar[Mesh.ARRAY_TEX_UV]=uv; ar[Mesh.ARRAY_BONES]=(f.call(h.o_b,4) as PackedByteArray).to_int32_array(); ar[Mesh.ARRAY_WEIGHTS]=(f.call(h.o_w,4) as PackedByteArray).to_float32_array(); ar[Mesh.ARRAY_INDEX]=by.slice(h.o_i,h.o_i+int(h["in"])*4).to_int32_array()
	if h.nm!="":                                                  # érintők a domborzathoz
		var st:=SurfaceTool.new(); st.create_from_arrays(ar); st.generate_tangents(); ar[Mesh.ARRAY_TANGENT]=st.commit_to_arrays()[Mesh.ARRAY_TANGENT]
	var m:=ArrayMesh.new(); var bl:=[]
	if h.alak.size()>0:
		m.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED          # teljes alakok: a különbség-normálist a Godot nem tudja tárolni
		for a in ["pislog","csucsor"]: m.add_blend_shape(a)
		for o in h.alak:
			var b:=[]; b.resize(3); var pt:PackedVector3Array=v3t(f.call(o,3)); var pa:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]; for i in n: pt[i]+=pa[i]
			b[0]=pt; b[1]=ar[Mesh.ARRAY_NORMAL]
			if h.nm!="": b[2]=ar[Mesh.ARRAY_TANGENT]
			bl.append(b)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar,bl); var sm_:=ShaderMaterial.new(); var mat:Material=sm_; var sz:=v3(h.szin)
	match h.fajta:
		"bor": sm_.shader=shad(BOR); sm_.set_shader_parameter("tex",kep(h.tex)); sm_.set_shader_parameter("nm",kep(h.nm,true)); sm_.set_shader_parameter("szin",sz*(1.32 if "african" in h.tex else 1.0))
		"ruha": sm_.shader=shad(RUHA); sm_.set_shader_parameter("tex",kep(h.tex)); sm_.set_shader_parameter("szin",sz); sm_.set_shader_parameter("erd",h.erd); sm_.set_shader_parameter("nk",1.0 if h.nm!="" else 0.0); if h.nm!="": sm_.set_shader_parameter("nm",kep(h.nm,true))
		"szem": var s:=StandardMaterial3D.new(); s.albedo_texture=kep(h.tex); s.roughness=.06; s.metallic_specular=.6; s.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; s.alpha_scissor_threshold=.3; mat=s
		"szor": sm_.shader=shad(SZOR); sm_.set_shader_parameter("tex",kep(h.tex)); sm_.set_shader_parameter("szin",sz)
		_: sm_.shader=shad(HAJ); sm_.set_shader_parameter("tex",kep(h.tex)); sm_.set_shader_parameter("szin",sz); sm_.set_shader_parameter("kusz",.42 if h.fajta=="haj" else .28)
	var mi:=MeshInstance3D.new(); mi.mesh=m; mi.skin=skin; mi.material_override=mat; mi.extra_cull_margin=2.0; csv.add_child(mi); mi.skeleton=NodePath(".."); if h.fajta in ["szor","szem"]: mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if bl.size()>0: alakos.append(mi)
static func v3t(b:PackedByteArray)->PackedVector3Array:
	var f:=b.to_float32_array(); var r:=PackedVector3Array(); r.resize(f.size()/3)
	for i in r.size(): r[i]=Vector3(f[3*i],f[3*i+1],f[3*i+2])
	return r
# w: csukló helye és állása a felsőtest terében (z: ujjak iránya, -y: tenyér iránya). u: ujjanként célpont (Vector3) vagy hajlítás ([a,b,c])
var ujh:={}
func fogas_(s:int)->Vector3: return Vector3(0,-.024,float(K[s].J.uj[2].b[2])*.90)      # itt fekszik a kézben egy bot
func kez(s:int,w:Transform3D,u:Array,konyok:Vector3,magatol:=true)->void:
	var k:Dictionary=K[s]; var me:=float(k.J.uj[2].l[0])+float(k.J.uj[2].l[1])+float(k.J.uj[2].l[2])
	if magatol:                                                   # a csukló oda megy, ahonnan az ujjak lazán, ívben érik el a helyüket
		var c:=Vector3.ZERO; var b:=Vector3.ZERO; var n:=0
		for i in range(1,5):
			if u[i] is Vector3 and (i<4 or n>0): c+=u[i]; b+=k.u[i][0].position; n+=1
		if n>=2: w.origin=c/n-w.basis*(b/n+Vector3(0,-me*.50,me*.66))
	var S:Vector3=k.S+tor.position-Vector3(0,.92,0); var V1:float=k.V1; var V2:float=k.V2; var d:=w.origin-S; var hi:=clampf(d.length()-(V1+V2)*.97,0,.055); S+=d.normalized()*hi+Vector3(0,.030*sm((w.origin.y-S.y+.10)/.35),0); k.S2=S; d=w.origin-S; var D:=d.length(); hiba=maxf(hiba,D-(V1+V2)); var f:=maxf(1.0,D/((V1+V2)*.995)); var a1:=V1*f; var a2:=V2*f; D=minf(D,(a1+a2)*.999)
	var dn:=d.normalized(); var a:=(a1*a1-a2*a2+D*D)/(2*D); var h:=sqrt(maxf(0,a1*a1-a*a)); var pn:=(konyok-dn*konyok.dot(dn)).normalized(); var e:=S+dn*a+pn*h
	k.a.transform=Transform3D(bz(e-S,pn),S); k.a.scale.z=f; k.b.transform=Transform3D(bz(w.origin-e,pn),e); k.b.scale.z=f; k.k.transform=w; var inv:=w.affine_inverse()
	for i in 5:
		var q:Array=k.u[i]; var c=u[i]; var L3:Array=k.J.uj[i].l; var l1:float=L3[0]; var l2:float=L3[1]; var l3:float=float(L3[2])*.86
		if c is Vector3:
			var p:Vector3=inv*(c as Vector3)-q[0].position; p.y+=.007; var ya:=clampf(atan2(p.x,p.z),-1.15,1.15) if i==0 else clampf(atan2(p.x,p.z),-.32,.32); var r:=Vector2(p.x,p.z).length(); var el:=atan2(-p.y,r); var p2:=.25; var p1:=.5; var A:=0.0
			for m in 5:                                            # a legkülső íz a középsővel együtt hajlik
				var ef:=sqrt(l2*l2+l3*l3+2*l2*l3*cos(p2)); var fi:=atan2(l3*sin(p2),l2+l3*cos(p2)); var L:=clampf(p.length(),absf(l1-ef)*1.05+.004,(l1+ef)*.997); A=acos(clampf((l1*l1+L*L-ef*ef)/(2*l1*L),-1,1)); var B:=acos(clampf((l1*l1+ef*ef-L*L)/(2*l1*ef),-1,1)); p1=PI-B-fi; p2=clampf(p1*.55,0.05,1.0)
			var mcp:=clampf(el-A,-.55,1.45) if i>0 else clampf(el-A,-.6,1.0); q[0].basis=Basis(Vector3.UP,ya)*Basis(Vector3.RIGHT,mcp); q[1].basis=Basis(Vector3.RIGHT,clampf(p1,0,1.85 if i>0 else 1.0)); q[2].basis=Basis(Vector3.RIGHT,p2)
			var hv:Vector3=w*(q[0].transform*(q[1].transform*(q[2].transform*Vector3(0,0,l3)))); var hk:=(hv-(c as Vector3)).length()-.007; var kn:="%s%d"%["JB"[s],i]; ujh[kn]=maxf(ujh.get(kn,0.0),hk)
		else:
			q[0].basis=Basis(Vector3.UP,(c[3] if c.size()>3 else (-k.x*.75 if i==0 else 0.0)))*Basis(Vector3.RIGHT,c[0]); q[1].basis=Basis(Vector3.RIGHT,c[1]); q[2].basis=Basis(Vector3.RIGHT,c[2])
func arc(t:float,nez:Vector3)->void:
	var i:=fej.global_transform.affine_inverse()*nez; var d:=(i-Vector3(0,.04,.08)).normalized(); gaz=Vector2(clampf(-asin(clampf(d.y,-1,1)),-.30,.42),clampf(atan2(d.x,d.z),-.38,.38)); var p:=fposmod(t+faz*1.7,3.7+faz*.35); var al_:=.24
	if nev in ["szax","trombita","klarinet","harsona"]: al_=lerpf(.12,.50 if nev!="szax" else .72,pucc*(.6+.4*sin(t*.55+faz)))
	csuk=maxf(exp(-pow((p-.12)/.055,2)),al_); csontoz()
func po(n:String,x:Transform3D)->void: csv.set_bone_pose(ci[n],x)
static func resz_(b:Basis,w:float)->Basis: return Basis(Quaternion.IDENTITY.slerp(b.orthonormalized().get_rotation_quaternion(),w))
static func ko(b:Basis,mire:Vector3,honnan:Vector3)->Transform3D: return Transform3D(b,mire-b*honnan)
static func csav(b:Basis)->float: var q:=b.orthonormalized().get_rotation_quaternion(); return wrapf(2*atan2(q.z,q.w),-PI,PI)
static var nyug:=false
static var proba:=false
func csontoz()->void:
	if nyug:
		for i in rest.size(): csv.set_bone_pose(i,rest[i])
		return
	var X:=fel.transform; var hc:=(v3(I.R.csipo)+v3(I.L.csipo))*.5+Vector3(0,.03,0); var c:=Vector3(0,hc.y+.30,0); var dm:=X*Transform3D(Basis.from_euler(tor.rotation).scaled(Vector3(tor.scale.x,1,tor.scale.z)),Vector3.ZERO); dm=X*ko(Basis.from_euler(tor.rotation)*Basis.from_scale(tor.scale),c+tor.position-Vector3(0,.92,0),c)
	var med:=ko(resz_(X.basis,.25),X*hc,hc); po("med",med)
	for q in [["der",.50,.10],["has",.80,.21]]: var p:=hc+Vector3(0,q[2],0); po(q[0],ko(resz_(X.basis,q[1]),X*p,p))
	po("mell",dm); var hj:=v3(I.fej); var df:=dm*ko(Basis.from_euler(fej.rotation),hj,hj); po("fej",df); var nj:=v3(I.nyak)+Vector3(0,.04,0); po("nyak",ko(Basis(dm.basis.orthonormalized().get_rotation_quaternion().slerp(df.basis.orthonormalized().get_rotation_quaternion(),.5)),dm*nj,nj))
	for s in 2:
		var k:Dictionary=K[s]; var e:=".R" if s==0 else ".L"; var J:Dictionary=k.J; var kl:Vector3=k.kul; po("kulcs"+e,dm*Transform3D(Basis(Quaternion((k.S-kl).normalized(),(k.S2-kl).normalized())),kl)*Transform3D(Basis.IDENTITY,Vector3.ZERO)); po("szem"+e,df*Transform3D(Basis.from_euler(Vector3(gaz.x,gaz.y,0)),v3(J.szem)))
		var a:Transform3D=k.a.transform; var b:Transform3D=k.b.transform; var h:Transform3D=k.k.transform; var L1:=(b.origin-a.origin).length()/float(J.V1); var L2:=(h.origin-b.origin).length()/float(J.V2); var A:=a.basis.orthonormalized(); var B:=b.basis.orthonormalized(); var ra:Basis=(rest[ci["fk1"+e]] as Transform3D).basis; var rb:Basis=(rest[ci["ak1"+e]] as Transform3D).basis; var rh:Basis=(rest[ci["kez"+e]] as Transform3D).basis
		var fa:=Basis(Quaternion(ra.z,A.z)); var FB:=Basis(Quaternion((fa*rb.z).normalized(),B.z))*fa*rb; var tk:=csav(FB.inverse()*h.basis*rh.inverse()*rb); k["tk"]=tk      # csavarásmentes lánc; a kéz elfordulása fokozatosan oszlik el a karon
		po("fk1"+e,X*Transform3D(fa*ra*Basis(Vector3.BACK,tk*.05)*Basis.from_scale(Vector3(1,1,L1)),a.origin)); po("fk2"+e,X*Transform3D(fa*ra*Basis(Vector3.BACK,tk*.22)*Basis.from_scale(Vector3(1,1,L1)),a.origin)); po("ak1"+e,X*Transform3D(FB*Basis(Vector3.BACK,tk*.48)*Basis.from_scale(Vector3(1,1,L2)),b.origin)); po("ak2"+e,X*Transform3D(FB*Basis(Vector3.BACK,tk*.86)*Basis.from_scale(Vector3(1,1,L2)),b.origin)); var hx:=X*h; po("kez"+e,hx)
		for i in 5:
			var y:=hx
			for j in 3: y=y*(k.u[i][j] as Node3D).transform; po("u%d%d"%[i,j]+e,y)
		var hp:=med*v3(J.csipo); var bo:=v3(J.boka); var pol:=Vector3(k.x*.12,.0,1)
		if ul: var lk:float=par.get("labak",1.0); bo=Vector3(k.x*.150*lk,bo.y,.40*par.get("labz",1.0)); pol=Vector3(k.x*.30*lk,.75,.55)
		var fn:Node3D=labf[1-s if false else s]; var d:=bo-hp; var c1:float=J.comb; var c2:float=J.labsz; var D:=minf(d.length(),(c1+c2)*.9995); var dn:=d.normalized(); var g_:=(c1*c1-c2*c2+D*D)/(2*D); var m:=sqrt(maxf(0,c1*c1-g_*g_)); var pn:=(pol-dn*pol.dot(dn)).normalized(); var te:=hp+dn*g_+pn*m
		po("comb"+e,Transform3D(bz(te-hp,pn if ul else Vector3(0,0,1)),hp)); po("labsz"+e,Transform3D(bz(bo-te,pn if ul else Vector3(0,0,1)),te)); po("labf"+e,Transform3D(Basis(Vector3.UP,k.x*(.18 if ul else .04))*Basis(Vector3.RIGHT,fn.rotation.x),bo))
	if proba: csuk=0.0; pucc=0.0
	for m in alakos: m.set("blend_shapes/pislog",csuk); m.set("blend_shapes/csucsor",pucc)
