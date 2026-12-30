# Alakzatok: rács-felület, cső, forgástest
static func racs(f:Callable,nu:int,nv:int,szin=null,kor:=true)->ArrayMesh:
	var p:=[]; var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nv+1:
		var s:=PackedVector3Array()
		for i in nu+1: s.append(f.call(float(i)/nu,float(j)/nv))
		p.append(s)
	for j in nv+1:
		for i in nu+1:
			var a:Vector3=p[j][(i+1)%nu if kor and i==nu else mini(i+1,nu)]; var b:Vector3=p[j][nu-1 if kor and i==0 else maxi(i-1,0)]
			if kor and i==nu: a=p[j][1]
			var c:Vector3=p[mini(j+1,nv)][i]; var d:Vector3=p[maxi(j-1,0)][i]; var n:=(a-b).cross(c-d)
			if n.length()<1e-12: n=((p[mini(j+1,nv)][(i+nu/2)%nu]+p[mini(j+1,nv)][i])*.5-p[j][i])*-1.0 if j==0 else (p[j][i]-(p[maxi(j-1,0)][(i+nu/2)%nu]+p[maxi(j-1,0)][i])*.5)
			st.set_normal(n.normalized()); st.set_uv(Vector2(float(i)/nu,float(j)/nv))
			if szin!=null: st.set_color(szin.call(float(i)/nu,float(j)/nv))
			st.add_vertex(p[j][i])
	for j in nv:
		for i in nu:
			var o:=j*(nu+1)+i; for k in [o,o+nu+1,o+1,o+1,o+nu+1,o+nu+2]: st.add_index(k)
	return st.commit()
static func cr(c:Array,k:=8)->Array:                    # [[pont,sugár],…] → sima pontsor
	var P:=PackedVector3Array(); var R:=PackedFloat32Array(); var n:=c.size()
	for i in n-1:
		var a=c[maxi(i-1,0)]; var b=c[i]; var d=c[i+1]; var e=c[mini(i+2,n-1)]
		for j in k: var t:=float(j)/k; P.append(b[0].cubic_interpolate(d[0],a[0],e[0],t)); R.append(maxf(.0004,cubic_interpolate(b[1],d[1],a[1],e[1],t)))
	P.append(c[n-1][0]); R.append(c[n-1][1]); return [P,R]
static func cso(c:Array,k:=8,n:=12,zart:=true,be:=false)->ArrayMesh:
	var q:=cr(c,k); return csop(q[0],q[1],n,zart,be)
static func csop(P:PackedVector3Array,R:PackedFloat32Array,n:=12,zart:=true,be:=false)->ArrayMesh:            # be: belső felület (tölcsér belseje)
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var L:=P.size(); var t0:=(P[1]-P[0]).normalized(); var u:=t0.cross(Vector3.UP if absf(t0.y)<.9 else Vector3.RIGHT).normalized()
	for i in L:
		var t:=(P[mini(i+1,L-1)]-P[maxi(i-1,0)]).normalized(); u=(u-t*u.dot(t)).normalized(); var w:=t.cross(u); var ds:=(P[mini(i+1,L-1)]-P[maxi(i-1,0)]).length(); var dr:=(R[mini(i+1,L-1)]-R[maxi(i-1,0)])/maxf(ds,1e-6)
		for j in n+1: var a:=TAU*j/n; var r:=u*cos(a)+w*sin(a); st.set_normal((r-t*dr).normalized()*(-1.0 if be else 1.0)); st.set_uv(Vector2(float(j)/n,float(i)/L)); st.add_vertex(P[i]+r*R[i])
	for i in L-1:
		for j in n: var o:=i*(n+1)+j; for k in ([o,o+1,o+n+1,o+1,o+n+2,o+n+1] if be else [o,o+n+1,o+1,o+1,o+n+1,o+n+2]): st.add_index(k)
	if zart:
		var o:=L*(n+1)
		for v in [0,L-1]:
			var t:=(P[1]-P[0]).normalized()*-1.0 if v==0 else (P[L-1]-P[L-2]).normalized(); var x:=t.cross(Vector3.UP if absf(t.y)<.9 else Vector3.RIGHT).normalized(); var y:=t.cross(x)
			st.set_normal(t); st.set_uv(Vector2.ZERO); st.add_vertex(P[v]); for j in n+1: st.set_normal(t); st.set_uv(Vector2.ZERO); st.add_vertex(P[v]+(x*cos(TAU*j/n)+y*sin(TAU*j/n))*R[v])
			for j in n: st.add_index(o); st.add_index(o+2+j); st.add_index(o+1+j)
			o+=n+2
	return st.commit()
static func forg(pr:Array,n:=40)->ArrayMesh:            # forgástest az Y tengely körül: [Vector2(sugár,magasság),…]
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var N:=[]; var o:=0
	for i in pr.size()-1: var d:Vector2=pr[i+1]-pr[i]; N.append(Vector2(d.y,-d.x).normalized())
	for i in pr.size()-1:
		var na:Vector2=N[i]; var nb:Vector2=N[i]
		if i>0 and N[i-1].dot(N[i])>.6: na=(N[i-1]+N[i]).normalized()
		if i<N.size()-1 and N[i+1].dot(N[i])>.6: nb=(N[i+1]+N[i]).normalized()
		for q in [[pr[i],na],[pr[i+1],nb]]:
			for j in n+1: var a:=TAU*j/n; st.set_normal(Vector3(cos(a)*q[1].x,q[1].y,sin(a)*q[1].x)); st.set_uv(Vector2(float(j)/n,q[0].y)); st.add_vertex(Vector3(cos(a)*q[0].x,q[0].y,sin(a)*q[0].x))
		for j in n: for k in [o+j,o+j+1,o+j+n+1,o+j+1,o+j+n+2,o+j+n+1]: st.add_index(k)
		o+=2*(n+1)
	return st.commit()
static func doboz(s:Vector3)->BoxMesh: var b:=BoxMesh.new(); b.size=s; return b
static func gomb(r:float,n:=20)->SphereMesh: var s:=SphereMesh.new(); s.radius=r; s.height=2*r; s.radial_segments=n; s.rings=n/2; return s
static func kap(r:float,l:float,n:=10)->CapsuleMesh: var s:=CapsuleMesh.new(); s.radius=r; s.height=l+2*r; s.radial_segments=n; s.rings=3; return s
