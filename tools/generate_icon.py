"""Generate the original ForeverNotices icon (64px, straight alpha TGA).
No external image or game asset is used. Supersampled vector primitives.
"""
import math
import struct
from pathlib import Path

SIZE = 64
SAMPLES = 4
ROOT = Path(__file__).resolve().parents[1]

def inside_polygon(x, y, points):
    inside = False
    j = len(points) - 1
    for i, (xi, yi) in enumerate(points):
        xj, yj = points[j]
        if (yi > y) != (yj > y) and x < (xj-xi)*(y-yi)/(yj-yi)+xi:
            inside = not inside
        j = i
    return inside

def pixel(x, y):
    r = math.hypot(x-32, y-32)
    if r > 30.5:
        return (0,0,0,0)
    if r > 29:
        return (49,31,16,255)
    if r > 26:
        light = max(0, min(1, (64-y)/64))
        return (int(130+100*light), int(83+100*light), int(36+92*light),255)
    if r > 24.8:
        return (75,54,32,255)
    color = (int(16+18*(1-r/25)), int(26+24*(1-r/25)), int(35+28*(1-r/25)),255)
    # Bell silhouette with rounded crown, flared rim and hanging clapper.
    bell = [(18,37),(21,33),(22,24),(24,20),(28,17),(30,16),(30,13),(34,13),
            (34,16),(38,18),(42,22),(43,33),(46,37),(49,40),(49,43),(15,43),(15,40)]
    if inside_polygon(x,y,bell):
        light=max(0,min(1,(43-y)/28))
        return (int(180+72*light),int(111+111*light),int(40+102*light),255)
    if ((x-32)/5)**2+((y-47)/4)**2 <= 1:
        return (227,166,66,255)
    # Small luminous star conveys an alert, not an ordinary inventory bell.
    star=[(46,10),(48,15),(53,17),(48,19),(46,24),(44,19),(39,17),(44,15)]
    if inside_polygon(x,y,star):
        return (255,244,185,255)
    return color

data=bytearray()
for y in range(SIZE):
    for x in range(SIZE):
        samples=[pixel(x+(i+.5)/SAMPLES,y+(j+.5)/SAMPLES) for j in range(SAMPLES) for i in range(SAMPLES)]
        a=sum(s[3] for s in samples)
        rgb=[round(sum(s[k]*s[3] for s in samples)/a) if a else 0 for k in range(3)]
        data.extend([rgb[2],rgb[1],rgb[0],round(a/len(samples))])
header=struct.pack("<BBBHHBHHHHBB",0,0,2,0,0,0,0,0,SIZE,SIZE,32,0x28)
out=ROOT/"ForeverNotices"/"ForeverNoticesIcon.tga"
out.write_bytes(header+data)
assert out.stat().st_size==18+SIZE*SIZE*4
print(out)
