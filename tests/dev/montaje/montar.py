# Arma el trailer: python3 tests/dev/montaje/montar.py <carpeta de tomas> <salida.mp4> [guion.py]   (pide ffmpeg, numpy y Pillow)
import subprocess,glob,os,sys
AQ=os.path.dirname(os.path.abspath(__file__)); R=AQ+'/../../../'; TO=sys.argv[1].rstrip('/'); SA=sys.argv[2]
from PIL import Image,ImageDraw,ImageFont
import numpy as np
F=24; W,H=1280,720; V=R+'assets/voces/'; A=R+'assets/audio/'
exec(open(sys.argv[3] if len(sys.argv)>3 else AQ+'/guion.py').read())     # CLIPS=[(carpeta,desde,cuadros,entrada)], VOZ=[(id,s,texto)], MUS=[(archivo,desde_musica,s0,s1,vol)]
fo=ImageFont.truetype(R+'assets/fonts/noto-sans-jp-rotulos.otf',30)
try:
    from PIL import features
except Exception: pass
fs=ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSerif-Italic.ttf',34)
total=sum(c[2] for c in CLIPS); print('dura',total/F)
p=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r',str(F),'-i','-','-c:v','libx264','-crf','17','-preset','fast','-pix_fmt','yuv420p',SA+'.v.mp4'],stdin=subprocess.PIPE)
def cuadro(d,i):
    l=LI.setdefault(d,sorted(glob.glob(f'{TO}/{d}/*.jpg')) if os.path.isdir(f'{TO}/{d}') else [f'{AQ}/{d}.png'])
    im=Image.open(l[min(i,len(l)-1)]).convert('RGB')
    return np.asarray(im if im.size==(W,H) else im.resize((W,H),Image.LANCZOS)).astype(np.float32)
DU={q:float(subprocess.check_output(['ffprobe','-v','error','-show_entries','format=duration','-of','csv=p=0',V+q+'.ogg'])) for q,_,_ in VOZ}; LI={}; n=0; prev=None; cortes=[]
for d,i0,k,ent in CLIPS:
    cortes.append((round(n/F,2),d)); fuera=prev
    for j in range(k):
        x=cuadro(d,i0+j)
        if d=='titulo': z=1+.0007*j
        if ent=='funde' and j<12 and fuera is not None: a=(j+1)/13; x=x*a+fuera*(1-a)
        if ent=='negro' and j<16: x=x*((j+1)/16)
        if ent=='blanco' and j<7: a=(j+1)/8; x=x*a+255*(1-a)
        t=n/F
        if total-n<22: x=x*max(0,(total-n-4)/18)
        x[:60]=0; x[-60:]=0      # franjas
        prev=x
        for q,s,txt in VOZ:
            if any(s<s2<=t+.05 for _,s2,_ in VOZ): continue
            du=DU[q]
            if s-.05<=t<s+du+.35 and txt:
                im=Image.fromarray(x.clip(0,255).astype(np.uint8)); g=ImageDraw.Draw(im); w=g.textlength(txt,font=fs); g.text(((W-w)/2,H-112),txt,font=fs,fill=(255,250,240),stroke_width=2,stroke_fill=(10,6,14)); x=np.asarray(im).astype(np.float32)
        p.stdin.write(x.clip(0,255).astype(np.uint8).tobytes()); n+=1
p.stdin.close(); p.wait(); print(cortes)
T=total/F; inp=[]; fl=[]; names=[]
for k,(f,d0,s0,s1,vol) in enumerate(MUS):
    inp+=['-ss',str(d0),'-t',str(s1-s0),'-i',A+f]; L=s1-s0
    fl.append(f'[{k}:a]aresample=48000,aformat=channel_layouts=stereo,volume={vol},afade=t=in:d=0.6,afade=t=out:st={L-1.4}:d=1.4,adelay={int(s0*1000)}:all=1[m{k}]'); names.append(f'[m{k}]')
b=len(MUS); vn=[]
for k,(q,s,_) in enumerate(VOZ):
    inp+=['-i',V+q+'.ogg']; fl.append(f'[{b+k}:a]aresample=48000,aformat=channel_layouts=stereo,volume=1.9,adelay={int(s*1000)}:all=1[v{k}]'); vn.append(f'[v{k}]')
b+=len(VOZ)
for k,(f,s,vol) in enumerate(SON):
    inp+=['-i',A+f]; fl.append(f'[{b+k}:a]aresample=48000,aformat=channel_layouts=stereo,volume={vol},adelay={int(s*1000)}:all=1[s{k}]'); names.append(f'[s{k}]')
fl.append(''.join(names)+f'amix=inputs={len(names)}:normalize=0[mu]'); fl.append(''.join(vn)+f'amix=inputs={len(vn)}:normalize=0,asplit[vo][sc]')
fl.append('[mu][sc]sidechaincompress=threshold=0.03:ratio=5:attack=40:release=500[mm]'); fl.append(f'[mm][vo]amix=inputs=2:normalize=0,apad,atrim=0:{T},alimiter=limit=0.8:level=0,volume=0.84[o]')
subprocess.run(['ffmpeg','-v','error','-y']+inp+['-filter_complex',';'.join(fl),'-map','[o]','-c:a','aac','-b:a','192k',SA+'.a.m4a'],check=True)
subprocess.run(['ffmpeg','-v','error','-y','-i',SA+'.v.mp4','-i',SA+'.a.m4a','-c','copy','-movflags','+faststart',SA],check=True)
for x in ('.v.mp4','.a.m4a'): os.remove(SA+x)
