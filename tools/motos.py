#!/usr/bin/env python3
"""Motos de Sketchfab (CC BY, creditos en LICENCIAS.md) -> vehicles/<id>/{model.glb, atlas.png, brillo.png, calle.glb, calle.png, vehicle.tres}.
Uso: python3 tools/motos.py CARPETA [clave ...]   (CARPETA/c/<clave>/ lo deja tools/motos_leer.py ; hace falta bpy, numpy, scipy)
De cada modelo: endereza el manubrio, busca las ruedas (el circulo que mejor calza), separa por pedazos sueltos rueda / horquilla y manubrio / cuerpo,
aligera la malla, junta las texturas en un atlas (alfa = pintura, que se puede cambiar) y borra marcas, auspiciantes y patentes. Los nombres son inventados."""
import sys, json, os, math, re
import numpy as np
sys.path[:0] = [os.path.join(os.path.dirname(os.path.abspath(__file__)), z) for z in ("", "estilo")]
from autos_anime_save import save
from PIL import Image, ImageFilter
import scipy.sparse as sp
from scipy.sparse.csgraph import connected_components
if 'BPY' in os.environ: sys.path.append(os.environ['BPY'])      # bpy instalado aparte
import bpy
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'; SRC = sys.argv[1] + '/'
def carga(id):
    g=np.load(SRC+f'c/{id}/g.npz'); V,U,T,M,O=(g[k] for k in 'VUTMO'); V=V.astype(float); j=json.load(open(SRC+f'c/{id}/m.json'));
    # piso fuera
    if id=='c8c2a4' or id=='57b48a':
        ok=np.ones(len(T),bool)
        for o in np.unique(O):
            q=V[T[O==o]].reshape(-1,3)
            if np.ptp(q[:,1])<1e-3*np.ptp(q[:,2]): ok&=O!=o; pass
        T,M,O=T[ok],M[ok],O[ok]
    return V,U,T,M,O,j
def puntos(id,V,U,T,M,j,n,seed=0):
    r=np.random.RandomState(seed); P=V[T]; c=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); a=np.linalg.norm(c,axis=1); k=r.choice(len(T),n,p=a/a.sum()); b=r.dirichlet((1,1,1),n)
    p=np.einsum('nk,nkc->nc',b,P[k]); u=np.einsum('nk,nkc->nc',b,U[T[k]]); nn=c[k]/np.maximum(a[k,None],1e-12); col=np.zeros((n,3)); m=M[k]
    for i in np.unique(m):
        q=m==i; mt=j['m'][i]; f=np.array(mt['c'][:3]); 
        if mt['a'] is not None:
            im=np.asarray(Image.open(SRC+f"c/{id}/{mt['a']}.png").convert('RGB').resize((512,512))); uu=u[q]%1; t=(im[(uu[:,1]*511).astype(int),(uu[:,0]*511).astype(int)]/255.)**2.2*f
        else: t=np.tile(f,(q.sum(),1))
        col[q]=t**.45
    return p,nn,col
# id: eje hacia adelante, distancia entre ejes real, carenada, angulo de avance (grados desde la vertical), giro con el que vino la direccion
E={'0897a9':('-z',1.44,0,25,0),'135b50':('+z',1.42,0,25,0),'13771f':('-x',1.38,0,27,0),'158b48':('+z',1.45,1,24,0),'1a0393':('+x',1.24,0,27,1),'489192':('+x',1.40,0,27,0),'4af2b6':('+z',1.40,1,24,0),'4b76c9':('-x',1.48,0,27,0),
'57b48a':('+z',1.50,1,24,0),'693e83':('-z',1.52,1,27,0),'70cecf':('-z',1.43,0,25,0),'7470a2':('+x',1.40,1,24,0),'76701e':('-x',1.47,1,24.5,0),'923c29':('+x',1.43,0,27,0),'a38557':('+z',1.64,0,33,0),'a72bb4':('+z',1.41,0,27,0),
'c02dec':('+x',1.39,0,27,0),'c8c2a4':('+z',1.29,0,26,0),'cdf6ae':('+z',1.42,1,25,0),'dfac2b':('+x',1.19,0,27,1),'e34648':('-z',1.38,1,25,0),'f246ff':('-z',1.35,0,27,1)}
def llave(V, ma):
    q = np.round(V / ma * 1e5).astype(np.int64) + (1 << 18); return (q[:, 0] << 38) + (q[:, 1] << 19) + q[:, 2]      # un numero por lugar: mucho mas rapido que comparar filas


def islas(V,T,O):
    vo=np.zeros(len(V)); vo[T]=O[:,None]; ma=np.ptp(V[np.unique(T)],0).max(); P=V[T]; ok=np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1)>0; k=np.unique(llave(V,ma)*np.int64(1099511628211)+vo.astype(np.int64)*np.int64(6364136223846793005),return_inverse=True)[1].ravel(); F=k[T]; n=k.max()+1
    g=sp.coo_matrix((np.ones(len(F)*2),(np.r_[F[:,0],F[:,1]],np.r_[F[:,1],F[:,2]])),(n,n)); return np.unique(connected_components(g,False)[1][F[:,0]],return_inverse=True)[1]
def rueda(p,cx,z0,z1,L,y0):
    best=(-9,)
    q=p[(abs(p[:,0]-cx)<.035*L)]; 
    for paso in (0,1):
        if paso==0: C=[(r,zc,y0+r+dy) for r in np.arange(.115,.19,.005)*L for zc in np.arange(z0,z1,.006*L) for dy in np.array([0,.01,.02,.03,.04,.05])*L]
        else: r0,zc0,yc0=best[1:]; d=np.arange(-4,5)*.0015*L; C=[(r0+a,zc0+b,yc0+c) for a in d for b in d for c in d]; best=(-9,)
        for r,zc,yc in C:
            dz,dy=q[:,2]-zc,q[:,1]-yc; h=dz*dz+dy*dy; an=((np.arctan2(dy,dz)+np.pi)/(2*np.pi)*47.99).astype(int); 
            a=np.bincount(an[(h<r*r)&(h>(r*.965)**2)],minlength=48); b=np.bincount(an[(h>(r*1.012)**2)&(h<(r*1.05)**2)],minlength=48)
            BJ=np.r_[0:27,45:48]; s=(np.minimum(a,12)/12)[BJ].mean()-.8*(np.minimum(b,6)/6)[BJ].mean()
            if s>best[0]: best=(s,r,zc,yc)
    return best
