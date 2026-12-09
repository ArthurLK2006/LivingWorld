"""Texturas repetíveis de pergaminho e couro, geradas por ruído (sem fonte de terceiros).

Saem em WebP: o JPEG gravado pelo Blender não é lido pelo Godot 4.7.2 (medido em 07/12/2026).
"""
import bpy
import numpy as np

rng_tex = np.random.default_rng(11)


# ------------------------------------------------------------------ texturas repetíveis
def noise(size, cells_x, cells_y):
    g=rng_tex.random((cells_y, cells_x))
    ys=np.linspace(0,cells_y,size,endpoint=False); xs=np.linspace(0,cells_x,size,endpoint=False)
    y0=ys.astype(int)%cells_y; x0=xs.astype(int)%cells_x
    y1=(y0+1)%cells_y; x1=(x0+1)%cells_x
    fy=ys-ys.astype(int); fx=xs-xs.astype(int)
    fy=fy*fy*(3-2*fy); fx=fx*fx*(3-2*fx)
    a=g[np.ix_(y0,x0)]; b=g[np.ix_(y0,x1)]; c=g[np.ix_(y1,x0)]; d=g[np.ix_(y1,x1)]
    return (a*(1-fx)+b*fx)*(1-fy)[:,None]+(c*(1-fx)+d*fx)*fy[:,None]

def fbm(size, base, octaves=5, gain=0.55):
    t=np.zeros((size,size)); amp=1.0; tot=0.0
    for o in range(octaves):
        n=base*(2**o); t+=amp*noise(size,n,n); tot+=amp; amp*=gain
    return t/tot

def hexc(h): return np.array([int(h[i:i+2],16)/255 for i in (1,3,5)])
def mix(a,b,t): return a[None,None,:]*(1-t[:,:,None])+b[None,None,:]*t[:,:,None]
def clamp01(x): return np.clip(x,0,1)

def save(target_dir, name, rgb):
    h,w,_=rgb.shape
    img=bpy.data.images.new(name,w,h,alpha=True)
    img.colorspace_settings.name="sRGB"
    rgba=np.ones((h,w,4),dtype=np.float32); rgba[:,:,:3]=clamp01(rgb)[::-1]
    img.pixels.foreach_set(rgba.ravel())
    sc=bpy.context.scene
    sc.view_settings.view_transform="Standard"
    sc.render.image_settings.file_format="WEBP"; sc.render.image_settings.quality=84; sc.render.image_settings.color_mode="RGB"
    img.save_render(str(target_dir / name)+".webp", scene=sc)
    print("OK",name)

def generate_textures(target_dir):
    # pergaminho
    S=768
    big=fbm(S,3,6,0.6); fine=noise(S,256,256); fib=noise(S,384,48)
    p=mix(hexc("#efe3c4"), hexc("#d9c496"), clamp01((big-0.42)*2.2))
    p+=((fine-0.5)*0.055)[:,:,None]+((fib-0.5)*0.035)[:,:,None]
    stain=clamp01((fbm(S,5,4,0.6)-0.60)*4.0)
    p=p*(1-0.10*stain[:,:,None])
    save(target_dir,"pergaminho",p)
    # couro
    S=512
    g1=noise(S,96,96); g2=noise(S,190,190); big=fbm(S,4,5,0.55)
    pores=clamp01((np.abs(g1-0.5)*2-0.55)*-1.6+0.35)
    l=mix(hexc("#2c1a11"), hexc("#4a2d1c"), clamp01((big-0.3)*1.8))
    l+=((g2-0.5)*0.07)[:,:,None]-(pores*0.035)[:,:,None]
    save(target_dir,"couro",l)
