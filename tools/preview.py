import json,struct,sys,numpy as np
from PIL import Image,ImageDraw
def load(p):
    r=open(p,'rb').read();n=struct.unpack('<I',r[12:16])[0];j=json.loads(r[20:20+n]);b=r[28+n:]
    def acc(i):
        a=j['accessors'][i];v=j['bufferViews'][a['bufferView']]
        t={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']];c={'SCALAR':1,'VEC3':3}[a['type']]
        return np.frombuffer(b,t,a['count']*c,v.get('byteOffset',0)).reshape(-1,c)
    col={'skin':(190,140,110),'feet':(190,140,110),'suit':(40,40,48),'gold':(212,165,50),'white':(225,225,220),'hair':(30,22,18),'eyes':(230,230,230),'shirt':(70,76,86),'shorts':(34,37,45)}
    T=[]
    for m in j['meshes']:
        pr=m['primitives'][0];V=acc(pr['attributes']['POSITION']);I=acc(pr['indices']).ravel().reshape(-1,3)
        c=col.get(j['materials'][pr['material']]['name'],(20,15,10))
        T+=[(V[t],c) for t in I]
    return T
im=Image.new('RGB',(1200,900),(150,170,190));d=ImageDraw.Draw(im)
def draw(T,cx,cy,s,yaw):
    R=np.array([[np.cos(yaw),0,np.sin(yaw)],[0,1,0],[-np.sin(yaw),0,np.cos(yaw)]])
    for V,c in sorted([(V@R.T,c) for V,c in T],key=lambda t:t[0][:,2].mean()):
        n=np.cross(V[1]-V[0],V[2]-V[0]);l=abs(n[2])/(np.linalg.norm(n)+1e-12)
        d.polygon([(cx+p[0]*s,cy-p[1]*s) for p in V],fill=tuple(int(x*(.45+.55*l)) for x in c))
F=load('human.glb');R=load('sample_mods/rami_character/rami_character.glb')
draw(F,200,880,460,0);draw(F,500,880,460,.8);draw(F,800,880,460,3.1416);draw(R,330,1750,900,9) if False else None;draw(F,1050,2850,1650,.3)
im.save(sys.argv[1])
