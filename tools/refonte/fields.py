"""Champs en vraie géométrie : plus aucune image découpée, donc plus de pixels. numpy seul."""
import numpy as np, json, struct, math, sys
PASS=2.24
PASSES=[(-5.2,-3.91,5.2,-3.91),(5.2,-1.67,-5.2,-1.67),(-5.2,.57,5.2,.57),(5.2,2.81,-5.2,2.81)]
R=np.random.default_rng(5)
def hx(s): return np.array([int(s[i:i+2],16)/255 for i in(0,2,4)])
class T:
    """Un plant : triangles (position, couleur). La hauteur donne le balancement."""
    def __init__(s): s.p=[];s.c=[];s.h=[]
    def tri(s,a,b,c,ca,cb,cc): s.p+=[a,b,c];s.c+=[ca,cb,cc]
    def quad(s,a,b,c,d,ca,cb,cc,cd): s.tri(a,b,c,ca,cb,cc);s.tri(a,c,d,ca,cc,cd)
    def leaf(s,root,yaw,length,width,lift,droop,c0,c1,seg=4,fold=.25,peak=.35):
        """Feuille qui monte puis retombe, pliée le long de sa nervure."""
        root=np.array(root,float);d=np.array([math.cos(yaw),0,math.sin(yaw)]);w=np.array([-d[2],0,d[0]]);prev=None
        a=lift;q=root.copy()
        for i in range(seg+1):
            t=i/seg;ww=width*(min(1,t/peak)**.6 if t<peak else (1-(t-peak)/(1-peak))**.8)+.003
            if i==0: ww=width*.35
            col=c0+(c1-c0)*t;edge=col*.8;m=(q.copy(),q+w*ww+np.array([0,ww*fold,0]),q-w*ww+np.array([0,ww*fold,0]),np.minimum(col*1.18,1),edge)
            if prev:
                P=prev;s.quad(P[0],P[1],m[1],m[0],P[3],P[4],m[4],m[3]);s.quad(P[2],P[0],m[0],m[2],P[4],P[3],m[3],m[4])
            prev=m;q=q+(d*math.cos(a)+np.array([0,math.sin(a),0]))*length/seg;a-=droop/seg
    def rod(s,a,b,r0,r1,c0,c1,n=3):
        a,b=np.array(a,float),np.array(b,float);z=b-a;z/=np.linalg.norm(z);u=np.cross(z,[.3,.1,1]);u/=np.linalg.norm(u);v=np.cross(z,u)
        k=[u*math.cos(i*math.tau/n)+v*math.sin(i*math.tau/n) for i in range(n+1)]
        for i in range(n): 
            g=.8+.2*math.sin(i*2.);s.quad(a+k[i]*r0,a+k[i+1]*r0,b+k[i+1]*r1,b+k[i]*r1,c0*g,c0,c1,c1*g)
    def ear(s,a,b,r,c0,c1,n=3):
        a,b=np.array(a,float),np.array(b,float);m=a+(b-a)*.38;s.rod(a,m,r*.45,r,c0,c1,n);s.rod(m,b,r,.002,c1,np.minimum(c1*1.12,1),n);s.h+=[len(s.p)-12*n,len(s.p)]
    def ball(s,c,r,col,n=5,flat=.8):
        c=np.array(c,float);L=[(-.6,.6),(.0,1.),(.65,.72),(1.,.05)]
        for (h0,r0),(h1,r1) in zip(L,L[1:]):
            for i in range(n):
                a,b=i*math.tau/n,(i+1)*math.tau/n;f=lambda h,rr,x:c+np.array([math.cos(x)*rr*r,h*r*flat,math.sin(x)*rr*r])
                g=lambda h:np.minimum(col*(.75+.35*(h+.6)/1.6),1);s.quad(f(h0,r0,a),f(h0,r0,b),f(h1,r1,b),f(h1,r1,a),g(h0),g(h0),g(h1),g(h1))
    def arr(s,heads=False):
        k=np.ones(len(s.p))
        if heads:
            for a,b in zip(s.h[::2],s.h[1::2]): k[a:b]=.75
        return np.array(s.p,np.float32),np.array(s.c,np.float32),k
