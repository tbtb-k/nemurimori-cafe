"""効果音と音楽を作るスクリプト。使い方: python make_audio.py（numpy と ffmpeg が必要）"""
import numpy as np, wave, os, subprocess
SR=32000; OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','audio')
f=lambda n:440*2**((n-69)/12)
def note(n,d,v=.3,dec=4,kind='box'):
    t=np.arange(int(SR*d))/SR; w=f(n)
    if kind=='box': s=np.sin(2*np.pi*w*t)*np.exp(-t*dec)+.35*np.sin(2*np.pi*w*3*t)*np.exp(-t*dec*2.5)+.12*np.sin(2*np.pi*w*5.4*t)*np.exp(-t*dec*5)
    else: s=(np.sin(2*np.pi*w*t)+.4*np.sin(2*np.pi*w*2*t))*np.minimum(1,t/.35)*np.minimum(1,(d-t)/.5)
    return s*v*np.minimum(1,t/.004)
def put(b,s,at):
    i=int(at*SR); e=min(len(b),i+len(s)); b[i:e]+=s[:e-i]
    if i+len(s)>len(b): r=s[e-i:]; b[:len(r)]+=r   # 終わりの余韻を先頭へ回して、つなぎ目をなくす
def save(name,b,ogg=False):
    b=b/max(1,np.abs(b).max()/.85); p=f'{OUT}/{name}.wav'
    with wave.open(p,'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((b*32767).astype('<i2').tobytes())
    if ogg: subprocess.run(['ffmpeg','-v','error','-y','-i',p,'-c:a','libvorbis','-q:a','4',f'{OUT}/{name}.ogg'],check=True); os.remove(p)
def seq(ns,step,d,v=.35,dec=5):
    b=np.zeros(int(SR*(step*len(ns)+d)))
    for i,n in enumerate(ns): put(b,note(n,d,v,dec),i*step)
    return b
save('pickup',seq([79,86],.07,.5)); save('good',seq([72,76,79,84,88],.09,1.0)); save('perfect',seq([72,79,84,88,91,96],.08,1.3)); save('click',note(84,.12,.3,25))
t=np.arange(int(SR*.35))/SR; save('bump',.5*np.sin(2*np.pi*(180*t-190*t*t))*np.exp(-t*9))
r=np.random.default_rng(1); t=np.arange(int(SR*.9))/SR; n=np.convolve(r.normal(0,1,len(t)),np.ones(6)/6,'same'); save('cook',.35*n*np.exp(-t*3)*(1+np.sin(2*np.pi*11*t))*.6)
# ♪ ねむり森のテーマ（3拍子・16小節）
bpm=88; q=60/bpm; bars=16; b=np.zeros(int(SR*q*3*bars))
ch=[(53,57,60,64),(52,55,59,62),(50,53,57,60),(48,52,55,59),(46,50,53,57),(45,48,52,55),(43,46,50,53),(48,52,55,58)]
mel=[[(0,72,1),(1,76,1),(2,77,1)],[(0,79,2),(2,76,1)],[(0,77,1),(1,74,1),(2,72,1)],[(0,71,2.5)],[(0,70,1),(1,74,1),(2,77,1)],[(0,76,2),(2,72,1)],[(0,74,1),(1,70,1),(2,67,1)],[(0,72,2.5)],
     [(0,84,1),(1,81,1),(2,77,1)],[(0,79,1.5),(1.5,83,.5),(2,79,1)],[(0,81,1),(1,77,1),(2,74,1)],[(0,76,2.5)],[(0,77,1),(1,82,1),(2,81,1)],[(0,79,1.5),(1.5,76,.5),(2,72,1)],[(0,70,1),(1,74,1),(2,79,1)],[(0,77,2.5)]]
for i in range(bars):
    c=ch[i%8]; at=i*3*q; put(b,note(c[0]-12,q*3,.2,1.2),at)
    for k,x in enumerate(c[1:]): put(b,note(x,q*3.2,.05,1,'pad'),at)
    for k in (1,2): put(b,note(c[k]+12,q*1.5,.08,4),at+k*q)
    for s,nn,d in mel[i]: put(b,note(nn,q*d+1.2,.26,2.6),at+s*q)
save('bgm',b,True); print('AUDIO',sorted(os.listdir(OUT)))
