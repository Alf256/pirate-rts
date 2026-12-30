"""Agouti et pintade marronne : des volumes fondus ensemble, peints sommet par sommet, puis
allégés par Blender. +X est l'avant de l'animal.

    python3 tools/models/caribbean_game.py   (numpy, scikit-image et Blender)
"""
import json, math, os, struct, subprocess, sys
import numpy as np
from skimage.measure import marching_cubes
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/models')
TRIANGLES={'agouti':1800,'guinea_fowl':4200}
THIN='''
import bpy,sys
f=sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=f)
o=[o for o in bpy.data.objects if o.type=='MESH'][0]
bpy.context.view_layer.objects.active=o;o.select_set(True);m=o.modifiers.new('d','DECIMATE');m.ratio=min(1,int(sys.argv[-2])/len(o.data.polygons));bpy.ops.object.modifier_apply(modifier='d')
for p in o.data.polygons:p.use_smooth=True
bpy.ops.export_scene.gltf(filepath=f,use_selection=True)
'''
def hx(s): return np.array([int(s[i:i+2],16)/255 for i in(0,2,4)])
def noise(p,f,seed=0):
    q=p*f+seed*7.3;return (np.sin(q[:,0]*2.1+np.sin(q[:,1]*1.7+q[:,2]))+np.sin(q[:,1]*2.6+np.sin(q[:,2]*2.2+q[:,0]))+np.sin(q[:,2]*2.3+np.sin(q[:,0]*1.9+1)))/3
class Beast:
    def __init__(s): s.v=[];s.hard=[]
    def cone(s,a,b,ra,rb,k=.05,flat=1.): s.v.append((np.array(a,float),np.array(b,float),ra,rb,k,flat))
    def pair(s,a,b,ra,rb,k=.04,flat=1.):
        for g in(1,-1): s.cone((a[0],a[1],a[2]*g),(b[0],b[1],b[2]*g),ra,rb,k,flat)
    def solid(s,a,b,ra,rb,col,n=7,both=True):
        """Corne, défense, œil : une pièce nette d'une seule couleur."""
        for g in((1,-1) if both else (1,)): s.hard.append((np.array([a[0],a[1],a[2]*g],float),np.array([b[0],b[1],b[2]*g],float),ra,rb,hx(col),n))
    def field(s,p):
        d=np.full(len(p),9.)
        for a,b,ra,rb,k,flat in s.v:
            q=p.copy();A,B=a.copy(),b.copy()
            if flat!=1: q[:,2]=(q[:,2]-A[2])/flat+A[2]
            w=B-A;t=np.clip((q-A)@w/max(w@w,1e-9),0,1);e=np.linalg.norm(q-A-t[:,None]*w,axis=1)-(ra+(rb-ra)*t)
            h=np.clip(k-np.abs(d-e),0,None)/k;d=np.minimum(d,e)-h*h*k*.25
        return d
    def build(s,name,paint,res=.02,bump=.004,bf=9.):
        P=np.array([x for v in s.v for x in(v[0]-max(v[2],v[3]),v[0]+max(v[2],v[3]),v[1]-max(v[2],v[3]),v[1]+max(v[2],v[3]))]);lo=P.min(0)-.05;hi=P.max(0)+.05
        n=np.ceil((hi-lo)/res).astype(int);g=np.stack(np.meshgrid(*[lo[i]+np.arange(n[i])*res for i in range(3)],indexing='ij'),-1).reshape(-1,3)
        f=s.field(g)+bump*noise(g,bf);V,F,N,_=marching_cubes(f.reshape(n),0,spacing=(res,)*3);V=V+lo;F=F[:,::-1]
        e=res*.6;N=np.stack([s.field(V+np.eye(3)[i]*e)-s.field(V-np.eye(3)[i]*e) for i in range(3)],1);N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9
        C=np.clip(paint(V,N),0,1);sh=.72+.28*np.clip(N[:,1:2]*.8+.6,0,1);C=C*sh
        T=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]);m=(T*N[F[:,0]]).sum(1).mean();F=F if m>0 else F[:,::-1]
        for a,b,ra,rb,c,k in s.hard:
            z=b-a;L=np.linalg.norm(z);z=z/max(L,1e-9);u=np.cross(z,[.31,.1,.9]);u/=np.linalg.norm(u);w=np.cross(z,u);o=len(V);ring=[]
            for q,r in((a-z*ra*.6,ra*.4),(a,ra),(b,rb),(b+z*rb*.6,rb*.4)):
                for i in range(k):
                    d=u*math.cos(i*math.tau/k)+w*math.sin(i*math.tau/k);ring.append((q+d*r,d))
            V=np.vstack([V,[x[0] for x in ring]]);N=np.vstack([N,[x[1] for x in ring]]);C=np.vstack([C,np.tile(c,(len(ring),1))]);f2=[]
            for j in range(3):
                for i in range(k):
                    p,q=o+j*k+i,o+j*k+(i+1)%k;f2+=[(p,q,q+k),(p,q+k,p+k)]
            f2+=[(o,o+i+1,o+i) for i in range(1,k-1)]+[(o+3*k,o+3*k+i,o+3*k+i+1) for i in range(1,k-1)];F=np.vstack([F,f2])
        V[:,1]-=V[:,1].min()
        write(os.path.join(OUT,name+'.glb'),V,N,C,F);print(name,len(F),(V.max(0)-V.min(0)).round(2))