def normal_goma(V,T,I,atras):
    '''Hacia donde mira el eje de la cubierta: el pedazo redondo y finito de esa punta de la moto.'''
    n=I.max()+1; P=V[T]; lo=np.full((n,3),9e9); hi=-lo; np.minimum.at(lo,I,P.min(1)); np.maximum.at(hi,I,P.max(1)); e=hi-lo; L=np.percentile(V[T][...,2],99.8)-np.percentile(V[T][...,2],.2); m=(lo+hi)/2; z=m[:,2]; c=(z>np.median(z)) if atras else (z<np.percentile(z,40))
    ok=np.where((e[:,1]>.24*L)&(e[:,1]<.42*L)&(e[:,2]>.18*L)&(e[:,2]<.42*L)&(lo[:,1]<lo[:,1].min()+.06*L)&((m[:,2]>lo[:,2].min()+.6*L) if atras else (m[:,2]<lo[:,2].min()+.4*L)))[0]
    v=[]
    for i in ok:
        q=np.unique(P[I==i].reshape(-1,3),axis=0); s_=np.linalg.svd(q-q.mean(0),full_matrices=False); v.append((s_[1][2]/s_[1][1],s_[2][2]*np.sign(s_[2][2][0])))
    return min(v,key=lambda t:t[0])[1]


def endereza(id,V,N,U,T,M,O,j,rake):
    '''vino con el manubrio doblado: gira horquilla, rueda y manubrio alrededor de su eje hasta que la rueda queda derecha'''
    p,nn,col=puntos(id,V,U,T,M,j,60000); lo,hi=np.percentile(p,.02,axis=0),np.percentile(p,99.98,axis=0); L=hi[2]-lo[2]; low=p[p[:,1]<lo[1]+.08*L]
    b=rueda(p,np.median(low[low[:,2]>lo[2]+.6*L][:,0]),lo[2]+.72*L,hi[2]-.10*L,L,lo[1]); r=b[1]; cx=np.median(low[low[:,2]>lo[2]+.6*L][:,0]); mb=float(V[T][...,1].min())
    c=np.array([cx,b[3],lo[2]+r*{'1a0393':1.0,'f246ff':1.02,'dfac2b':1.0}[id]]); a=np.radians(rake); ej=np.array([0,np.cos(a),np.sin(a)]); at=np.array([0,-np.sin(a),np.cos(a)]); o=c+at*.035*L; I=islas(V,T,O); n=I.max()+1; P=V[T]
    n1=np.full(n,-9e9); np.maximum.at(n1,I,((P-o)@at).max(1)); w=np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1)+1e-12; ce=np.bincount(I,w*((P.mean(1)-o)@at),n)/np.bincount(I,w,n); di=(ce<.055*L)&(n1<.17*L); tv=np.zeros(len(V),bool); tv[T[di[I]]]=True
    from scipy.spatial.transform import Rotation as Ro
    q=V[tv]; d=np.hypot(q[:,2]-c[2],q[:,1]-c[1]); q=q[(d<r*1.05)&(d>r*.80)&(q[:,1]<c[1]+.3*r)]; n0=normal_goma(V,T,I,False); mejor=min((abs((Ro.from_rotvec(ej*np.radians(g)).as_matrix()@n0)[2]),g) for g in np.arange(-60,60.5,.5)); X=Ro.from_rotvec(ej*np.radians(mejor[1])).as_matrix()
    print(id,'direccion',mejor[1],'grados'); V=V.copy(); V[tv]=(V[tv]-o)@X.T+o; q=(q-o)@X.T+o; V[tv]-=[np.median(q[:,0])-cx,0,0]; N=N.copy(); N[tv]=N[tv]@X.T; return V,N
def prepara(id):
    fr,wb,car,rake,gir=E[id]; V,U,T,M,O,j=carga(id); N=np.load(SRC+f'c/{id}/g.npz')['N'].astype(float)
    R={'-z':np.eye(3),'+z':np.diag([-1.,1,-1]),'+x':np.array([[0,0,1],[0,1,0],[-1,0,0]],float),'-x':np.array([[0,0,-1],[0,1,0],[1,0,0]],float)}[fr]; V=V@R.T; N=N@R.T
    if gir:      # venia apoyada en la pata: se para derecha segun el plano de la rueda de atras
        n=normal_goma(V,T,islas(V,T,O),True); from scipy.spatial.transform import Rotation as Ro; X=Ro.align_vectors([[1,0,0]],[n])[0].as_matrix(); print(id,'inclinada',round(math.degrees(math.asin(n[1])),1),'torcida',round(math.degrees(math.asin(n[2])),1)); V=V@X.T; N=N@X.T
        V,N=endereza(id,V,N,U,T,M,O,j,rake)
    p,nn,col=puntos(id,V,U,T,M,j,60000); lo,hi=np.percentile(p,.02,axis=0),np.percentile(p,99.98,axis=0); L=hi[2]-lo[2]
    low=p[p[:,1]<lo[1]+.08*L]; cx=np.median(low[:,0])
    f=rueda(p,cx,lo[2]+.10*L,lo[2]+.25*L,L,lo[1]); b=rueda(p,np.median(low[low[:,2]>lo[2]+.6*L][:,0]),lo[2]+.72*L,hi[2]-.10*L,L,lo[1])
    s=wb/(b[2]-f[2]); y0=min(f[3]-f[1],b[3]-b[1])
    # centro en x: el neumatico de atras
    q=p[np.hypot(p[:,2]-b[2],p[:,1]-b[3])<b[1]]; q=q[np.hypot(q[:,2]-b[2],q[:,1]-b[3])>b[1]*.9]; cx=(np.percentile(q[:,0],3)+np.percentile(q[:,0],97))/2 if len(q) else cx
    m=np.array([cx,y0,(f[2]+b[2])/2]); V=(V-m)*s; W=[(np.array([0,f[3]-y0,f[2]-m[2]])*s,f[1]*s),(np.array([0,b[3]-y0,b[2]-m[2]])*s,b[1]*s)]
    I=islas(V,T,O); return V,N,U,T,M,j,I,W,(f[0],b[0]),s,O
