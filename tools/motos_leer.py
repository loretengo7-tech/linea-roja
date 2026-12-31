#!/usr/bin/env python3
# Primer paso de tools/motos.py. Uso, parado en la carpeta de trabajo: python3 -I tools/motos_leer.py modelo.glb   (deja c/<primeras 6 letras>/)
# lee glb -> npz: V (y arriba, girada para que el largo sea z), UV, T, M ; y json con materiales + imagenes reducidas
import sys,json,numpy as np,os
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'estilo')); import leer_glb
from PIL import Image
f=sys.argv[1]; id=os.path.basename(f)[:6]; b=None
import struct,io
try: P,im,tex,j=leer_glb.leer(f)
except Exception as e: print(id,'ERR',repr(e)); raise
V,N,U,T,M,O=[],[],[],[],[],[];n=0
for k,(nom,m,v,nn,u,t) in enumerate(P):
    V.append(v);N.append(nn);U.append(u if u is not None else np.zeros((len(v),2)));T.append(t+n);M.append(np.full(len(t),-1 if m is None else m));O.append(np.full(len(t),k));n+=len(v)
V,N,U,T,M,O=map(np.concatenate,(V,N,U,T,M,O))
ms=[]
for i,m in enumerate(j['materials']):
    p=m.get('pbrMetallicRoughness',{}); s=m.get('extensions',{}).get('KHR_materials_pbrSpecularGlossiness',{})
    def img(t): return None if not t else j['textures'][t['index']].get('source')
    def tr(t): return (t or {}).get('extensions',{}).get('KHR_texture_transform')
    ms.append(dict(n=m.get('name',''),c=p.get('baseColorFactor',s.get('diffuseFactor',[1,1,1,1])),mt=p.get('metallicFactor',1),ro=p.get('roughnessFactor',1),a=img(p.get('baseColorTexture') or s.get('diffuseTexture')),orm=img(p.get('metallicRoughnessTexture')),em=img(m.get('emissiveTexture')),ef=m.get('emissiveFactor'),mode=m.get('alphaMode','OPAQUE'),tr=tr(p.get('baseColorTexture')),area=0))
ar=np.linalg.norm(np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]),axis=1)
os.makedirs('c/'+id,exist_ok=True)
usa=set()
for m in ms: usa|={m['a'],m['orm'],m['em']}
for k in usa-{None}:
    q=im[k]; q.thumbnail((2048,2048)); q.save(f'c/{id}/{k}.png',compress_level=1)
np.savez('c/%s/g.npz'%id,V=V.astype('f4'),N=N.astype('f4'),U=U.astype('f4'),T=T.astype('i4'),M=M.astype('i2'),O=O.astype('i4'))
for i in range(len(ms)): ms[i]['area']=float(ar[M==i].sum()/ar.sum()); ms[i]['t']=int((M==i).sum())
json.dump(dict(m=ms,o=[p[0] for p in P]),open('c/%s/m.json'%id,'w'))
print(id,'tris',len(T),'mats',len(ms),'dim',np.ptp(V,0).round(2))
