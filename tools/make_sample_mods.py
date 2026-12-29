import json,struct,os
def put(i,t,**k):
    os.makedirs('sample_mods/'+i,exist_ok=True)
    json.dump(dict(id=i,name=i,version="1.0",author="F",api=1,type=t,**k),open(f'sample_mods/{i}/mod.json','w'),indent=1)
def glb(path,j,b):
    d=json.dumps(j).encode();d+=b' '*(-len(d)%4)
    open(path,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(d)+len(b))+struct.pack('<I4s',len(d),b'JSON')+d+struct.pack('<I4s',len(b),b'BIN\0')+b)
put('fast_run','data',settings={"run_speed":6.5,"jump_velocity":6})
# building: a plain block, proves the pipeline only
v=[(x,y,z) for x in(-2,2) for y in(0,3) for z in(-2,2)]
q=[0,1,3,2,4,6,7,5,0,4,5,1,2,3,7,6,0,2,6,4,1,5,7,3]
ix=[q[i+k] for i in range(0,24,4) for k in(0,2,1,0,3,2)]
b=b''.join(struct.pack('<3f',*p) for p in v)+struct.pack('<36H',*ix)
put('block_building','prop',model='block.glb',position=[0,0,-8])
glb('sample_mods/block_building/block.glb',{"asset":{"version":"2.0"},"scene":0,"scenes":[{"nodes":[0]}],"nodes":[{"mesh":0}],"meshes":[{"primitives":[{"attributes":{"POSITION":0},"indices":1}]}],"buffers":[{"byteLength":len(b)}],"bufferViews":[{"buffer":0,"byteLength":96},{"buffer":0,"byteOffset":96,"byteLength":72}],"accessors":[{"bufferView":0,"componentType":5126,"count":8,"type":"VEC3","min":[-2,0,-2],"max":[2,3,2]},{"bufferView":1,"componentType":5123,"count":36,"type":"SCALAR"}]},b)
import subprocess,zipfile
def gen(variant,i,t):
    put(i,t,model=i+'.glb')
    subprocess.run(['python3','tools/build_human.py',f'sample_mods/{i}/{i}.glb'],env=dict(os.environ,F_VARIANT=variant),check=True,stdout=subprocess.DEVNULL)
gen('rami','rami_character','character')
gen('coat','gold_coat','clothing')
put('double_jump','data',settings={"double_jump":1})
os.makedirs('bundled_mods',exist_ok=True)
for i in os.listdir('sample_mods'):
    if os.path.isdir('sample_mods/'+i):
        with zipfile.ZipFile(f'bundled_mods/{i}.zip','w',8) as z:
            for f in os.listdir('sample_mods/'+i): z.write(f'sample_mods/{i}/{f}',f)
