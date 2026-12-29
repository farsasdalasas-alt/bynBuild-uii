# every mesh: blend targets present, and how far each shape moves it
import json,struct,sys,numpy as np
r=open(sys.argv[1],'rb').read();n=struct.unpack('<I',r[12:16])[0];j=json.loads(r[20:20+n]);b=r[28+n:]
def acc(i):
    a=j['accessors'][i];v=j['bufferViews'][a['bufferView']]
    return np.frombuffer(b,'<f4',a['count']*3,v.get('byteOffset',0)).reshape(-1,3)
for m in j['meshes']:
    t=m['primitives'][0].get('targets',[])
    print(m['name'],len(t),[round(float(np.linalg.norm(acc(x['POSITION']),axis=1).max())*1000,1) for x in t])
# layered suit parts must stay outside the jacket, at rest and at full shape
M={m['name']:m['primitives'][0] for m in j['meshes']}
def pts(name,k,attr='POSITION'):
    p=M[name];v=acc(p['attributes'][attr])
    return v if k is None else v+acc(p['targets'][k][attr])
for k in (None,0,1,2):
    J=pts('Shirt',k);N=pts('Shirt',None,'NORMAL');out=[]
    for name in ('Lapel','White','Tie','Emblem'):
        P=pts(name,k);i=((P[:,None]-J[None])**2).sum(2).argmin(1)
        d=((P-J[i])*N[i]).sum(1)*1000
        out.append((name,'min mm',round(float(d.min()),1),'inside %',round(float((d<0).mean())*100,1)))
    print('rest' if k is None else ['heavier','slimmer','muscular'][k],out)
