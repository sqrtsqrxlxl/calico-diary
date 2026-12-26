import numpy as np
from PIL import Image, ImageFilter, ImageDraw
rng=np.random.default_rng(7)
# ---- background: grainy black-and-white studio blur
W,H=1600,800
q=4; w,h=W//q,H//q
yy,xx=np.mgrid[0:h,0:w].astype(np.float32)
base=np.full((h,w),18.0,np.float32)
def ring(cx,cy,r,t,amp):
    d=np.hypot(xx-cx,yy-cy); return amp*np.exp(-((d-r)/t)**2)
base+=ring(w*0.80,h*0.30,h*0.36,h*0.085,58)       # big soft ring, like the O
base+=ring(w*0.10,h*0.95,h*0.30,h*0.05,16)
base+=26*np.exp(-(((xx-w*0.55)/(w*0.5))**2+((yy-h*0.1)/(h*0.5))**2))  # soft light
im=Image.fromarray(np.clip(base,0,255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5)).resize((W,H),Image.BICUBIC)
a=np.asarray(im).astype(np.float32)
Y,X=np.mgrid[0:H,0:W].astype(np.float32)
a*=1-0.45*(((X-W/2)/(W/2))**2*0.6+((Y-H/2)/(H/2))**2*0.4)   # vignette
g=rng.normal(0,1,(H,W)).astype(np.float32)
g2=np.asarray(Image.fromarray(((rng.normal(0,1,(H//2,W//2))*40)+128).clip(0,255).astype(np.uint8)).resize((W,H),Image.BILINEAR)).astype(np.float32)-128
a+=g*9+g2*0.22                                               # film grain, two sizes
# a few faint vertical scratches and dust
for _ in range(7):
    x=int(rng.integers(0,W)); a[:,x:x+1]+=rng.uniform(4,10)
for _ in range(120):
    x,y=int(rng.integers(0,W)),int(rng.integers(0,H)); a[y:y+2,x:x+2]+=rng.uniform(15,45)
Image.fromarray(np.clip(a,0,255).astype(np.uint8)).convert('RGB').save('assets/weekend/look/title-background.jpg',quality=82)

# ---- hand-drawn red marker strokes (dry brush), transparent PNG
def stroke(path,W,H,width,name):
    S=2
    m=Image.new('L',(W*S,H*S),0); d=ImageDraw.Draw(m)
    pts=np.array(path,np.float32)*S
    # dense resample
    seg=np.hypot(*np.diff(pts,axis=0).T); t=np.concatenate([[0],np.cumsum(seg)]); n=int(t[-1]/1.5)
    u=np.linspace(0,t[-1],n); px=np.interp(u,t,pts[:,0]); py=np.interp(u,t,pts[:,1])
    wob=np.convolve(rng.normal(0,1,n),np.ones(60)/60,'same')*6*S
    for i in range(n):
        f=i/n
        r=width*S/2*(0.55+0.45*np.sin(np.pi*min(1,f*6)/2))*(1-0.5*max(0,(f-0.8)/0.2))*(1+0.12*np.sin(i/37.0))
        x,y=px[i],py[i]+wob[i]*0.25
        d.ellipse([x-r,y-r,x+r,y+r],fill=255)
    al=np.asarray(m.filter(ImageFilter.GaussianBlur(0.8*S))).astype(np.float32)/255
    # dry-brush streaks: noise smeared along x
    nz=rng.random((H*S,W*S)).astype(np.float32)
    nz=np.asarray(Image.fromarray((nz*255).astype(np.uint8)).filter(ImageFilter.BoxBlur(1)).resize((W*S//14,H*S),Image.BILINEAR).resize((W*S,H*S),Image.BILINEAR)).astype(np.float32)/255
    al*=np.clip((nz-0.30)*4.5,0,1)*0.25+0.75*np.clip((nz-0.22)*9,0,1)
    al*=0.9+0.1*rng.random(al.shape)
    out=np.zeros((H*S,W*S,4),np.uint8); out[...,0]=236; out[...,1]=46; out[...,2]=36; out[...,3]=(al*255).clip(0,255)
    Image.fromarray(out,'RGBA').resize((W,H),Image.LANCZOS).save('assets/weekend/look/'+name)
# underline: slightly rising swipe
stroke([(18,58),(140,50),(330,46),(520,40),(700,36),(782,30)],800,90,20,'marker-underline.png')
# loop: an open hand-drawn ellipse that overshoots
th=np.linspace(-2.6,4.2,90)
loop=[(300+262*np.cos(a)+8*np.sin(a*2),100+70*np.sin(a)-10*np.cos(a)*(a>2)) for a in th]
stroke(loop,600,200,9,'marker-loop.png')