r=lambda a,b:R.uniform(a,b)
def corn():
    out=[]
    for _ in range(6):
        t=T();G0,G1=hx('1d4512'),hx('5f9426');h=r(.85,1.02);t.rod((0,0,0),(r(-.03,.03),h,r(-.03,.03)),.022,.012,hx('5c7a2c'),hx('a7b552'));y=r(0,6)
        for i in range(7):
            u=i/6;t.leaf((0,h*(.12+.78*u),0),y+i*math.pi+r(-.35,.35),r(.42,.5)*(1-.35*abs(u-.45)),.075,1.05+.15*u,2.2-.5*u,G0*(.85+.3*u),G1,3)
        for i in range(2):
            a=y+i*2.6;d=np.array([math.cos(a),0,math.sin(a)]);b=np.array([0,h*(.42+.14*i),0]);t.ear(b+d*.02,b+d*.09+[0,.24,0],.055,hx('7a9030'),hx('f2b420'),4);t.leaf(b,a+.5,.2,.035,1.3,.5,hx('86a440'),hx('c9cf74'),2)
        for i in range(5): t.rod((0,h-.03,0),(math.cos(i*1.26)*.09,h+.15,math.sin(i*1.26)*.09),.011,.006,hx('c89b45'),hx('ecd07a'))
        out.append(t.arr(True))
    return out
def cane():
    out=[]
    for _ in range(6):
        t=T();G0,G1=hx('27541a'),hx('7ba833')
        for k in range(3):
            a=r(0,6.3);q=np.array([math.cos(a),0,math.sin(a)])*r(.03,.1);h=r(.75,1.05);top=q*2.2+[0,h,0];t.rod(q,top,.034,.026,hx('7a4a2e'),hx('a8983f'),4)
            for i in range(5): t.leaf(q+(top-q)*(.6+.1*i),a+i*2.4+r(-.3,.3),r(.45,.6),.05,1.25,2.3,G0,G1,3)
            if k<1:
                for i in range(3): t.leaf(top,a+i*2.1,.34,.05,1.45,.3,hx('b89a86'),hx('e8d4c4'),2,.1)
        out.append(t.arr())
    return out
def cassava():
    out=[]
    for _ in range(6):
        t=T();G0,G1=hx('1c4a18'),hx('6f9a34')
        for k in range(3):
            a=k*2.1+r(-.3,.3);tip=np.array([math.cos(a)*r(.1,.17),r(.42,.6),math.sin(a)*r(.1,.17)]);t.rod((0,0,0),tip,.018,.012,hx('7a3b2a'),hx('a35338'))
            for j in range(3):
                b=a+j*2.1;c=tip+np.array([math.cos(b)*.15,.02+.05*(j%2),math.sin(b)*.15]);t.rod(tip-[0,.08,0],c,.008,.006,hx('b0483a'),hx('c45a40'))
                for i in range(6): t.leaf(c,b+i*math.tau/6,.21,.045,.35,1.1,G0,G1*r(.85,1.1),2,.1,.6)
        out.append(t.arr())
    return out
def cabbage():
    out=[]
    for k in range(4):
        t=T();A,B=[(hx('4f8a5a'),hx('b9dca0')),(hx('5b3a66'),hx('b48ac0'))][k%2]
        for ring,(n,L,l,w) in enumerate([(7,.2,.35,.08),(6,.15,.9,.07)]):
            for i in range(n): t.leaf((0,.03+.03*ring,0),i*math.tau/n+ring*.4,L,w,l,.5,A,B,3,.35,.6)
        t.ball((0,.12,0),.085,B,6);out.append(t.arr())
    return out
def squash():
    out=[]
    for k in range(5):
        t=T()
        for i in range(8):
            a=r(0,6.3);d=r(.05,.24);c=np.array([math.cos(a)*d,r(.1,.2),math.sin(a)*d]);t.rod((c[0]*.6,0,c[2]*.6),c,.008,.006,hx('6d8f3a'),hx('8fb04a'))
            for j in range(5): t.leaf(c,j*1.257+a,.11,.05,.15,.8,hx('2f6a2a'),hx('7fb346'),2,.05,.6)
        t.ball((r(-.12,.12),.07,r(-.12,.12)),r(.08,.12),[hx('e8842a'),hx('d9a032'),hx('c8612a')][k%3],7,.75)
        if k%2:t.leaf((.12,.17,.05),1.,.07,.04,1.2,.3,hx('f0b020'),hx('ffd84a'),2)
        out.append(t.arr())
    return out