def reparte(id,V,T,I,W,O):
    fr,wb,car,rake,gir=E[id]; n=I.max()+1; P=V[T]; ar=np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1)+1e-12; ct=P.mean(1); w=np.bincount(I,ar,n); cen=np.stack([np.bincount(I,ar*ct[:,k],n)/w for k in range(3)],1)
    lo=np.full((n,3),9.);hi=np.full((n,3),-9.); np.minimum.at(lo,I,P.min(1)); np.maximum.at(hi,I,P.max(1)); nt=np.bincount(I,minlength=n); parte=np.zeros(n,int)
    for k,(c,r) in enumerate(W):
        d=np.hypot(P[...,1]-c[1],P[...,2]-c[2]).max(1); dm=np.zeros(n); np.maximum.at(dm,I,d); den=dm<r*1.03; an=max(abs(lo[den][:,0]).max(),.05) if den.any() else .1
        e=np.hypot(cen[:,1]-c[1],cen[:,2]-c[2]); si=den&(e<np.maximum(.035*r,.05*dm))|(dm<r*1.07)&(dm>r*.8)&(e<.06*r); 
        # rayos y tornillos: muchos iguales en ronda
        resto=np.where(den&~si)[0]; clave=np.stack([nt[resto],np.round(np.log(w[resto])*4),np.round(e[resto]/r*12)],1)
        if len(resto):
            u,iv=np.unique(clave,axis=0,return_inverse=True); iv=iv.ravel()
            for g in range(len(u)):
                q=resto[iv==g]
                if len(q)>=3 and np.hypot(*(cen[q][:,1:].mean(0)-c[1:]))<.09*r: si[q]=True
        # y lo que falta: pedazos del mismo objeto que entre todos dan la vuelta completa (discos y rayos partidos)
        ob=np.zeros(n,int); ob[I]=O; am=np.arctan2(P.mean(1)[:,1]-c[1],P.mean(1)[:,2]-c[2]); bn=((am+np.pi)/(2*np.pi)*23.99).astype(int)
        for clv in (np.stack([ob,nt],1),np.stack([ob,np.round(e/r*8).astype(int)],1),ob[:,None]):
            fal=den&~si
            if not fal.any(): break
            u,iv=np.unique(clv,axis=0,return_inverse=True); iv=iv.ravel()
            for g in np.unique(iv[fal]):
                q=np.where((iv==g)&fal)[0]; tt=np.isin(I,q); cu=np.bincount(bn[tt],ar[tt],24); ce=np.average(ct[tt][:,1:],axis=0,weights=ar[tt])-c[1:]
                iso=abs(np.average(np.exp(2j*am[tt]),weights=ar[tt]))
                if ((cu>cu.mean()*.25).mean()>.95 and np.hypot(*ce)<.10*r) or (len(q)>1 or nt[q].sum()>200) and np.hypot(*ce)<.05*r and iso<.12: si[q]=True
        parte[si]=k+1; dmx=dm if k==0 else dmx
    c,r=W[0]; a=np.radians(rake); ej=np.array([0,np.cos(a),np.sin(a)]); at=np.array([0,-np.sin(a),np.cos(a)])   # a lo largo del eje y hacia atras
    o=c+at*.045     # el eje de direccion pasa un poco por detras del eje de la rueda
    pe=(P-o)@at; al=(P-o)@ej; n0=np.full(n,9.);n1=np.full(n,-9.);a0=np.full(n,9.);a1=np.full(n,-9.); np.minimum.at(n0,I,pe.min(1)); np.maximum.at(n1,I,pe.max(1)); np.minimum.at(a0,I,al.min(1)); np.maximum.at(a1,I,al.max(1))
    libre=parte==0
    if car: di=libre&((n1<.10)&(n0>-.16)&(abs(cen[:,0])<.17)&(a1<.80)|((hi[:,1]<2*r+.10)&(hi[:,2]<c[2]+r*1.12)&(lo[:,2]>c[2]-r*1.5))|((a0>.42)&(n0>-.10)&(n1<(.40 if id=='693e83' else .22))&(abs(cen[:,0])>.18)&(hi[:,0]-lo[:,0]<.25)))
    else: di=libre&(n1<.20)&((cen-o)@at<.11)|libre&(a0>.52)&(n1<(.60 if id=='a38557' else .36))&(abs(cen[:,0])>.16)
    if id=='dfac2b':
        for k,(c_,r_) in enumerate(W):
            d=np.hypot(P[...,1]-c_[1],P[...,2]-c_[2]).max(1); dm=np.zeros(n); np.maximum.at(dm,I,d); parte[(parte==0)&(dm<r_)&(abs(cen[:,0])<.055)&(nt<400)]=k+1
        libre=parte==0; di&=libre
    if id=='693e83': di|=libre&(cen[:,1]>1.02)&(cen[:,2]>-.47)&(cen[:,2]<.05)
    if id=='a38557': di|=libre&(cen[:,1]>1.0)&(cen[:,2]>-.3)&(cen[:,2]<.2)
    di|=libre&(dmx<1.5*r)&(cen[:,1]>c[1]-.3*r)&(cen[:,2]<c[2]+.9*r); parte[di]=3; return parte[I],(o,ej)

# clave: id, nombre, marca, anio, texto, pintura, kW, kg, km/h, 0-100, agarre, precio, tanque, consumo
FICHA = {
 '7470a2': ('shura_gp', 'Shura GP', 'Kurogane', 2022, 'Moto de competición: nació para la pista y hace ruido de pista. Sin concesiones.', '#D81E1E', 200, 157, 342, 2.6, 1.34, 310000, 22, 11.0),
 '923c29': ('falco_v7', 'Falco Corsa', 'Vento', 1972, 'Corredora clásica de dos cilindros en V, con cúpula redonda y mucho cromo.', '#C2181C', 54, 205, 205, 5.6, 1.04, 28500, 24, 6.0),
 '158b48': ('hachi_rr', 'Hachi RR', 'Kazami', 2041, 'Superdeportiva amarilla como una avispa. Pica igual.', '#F59A12', 160, 181, 312, 2.8, 1.24, 42000, 17, 7.0),
 '57b48a': ('akuma_x', 'Akuma X', 'Kazami', 2044, 'Prototipo que alguien se animó a fabricar. Parece que va rápido hasta estacionada.', '#D01414', 175, 190, 325, 2.7, 1.26, 88000, 16, 7.2),
 'cdf6ae': ('midori_10', 'Midori 10R', 'Kurogane', 2012, 'Mil centímetros cúbicos y un solo color posible, dicen los que saben.', '#0E9A3C', 147, 198, 299, 2.9, 1.22, 21500, 17, 6.8),
 '4af2b6': ('kappa_6r', 'Kappa 6R', 'Kurogane', 2023, 'La seiscientos que todos quieren para las curvas de la sierra.', '#1FB424', 95, 196, 258, 3.3, 1.20, 17800, 17, 5.9),
 '76701e': ('benio_v4', 'Benio V4', 'Vento', 2020, 'Motor en V de cuatro cilindros y alas de verdad. Roja, por supuesto.', '#A80E12', 162, 172, 304, 2.7, 1.27, 64000, 16, 7.4),
 'e34648': ('aoi_3', 'Aoi 3', 'Tsubame', 2017, 'La primera deportiva de mucha gente: liviana y buena para aprender.', '#1450E0', 31, 169, 180, 5.4, 1.10, 6900, 14, 3.8),
 '0897a9': ('mikado_9', 'Mikado 9', 'Tsubame', 2016, 'Naked de tres cilindros: empuja desde abajo y suena distinto a todas.', '#C41414', 85, 191, 218, 3.2, 1.14, 11800, 14, 5.2),
 '135b50': ('kaminari_7', 'Kaminari 7', 'Raya', 2030, 'Naked musculosa para la ciudad. El nombre quiere decir trueno.', '#C81010', 70, 200, 207, 3.7, 1.12, 9800, 15, 4.9),
 '693e83': ('tabi_700', 'Tabi 700', 'Raya', 2014, 'Para viajar lejos: alta, cómoda y con parabrisas.', '#F0A018', 40, 215, 168, 5.8, 1.02, 8400, 14, 3.6),
 'c8c2a4': ('koi_125', 'Koi 125', 'Tsubame', 2010, 'La de todos los días: gasta nada y arranca siempre.', '#3C46A8', 8, 125, 112, 16.0, .98, 2100, 13, 2.2),
 '70cecf': ('yoru_1000', 'Yoru 1000', 'Kurogane', 2014, 'Naked grande y azul noche. Cuatro escapes y poca paciencia.', '#141E46', 105, 221, 246, 3.0, 1.15, 14200, 17, 6.1),
 'a72bb4': ('matsu_650', 'Matsu 650', 'Tsubame', 1970, 'La bicilíndrica que cambió todo. Tanque verde pino y cromo original.', '#0C8C3C', 39, 194, 172, 6.4, .98, 13500, 12, 5.0),
 '4b76c9': ('showa_1100', 'Shōwa 1100', 'Raya', 2011, 'Clásica de llantas rojas y banda blanca, con motor moderno.', '#9C1216', 66, 243, 192, 4.6, 1.04, 12600, 14, 5.4),
 '489192': ('kohaku_500', 'Kohaku 500', 'Tsubame', 1976, 'Café racer dorada hecha a mano en un taller de Ōsaka.', '#E09A1C', 36, 178, 172, 6.6, 1.0, 11200, 13, 4.8),
 '13771f': ('mikan_19', 'Mikan 19', 'Raya', 1984, 'Custom naranja con número de carrera y cubiertas con tacos.', '#E0641C', 21, 152, 135, 9.5, .98, 6200, 11, 4.0),
 'c02dec': ('kinako_cafe', 'Kinako Café', 'Raya', 1979, 'Café racer sencilla: asiento marrón, tanque amarillo y nada de más.', '#D8A828', 30, 168, 150, 7.8, 1.0, 7400, 12, 4.2),
 '1a0393': ('kaeru_135', 'Kaeru 135', 'Tsubame', 1995, 'Dos tiempos flaquita y ruidosa, verde rana. Un clásico de barrio.', '#58C81C', 14, 100, 132, 10.5, .98, 2900, 9, 3.4),
 'f246ff': ('kuro_125', 'Kuro 125', 'Raya', 2019, 'Negra, chica y elegante. Entra en cualquier callecita.', '#16161A', 8, 127, 102, 17.5, .97, 3200, 12, 2.3),
 'dfac2b': ('suzume_50', 'Suzume 50', 'Raya', 1965, 'La motito del cartero y del delivery de fideos. Va despacio y llega siempre.', '#1C3A5A', 4, 76, 74, 40.0, .94, 1400, 4, 1.6),
 'a38557': ('nagisa_1300', 'Nagisa 1300', 'Vento', 1990, 'Cruiser para ir mirando el mar, sin apuro y con mucho cromo.', '#0C58A8', 52, 312, 176, 6.2, .98, 16900, 19, 5.8)}
