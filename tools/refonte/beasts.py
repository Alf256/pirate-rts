"""Gibier des Caraïbes, sculpté par le calcul : des volumes fondus ensemble, puis peints sommet par sommet."""
import numpy as np, json, struct, math, sys
from skimage.measure import marching_cubes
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
        write('/home/user/scratch/q/'+name+'.glb',V,N,C,F);print(name,len(F),(V.max(0)-V.min(0)).round(2))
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
def boar():
    """Cochon marron, le gibier des boucaniers."""
    b=Beast();b.cone((-.42,.56,0),(.0,.6,0),.235,.25,.1,.85);b.cone((0,.6,0),(.34,.62,0),.25,.27,.1,.8);b.cone((.34,.62,0),(.66,.52,0),.23,.14,.1,.85);b.cone((.66,.52,0),(.93,.4,0),.125,.06,.06);b.cone((.93,.4,0),(.955,.39,0),.062,.06,.01)
    b.cone((-.35,.78,0),(.32,.87,0),.05,.05,.08,.5)
    b.pair((.6,.63,.09),(.55,.8,.17),.045,.012,.03);b.pair((.32,.5,.13),(.33,.24,.13),.105,.05,.07);b.pair((.33,.24,.13),(.33,.03,.13),.045,.036,.03);b.pair((-.42,.52,.13),(-.48,.27,.14),.14,.05,.07);b.pair((-.48,.27,.14),(-.44,.03,.14),.045,.036,.03)
    b.cone((-.64,.6,0),(-.74,.42,0),.022,.012,.03);b.solid((.86,.38,.06),(.9,.47,.085),.014,.004,'f1e6cd',5);b.solid((.72,.55,.09),(.725,.553,.1),.014,.01,'0c0806',5)
    def p(v,n):
        c=mix(hx('3a2a20'),hx('6e4d35'),ss(.85,.35,v[:,1])+.25*noise(v,14));c=mix(c,hx('1c1512'),ss(.72,.86,v[:,1])*ss(.5,.3,np.abs(v[:,0])));c=mix(c,hx('8c6a55'),ss(.9,.95,v[:,0]));c=mix(c,hx('1f1814'),ss(.16,.08,v[:,1]));return c
    b.build('b_boar',p,.021,.007,16)
def cow(name='b_cow',spots=True):
    """Bœuf sauvage, descendant des troupeaux espagnols."""
    b=Beast();b.cone((-.75,1.1,0),(0,1.08,0),.33,.36,.15,.85);b.cone((0,1.08,0),(.6,1.13,0),.36,.37,.15,.78);b.cone((.55,1.42,0),(.35,1.38,0),.1,.08,.18);b.cone((.6,1.15,0),(1.1,1.28,0),.29,.17,.12,.75);b.cone((.7,.92,0),(1.05,1.1,0),.12,.05,.12,.5);b.cone((1.1,1.3,0),(1.45,1.1,0),.16,.09,.06,.85);b.cone((1.45,1.1,0),(1.5,1.07,0),.095,.085,.03)
    b.pair((1.08,1.38,.13),(1.03,1.36,.33),.05,.025,.03,.6);b.pair((.55,.95,.2),(.56,.52,.19),.16,.075,.1);b.pair((.56,.52,.19),(.57,.05,.19),.065,.058,.04);b.pair((-.75,1.0,.18),(-.83,.55,.2),.22,.08,.1);b.pair((-.83,.55,.2),(-.78,.05,.2),.068,.06,.04)
    b.cone((-1.06,1.28,0),(-1.14,.62,0),.03,.025,.04);b.cone((-1.14,.62,0),(-1.14,.45,0),.05,.03,.03)
    for a,c,r,q in(((1.13,1.45,.1),(1.17,1.52,.36),.045,.036),((1.17,1.52,.36),(1.28,1.74,.5),.036,.008)): b.solid(a,c,r,q,'e6dcc2',7)
    b.solid((1.28,1.27,.13),(1.29,1.275,.14),.022,.018,'0a0705',6)
    def p(v,n):
        c=mix(hx('6b3a1f'),hx('8f5530'),.5+.5*noise(v,5));
        if spots:c=mix(c,hx('e9dcc4'),ss(.18,.3,noise(v,2.4,1)+.25*ss(.95,.75,v[:,1])))
        c=mix(c,hx('2a1a14'),ss(1.42,1.47,v[:,0]));c=mix(c,hx('231712'),ss(.14,.08,v[:,1])+ss(-1.09,-1.12,v[:,0])*ss(.66,.58,v[:,1]));return c
    b.build(name,p,.036,.006,8)
