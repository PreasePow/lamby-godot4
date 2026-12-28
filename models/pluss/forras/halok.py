# A formákból háromszöghálót készít (m_*.npz), ezt tölti be a plush.py. Használat: python3 halok.py [lépésköz]
import sys
import numpy as np
from skimage.measure import marching_cubes
from sdf import PARTS, BOX
STEP = float(sys.argv[1]) if len(sys.argv) > 1 else 0.45  # a göndör haj ennél finomabb
for name, fn in PARTS.items():
    step = STEP * (0.73 if name == 'wool' else 1.0)
    lo, hi = (np.array(c, float) for c in BOX[name])
    axes = [np.arange(lo[i], hi[i] + step, step) for i in range(3)]
    # Szeletenként, hogy kevés memória is elég legyen.
    field = np.stack([fn(np.stack(np.meshgrid([x], axes[1], axes[2], indexing='ij'), -1))[0] for x in axes[0]])
    v, f, _, _ = marching_cubes(field, 0.0)
    np.savez(f'm_{name}.npz', v=v * step + lo, f=f)
    print(name, v.shape)