def beans():
    out=[]
    for _ in range(4):
        t=T();top=np.array([0,.92,0])
        for i in range(3):
            a=i*2.09+r(-.1,.1);b=np.array([math.cos(a)*.17,0,math.sin(a)*.17]);t.rod(b,top+(top-b)*.08,.011,.009,hx('6b4a2a'),hx('9a7444'))
            for j in range(7):
                q=b+(top-b)*(.12+.12*j);t.leaf(q,a+j*2.2,.14,.05,.6,1.6,hx('2c6b2c'),hx('86bd4e'),2,.1,.5)
                if j%3==1:t.ear(q,q+np.array([math.cos(a+j)*.03,-.15,math.sin(a+j)*.03]),.014,hx('7fae3a'),hx('c33a2a'))
        out.append(t.arr())
    return out
def banana():
    out=[]
    for _ in range(3):
        t=T();t.rod((0,0,0),(0,.7,0),.06,.04,hx('6b7a3a'),hx('a5b356'),6)
        for i in range(8): t.leaf((0,.68,0),i*2.4+r(-.2,.2),r(.6,.75),.1,1.25-.06*i,2.,hx('3f7f2a'),hx('a8cc4c'),5,.3,.45)
        for i in range(8): t.ear((.08,.55-.03*(i//3),.05),(.08+.05*math.cos(i*2.1),.62-.05*(i//3),.05+.05*math.sin(i*2.1)),.017,hx('c0a030'),hx('f4d23a'))
        out.append(t.arr())
    return out
def wheat(stem,earA,earB,h=.6,n=6,rad=.036,L=.19,nod=.25,spread=.11,awn=0,foot='8a7434'):
    out=[]
    for _ in range(8):
        t=T();F=hx(foot);S=hx(stem);A=hx(earA);B=hx(earB)
        for i in range(n):
            a=i*math.tau/n+r(-.4,.4);d=np.array([math.cos(a),0,math.sin(a)]);q=d*r(.01,spread*.55);k=r(.86,1.06)*h;e=q+d*spread*r(.3,.9)+[0,k,0];w=np.array([-d[2],0,d[0]])*.011
            t.quad(q-w,q+w,e+w,e-w,F*.7,F*.7,S,S);f=e+d*L*nod+[0,L*(1-nod*.5),0];g=r(.88,1.08);t.ear(e-[0,.01,0],f,rad,np.minimum(A*g,1),np.minimum(B*g,1))
            if awn:
                for s in(-1,1):t.tri(e+[0,L*.35,0],e+w*1.2+[0,L*.35,0],f+d*awn*.5+w*s*5+[0,awn,0],B,B,np.minimum(B*1.1,1))
        if r(0,1)<.4:t.leaf((0,.05,0),r(0,6),.3,.012,1.3,1.8,F,S,2)
        out.append(t.arr(True))
    return out
def flower(c,cc,h=.74):
    t=T();t.rod((0,0,0),(.02,h,.01),.008,.006,hx('5a7a30'),hx('7a9a40'))
    for i in range(5):t.leaf((.02,h,.01),i*1.257,.11,.075,.5,.3,hx(c)*.8,hx(c),2,.1,.6)
    t.ball((.02,h+.015,.01),.018,hx(cc),4);return [t.arr()]
def stook(cA,cB):
    """Moyette : les gerbes debout que laissent les moissonneurs."""
    out=[]
    for _ in range(3):
        t=T();A,B=hx(cA),hx(cB);y=r(0,6)
        for i in range(16):
            a=i*2.4+y;d=np.array([math.cos(a),0,math.sin(a)]);rr=.17*math.sqrt((i+1)/16);t.rod(d*rr*1.1,d*rr*.35+[0,.33,0],.03,.022,A*.8,A);t.ear(d*rr*.35+[0,.32,0],d*rr*1.5+[0,.56,0],.036,A,B)
        t.rod((0,.3,0),(0,.35,0),.1,.1,hx('9a6a2a'),hx('b98536'),7);out.append(t.arr())
    return out
class Field:
    def __init__(s): s.P=[];s.C=[];s.A=[]
    def put(s,arr,x,z,moment,size=1,stub=.2,tone=1,kind=1.,sway=1.,turn=None):
        p,c,hd=arr;a=r(0,6.28) if turn is None else turn;co,si=math.cos(a),math.sin(a);q=p*size
        q=np.stack([q[:,0]*co-q[:,2]*si+x,q[:,1]-.02,q[:,0]*si+q[:,2]*co+z],1);s.P.append(q);s.C.append(np.clip(c*tone,0,1))
        s.A.append(np.stack([np.full(len(p),moment),np.full(len(p),stub),hd*kind,np.clip(p[:,1]*sway,0,1.5)],1))
    def rows(s,count,step,fn):
        tot=sum(math.hypot(c-a,d-b) for a,b,c,d in PASSES);walk=0
        for n,(a,b,c,d) in enumerate(PASSES):
            L=math.hypot(c-a,d-b);dx,dz=(c-a)/L,(d-b)/L
            for i in range(count):
                asd=((i+.5)/count-.5)*PASS;at=0;j=0
                while at<=L:
                    fn(s,a+dx*at-dz*asd+r(-.05,.05),b+dz*at+dx*asd+r(-.05,.05),(walk+min(at,L*.999))/tot,n*count+i,j);at+=step;j+=1
            walk+=L
    def save(s,path):
        P=np.concatenate(s.P).astype(np.float32);C=np.concatenate(s.C).astype(np.float32);A=np.concatenate(s.A).astype(np.float32)
        n=np.cross(P[1::3]-P[0::3],P[2::3]-P[0::3]);n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9;n*=np.where(n[:,1:2]<0,-1,1);N=np.repeat(n,3,0);N=N*.55+np.array([0,.75,0]);N=(N/np.linalg.norm(N,axis=1,keepdims=True)).astype(np.float32)
        C=np.concatenate([C**2.2,A[:,2:3]],1).astype(np.float32);u1=A[:,:2];u2=np.stack([A[:,3],s.foot.astype(np.float32)],1) if hasattr(s,'foot') else A[:,[3,3]];b=b'';V=[];AC=[]
        for x,t in((P,'VEC3'),(N,'VEC3'),(C,'VEC4'),(u1,'VEC2'),(u2,'VEC2')):
            y=x.astype(np.float32).tobytes();V.append({'buffer':0,'byteOffset':len(b),'byteLength':len(y),'target':34962});a={'bufferView':len(V)-1,'componentType':5126,'count':len(x),'type':t}
            if len(AC)==0:a['min']=P.min(0).tolist();a['max']=P.max(0).tolist()
            AC.append(a);b+=y
        j={'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'mesh':0,'name':'crops'}],'buffers':[{'byteLength':len(b)}],'bufferViews':V,'accessors':AC,'materials':[{'name':'field_plants'}],'meshes':[{'name':'crops','primitives':[{'material':0,'attributes':{'POSITION':0,'NORMAL':1,'COLOR_0':2,'TEXCOORD_0':3,'TEXCOORD_1':4}}]}]}
        k=json.dumps(j).encode();k+=b' '*(-len(k)%4);open(path,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(k)+len(b))+struct.pack('<I4s',len(k),b'JSON')+k+struct.pack('<I4s',len(b),b'BIN\0')+b);print(path.split('/')[-1],len(P)//3)
pick=lambda k:k[R.integers(len(k))]
hump=lambda x,z:math.sin(x*.9+z*.5)*.5+math.sin(z*1.3-x*.4+2)*.5
O='/home/user/scratch/q/'
def simple(name,kinds,count,step,stub):
    f=Field();f.rows(count,step,lambda s,x,z,m,i,j:s.put(pick(kinds),x,z,m,r(.88,1.08),stub,r(.88,1.1)));f.save(O+name)
def creole():
    f=Field();cab,sq,be,ba,ca,co=cabbage(),squash(),beans(),banana(),cassava(),corn();plan=[co,sq,be,cab,ca,cab,be,sq,co,cab,sq,be,ca,sq,cab,co];step={id(cab):1,id(sq):1}
    def fn(s,x,z,m,i,j):
        k=plan[i]
        if k is be and j%2:return
        if k is ca and j%2:return
        s.put(pick(k),x,z,m,r(1.0,1.15)*(1.45 if (k is cab or k is sq) else 1),.2,r(.92,1.08))
    f.rows(4,.42,fn)
    for x,z in((-5.6,-4.7),(5.7,-4.6),(5.75,3.7),(-5.7,3.8),(0,-5.0)):f.put(pick(ba),x,z,2.,1.35,1,1,1.)
    f.save(O+'f4.glb')
def wheats():
    W=[dict(k=wheat('b98a34','c98a1e','eeb23c'),t=stook('a8761f','cc9630'),fl=0),
       dict(k=wheat('b8a452','d0ac50','f0d484',foot='66752c'),t=stook('a98a3a','cfae5a'),fl=.075),
       dict(k=wheat('a86f22','b86e18','e0942c',n=5,rad=.042,L=.23,nod=.75,spread=.1,awn=.16,h=.56),t=stook('965c16','c07c22'),fl=0),
       dict(k=wheat('94903a','b89a28','e2bc40',foot='4a6a22'),t=stook('a07a22','c49a34'),fl=0)]
    red,blue=flower('d81a10','2a1410'),flower('3f62d8','26307a')
    for n,w in enumerate(W):
        f=Field()
        def fn(s,x,z,m,i,j):
            h=hump(x,z);tone=r(.93,1.05)*(1+.07*h)
            if n==3:
                g=min(1,max(0,.5+.6*hump(x*.6+1,z*.6)));tone=np.array([.62+.42*g,.86+.14*g,.62+.38*g])*r(.94,1.05)
            s.put(pick(w['k']),x,z,m,(1+.07*h)*r(.94,1.06),.2,tone)
            if w['fl'] and r(0,1)<w['fl']*(2.6 if abs(x)>4.6 or i in(0,1,26,27) else 1):s.put(red[0] if r(0,1)<.72 else blue[0],x+.08,z,m,r(.95,1.12),.1)
            if i%7==3 and j%6==3:s.put(pick(w['t']),x,z,m,r(.95,1.1),0,1,0.,0)
        f.rows(7 if n!=2 else 7,.21 if n!=2 else .24,fn);f.save(O+f'w{n+1}.glb')

if __name__=='__main__' and len(sys.argv)<2:
    simple('f1.glb',corn(),4,.44,.14);simple('f2.glb',cane(),4,.56,.15);simple('f3.glb',cassava(),4,.72,.3);creole();wheats()
if 'grow' in sys.argv:
    # Le pied de chaque plant est gardé avec lui : il pousse de là, en hauteur et en largeur.
    k=[]
    for _ in range(3):
        for a in corn(): k.append(a)
    f=Field()
    def fn(s,x,z,m,i,j):
        s.put(pick(k),x,z,m,r(.88,1.08),0,r(.88,1.1));s.A[-1][:,1]=x;s.F.append(np.full(len(s.A[-1]),z))
    f.F=[];f.rows(4,.44,fn);f.foot=np.concatenate(f.F);f.save(O+'cgrow.glb')
if 'film' in sys.argv:
    k=wheat('b98a34','c98a1e','eeb23c');f=Field()
    def fn(s,x,z,m,i,j):
        h=hump(x,z);s.put(pick(k),x,z,m*41.6+(0 if i%7<4 else 60),(1+.07*h)*r(.94,1.06),.2,r(.93,1.05)*(1+.07*h));s.A[-1][:,1]=x;s.F.append(np.full(len(s.A[-1]),z))
    f.F=[];f.rows(7,.21,fn);f.foot=np.concatenate(f.F);f.save(O+'wfilm.glb')
    f=Field();f.put(stook('bd8a2a','eab84a')[0],0,0,0,1.05,1,1,1.,0);f.save(O+'sheaf.glb')
