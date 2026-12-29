# A simogató kéz a gondolatbuborékhoz: lágy 3D-s kéz kötött ujjú pulóverben, átlátszó háttérrel.
# Használat: python3 kez.py KIMENET.png SZELES MAGAS MINTA
import sys, math
import numpy as np, bpy
from mathutils import Vector
from skimage.measure import marching_cubes
OUT, RX, RY, SPP = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
V = lambda *a: np.array(a, float)
def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k; return np.minimum(a, b) - h * h * k * .25
def cone(p, a, b, ra, rb):
    d = b - a; h = np.clip((p - a) @ d / (d @ d), 0, 1); return np.linalg.norm(p - a - h[..., None] * d, axis=-1) - (ra + (rb - ra) * h)
WR = V(7.2, 2.6, -.3)
# bütyök, ujjpercek hossza, vastagság, mennyire hajlik, oldalra tartás
FINGERS = [(V(-1.2, 2.5, 4.0), (4.3, 2.9, 2.3), 1.62, 1.0, .16), (V(-2.0, 2.9, 1.4), (4.9, 3.3, 2.5), 1.68, .92, .03),
           (V(-1.8, 2.6, -1.3), (4.5, 3.0, 2.4), 1.58, 1.02, -.08), (V(-.9, 1.9, -3.7), (3.5, 2.3, 2.0), 1.38, 1.12, -.20)]
def chain(f):
    p, ls, r, b, yaw = f; pts = [p]
    for l, a in zip(ls, (.16, .52, .86)):
        a *= b; pts.append(pts[-1] + l * V(-math.cos(a) * math.cos(yaw), -math.sin(a), math.sin(yaw)))
    return pts, r
CH = [chain(f) for f in FINGERS]
THUMB = [V(4.6, .9, 3.4), V(1.4, -.6, 6.0), V(-1.6, -2.0, 7.0), V(-4.0, -3.2, 7.1)]
def finger(p, pts, r):
    d = cone(p, pts[0], pts[1], r * 1.08, r * .98)
    d = smin(d, cone(p, pts[1], pts[2], r * 1.02, r * .90), .5)
    return smin(d, cone(p, pts[2], pts[3], r * .92, r * .80), .5)
# --- körmök: valódi, ívelt lemezek a körömágyban ---
def nail_frame(pts, r, thumb):
    d = pts[3] - pts[2]; d = d / np.linalg.norm(d); up = V(-.1, .62, 1.0) if thumb else V(0, 1, .95); up = up - d * (up @ d); up /= np.linalg.norm(up)
    return pts[3], d, up, np.cross(d, up), r * (.86 if thumb else .80)
NAILS = [nail_frame(pts, r, False) for pts, r in CH] + [nail_frame(THUMB, 1.6, True)]
def nail_point(f, u, t, lift=0.):                                                  # u = oldalra -1..1, t = 0 a körömháztól 1 a szabad szélig
    o, d, up, sd, R = f; l = R * ((-1.16 + .46 * np.abs(u) ** 2.2) * (1 - t) + (.74 - .50 * np.abs(u) ** 2.4) * t); th = u * (.64 + .14 * np.sin(np.clip(t, 0, 1) * 2.4)); drop = .10 * np.clip(l / R + .2, 0, 9) ** 2 * R
    rad = R * 1.035 + lift; return o + d * l[..., None] + sd * (np.sin(th) * rad)[..., None] + up * (np.cos(th) * rad - drop)[..., None]
FOLDS = []
for f in NAILS:                                                                    # körömredő: a bőr puhán körbeöleli a köröm tövét és két oldalát
    path = [nail_point(f, np.array(a), np.array(b), -.035 * f[4]) for a, b in [(-1.08, .80), (-1.10, .55), (-1.10, .28), (-1.05, .05), (-.75, -.05), (-.38, -.075), (0., -.08), (.38, -.075), (.75, -.05), (1.05, .05), (1.10, .28), (1.10, .55), (1.08, .80)]]; FOLDS.append((f, path))
