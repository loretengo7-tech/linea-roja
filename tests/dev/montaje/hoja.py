# Primer cuadro, medio y ultimo de cada toma: hoja.py <carpeta de tomas> <salida.png> <toma> ...
import sys,glob
from PIL import Image,ImageDraw
T,S=sys.argv[1:3]; d=sys.argv[3:]; W=440; H=248; o=Image.new('RGB',(W*3,H*len(d)))
for r,n in enumerate(d):
    l=sorted(glob.glob(T+'/%s/*.jpg'%n))
    if not l: continue
    for c,i in enumerate((0,len(l)//2,-1)): o.paste(Image.open(l[i]).resize((W,H)),(c*W,r*H))
    ImageDraw.Draw(o).text((6,r*H+4),n,fill=(255,255,0))
o.save(S)