R_ = lambda *l: l
# pintura: {material: tono (h0, h1, saturacion minima) o 'todo'} ; tapa: {imagen: [recuadros en fraccion]} ; limpia: {imagen: lado del filtro que borra letras, a 512 px}
# vidrio: materiales ; saca: materiales que no se dibujan ; faro: materiales que son luz de adelante
CASO = {
 '7470a2': dict(pinta={1: 'negro'}, limpia={2: 27, 18: 21}, vidrio=[8, 10]),
 '923c29': dict(pinta={8: (.93, .06, .45), 1: (.93, .06, .45)}, tapa={19: [(.67, .48, .80, .70), (.91, .48, 1, .70), (.42, .92, .54, .98)]}, vidrio=[10]),
 '158b48': dict(pinta={3: (.06, .14, .5), 1: (.06, .14, .6)}, tapa={11: [(.25, .48, .37, .60)], 7: [(.90, .02, .98, .16), (.35, .61, .44, .72), (.03, .83, .11, .99)]}, vidrio_tono=(.40, .55, .1, .8)),
 '57b48a': dict(pinta={0: 'todo'}, vidrio=[9], saca=[6]),
 'cdf6ae': dict(pinta={0: (.33, .45, .45)}, tapa={0: [(.12, .60, .26, .76), (.35, .54, .46, .67)]}, limpia={0: 13}, vidrio=[2]),
 '4af2b6': dict(pinta={2: (.28, .42, .45)}, saca_uv={3: (.40, .08, .82, .38)}, limpia={8: 9}),
 '76701e': dict(invertida=True, pinta={1: 'todo'}, vidrio=[5]),
 'e34648': dict(oscuro={0: .22}, sin_letras=1, pinta={6: 'todo'}, vidrio=[2]),
 '0897a9': dict(pinta={25: 'todo'}, faro=[24]),
 '135b50': dict(pinta={0: (.95, .05, .5), 1: (.95, .05, .6)}, tapa={3: [(.78, .08, .86, .30)]}),
 '693e83': dict(pinta={5: (.06, .16, .4)}, vidrio=[2]),
 'c8c2a4': dict(pinta={0: (.60, .72, .4)}, tapa={0: [(0, .63, .07, .73), (.63, .59, .73, .69)]}, limpia={0: 7}),
 '70cecf': dict(pinta={0: (.55, .72, .3)}, limpia={0: 11, 3: 5}),
 'a72bb4': dict(pinta={3: 'todo'}),
 '4b76c9': dict(pinta={5: (.95, .05, .5)}),
 '489192': dict(pinta={8: (.06, .15, .5)}, tapa={15: [(.05, .51, .24, .585, 14), (.05, .885, .25, .975, 14), (.31, .17, .39, .31)], 0: [(.33, .10, .43, .16), (.85, .77, .95, .92)]}),
 '13771f': dict(pinta={1: 'todo', 3: 'todo'}),
 'c02dec': dict(pinta={0: (.10, .17, .5)}),
 '1a0393': dict(pinta={0: (.22, .34, .55), 1: (.22, .34, .55)}, tapa={0: [(.02, .37, .17, .56), (.92, .55, 1, .66)], 4: [(.05, .03, .12, .10), (.20, .03, .28, .10), (.36, .01, .48, .13), (.24, .77, .41, .88), (.69, .63, .87, .73), (.11, .86, .26, .94), (.69, .80, .81, .94)]}),
 'f246ff': dict(pinta={0: 'tanque'}, tapa={0: [(.185, .55, .285, .62), (.175, .84, .275, .90), (.60, .42, .74, .53), (.60, .67, .72, .78), (.62, .80, .83, .97)]}),
 'dfac2b': dict(pinta={k: 'todo' for k in (23, 11, 12)}),
 'a38557': dict(pinta={2: (.54, .62, .6), 3: (.54, .62, .6)}, tapa={6: [(.72, .27, .82, .33)]})}
LADO = 1024
CARAS = {'cuerpo': (21000, 1700), 'manubrio': (5500, 550), 'wheel_f': (2600, 230), 'wheel_r': (2600, 230), 'goma_f': (1500, 190), 'goma_r': (1500, 190)}
lin = lambda a: np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4)


def hsv(a): return np.asarray(Image.fromarray(np.uint8(np.clip(a, 0, 1) * 255)).convert('HSV'), float) / 255


