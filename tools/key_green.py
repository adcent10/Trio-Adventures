import sys, numpy as np
from PIL import Image
from scipy import ndimage
def key(src, dst, maxside=512):
    im = Image.open(src).convert("RGB")
    a = np.asarray(im).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    greenish = (g > 80) & (g > r * 1.35) & (g > b * 1.35)
    lab, n = ndimage.label(greenish)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    bg = np.isin(lab, list(edge))
    # enclosed holes (a key ring, a bottle handle): greenish regions whose colour matches the background's
    ref = np.median(a[bg], axis=0) if bg.any() else np.array([0, 255, 0])
    for k in range(1, n + 1):
        if k in edge:
            continue
        m = lab == k
        if m.sum() < 30:
            continue
        if np.linalg.norm(np.median(a[m], axis=0) - ref) < 45:
            bg |= m
    # soften: grow the background by 1px into anti-aliased fringe that is still greenish-ish
    fringe = ndimage.binary_dilation(bg, iterations=2) & ~bg
    soft = fringe & (g > r * 1.1) & (g > b * 1.1)
    alpha = np.where(bg, 0, 255).astype(np.float32)
    alpha[soft] = 110
    # despill near the edge: clamp green to the max of red/blue
    near = ndimage.binary_dilation(bg, iterations=4) & ~bg
    gg = np.where(near, np.minimum(g, np.maximum(r, b) * 1.05), g)
    out = np.dstack([r, gg, b, alpha]).clip(0, 255).astype(np.uint8)
    o = Image.fromarray(out, "RGBA")
    bb = o.getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox()
    if bb:
        pad = 6
        o = o.crop((max(0, bb[0]-pad), max(0, bb[1]-pad), min(o.width, bb[2]+pad), min(o.height, bb[3]+pad)))
    o.thumbnail((maxside, maxside), Image.LANCZOS)
    o.save(dst, optimize=True)
    print(dst, o.size)
key(sys.argv[1], sys.argv[2])
