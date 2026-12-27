import os,sys,re,glob,hashlib,json,base64,io,copy
import xml.etree.ElementTree as ET
import numpy as np
from PIL import Image
S='http://www.w3.org/2000/svg';X='http://www.w3.org/1999/xlink'
ET.register_namespace('',S);ET.register_namespace('xlink',X)
q=lambda t:'{%s}%s'%(S,t);HREF='{%s}href'%X
gb={};layar={}
def gambar(b64):
    h=hashlib.md5(b64.encode()).hexdigest()[:8]
    if h in gb:return gb[h]
    if os.path.exists('web/gambar/'+h+'.webp') and '--ulang' not in sys.argv:
        gb[h]={'dasar':h+'.webp','otot':h+'-otot.webp' if os.path.exists('web/gambar/'+h+'-otot.webp') else None};return gb[h]
    im=Image.open(io.BytesIO(base64.b64decode(b64))).convert('RGBA');w=min(1000,im.width);im=im.resize((w,round(im.height*w/im.width)),Image.LANCZOS)
    a=np.asarray(im).astype(float);rgb=a[...,:3];mx=rgb.max(-1);mn=rgb.min(-1);
    sat=(rgb[...,0]-rgb[...,1])  # merah muda: merah jauh di atas hijau
    m=np.clip((sat-22)/45,0,1);ada=(m*(a[...,3]>40)).mean()>.004
    lum=(rgb*[.3,.59,.11]).sum(-1,keepdims=True);abu=lum*np.array([1.0,.975,.965])
    dasar=a.copy();dasar[...,:3]=rgb*(1-m[...,None])+np.clip(abu*1.12,0,255)*m[...,None]
    o={'dasar':h+'.webp','otot':(h+'-otot.webp') if ada else None}
    Image.fromarray(dasar.astype('uint8')).save('web/gambar/'+o['dasar'],quality=84,method=6)
    if ada:
        k=a.copy();k[...,3]=a[...,3]*m;Image.fromarray(k.astype('uint8')).save('web/gambar/'+o['otot'],quality=86,method=6)
    gb[h]=o;return o
num=r'-?\d*\.?\d+(?:e-?\d+)?'
def pts(d):
    x=y=0;o=[]
    for c,a in re.findall(r'([MLHVC])([^MLHVCZ]*)',d):
        v=[float(z) for z in re.findall(num,a)]
        if c in'ML':
            for i in range(0,len(v),2):x,y=v[i:i+2];o.append((x,y))
        elif c=='H':x=v[-1];o.append((x,y))
        elif c=='V':y=v[-1];o.append((x,y))
        else:x,y=v[-2:];o.append((x,y))
    return o
def pita(g,grad):
    F={};ek=[];sw=2.4
    for p in g.iter(q('path')):
        d=p.get('d');f=p.get('fill')
        P=pts(d)
        if not f or f=='none':
            ek.append([P[0][0],P[-1][0],P[0][1],p.get('stroke'),float(p.get('stroke-width',1))]);continue
        sw=float(p.get('stroke-width',1))
        if P[0][1]<=P[2][1]:continue
        x=round(P[0][0],2);b=P[0][1];t=P[2][1]
        if f.startswith('#'):F.setdefault(x,[None,b,t,None,None])[4]=t;F[x][1]=b
        else:
            c=grad.get(f[5:-1],'#D62A6F');r,gg,bb=[int(c[i:i+2],16) for i in(1,3,5)]
            e=F.setdefault(x,[None,b,t,None,None]);e[0]=t;e[3]='g' if r<140 else 'k';e[1]=b
    xs=sorted(F);n=len(xs);
    if n<2:return None
    p=(xs[-1]-xs[0])/(n-1);b=F[xs[0]][1];pen=min([F[x][4] for x in xs if F[x][4]] or [min(F[x][0] for x in xs if F[x][0])])
    v=[None if F[x][0] is None else [round((b-F[x][0])/(b-pen),3),F[x][3]] for x in xs]
    return {'x':round(xs[0],2),'b':round(b,2),'p':round(p,3),'H':round(b-pen,2),'r':round(sw,2),'v':v,'e':[[round(z,2) if isinstance(z,float) else z for z in e] for e in ek]}