def tapar(im, rects):
    """Rellena cada recuadro con el color que mas se repite adentro y en el borde: se va la letra y queda el fondo."""
    a = np.array(im.convert('RGB')); H, W = a.shape[:2]
    for x0, y0, x1, y1, *c in rects:
        x0, y0, x1, y1 = int(x0 * W), int(y0 * H), max(int(x1 * W), 1), max(int(y1 * H), 1); q = a[y0:y1, x0:x1]; b = q.reshape(-1, 3); u, iv, n = np.unique(b // 24, axis=0, return_inverse=True, return_counts=True); col = np.median(b[iv.ravel() == n.argmax()], 0)
        a[y0:y1, x0:x1] = c[0] if c else col
    return Image.fromarray(a)


def mascara(regla, rgb):
    if regla == 'todo': return np.ones(rgb.shape[:2])
    h = hsv(rgb); H, S, V = h[..., 0], h[..., 1], h[..., 2]
    if regla == 'negro': return (V < .30).astype(float)
    if regla == 'tanque':
        m = np.zeros(rgb.shape[:2]); n = len(m); m[int(.47 * n):, :int(.345 * n)] = 1; m[int(.26 * n):int(.46 * n), :int(.355 * n)] = 0; return m * (V < .35)
    a, b, s = regla; t = (H >= a) & (H <= b) if a < b else (H >= a) | (H <= b); return (t & (S > s) & (V > .10)).astype(float)


def empaca(cajas, lado):
    """[(clave, ancho, alto)] -> {clave: (x, y)} por estantes, o None si no entra."""
    y = x = alto = 0; o = {}
    for k, w, h in sorted(cajas, key=lambda c: -c[2]):
        if x + w > lado: y += alto; x = alto = 0
        if y + h > lado or w > lado: return None
        o[k] = (x, y); x += w; alto = max(alto, h)
    return o


def sin_bulones(V, T, chico):
    """Saca los pedacitos sueltos (tornillos, eslabones) que no llegan a verse y no se pueden aligerar."""
    I = islas(V, T, np.zeros(len(T))); n = I.max() + 1; P = V[T]; lo = np.full((n, 3), 9.); hi = np.full((n, 3), -9.); np.minimum.at(lo, I, P.min(1)); np.maximum.at(hi, I, P.max(1)); return (np.linalg.norm(hi - lo, axis=1) > chico)[I]


def aligera(V, U, T, M, tope):
    """Une vertices (el pedazo de textura manda), aligera y devuelve (V, N, U, T, material) con cantos."""
    e = np.ptp(V[np.unique(T)], 0).max(); k, inv = np.unique(llave(V, e), return_inverse=True); inv = inv.ravel(); p = np.zeros((len(k), 3)); p[inv] = V; F = inv[T]; ok = (F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2]); F, M, T = F[ok], M[ok], T[ok]
    usa = np.unique(F); mm = np.full(len(p), -1); mm[usa] = np.arange(len(usa)); F = mm[F]; p = p[usa]
    me = bpy.data.meshes.new('m'); me.from_pydata(p.tolist(), [], F.tolist()); mats, mi = np.unique(M, return_inverse=True); [me.materials.append(bpy.data.materials.new(str(i))) for i in mats]; me.polygons.foreach_set('material_index', mi.astype('i4')); uv = me.uv_layers.new(name='u'); uv.data.foreach_set('uv', U[T].reshape(-1).astype('f4')); me.update()
    if len(me.polygons) != len(F): raise SystemExit('caras repetidas')
    o = bpy.data.objects.new('m', me); bpy.context.scene.collection.objects.link(o)
    if len(F) > tope: d = o.modifiers.new('d', 'DECIMATE'); d.ratio = tope / len(F); 
    r = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); r.polygons.foreach_set('use_smooth', np.ones(len(r.polygons), bool)); r.set_sharp_from_angle(angle=math.radians(42)); r.calc_loop_triangles(); L = len(r.loops)
    g = lambda c, n, k, t='f8': (lambda z: (c.foreach_get(n, z), z)[1])(np.zeros(len(c) * k, t)); lt = g(r.loop_triangles, 'loops', 3, 'i4'); vi = g(r.loops, 'vertex_index', 1, 'i4'); co = g(r.vertices, 'co', 3).reshape(-1, 3); no = g(r.corner_normals, 'vector', 3).reshape(-1, 3); uu = g(r.uv_layers[0].data, 'uv', 2).reshape(-1, 2); mt = g(r.loop_triangles, 'material_index', 1, 'i4')
    bpy.data.objects.remove(o); bpy.data.meshes.remove(me); bpy.data.meshes.remove(r); return co[vi[lt]], no[lt], uu[lt], np.arange(len(lt)).reshape(-1, 3), mats[mt]


def a_la_vista(P, paso=.006):
    """Que triangulos se ven desde afuera: se salpican puntos y se miran desde muchos lados con un mapa de profundidad."""
    a = np.linalg.norm(np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]), axis=1); r = np.random.RandomState(2); k = np.concatenate([np.arange(len(P)), r.choice(len(P), 900000, p=(a + 1e-9) / (a + 1e-9).sum())]); b = r.dirichlet((1, 1, 1), len(k)); b[:len(P)] = 1 / 3; q = np.einsum('nk,nkc->nc', b, P[k]); ve = np.zeros(len(P), bool)
    for az in range(0, 360, 30):
        for el in (5, 35, 70):
            d = np.array([math.cos(math.radians(el)) * math.sin(math.radians(az)), math.sin(math.radians(el)), math.cos(math.radians(el)) * math.cos(math.radians(az))]); x = np.cross([0, 1, 0], d); x /= np.linalg.norm(x); y = np.cross(d, x)
            u, v, z = ((q @ x + 2) / paso).astype(int), ((q @ y + 2) / paso).astype(int), q @ d; c = u * 1000 + v; m = np.full(1000000, -9.); np.maximum.at(m, c, z); ve[k[z > m[c] - .012]] = True
    return ve


def de_calle(f, model):
    """La del transito: la misma malla y el mismo atlas, sin lo que no se ve desde afuera, todo en una sola superficie. De lejos la aligera Godot."""
    av = [[], [], [], [], []]; n0 = 0
    for pn, rd in (('body', 0), ('wheel_f', 1), ('wheel_r', 3)):
        z = [q for nm in ((pn, 'manubrio') if rd == 0 else (pn,)) for q in model.get(nm, []) if len(q[5])]; P = np.concatenate([q[1][q[5]] for q in z]); ve = a_la_vista(P); i = 0
        for _, v, nn, uv, c, t in z:
            k = ve[i:i + len(t)]; i += len(t); t = t[k]
            for l, w in zip(av, (v, nn, uv, np.c_[c, np.full(len(v), rd)], t + n0)): l.append(w)
            n0 += len(v)
    v, nn, uv, c, t = [np.concatenate(z) for z in av]; save(f + 'calle.glb', {'calle': [('T_auto', v, nn, uv, c, t)]}); return len(t)


