"""A felho.c nyers kimenetéből képet ír: python3 png.py BEMENET.raw assets/world/felhok.png
A napfény és a szórt fény az átlátszósággal szorozva kerül bele, így nem lesz sötét szegélye a felhőknek."""
import sys
import numpy as np
from PIL import Image

a = np.fromfile(sys.argv[1], "uint8").reshape(640, 2048, 4).astype(float)
a[..., :2] *= a[..., 3:] / 255.0
Image.fromarray(np.round(a).astype("uint8")).save(sys.argv[2], optimize=True)
