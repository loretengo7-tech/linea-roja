# El cielo de tormenta del estilo anime: una foto CC0 pasada a pinceladas (Kuwahara de 8 sectores) y a la paleta azul del estilo.
# Uso: python3 -I tools/estilo/cielo_tormenta.py overcast_soil_puresky.jpg assets/estilo/cielo_tormenta.webp   (dl.polyhaven.org, «Tonemapped JPG»)
import sys, numpy as np
from PIL import Image
Image.MAX_IMAGE_PIXELS=None
src,out=sys.argv[1:3]
W,H=2048,768
im=Image.open(src).convert('RGB'); w,h=im.size
a=np.asarray(im.crop((0,0,w,h//2)).resize((W,1024),Image.LANCZOS),np.float32)/255
v=1-(np.arange(H)+.5)/H; el=v**1.35
y=(1-el)*1023; y0=np.floor(y).astype(int).clip(0,1022); f=(y-y0)[:,None,None]
a=a[y0]*(1-f)+a[y0+1]*f
def kuw(a,r,n=8):
    P=r+1; b=np.pad(np.pad(a,((0,0),(P,P),(0,0)),'wrap'),((P,P),(0,0),(0,0)),'edge')
    l=b@np.array([.3,.59,.11],np.float32)
    num=0;den=0
    for k in range(n):
        t0=2*np.pi*k/n; s=0;s1=0;s2=0;c=0
        for dy in range(-r,r+1):
            for dx in range(-r,r+1):
                d=np.hypot(dx,dy)
                if d>r: continue
                da=abs((np.arctan2(dy,dx)-t0+np.pi)%(2*np.pi)-np.pi)
                if d>0 and da>np.pi/n*1.25: continue
                sl=(slice(P+dy,P+dy+a.shape[0]),slice(P+dx,P+dx+a.shape[1]))
                s=s+b[sl]; q=l[sl]; s1=s1+q; s2=s2+q*q; c+=1
        m=s/c; var=np.maximum(s2/c-(s1/c)**2,0)
        we=np.exp(-np.sqrt(var)*220)+1e-9
        num=num+m*we[...,None]; den=den+we
    return num/den[...,None]
a=kuw(a,7); a=kuw(a,5); a=kuw(a,3)
l=a@np.array([.3,.59,.11],np.float32)
# relieve: se saca la luz pareja de fondo y se abre el contraste
def bl(x,s):
    for ax,md in((1,'wrap'),(0,'edge')):
        for _ in range(2):
            pd=[(0,0),(0,0)]; pd[ax]=(s,s+1); c=np.cumsum(np.pad(x,pd,md),ax,dtype=np.float64)
            x=((c[:,2*s+1:]-c[:,:-2*s-1]) if ax==1 else (c[2*s+1:]-c[:-2*s-1]))/(2*s+1)
    return x
base=bl(l,170)[:H,:W]
d=l-base
pie=np.clip(v/.30,0,1)[:,None]; pie=pie*pie*(3-2*pie)      # cerca del horizonte la bruma se come el dibujo
t=np.clip(.43+d*1.75*(.25+.75*pie)+(base-base.mean())*.35*pie,0,1)
# escalones suaves, como capas de pintura
n=7; q=t*n; fr=q-np.floor(q); t2=(np.floor(q)+np.clip((fr-.5)*2.4+.5,0,1))/n; t=t*.45+t2*.55
pal=np.array([[.13,.15,.24],[.24,.28,.41],[.40,.46,.60],[.60,.66,.76],[.84,.87,.90]],np.float32)
x=t*4; i=np.clip(np.floor(x).astype(int),0,3); g=(x-i)[...,None]
o=pal[i]*(1-g)+pal[i+1]*g
Image.fromarray((np.clip(o,0,1)*255+.5).astype(np.uint8)).save(out,quality=88,method=6)