def hacer(cl):
    id, nom, marca, anio, txt, col, kw, kg, top, z100, grip, precio, tanque, uso = FICHA[cl]; caso = CASO[cl]
    V, N, U, T, M, j, I, W, sc, s, O = prepara(cl); G, (o, ej) = reparte(cl, V, T, I, W, O); ms = j['m']
    # la cara de afuera, segun las normales del autor
    if caso.get('invertida'): N = -N
    P = V[T]; gn = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); mal = (gn * N[T].sum(1)).sum(1) < 0; T[mal] = T[mal][:, ::-1]
    k = ~np.isin(M, caso.get('saca', []))
    for m, z in caso.get('oscuro', {}).items(): ms[m]['c'] = [x * z for x in ms[m]['c'][:3]] + [1]
    if 'sin_letras' in caso:      # el nombre del modelo, en relieve sobre el carenado
        for z in np.unique(I[M == caso['sin_letras']]):
            q = V[T[I == z]].reshape(-1, 3); e = np.ptp(q, 0)
            if e.max() < .30 and e[1] < .10 and .45 < q[:, 1].mean() < .85 and abs(q[:, 0]).min() > .12 and abs(q[:, 2].mean()) < .62: k &= I != z
    for m, (x0, y0, x1, y1) in caso.get('saca_uv', {}).items(): q = U[T].mean(1) % 1; k &= ~((M == m) & (q[:, 0] > x0) & (q[:, 0] < x1) & (q[:, 1] > y0) & (q[:, 1] < y1))
    T, M, G = T[k], M[k], G[k]
    # texturas limpias por material: color (sRGB lineal), rugosidad y metal
    tx = {}; vid = np.isin(M, caso.get('vidrio', []))
    for m in np.unique(M):
        q = ms[m]; f = np.array(q['c'][:3])
        if q['a'] is None: tx[m] = None; continue
        im = Image.open(SRC + f"c/{cl}/{q['a']}.png").convert('RGB'); im = im.resize((LADO, LADO), Image.LANCZOS) if im.size != (LADO, LADO) else im
        if q['a'] in caso.get('tapa', {}): im = tapar(im, caso['tapa'][q['a']])
        if q['a'] in caso.get('limpia', {}): z = caso['limpia'][q['a']]; im = im.resize((512, 512), Image.LANCZOS).filter(ImageFilter.MedianFilter(min(z, 15))); im = (im.filter(ImageFilter.MedianFilter(z)) if z > 15 else im).resize((LADO, LADO), Image.LANCZOS)
        a = np.asarray(im, float) / 255
        orm = np.zeros((LADO, LADO, 2))
        if q['orm'] is not None: b = np.asarray(Image.open(SRC + f"c/{cl}/{q['orm']}.png").convert('RGB').resize((LADO, LADO)), float) / 255; orm[..., 0] = b[..., 1] * q['ro']; orm[..., 1] = b[..., 2] * q['mt']
        else: orm[..., 0] = q['ro'] if q['ro'] < .95 else .5; orm[..., 1] = 0 if q['mt'] > .95 else q['mt']
        r = caso['pinta'].get(int(m)); pm = mascara(r, a) if r else np.zeros((LADO, LADO))
        if r: pm = np.asarray(Image.fromarray(np.uint8(pm * 255)).filter(ImageFilter.MedianFilter(5)), float) / 255
        tx[m] = (lin(a) * f, orm, pm)
        if 'vidrio_tono' in caso: h = hsv(a); t0, t1, s0, v0 = caso['vidrio_tono']; g = (h[..., 0] > t0) & (h[..., 0] < t1) & (h[..., 1] > s0) & (h[..., 2] > v0); u = U[T].mean(1) % 1; vid |= (M == m) & g[(u[:, 1] * (LADO - 1)).astype(int), (u[:, 0] * (LADO - 1)).astype(int)]
    # cada triangulo a la baldosa 0-1 ; el recorte que se usa de cada textura
    Ut = U[T] - np.floor(U[T].mean(1))[:, None]; T2 = np.arange(len(T) * 3).reshape(-1, 3); V2 = V[T].reshape(-1, 3); U2 = np.clip(Ut, 0, 1).reshape(-1, 2); ar = np.linalg.norm(np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]), axis=1); tex = [m for m in tx if tx[m] is not None and (M == m).any()]; pla = [m for m in tx if tx[m] is None]
    rec = {}
    for m in tex: q = U2[T2[M == m]].reshape(-1, 2); a, b = np.maximum(np.percentile(q, .2, 0) - .004, 0), np.minimum(np.percentile(q, 99.8, 0) + .004, 1); rec[m] = (a, np.maximum(b - a, .01))
    peso = {m: math.sqrt(max(ar[M == m].sum() / ar.sum(), .004)) for m in tex}; dens = {m: peso[m] / math.sqrt(rec[m][1].prod()) for m in tex}; esc = 4.
    while True:
        cj = [(m, *[min(max(int(rec[m][1][q] * dens[m] * esc * 512), 24), LADO) for q in (0, 1)]) for m in tex] + [('p%d' % m, 32, 32) for m in pla]; pos = empaca(cj, LADO)
        if pos: break
        esc *= .97
    at = np.zeros((LADO, LADO, 4)); om = np.zeros((LADO, LADO, 3)); om[..., 0] = .6; tam = {c[0]: c[1:] for c in cj}; uvm = {}
    ref = {}
    def pon(x, y, w, h, c, orm, pm):
        lum = c.max(-1); g = np.sqrt(np.clip(lum / max(np.percentile(lum[pm > .5], 85), .02) * .86, 0, 1)) if (pm > .5).any() else lum * 0; n = np.sqrt(np.clip(c / .8, 0, 1)); e = pm[..., None]; at[y:y + h, x:x + w, :3] = n * (1 - e) + g[..., None] * e; at[y:y + h, x:x + w, 3] = pm; om[y:y + h, x:x + w, :2] = orm
    achica = lambda a, w, h: np.dstack([np.asarray(Image.fromarray(a[..., k].astype('f4')).resize((w, h), Image.BOX if a.shape[0] > h else Image.BILINEAR)) for k in range(a.shape[2])])
    for m in tex:
        (x, y), (w, h) = pos[m], tam[m]; a, t = rec[m]; x0, y0, x1, y1 = [int(round(z * LADO)) for z in (*a, *(a + t))]; x1, y1 = max(x1, x0 + 1), max(y1, y0 + 1); c, orm, pm = tx[m]; pon(x, y, w, h, achica(c[y0:y1, x0:x1], w, h), achica(orm[y0:y1, x0:x1], w, h), achica(pm[y0:y1, x0:x1, None], w, h)[..., 0]); uvm[m] = ((a, t), np.array([x + .5, y + .5]) / LADO, np.array([w - 1, h - 1]) / LADO)
    for m in pla:
        x, y = pos['p%d' % m]; q = ms[m]; c = np.maximum(np.tile(np.array(q['c'][:3]), (32, 32, 1)), .006); mt = q['mt']; ro = q['ro']; n = q['n'].lower()
        if any(z in n for z in ('chrome', 'crome', 'alumin', 'metal', 'fork', 'header')) or cl == 'a72bb4' and m in (12, 20): mt, ro = max(mt if mt < .99 else .85, .75), min(ro, .32)
        elif mt > .95: mt = 0
        if cl == 'a72bb4' and m in (12, 20): c = c * 1.4
        pon(x, y, 32, 32, c, np.tile([ro, mt], (32, 32, 1)), np.full((32, 32), 1. if m in caso['pinta'] else 0.)); uvm[m] = ((np.zeros(2), np.ones(2)), np.array([x + 16, y + 16]) / LADO, np.zeros(2))
    # luces: lo que mira para adelante arriba del guardabarros, claro ; lo rojo de atras
    ctr = V[T].mean(1); fn = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]); fn /= np.maximum(np.linalg.norm(fn, axis=1), 1e-12)[:, None]; ua = np.zeros((len(T), 2))
    for m in uvm: q = M == m; (a, t), p0, w0 = uvm[m]; ua[q] = p0 + np.clip((U2.reshape(-1, 3, 2)[q].mean(1) - a) / t, 0, 1) * w0
    cc = at[np.clip((ua[:, 1] * LADO).astype(int), 0, LADO - 1), np.clip((ua[:, 0] * LADO).astype(int), 0, LADO - 1)]; H = np.percentile(V[T][..., 1], 99.5); zmin = ctr[(G != 1) & (ctr[:, 1] > .55 * H)][:, 2].min(); zmax = ctr[(G != 2)][:, 2].max()
    cod = np.zeros(len(T), int); cuerpo = (G == 0) | (G == 3); hi, lo_ = cc[:, :3].max(1), cc[:, :3].min(1)
    cod[cuerpo & (cc[:, 3] < .5) & (ctr[:, 2] > zmax - .42) & (ctr[:, 1] > .45 * H) & (cc[:, 0] > .5) & (cc[:, 1:3].max(1) < cc[:, 0] * .42) & (abs(ctr[:, 0]) < .13) & (fn[:, 2] > .1)] = 3
    cod[cuerpo & (cc[:, 3] < .5) & (ctr[:, 2] < zmin + .16) & (ctr[:, 1] > .58 * H) & (ctr[:, 1] < .92 * H) & (fn[:, 2] < -.45) & (abs(ctr[:, 0]) < .20) & (lo_ > .55)] = 2; cod[np.isin(M, caso.get('faro', []))] = 2; cod[vid] = 1; faro = cod == 2
    fy, fz = (float(np.average(ctr[faro][:, 1], weights=ar[faro])), float(np.average(ctr[faro][:, 2], weights=ar[faro]))) if faro.any() else (.72 * H, float(zmin) + .05)
    goma = np.zeros(len(T), bool)      # la cubierta se aligera aparte: si no, los discos y los rayos se llevan todas las caras
    for k in (1, 2):
        w = np.where(G == k)[0]; i_ = islas(V, T[w], O[:len(w)] * 0); q = V[T[w]]
        for z in np.unique(i_):
            if np.ptp(q[i_ == z][..., 1]) > 1.85 * W[k - 1][1]: goma[w[i_ == z]] = True
    clave = M.astype(int) * 10 + cod; trozos = {'cuerpo': G == 0, 'manubrio': G == 3, 'wheel_f': (G == 1) & ~goma, 'wheel_r': (G == 2) & ~goma, 'goma_f': (G == 1) & goma, 'goma_r': (G == 2) & goma}; model, cal, tot = {}, [], [0, 0]
    cupo = {k: v[0] for k, v in CARAS.items()}
    for e in 'fr':
        if not trozos['wheel_' + e].any(): cupo['goma_' + e] = 4500      # la rueda venia de una sola pieza
    # cuanto se dibuja de cada parte: proporcional a su dificultad, con tope
    for nv in (0,):
        for pn, sel in trozos.items():
            if not sel.any(): continue
            tt, kk = T2[sel], clave[sel]
            for chico in ((0, .015, .03, .045) if nv == 0 else (.05, .10)):
                q = sin_bulones(V2, tt, chico) if chico else np.ones(len(tt), bool); v, nn, u, t, cl_ = aligera(V2, U2, tt[q], kk[q], cupo[pn])
                if len(t) < cupo[pn] * 1.12: break
            m_ = np.repeat(cl_ // 10, 3); c_ = np.repeat(cl_ % 10, 3); uv = np.zeros((len(u), 2))
            for m in np.unique(m_): q = m_ == m; (a, w), p0, w0 = uvm[m]; uv[q] = p0 + np.clip((u[q] - a) / w, 0, 1) * w0
            tot[nv] += len(t); g = c_[t[:, 0]] == 1
            if nv == 0: model.setdefault({'cuerpo': 'body', 'goma_f': 'wheel_f', 'goma_r': 'wheel_r'}.get(pn, pn), []).extend([('LR_pack', v, nn, uv, c_.astype(float), t[~g]), ('LR_glass', v, nn, uv, c_.astype(float), t[g])])
    f = ROOT + f'vehicles/{id}/'; os.makedirs(f, exist_ok=True); im = Image.fromarray(np.uint8(np.clip(at, 0, 1) * 255), 'RGBA'); im.save(f + 'atlas.png', optimize=True); om[..., 2] = om[..., 1]; om[..., 1] = om[..., 0]; om[..., 0] = 0; Image.fromarray(np.uint8(np.clip(om, 0, 1) * 255)).resize((512, 512), Image.BOX).save(f + 'brillo.png', optimize=True)
    save(f + 'model.glb', model); tot[1] = de_calle(f, model)
    im_ = open(ROOT + 'vehicles/nimbo_hatch/atlas.png.import').read(); im_ = im_[im_.index('[params]'):]
    for x in ('atlas', 'brillo'):
        if not os.path.exists(f + x + '.png.import'): open(f + x + '.png.import', 'w').write(f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://vehicles/{id}/{x}.png"\n\n' + im_)
    # medidas para sentarse: manijas, asiento y posapies
    man = V[T[G == 3]].reshape(-1, 3); pun = [];
    for lado in (-1, 1):
        q = man[(man[:, 0] * lado > .12) & (man[:, 1] < H * 1.0) & (man[:, 1] > W[0][1] * 2 + .08)]; xm = np.percentile(q[:, 0] * lado, 99) if len(q) else .33; pun.append((lado, float(xm)))
    todo = V[T].reshape(-1, 3); wh = [[0., float(W[0][0][1]), float(W[0][0][2])], [0., float(W[1][0][1]), float(W[1][0][2])]]; B = V[T[G != 9]].reshape(-1, 3); B = B[abs(B[:, 1]) < 2]; z0, z1 = np.percentile(B[:, 2], .1), np.percentile(B[:, 2], 99.9); w9 = float(np.percentile(abs(B[:, 0]), 99) * 2)
    np.savez_compressed(SRC + f'c/{cl}/hecho.npz', V=V, T=T, G=G); info = dict(L=float(z1 - z0), W=w9, H=float(H), r=float(W[1][1]), rf=float(W[0][1]), wheels=wh, pack=True, color=True, moto=True, eje=[*map(float, o), math.degrees(math.atan2(ej[2], ej[1]))], faro=[fy, fz])
    rr = W[1][1]; c3 = [int(col[i:i + 2], 16) / 255 for i in (1, 3, 5)]; red = 9000 if kw < 20 else 13500 if kw > 90 else 10000; mt = top * 1.02 / 3.6; largo = z1 - z0; esp = [q for q in ('i6',)]
    D = dict(id=f'"{id}"', model_path=f'"res://vehicles/{id}/model.glb"', category='"civil"', two_wheels='true', half_track_f='0.300', half_track_r='0.300', axle_f=f'{wh[0][2]:.3f}', axle_r=f'{wh[1][2]:.3f}', radius_f=f'{W[0][1]:.3f}', radius_r=f'{rr:.3f}', size=f'Vector3(0.72, {H:.2f}, {largo:.2f})', display_name=f'"{nom}"', brand=f'"{marca}"', year=anio, description=f'"{txt}"', default_paint='Color(%.4f, %.4f, %.4f, 1)' % tuple(c3), default_metallic=.45, default_gloss=.88, mass=kg + 70, cg_height=.42, power_kw=kw, power_rpm=int(red * .87),
             torque_nm=round(kw * 1000 / (red * .87 * 2 * math.pi / 60) * 1.12, 1), torque_rpm=int(red * .66), idle_rpm=1100, redline=red, final_drive=f'{red * 2 * math.pi / 60 * rr / mt / .7:.3f}', shift_time=.10 if kw > 90 else .16, top_speed_kmh=top, zero_to_100=z100, grip=grip, brake_decel=round(9.2 + (grip - .94) * 9, 1), max_steer_deg=34, downforce=.5 if grip > 1.2 else .2, engine_pitch=round({True: 1.75, False: 1.35}[kw > 90] if kw > 20 else 1.1, 2), headlights=f'Vector3(0.02, {fy:.2f}, {fz:.2f})', exhausts=f'PackedVector3Array(0.16, 0.35, {wh[1][2] + .05:.2f})', bumper_camera=f'Vector3(0, 0.6, {z0 - .08:.2f})', hood_camera=f'Vector3(0, {H * .93:.2f}, {z0 * .45:.2f})', cockpit_camera=f'Vector3(0, {H + .42:.2f}, 0.05)')
    t = open(ROOT + 'vehicles/raya_moto/vehicle.tres').read()
    for a, v in D.items(): t, n = re.subn(rf'(?m)^{a} = .*$', lambda m: f'{a} = {v}', t); t = t if n else t.rstrip() + f'\n{a} = {v}\n'
    open(f + 'vehicle.tres', 'w').write(t); json.dump(dict(id=id, info=info, ficha=dict(price=precio, tank=tanque, use=uso, seats=2 if id not in ('shura_gp', 'falco_v7', 'kohaku_500') else 1, trunk=2, shop='dealer_new', fuel='nafta', moto=True)), open(SRC + f'c/{cl}/hecho.json', 'w'))
    print('OK %-12s L%.2f H%.2f caras %d / %d  faro %d cola %d vidrio %d  %d KB' % (id, largo, H, *tot, (cod == 2).sum(), (cod == 3).sum(), vid.sum(), sum(os.path.getsize(f + x) for x in os.listdir(f)) // 1024), flush=True)


# Donde agarra, se sienta y apoya los pies quien la maneja, medido en la malla: puno [x, y, z, dy/dx, dz/dx, radio], silla [alto, z], pie [x, y, z]
MONTA = dict(
    shura_gp=([.262, .809, -.416, -.44, .28, .017], [.80, .26], [.22, .39, .285]), falco_v7=([.30, .852, -.282, -.27, .43, .022], [.75, .37], [.28, .285, .06]),
    hachi_rr=([.255, .795, -.416, -.40, .41, .017], [.81, .22], [.22, .40, .29]), akuma_x=([.30, .935, -.50, -.59, .26, .017], [.91, .16], [.19, .30, .12]),
    midori_10=([.265, .826, -.398, -.35, .45, .017], [.83, .28], [.22, .395, .28]), kappa_6r=([.262, .868, -.377, -.63, .79, .02], [.82, .26], [.22, .37, .29]),
    benio_v4=([.313, .862, -.409, -.31, .49, .019], [.84, .22], [.22, .41, .30]), aoi_3=([.29, .941, -.291, -.20, .38, .024], [.80, .28], [.24, .33, .26]),
    mikado_9=([.313, 1.086, -.274, 0, .28, .017], [.82, .28], [.25, .32, .28]), kaminari_7=([.285, 1.006, -.301, -.01, .62, .017], [.81, .28], [.22, .35, .17]),
    tabi_700=([.235, 1.119, -.235, .05, .42, .019], [.82, .30], [.19, .30, .25]), koi_125=([.24, 1.095, -.135, -.03, .53, .017], [.81, .28], [.19, .345, .065]),
    yoru_1000=([.265, 1.023, -.32, -.03, .25, .016], [.85, .26], [.21, .36, .29]), matsu_650=([.343, 1.075, -.276, -.36, .74, .023], [.82, .28], [.25, .27, .16]),
    showa_1100=([.265, 1.097, -.24, 0, .80, .016], [.82, .28], [.19, .28, .12]), kohaku_500=([.25, .943, -.438, -.46, .81, .015], [.76, .34], [.25, .31, .14]),
    mikan_19=([.277, 1.049, -.242, -.15, .83, .024], [.80, .30], [.22, .295, .155]), kinako_cafe=([.343, 1.059, -.31, .01, .19, .023], [.80, .30], [.22, .29, .16]),
    kaeru_135=([.277, 1.010, -.178, -.03, .37, .015], [.80, .22], [.25, .35, .06]), kuro_125=([.345, 1.07, -.235, 0, 0, .018], [.79, .26], [.22, .32, .24]),
    suzume_50=([.295, .865, -.247, 0, .44, .019], [.73, .20], [.20, .235, .05]), nagisa_1300=([.39, 1.083, -.05, -.60, .90, .018], [.72, .37], [.27, .30, -.12]))


def fichas():
    """Suma las motos hechas a traffic.json y a la lista de vehiculos, al final: no se mueve nada de lo que ya estaba."""
    for p, k in (('assets/models/traffic.json', 'info'), ('data/life/vehicles.json', 'ficha')):
        t = open(ROOT + p).read(); d = json.loads(t)
        for cl in FICHA:
            h = json.load(open(SRC + f'c/{cl}/hecho.json')); v = h[k]
            if k == 'info': v.update(zip(('puno', 'silla', 'pie'), MONTA[h['id']]))
            d[h['id']] = v
        open(ROOT + p, 'w').write(json.dumps(d, ensure_ascii=False, indent=1 if t.startswith('{\n') else None))


if __name__ == '__main__':
    if sys.argv[2:] == ['--fichas']: fichas()
    else:
        for c in sys.argv[2:] or list(FICHA): hacer(c)