def goat():
    """Chèvre marronne."""
    b=Beast();b.cone((-.36,.66,0),(.28,.68,0),.19,.2,.1,.8);b.cone((.3,.7,0),(.52,.98,0),.15,.085,.08,.8);b.cone((.52,1.0,0),(.74,.9,0),.085,.045,.04,.9);b.cone((.7,.86,0),(.68,.7,0),.022,.008,.02);b.pair((.5,1.03,.06),(.44,1.0,.2),.028,.012,.02,.6)
    b.pair((.26,.56,.11),(.27,.32,.11),.085,.035,.06);b.pair((.27,.32,.11),(.28,.03,.11),.03,.028,.02);b.pair((-.38,.58,.11),(-.44,.34,.12),.115,.038,.06);b.pair((-.44,.34,.12),(-.4,.03,.12),.032,.028,.02);b.cone((-.56,.78,0),(-.64,.88,0),.035,.012,.03)
    for a,c,r,q in(((.51,1.07,.035),(.44,1.24,.07),.028,.02),((.44,1.24,.07),(.3,1.29,.13),.02,.006)): b.solid(a,c,r,q,'5a4a3a',6)
    b.solid((.6,.99,.065),(.603,.992,.07),.011,.009,'0a0705',5)
    def p(v,n):
        c=mix(hx('8a5a34'),hx('b98656'),.5+.5*noise(v,6));c=mix(c,hx('efe3cd'),ss(.6,.5,v[:,1])*ss(.3,.42,v[:,1])+ss(.05,.25,noise(v,2.6,2)-.1));c=mix(c,hx('2a1c14'),ss(.8,.86,v[:,1])*ss(.35,.25,v[:,0])+ss(.2,.12,v[:,1]));return c
    b.build('b_goat',p,.02,.005,14)
def agouti():
    """Agouti, rongeur de sous-bois."""
    b=Beast();b.cone((-.2,.24,0),(.06,.21,0),.145,.115,.08,.85);b.cone((.06,.22,0),(.24,.27,0),.1,.07,.05,.85);b.cone((.24,.28,0),(.38,.24,0),.07,.034,.03,.85);b.pair((.21,.33,.04),(.19,.39,.055),.024,.014,.015,.5);b.pair((.07,.15,.05),(.09,.02,.05),.034,.015,.03);b.pair((-.2,.15,.07),(-.27,.07,.07),.07,.022,.04);b.pair((-.27,.07,.07),(-.18,.015,.07),.018,.014,.02)
    b.solid((.29,.295,.048),(.292,.296,.052),.011,.009,'0a0705',5)
    def p(v,n):
        c=mix(hx('6a3f1f'),hx('a8662c'),.5+.5*noise(v,24));c=mix(c,hx('d9872f'),ss(-.12,-.3,v[:,0])*.8);c=mix(c,hx('d8b98a'),ss(.14,.09,v[:,1])*ss(.03,.07,v[:,1]));c=mix(c,hx('2a1a12'),ss(.05,.02,v[:,1]));return c
    b.build('b_agouti',p,.0125,.004,30)
def iguana():
    """Iguane des Petites Antilles."""
    b=Beast();b.cone((-.2,.12,0),(.16,.14,0),.075,.085,.05,1.15);b.cone((.16,.15,0),(.33,.24,0),.07,.05,.04);b.cone((.33,.25,0),(.44,.235,0),.05,.028,.02);b.cone((.33,.2,0),(.31,.11,0),.02,.008,.02,.4)
    P=[(-.2,.11,0,.06),(-.45,.06,.06,.038),(-.7,.035,.02,.024),(-.95,.025,-.1,.012),(-1.15,.02,-.1,.006)]
    for a,c in zip(P,P[1:]): b.cone(a[:3],c[:3],a[3],c[3],.03)
    b.pair((.14,.12,.07),(.19,.09,.17),.03,.022,.03);b.pair((.19,.09,.17),(.25,.015,.17),.02,.014,.02);b.pair((-.16,.1,.06),(-.1,.09,.18),.036,.025,.03);b.pair((-.1,.09,.18),(-.17,.015,.2),.022,.015,.02)
    for i in range(17):
        x=.3-.04*i;y=.27-.0075*i if i<4 else .235-.004*i;h=.055*(1-abs(i-5)/16);b.solid((x,y,0),(x-.02,y+h,0),.011,.002,'c9b56a',4,False)
    b.solid((.385,.262,.037),(.386,.263,.041),.009,.007,'1a0f06',5)
    def p(v,n):
        c=mix(hx('4f7a2c'),hx('86a83e'),.5+.5*noise(v,14));band=np.sin(v[:,0]*26);c=mix(c,hx('3a4a24'),ss(.2,.8,band)*ss(-.05,-.25,v[:,0])+.6*ss(.6,.9,band));c=mix(c,hx('b8b07a'),ss(.08,.04,v[:,1])*.5+ss(.3,.4,v[:,0])*.5);return c
    b.build('b_iguana',p,.0115,.002,40)
