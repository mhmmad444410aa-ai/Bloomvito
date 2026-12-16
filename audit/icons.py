"""Read-only check of Godot Android launcher art in the actual APK (Pillow)."""
import io, math, os, subprocess, sys, zipfile
from PIL import Image
if len(sys.argv)!=3:
    raise SystemExit("python3 audit/icons.py APK ANDROID_DEBUG_TEMPLATE")
apk,template=sys.argv[1:]
aapt=os.path.join(os.environ['ANDROID_HOME'],'build-tools/35.0.0/aapt')
def tree(file):
    return subprocess.check_output([aapt,'dump','xmltree',apk,file],text=True)
scales={'mdpi':1,'hdpi':1.5,'xhdpi':2,'xxhdpi':3,'xxxhdpi':4}
issues=[]
def check(ok,n):
    if not ok:
        issues.append(n)
with zipfile.ZipFile(apk) as z,zipfile.ZipFile(template) as stock:
    print("Resources", [n for n in z.namelist() if 'res/mipmap-anydpi' in n])
    for n in z.namelist():
        if 'res/mipmap-anydpi' in n:print(tree(n))
    print([l.strip() for l in tree('AndroidManifest.xml').splitlines() if "android:icon" in l])
    for dpi,scale in [*scales.items(),('',None)]:
        res = 'res/mipmap' + ('-'+dpi+'-v4' if dpi else '')
        for kind in ('','_foreground','_background','_monochrome'):
            f=f'{res}/icon{kind}.webp'
            b=z.read(f)
            check(b!=stock.read(f),'template art '+f)
            i=Image.open(io.BytesIO(b)).convert('RGBA')
            if scale:
                need=int(scale*(108 if kind else 48))
                check(i.size==(need,need),f'size {f} {i.size}')
            if kind in ('_foreground','_monochrome'):
                a=i.getchannel('A')
                visible=[(x,y) for y in range(i.height) for x in range(i.width) if a.getpixel((x,y))>=128]
                check(len(visible)>0,'empty '+f)
                radii=[math.hypot((x+.5)/i.width-.5,(y+.5)/i.height-.5)*108.0 for x,y in visible]
                print(f, 'r_max(dp)',round(max(radii),2),'pixels beyond 33dp at >=50% alpha', sum(1 for r in radii if r>33))
                check(max(radii)<=33, 'radius '+f)
            if kind=='_background':
                check(i.getchannel('A').getextrema()==(255,255),'transparent background '+f)
    f='res/drawable/splash_icon.webp'
    check(z.read(f)!=stock.read(f),'template splash art')
    print('splash', Image.open(io.BytesIO(z.read(f))).size)
if issues:
    print('CHECK',*issues,sep='\n')
    sys.exit(1)
print('PASS all 24 launcher resources, 33dp radius, splash')