def nails_on(p, d):
    for (o, dr, up, sd, R), path in FOLDS:
        near = np.linalg.norm(p - o, axis=-1) < R * 2.4
        if not near.any(): continue
        q = p[near]; e = smin(d[near], cone(q, o, o + dr * R * .30, R * .97, R * .84), .3)      # teltebb ujjbegy a köröm alatt
        g = np.full(len(q), 99.)
        for a, b in zip(path[:-1], path[1:]): g = np.minimum(g, cone(q, a, b, R * .10, R * .10))
        l = (q - o) @ dr; x = (q - o) @ sd; y = (q - o) @ up; bed = np.hypot(x, y + .10 * np.clip(l / R + .2, 0, 9) ** 2 * R) - R * .955
        inside = np.maximum(np.maximum(np.abs(np.arctan2(x, y)) * R - .77 * R, -(l + R * (1.14 - .46 * np.clip(np.abs(np.arctan2(x, y)) / .76, 0, 1) ** 2.2))), l - R * 1.3)
        e = np.where((inside < 0) & (y > 0), np.maximum(e, bed), e)                             # a körömágy helye
        d[near] = smin(e, g, R * .24)
    return d
def skin(p): return nails_on(p, body(p))
def body(p):
    d = cone(p, V(13, 7.2, -1.6), WR, 2.7, 2.35)
    for (k, _, r, _, _) in FINGERS:
        d = smin(d, cone(p, WR + V(-.8, -.2, k[2] * .38), k, 2.25, r * 1.25), 2.2)
    d = smin(d, cone(p, V(5, .3, 1.5), V(.3, .2, 1.0), 2.3, 2.5), 2.6)          # tenyér
    d = smin(d, cone(p, THUMB[0], THUMB[1], 2.3, 1.95), 2.4)
    d = smin(d, smin(cone(p, THUMB[1], THUMB[2], 1.85, 1.65), cone(p, THUMB[2], THUMB[3], 1.65, 1.35), .6), .9)
    f = np.full(p.shape[:-1], 99.)
    for pts, r in CH: f = smin(f, finger(p, pts, r), .28)
    return smin(d, f, 1.1)
SA, SB = V(8.6, 3.7, -.6), V(21, 13.0, -3.0)
AX = (SB - SA) / np.linalg.norm(SB - SA)
def sleeve(p):
    t = (p - SA) @ AX
    d = cone(p, SA + AX * 2.6, SB, 4.0, 5.0)
    d = smin(d, cone(p, SA + AX * .9, SA + AX * 2.4, 3.55, 3.6), .5)             # mandzsetta
    d = d + .10 * np.sin(np.clip(t, 2.9, 40) * 1.5 + np.sin(p[..., 1] * .7) * .8) * (t > 2.9)  # ráncok
    hole = cone(p, SA - AX * 3, SA + AX * 1.6, 2.75, 2.7)
    return -smin(-np.maximum(d, -(t + .3)), hole, .5)
def grad(f, p, e=.03):
    g = np.stack([f(p + np.eye(3)[i] * e) - f(p - np.eye(3)[i] * e) for i in range(3)], -1); return g / (np.linalg.norm(g, axis=-1, keepdims=True) + 1e-9)
def surface(f, lo, hi, s):
    ax = [np.arange(lo[i], hi[i], s) for i in range(3)]
    F = np.stack([f(np.stack(np.meshgrid([x], ax[1], ax[2], indexing='ij'), -1))[0] for x in ax[0]])
    v, t, _, _ = marching_cubes(F, 0.); return v * s + np.array(lo), t
B = lambda p: np.stack([p[..., 0], -p[..., 2], p[..., 1]], -1)
lin = lambda c: np.where(np.asarray(c, float) <= .04045, np.asarray(c, float) / 12.92, ((np.asarray(c, float) + .055) / 1.055) ** 2.4)
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
def mat(name, rough, sss=0., sheen=0., bump=None):
    m = bpy.data.materials.new(name); m.use_nodes = True; n = m.node_tree; b = n.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = rough; b.inputs['Sheen Weight'].default_value = sheen; b.inputs['Specular IOR Level'].default_value = .35
    a = n.nodes.new('ShaderNodeAttribute'); a.attribute_name = 'szin'; n.links.new(a.outputs['Color'], b.inputs['Base Color'])
    if sss: b.inputs['Subsurface Weight'].default_value = sss; b.inputs['Subsurface Radius'].default_value = (1., .35, .2); b.inputs['Subsurface Scale'].default_value = .8
    if bump:
        t = n.nodes.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value = bump[0]; t.inputs['Detail'].default_value = 4; c = n.nodes.new('ShaderNodeTexCoord'); n.links.new(c.outputs['Object'], t.inputs['Vector']); u = n.nodes.new('ShaderNodeBump'); u.inputs['Strength'].default_value = bump[1]; u.inputs['Distance'].default_value = .06; n.links.new(t.outputs[0], u.inputs['Height']); n.links.new(u.outputs['Normal'], b.inputs['Normal'])
    return m