def deer():
    """Cerf de Virginie, amené dans les îles."""
    b=Beast();b.cone((-.42,.92,0),(.3,.9,0),.19,.2,.1,.75);b.cone((.32,.95,0),(.62,1.36,0),.15,.075,.1,.75);b.cone((.62,1.4,0),(.86,1.29,0),.085,.04,.05,.85);b.pair((.58,1.44,.05),(.52,1.55,.15),.034,.012,.02,.55)
    b.pair((.3,.8,.1),(.31,.46,.1),.09,.034,.06);b.pair((.31,.46,.1),(.32,.03,.1),.03,.024,.02);b.pair((-.42,.84,.1),(-.52,.5,.11),.13,.036,.07);b.pair((-.52,.5,.11),(-.46,.03,.11),.032,.025,.02);b.cone((-.6,.98,0),(-.68,.84,0),.04,.018,.03)
    A=[((.6,1.47,.04),(.5,1.66,.14),.034,.028),((.5,1.66,.14),(.58,1.86,.22),.028,.022),((.58,1.86,.22),(.74,1.95,.2),.022,.008),((.5,1.66,.14),(.66,1.72,.14),.02,.008),((.57,1.82,.21),(.52,1.97,.24),.018,.007)]
    for a,c,r,q in A: b.solid(a,c,r,q,'cbb088',6)
    b.solid((.71,1.385,.068),(.713,1.387,.073),.013,.011,'0a0705',5)
    def p(v,n):
        c=mix(hx('8c5228'),hx('b0713a'),.5+.5*noise(v,9));c=mix(c,hx('ecdfc8'),ss(.8,.72,v[:,1])*ss(.62,.72,v[:,1])*ss(-.2,.1,-np.abs(v[:,0])+.4)+ss(-.63,-.67,v[:,0])+ss(.1,.2,v[:,0]-.45)*ss(1.25,1.1,v[:,1])*.7);c=mix(c,hx('1a100c'),ss(.84,.88,v[:,0])+ss(.08,.05,v[:,1]));return c
    b.build('b_deer',p,.022,.004,14)
def flamingo():
    """Flamant rose des salines."""
    b=Beast();b.cone((-.16,.86,0),(.12,.84,0),.12,.12,.06,.85);b.cone((-.2,.88,0),(-.38,.8,0),.08,.02,.05,.7)
    P=[(.14,.88,.055),(.3,.96,.042),(.27,1.12,.034),(.2,1.26,.032),(.25,1.4,.034),(.33,1.42,.045)]
    for a,c in zip(P,P[1:]): b.cone((a[0],a[1],0),(c[0],c[1],0),a[2],c[2],.02)
    b.cone((.37,1.41,0),(.43,1.33,0),.026,.014,.015)
    for g in(1,-1): b.solid((0,.77,.045*g),(-.03,.42,.045*g),.013,.013,'e0708a',5,False);b.solid((-.03,.42,.045*g),(.03,.0,.045*g),.013,.011,'e0708a',5,False);b.solid((.0,.0,.045*g),(.1,.0,.045*g),.016,.012,'c85a74',4,False)
    b.solid((.425,1.335,0),(.42,1.29,0),.015,.006,'161012',5,False);b.solid((.35,1.435,.038),(.352,1.436,.041),.008,.006,'f7e27a',5)
    def p(v,n):
        c=mix(hx('f08a9c'),hx('f9b6b8'),.5+.5*noise(v,10));c=mix(c,hx('e2415f'),ss(-.05,-.25,v[:,0])*ss(.95,.85,v[:,1]));return c
    b.build('b_flamingo',p,.0145,.003,18)
def fowl():
    """Pintade marronne."""
    b=Beast();b.cone((-.12,.25,0),(.06,.24,0),.125,.11,.06,.9);b.cone((-.2,.24,0),(-.34,.14,0),.07,.02,.05,.7);b.cone((.1,.28,0),(.17,.42,0),.055,.028,.04);b.cone((.17,.43,0),(.2,.43,0),.032,.028,.02)
    b.solid((.225,.425,0),(.265,.41,0),.013,.003,'d9a44a',5,False);b.solid((.17,.46,0),(.16,.5,0),.013,.004,'c0562e',5,False);b.solid((.205,.405,.012),(.2,.37,.014),.01,.004,'d2321e',4)
    for g in(1,-1): b.solid((-.02,.14,.045*g),(.0,.0,.05*g),.01,.009,'6a5a4a',5,False);b.solid((.0,.0,.05*g),(.05,.0,.05*g),.01,.006,'6a5a4a',4,False)
    def p(v,n):
        c=mix(hx('3c404a'),hx('5b606c'),.5+.5*noise(v,8));d=np.sin(v[:,0]*95)*np.sin(v[:,1]*95+v[:,2]*60);c=mix(c,hx('e8eaee'),ss(.55,.8,d)*ss(.36,.32,v[:,1]));c=mix(c,hx('b9d3dd'),ss(.36,.4,v[:,1]));return c
    b.build('b_fowl',p,.011,.002,20)
for f in(boar,cow,goat,agouti,iguana,deer,flamingo,fowl): f()