def olah(f):
    s=open(f).read();s=re.sub(r' id="([^"]*)"',lambda m:' id="%s"'%m.group(1).replace('&','&amp;') if '&' in m.group(1) and '&amp;' not in m.group(1) else m.group(0),s)
    R=ET.fromstring(s);D={}
    for d in R.iter(q('defs')):
        for e in d:D[e.get('id')]=e
    grad={k:e[0].get('stop-color') for k,e in D.items() if e.tag.endswith('Gradient')}
    for g in R.iter(q('g')):
        n=g.get('id') or ''
        if not re.match(r'(iPhone|Jam) v3, ',n):continue
        key=('p-' if n[0]=='i' else 'j-')+re.sub(r'[^a-z0-9]+','-',n.split(', ',1)[1].lower()).strip('-')
        g=copy.deepcopy(g);rc=g.find(q('rect'));x,y,w,h=[float(rc.get(k)) for k in('x','y','width','height')]
        g.attrib.pop('filter',None)
        for e in list(g.iter()):
            i=e.get('id')
            if i and e.tag!=q('mask'):
                del e.attrib['id'];e.set('data-n',re.sub(r'_\d+$','',i))
                if e.tag==q('text'):e.attrib.pop('style',None);e.attrib.pop('data-n')
        # pita
        for e in g.iter(q('g')):
            if e.get('data-n')=='Pita repetisi':
                o=pita(e,grad)
                if o:
                    for c in list(e):e.remove(c)
                    e.set('data-pita',json.dumps(o,separators=(',',':')))
        # otot
        par={c:p for p in g.iter() for c in p};pakai={}
        def ref(e):
            for a,v in e.attrib.items():
                for i in re.findall(r'url\(#([^)]+)\)',v):yield i
                if a==HREF and v.startswith('#'):yield v[1:]
        extra=[]
        for e in list(g.iter(q('rect'))):
            m=re.match(r'url\(#(pattern[^)]+)\)',e.get('fill') or '')
            if not m:continue
            pt=D[m.group(1)];us=pt.find(q('use'));im=D[us.get(HREF)[1:]];o=gambar(im.get(HREF).split(',',1)[1])
            u=key+'-'+m.group(1)
            for sfx,file in(('',o['dasar']),('o',o['otot'])):
                if not file:continue
                if u+sfx not in pakai:
                    P2=ET.Element(q('pattern'),{'id':u+sfx,'patternContentUnits':'objectBoundingBox','width':'1','height':'1'})
                    ET.SubElement(P2,q('image'),{'href':'gambar/'+file,'width':im.get('width'),'height':im.get('height'),'preserveAspectRatio':'none','transform':us.get('transform','')});pakai[u+sfx]=P2
            e.set('fill','url(#%s)'%u);e.set('data-l','gambar')
            if o['otot']:
                e2=copy.deepcopy(e);e2.set('fill','url(#%so)'%u);e2.set('data-l','otot');pr=par[e];pr.insert(list(pr).index(e)+1,e2)
        need=[];see=set()
        def jalan(e):
            for z in e.iter():
                for i in ref(z):
                    if i in see or i.startswith(key):continue
                    see.add(i);c=copy.deepcopy(D[i]) if i in D else None
                    if c is None:continue
                    need.append((i,c));jalan(c)
        jalan(g)
        sv=ET.Element(q('svg'),{'viewBox':'%g %g %g %g'%(x,y,w,h),'width':'%g'%w,'height':'%g'%h,'fill':'none'})
        df=ET.SubElement(sv,q('defs'))
        for i,c in need:df.append(c)
        for c in pakai.values():df.append(c)
        sv.append(g)
        t=ET.tostring(sv,encoding='unicode')
        for i,_ in need:t=t.replace('url(#%s)'%i,'url(#%s-%s)'%(key,i)).replace('id="%s"'%i,'id="%s-%s"'%(key,i)).replace('href="#%s"'%i,'href="#%s-%s"'%(key,i))
        # mask di dalam isi
        for i in set(re.findall(r'<mask id="(mask[^"]+)"',t)):t=t.replace('url(#%s)'%i,'url(#%s-%s)'%(key,i)).replace('id="%s"'%i,'id="%s-%s"'%(key,i))
        t=re.sub(r'ransform="[^"]*"|(\d+\.\d\d)\d+',lambda m:m.group(1) or m.group(0),t).replace(' xml:space="preserve"','').replace('\n','').replace(' letter-spacing="0em"','').replace(' data-n="Vector"','').replace(' font-family="Urbanist"','').replace(' stroke-linecap="round" stroke-linejoin="round"',' class="b"')
        layar[key]={'j':key[0],'x':x,'y':y,'w':w,'h':h,'svg':t}
for f in sorted(glob.glob('svg/*.svg')):olah(f)
open('web/layar.json','w').write('[\n'+',\n'.join(json.dumps({'id':k,**v},ensure_ascii=False,separators=(',',':')) for k,v in layar.items())+'\n]\n')
print(len(layar),sum(len(v['svg']) for v in layar.values()),max((len(v['svg']),k) for k,v in layar.items()))
for k,v in layar.items():
    R=ET.fromstring(v['svg']);o=[]
    for g in R.iter(q('g')):
        n=g.get('data-n') or ''
        if re.match(r'^(Tombol|Tab|Label|Ubah|Langkah|Rekam|Set \d|Untuk|Mulai di|Izin|Tentang|Latihan lain|Pengaturan|Hari ini|Riwayat|Acuan|Buka)',n) or n in('Angkat depan','Rotasi luar','Tarikan','Tarikan trapezius','Angkat depan, set 2','Rotasi luar, set 3','Rekam acuan baru','Ubah target'):
            o.append(n+'='+'/'.join(''.join(t.itertext()) for t in g.iter(q('text')))[:28])
    print(k,'|',' ; '.join(o))