def add(name, v, t, m, col):
    me = bpy.data.meshes.new(name); me.from_pydata(B(v).tolist(), [], t.tolist()); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); a = me.color_attributes.new('szin', 'FLOAT_COLOR', 'POINT'); a.data.foreach_set('color', np.c_[lin(col), np.ones(len(col))].astype(np.float32).ravel()); o = bpy.data.objects.new(name, me); sc.collection.objects.link(o); me.materials.append(m)
v, t = surface(skin, (-15, -9, -9), (15, 11, 12), .10); N = grad(skin, v)
c = np.broadcast_to(V(.955, .775, .665), v.shape).copy(); mix = lambda a, b, w: a + (np.asarray(b) - a) * np.asarray(w)[..., None]; ss = lambda a, b, x: (lambda q: q * q * (3 - 2 * q))(np.clip((x - a) / (b - a), 0, 1))
for pts, r in CH + [(THUMB, 1.6)]:                                                  # pirosas bütykök és ujjbegyek, körmök
    for q, w, s in ((pts[1], .30, 1.9), (pts[2], .28, 1.5), (pts[3], .34, 1.7)): c = mix(c, (.93, .60, .53), w * np.exp(-(np.linalg.norm(v - q, axis=1) / s) ** 2))
# Bőrredők az ujjízületeken, inak a kézháton: ettől nem gumikesztyű.
disp = np.zeros(len(v)); dark = np.zeros(len(v))
for n_, (pts, r) in enumerate(CH + [(THUMB, 1.7)]):
    for q0, a_, b_, deep in ((pts[1], pts[0], pts[2], 1.), (pts[2], pts[1], pts[3], .8)):
        d = b_ - a_; d /= np.linalg.norm(d); up = V(-.1, .7, .8) if n_ == 4 else V(0, 1, .3); up = up - d * (up @ d); up /= np.linalg.norm(up); sd = np.cross(d, up); q = v - q0; l, x, y = q @ d, q @ sd, q @ up
        m = (np.linalg.norm(q, axis=1) < r * 2.2) * ss(.1, .8, y / r); disp += m * .05 * r * np.exp(-(l / (r * .75)) ** 2)
        for k0, w in ((-.30, .5), (-.06, 1.), (.17, .6)):
            line = np.exp(-((l - r * (k0 + .025 * np.sin(x / r * 5 + k0 * 17) - .10 * (x / r) ** 2)) / (r * .075)) ** 2) * m * w * deep * np.exp(-(x / (r * .60)) ** 4) * (n_ < 4 or q0 is pts[2]); disp -= .030 * line; dark += .16 * line
    if n_ < 4:
        a_, b_ = WR + V(-.6, 2.0, pts[0][2] * .30), pts[0] + V(.4, r * .8, 0); d = b_ - a_; h = np.clip((v - a_) @ d / (d @ d), 0, 1); far = np.linalg.norm((v - a_ - h[:, None] * d) * V(1, .35, 1), axis=1); disp += .13 * np.exp(-(far / .55) ** 2) * np.sin(np.pi * np.clip(h * 1.05, 0, 1)) ** .7 * (N[:, 1] > .2)
        disp += .12 * np.exp(-(np.linalg.norm(v - pts[0] - V(.1, r, 0), axis=1) / 1.1) ** 2)
