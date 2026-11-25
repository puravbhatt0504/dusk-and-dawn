import sys
from shapely.geometry import Polygon
from shapely.ops import unary_union
V=[];parts={};cur=None
for line in open(sys.argv[1]):
    s=line.split()
    if not s: continue
    if s[0]=='o': cur=s[1]; parts.setdefault(cur,[])
    elif s[0]=='v': V.append(tuple(map(float,s[1:4])))
    elif s[0]=='f':
        idx=[int(t.split('/')[0])-1 for t in s[1:]]
        parts[cur].append(idx)
S=80
def P(v): return ((1.35-v[2])*S,(1.2-v[1])*S)
tol=float(sys.argv[2])
out={}
for name,faces in parts.items():
    polys=[]
    for f in faces:
        pts=[P(V[i]) for i in f]
        pg=Polygon(pts)
        if pg.area>1e-6: polys.append(pg.buffer(0.05))
    u=unary_union(polys).simplify(tol)
    geoms=[u] if u.geom_type=='Polygon' else list(u.geoms)
    d=''
    for g in geoms:
        for ring in [g.exterior]+list(g.interiors):
            c=list(ring.coords)[:-1]
            d+='M'+' '.join(f'{x:.0f} {y:.0f}' for x,y in c)+'Z'
    out[name]=d
    print(name,len(d),len(geoms),file=sys.stderr)
import json;json.dump(out,open('parts.json','w'))