def write(path,V,N,C,F):
    C=np.concatenate([C**2.2,np.ones((len(C),1))],1);b=b'';W=[];A=[]
    for x,t,ty,ta in((V,'VEC3',np.float32,34962),(N,'VEC3',np.float32,34962),(C,'VEC4',np.float32,34962),(F.reshape(-1),'SCALAR',np.uint32,34963)):
        y=np.ascontiguousarray(x).astype(ty).tobytes();W.append({'buffer':0,'byteOffset':len(b),'byteLength':len(y),'target':ta});a={'bufferView':len(W)-1,'componentType':5125 if ty==np.uint32 else 5126,'count':len(x) if t!='SCALAR' else F.size,'type':t}
        if len(A)==0:a['min']=V.min(0).tolist();a['max']=V.max(0).tolist()
        A.append(a);b+=y
    j={'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'mesh':0,'name':'beast'}],'buffers':[{'byteLength':len(b)}],'bufferViews':W,'accessors':A,'materials':[{'name':'beast','pbrMetallicRoughness':{'roughnessFactor':.9,'metallicFactor':0}}],'meshes':[{'name':'beast','primitives':[{'material':0,'attributes':{'POSITION':0,'NORMAL':1,'COLOR_0':2},'indices':3}]}]}
    k=json.dumps(j).encode();k+=b' '*(-len(k)%4);open(path,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(k)+len(b))+struct.pack('<I4s',len(k),b'JSON')+k+struct.pack('<I4s',len(b),b'BIN\0')+b)
mix=lambda a,b,t:a+(b-a)*np.clip(t,0,1)[:,None]
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def agouti():
    """Agouti, rongeur de sous-bois."""
    b=Beast();b.cone((-.17,.255,0),(.0,.225,0),.15,.115,.07,.82);b.cone((.0,.225,0),(.17,.25,0),.112,.085,.05,.82);b.cone((.16,.255,0),(.27,.325,0),.078,.06,.04,.85)
    b.cone((.27,.345,0),(.335,.335,0),.064,.052,.03,.85);b.cone((.335,.33,0),(.43,.295,0),.05,.03,.025,.85)
    b.pair((.25,.375,.045),(.232,.408,.066),.028,.024,.012,.6)
    b.pair((.12,.19,.05),(.135,.09,.052),.034,.015,.03);b.pair((.135,.09,.052),(.13,.012,.052),.014,.011,.01);b.pair((.13,.012,.052),(.165,.01,.052),.012,.008,.008)
    b.pair((-.19,.19,.065),(-.14,.11,.075),.075,.03,.04);b.pair((-.14,.11,.075),(-.235,.07,.075),.024,.014,.015);b.pair((-.235,.07,.075),(-.22,.012,.075),.013,.011,.01);b.pair((-.22,.012,.075),(-.16,.01,.075),.012,.008,.008)
    b.solid((.335,.355,.043),(.339,.357,.048),.0125,.010,'0a0705',6);b.solid((.445,.297,0),(.456,.296,0),.012,.007,'1c100b',6,False)
    def p(v,n):
        c=mix(hx('5a4026'),hx('94693c'),.5+.5*noise(v,30));c=mix(c,hx('a8713c'),ss(-.08,-.26,v[:,0])*.85);c=mix(c,hx('9a6a3a'),ss(.24,.34,v[:,0])*.5);c=mix(c,hx('d8bd92'),ss(.17,.11,v[:,1])*ss(.035,.075,v[:,1])*ss(.3,.2,v[:,0]));c=mix(c,hx('22150f'),ss(.075,.04,v[:,1]));c=mix(c,hx('b98a78'),ss(.40,.44,v[:,1])*.6);return c
    b.build('agouti',p,.0115,.004,30)
def fowl():
    """Pintade marronne."""
    b=Beast();b.cone((-.12,.25,0),(.06,.24,0),.125,.11,.06,.9);b.cone((-.2,.24,0),(-.34,.14,0),.07,.02,.05,.7);b.cone((.1,.28,0),(.17,.42,0),.055,.028,.04);b.cone((.17,.43,0),(.2,.43,0),.032,.028,.02)
    b.solid((.225,.425,0),(.265,.41,0),.013,.003,'d9a44a',5,False);b.solid((.17,.46,0),(.16,.5,0),.013,.004,'c0562e',5,False);b.solid((.205,.405,.012),(.2,.37,.014),.01,.004,'d2321e',4)
    for g in(1,-1): b.solid((-.02,.14,.045*g),(.0,.0,.05*g),.01,.009,'6a5a4a',5,False);b.solid((.0,.0,.05*g),(.05,.0,.05*g),.01,.006,'6a5a4a',4,False)
    def p(v,n):
        c=mix(hx('3c404a'),hx('5b606c'),.5+.5*noise(v,8));row=np.round(v[:,1]/.034);d=np.cos(v[:,0]*math.tau/.045+row*math.pi)*np.cos(v[:,1]*math.tau/.034);c=mix(c,hx('e8eaee'),ss(.35,.8,d)*.8*ss(.36,.32,v[:,1]));c=mix(c,hx('b9d3dd'),ss(.36,.4,v[:,1]));return c
    b.build('guinea_fowl',p,.008,.002,20)
for make in(agouti,fowl): make()
for name,most in TRIANGLES.items():
    subprocess.run(['blender','-b','--python-expr',THIN,'--',str(most),os.path.join(OUT,name+'.glb')],check=True,stdout=subprocess.DEVNULL)