v = v + N * disp[:, None]; c = c * (1 - np.clip(dark, 0, .3)[:, None] * V(.35, .75, .8))
add('ber', v, t, mat('ber', .48, .22, .08, (9., .10)), np.clip(c, 0, 1))
NM = mat('korom', .34, .30); b = NM.node_tree.nodes['Principled BSDF']; b.inputs['Coat Weight'].default_value = .22; b.inputs['Coat Roughness'].default_value = .22; b.inputs['Specular IOR Level'].default_value = .5
for f in NAILS:
    R = f[4]; nu, nt = 61, 81; U, T = np.meshgrid(np.linspace(-1, 1, nu), np.linspace(0, 1, nt)); ridge = .0022 * R * np.sin(U * 31 + 1.3 * np.sin(U * 9)) * ss(.02, .3, T)
    edge = np.minimum(1 - np.abs(U), np.minimum(T, 1 - T) * 2.2); top = nail_point(f, U, T, .055 * R * np.sqrt(np.clip(edge / .10, 0, 1)) + ridge); low = nail_point(f, U, T, -.05 * R)
    vv = np.concatenate([top.reshape(-1, 3), low.reshape(-1, 3)]); ix = np.arange(nu * nt).reshape(nt, nu); q = np.stack([ix[:-1, :-1], ix[:-1, 1:], ix[1:, 1:], ix[1:, :-1]], -1).reshape(-1, 4); n0 = nu * nt
    rim = np.concatenate([ix[0], ix[1:, -1], ix[-1, -2::-1], ix[-2:0:-1, 0]]); side = np.stack([rim, np.roll(rim, -1), np.roll(rim, -1) + n0, rim + n0], -1)
    free = .55 * ss(.90, .935, T - .035 * U * U + .006 * np.sin(U * 13)); moon = ss(.17, .11, T + .16 * U * U) * ss(1., .75, np.abs(U))
    k = np.broadcast_to(V(.965, .725, .655), (nt, nu, 3)).copy(); k = mix(k, (.98, .80, .74), .5 * ss(.2, .8, T)); k = mix(k, (.985, .845, .79), .5 * moon); k = mix(k, (.945, .66, .60), .25 * ss(.84, .92, T - .035 * U * U)); k = mix(k, (.97, .895, .84), free); k = k.reshape(-1, 3)
    add('korom', vv, np.concatenate([q, side]), NM, np.concatenate([k, k]))
v, t = surface(sleeve, (5, -3, -10), (27, 22, 7), .12); tt = (v - SA) @ AX; e1 = np.cross(AX, V(0, 0, 1)); e1 /= np.linalg.norm(e1); e2 = np.cross(AX, e1); ang = np.arctan2((v - SA) @ e1, (v - SA) @ e2)
N = grad(sleeve, v); knit = np.where(tt < 2.75, np.cos(ang * 26), np.abs(np.sin(ang * 17 + np.where(np.floor(ang * 17 / np.pi) % 2 == 0, 1, -1) * tt * 4.4)) * 2 - 1); v = v + N * (.075 * knit)[:, None]
add('ujj', v, t, mat('ujj', .95, 0, .5, (14., .5)), np.clip(V(.47, .60, .78) * (1 + .10 * knit)[:, None], 0, 1))
sc.world = bpy.data.worlds.new('w'); sc.world.use_nodes = True; bg = sc.world.node_tree.nodes['Background']; bg.inputs['Color'].default_value = (.96, .97, 1, 1); bg.inputs['Strength'].default_value = .55
def light(at, size, power, col=(1, 1, 1)):
    l = bpy.data.lights.new('l', 'AREA'); l.size = size; l.energy = power; l.color = col; o = bpy.data.objects.new('l', l); sc.collection.objects.link(o); o.location = B(V(*at)); o.rotation_euler = (Vector(B(V(2, 2, 0))) - o.location).to_track_quat('-Z', 'Y').to_euler()
light((-26, 34, 34), 22, 15000, (1, .97, .93)); light((34, 12, 30), 26, 4500, (.93, .96, 1)); light((6, 30, -30), 18, 6000)
cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.ortho_scale = 34.; co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
target = Vector(B(V(3.6, 2.4, 0))); el = math.radians(27); co.location = target + Vector((0, -math.cos(el) * 90, math.sin(el) * 90)); co.rotation_euler = (target - co.location).to_track_quat('-Z', 'Y').to_euler()
r = sc.render; r.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = SPP; sc.cycles.use_denoising = True; r.resolution_x, r.resolution_y = RX, RY; r.film_transparent = True; r.image_settings.color_mode = 'RGBA'; sc.view_settings.view_transform = 'Standard'; sc.view_settings.exposure = -.35; r.filepath = OUT; bpy.ops.render.render(write_still=True)
# A pulóver a vége felé elhalványul, mint egy álomban.
import PIL.Image as I
im = np.asarray(I.open(OUT).convert('RGBA')).astype(float); h, w = im.shape[:2]; y, x = np.mgrid[0:h, 0:w]
t = ((x / w - .60) * .80 + (.5 - y / h) * .60 * h / w); im[..., 3] *= np.clip((.46 - t) / .15, 0, 1) ** 1.2; I.fromarray(im.round().astype('uint8')).save(OUT)
