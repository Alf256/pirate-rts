"""Carrière en galeries (`assets/models/quarry_built.glb`) et son double en miroir.

    blender -b --python tools/models/quarry_galleries.py -- dossier_des_rochers

Le dossier contient `namaqualand_boulder_05.glb`, de Poly Haven (CC0). Les
matières sont à côté du modèle, dans `quarry_*.jpg`, et les deux dispositions les partagent. Dans
ce script, +Y est le fond et Z le haut.
"""
import json, math, os, random, struct, sys, tempfile
import bpy
import numpy as np
from mathutils import Matrix, Vector as V, noise

FOLDER=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/models'))
SCANS=sys.argv[-1]
MATS={'rock':('marble_cliff_04',9.,1.),'cliff':('marble_cliff_01',9.,1.),'ashlar':('sandstone_blocks_05',4.2,1.),
 'slate':('grey_roof_tiles_02',3.2,.85),'wood':('weathered_brown_planks',2.6,.9),'dust':('dust',4.,1.),
 'dark':(None,(.012,.01,.012),1.),'iron':(None,(.05,.05,.055),.6),'rope':(None,(.42,.33,.2),1.),'glow':(None,(1.,.55,.15),1.),'leaf':(None,(.16,.26,.05),1.)}
class Kit:
    def __init__(s,seed=1): s.p={}; s.r=random.Random(seed); s.m=Matrix.Identity(4); s.seed=seed
    def face(s,mat,pts,col=(1,1,1),uv=None,turn=0):
        """Une face ; `col` : une teinte, ou une par sommet."""
        q=s.p.setdefault(mat,[[],[],[],[]]); pts=[V(p) for p in pts]
        n=V((0,0,0))
        for i in range(len(pts)): n+= (pts[i]-pts[0]).cross(pts[(i+1)%len(pts)]-pts[0])
        if uv is None:
            k=MATS[mat][1] if MATS[mat][0] else 1
            a=[abs(c) for c in n]
            if a[2]>=max(a[0],a[1]): uv=[(p.x/k,p.y/k) for p in pts]
            elif a[0]>a[1]: uv=[(p.y/k+.37,p.z/k) for p in pts]
            else: uv=[(p.x/k,p.z/k) for p in pts]
            if turn: uv=[(b,a) for a,b in uv]
        b=len(q[0]); q[0]+= [s.m@p for p in pts]; q[1].append(range(b,b+len(pts))); q[2]+=uv
        q[3]+= list(col) if isinstance(col[0],(tuple,list)) else [col]*len(pts)
    def box(s,mat,c,size,rot=(0,0,0),col=(1,1,1),bevel=0,uvlong=None):
        h=V(size)/2; R=Matrix.Translation(V(c))@Matrix.Rotation(rot[2],4,'Z')@Matrix.Rotation(rot[1],4,'Y')@Matrix.Rotation(rot[0],4,'X')
        def P(x,y,z): return R@V((x*h.x,y*h.y,z*h.z))
        if bevel:
            b=[bevel/max(k,1e-6) for k in h]
            fs=[]
            for ax in range(3):
                for sg in (-1,1):
                    u,v=(ax+1)%3,(ax+2)%3; q=[]
                    for a,bb in ((-1,-1),(1,-1),(1,1),(-1,1)):
                        c3=[0,0,0]; c3[ax]=sg; c3[u]=a*(1-b[u]); c3[v]=bb*(1-b[v]); q.append(P(*c3))
                    s.face(mat,q if sg>0 else q[::-1],col)
            for ax in range(3):
                u,v=(ax+1)%3,(ax+2)%3
                for a in(-1,1):
                    for bb in(-1,1):
                        q=[]
                        for w,(du,dv) in ((-1,(0,1)),(1,(0,1)),(1,(1,0)),(-1,(1,0))):
                            c3=[0,0,0];c3[ax]=w*(1-b[ax]);c3[u]=a*(1-b[u]*du);c3[v]=bb*(1-b[v]*dv);q.append(P(*c3))
                        s.face(mat,q if a*bb<0 else q[::-1],tuple(min(1,x*1.12) for x in col))
            return
        L=max(range(3),key=lambda i:size[i])
        for ax in range(3):
            for sg in(-1,1):
                u,v=(ax+1)%3,(ax+2)%3;q=[];uv=[]
                for a,bb in((-1,-1),(1,-1),(1,1),(-1,1)):
                    c3=[0,0,0];c3[ax]=sg;c3[u]=a;c3[v]=bb;q.append(P(*c3))
                    if mat=='wood':
                        e=[c3[i]*h[i]/2.6 for i in range(3)]
                        o=[i for i in range(3) if i!=L and i!=ax] or [u]
                        uv.append((e[L]+s.off,e[o[0]]+s.off*2) if ax!=L else (e[u],e[v]))
                s.face(mat,q if sg>0 else q[::-1],col,(uv if sg>0 else uv[::-1]) if uv else None)
    off=.13
    def beam(s,a,b,w=.18,d=None,mat='wood',col=(1,1,1)):
        a,b=V(a),V(b);v=b-a;s.off=s.r.random()
        q=v.to_track_quat('Z','Y').to_euler();R=Matrix.Translation((a+b)/2)@q.to_matrix().to_4x4()
        o=s.m;s.m=o@R;s.box(mat,(0,0,0),(w,d or w,v.length),col=col);s.m=o
    def block(s,x,y,z,sx=.9,sy=.6,sz=.55,t=0,mat='rock'):
        g=s.r.uniform(.9,1.);s.box(mat,(x,y,z+sz/2),(sx,sy,sz),(0,0,t),(g,g,g*.98),bevel=.05)
    def wall(s,line,z0,z1,mat='rock',rough=.12,step=.7,foot=.62,cap=None,closed=False,courses=None):
        """Paroi verticale le long de `line` (de gauche à droite, vue de face), avec lits de taille."""
        pts=[];
        for a,b in zip(line,line[1:]):
            a,b=V((*a,0)),V((*b,0));n=max(1,round((b-a).length/step))
            for i in range(n): pts.append(a.lerp(b,i/n))
        pts.append(V((*line[-1],0)))
        rows=max(2,round((z1-z0)/.65));H=[]
        for j in range(rows+1):
            z=z0+(z1-z0)*j/rows;row=[]
            for i,p in enumerate(pts):
                q=pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)];nn=V((q.y,-q.x,0)).normalized()
                e=noise.noise(V((p.x*.55+s.seed*9,p.y*.55,z*.9)))*rough*1.6+noise.noise(V((p.x*2.1,p.y*2.1+s.seed,z*2.3)))*rough*.6
                bat=(1-j/rows)*.18
                if j==rows: e-=.07
                w=p+nn*(e+bat);row.append(V((w.x,w.y,z+(noise.noise(V((p.x*.8,p.y*.8,s.seed*3.)))*.14 if j==rows else 0))))
            H.append(row)
        def c(j,i):
            k=j/rows; g=foot+(1-foot)*min(1,k*1.8); st=1-.16*max(0,noise.noise(V((pts[i].x*1.7,pts[i].y*1.7,5.))))*2
            g*=st
            return (g,g*.985,g*.95) if j<rows else (1,1,.97)
        for j in range(rows):
            for i in range(len(pts)-1):
                s.face(mat,[H[j][i],H[j][i+1],H[j+1][i+1],H[j+1][i]],[c(j,i),c(j,i+1),c(j+1,i+1),c(j+1,i)])
        return H[-1]
    def top(s,edge,back,mat='rock',col=(1,1,.96),far=(.72,.71,.68),bands=3):
        """Le dessus d'un gradin, de son arête jusqu'à la ligne `back` (même nombre de points ou fonction)."""
        B=[back(p) for p in edge]
        for k in range(bands):
            def L(i,t): 
                w=edge[i].lerp(B[i],t); w.z+= 0 if t in(0,1) else noise.noise(w*.9)*.07; return w
            t0,t1=k/bands,(k+1)/bands
            ca=tuple(col[i]+(far[i]-col[i])*t0**2 for i in range(3));cb=tuple(col[i]+(far[i]-col[i])*t1**2 for i in range(3))
            for i in range(len(edge)-1): s.face(mat,[L(i,t0),L(i+1,t0),L(i+1,t1),L(i,t1)],[ca,ca,cb,cb])
    def scan(s,name,c,size,yaw=0,mat='cliff',tint=1,tilt=0,ratio=1.):
        b=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=os.path.join(SCANS,name+'.glb'))
        for o in [o for o in bpy.data.objects if o not in b]:
            if o.type=='MESH':
                if ratio<1:
                    bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.remove_doubles(threshold=.002);bpy.ops.object.mode_set(mode='OBJECT');m=o.modifiers.new('d','DECIMATE');m.ratio=ratio;bpy.ops.object.modifier_apply(modifier='d')
                R=Matrix.Translation(V(c))@Matrix.Rotation(yaw,4,'Z')@Matrix.Rotation(tilt,4,'X')@Matrix.Diagonal((*size,1))@o.matrix_world
                me=o.data;P=[R@v.co for v in me.vertices];lo=min(p.z for p in P);hi=max(p.z for p in P)
                for f in me.polygons:
                    q=[P[i] for i in f.vertices];cs=[]
                    for p in q:
                        g=(.62+.38*min(1,(p.z-lo)/(hi-lo)*1.5))*tint;cs.append((g,g*.98,g*.94))
                    s.face(mat,q,cs)
            bpy.data.objects.remove(o)
    def roof(s,x0,x1,y0,y1,z,rise,over=.25,mat='slate',thick=.1):
        """Deux pans, faîtage selon X."""
        ym=(y0+y1)/2;k=3.2
        for sg,ye in((-1,y0-over),(1,y1+over)):
            slope=math.hypot(ye-ym,rise);ez=z-rise*over/((y1-y0)/2);a,b=x0-over,x1+over
            q=[V((a,ye,ez)),V((b,ye,ez)),V((b,ym,z+rise)),V((a,ym,z+rise))]
            uv=[(a/k,0),(b/k,0),(b/k,slope/k),(a/k,slope/k)]
            up=V((0,0,thick));cs=[(.62,.7,.84)]*2+[(.76,.86,1)]*2
            t=[p+up for p in q]
            s.face(mat,t if sg<0 else t[::-1],cs if sg<0 else cs[::-1],uv if sg<0 else uv[::-1])
            s.face('wood',q[::-1] if sg<0 else q,(.55,.5,.45))
            e=[q[0],q[1],t[1],t[0]];s.face('wood',e if sg<0 else e[::-1],(.7,.65,.6))
            for i,j in((0,3),(1,2)):
                e=[q[i],q[j],t[j],t[i]];s.face('wood',e,(.75,.7,.62));s.face('wood',e[::-1],(.75,.7,.62))
        s.beam((x0-over,ym,z+rise+thick),(x1+over,ym,z+rise+thick),.14,mat='slate',col=(.55,.62,.74))
    def ladder(s,a,b,w=.45):
        a,b=V(a),V(b);d=(b-a);side=V((-d.y,d.x,0)).normalized()*w/2 if abs(d.x)+abs(d.y)>.01 else V((w/2,0,0))
        for k in(-1,1):s.beam(a+side*k,b+side*k,.07)
        n=int(d.length/.32)
        for i in range(1,n):s.beam(a+d*i/n-side,a+d*i/n+side,.05)
    def floor(s,cx,cy,rx,ry,seed=0,z=.05):
        n=36;ring=[]
        for i in range(n):
            a=i*math.tau/n;k=1+.22*noise.noise(V((math.cos(a)*1.7+seed,math.sin(a)*1.7,seed)))*2;ring.append((math.cos(a)*rx*k,math.sin(a)*ry*k))
        for t0,t1,c0,c1 in((0,.55,(.86,.83,.76),(.84,.8,.72)),(.55,.85,(.84,.8,.72),(.74,.66,.52)),(.85,1,(.74,.66,.52),(.55,.5,.3))):
            for i in range(n):
                a,b=ring[i],ring[(i+1)%n];zz=lambda t:z if t<1 else -.06
                s.face('dust',[(cx+a[0]*t0,cy+a[1]*t0,zz(t0)),(cx+a[0]*t1,cy+a[1]*t1,zz(t1)),(cx+b[0]*t1,cy+b[1]*t1,zz(t1)),(cx+b[0]*t0,cy+b[1]*t0,zz(t0))] if t0 else [(cx+a[0]*t1,cy+a[1]*t1,z),(cx+b[0]*t1,cy+b[1]*t1,z),(cx,cy,z)],[c0,c1,c1,c0] if t0 else [c1,c1,c0])
    def rubble(s,cx,cy,r,n,z=0,big=.4):
        for i in range(n):
            a=s.r.random()*math.tau;d=r*s.r.random()**.6;k=s.r.uniform(.12,big);g=s.r.uniform(.75,1)
            s.box('rock',(cx+math.cos(a)*d,cy+math.sin(a)*d*.6,z+k*.25),(k,k*s.r.uniform(.6,1),k*.6),(s.r.uniform(-.4,.4),s.r.uniform(-.4,.4),a),(g,g,g*.95))
    def tuft(s,p,r=.4,n=13,mat='leaf'):
        p=V(p)
        for i in range(n):
            a=i*math.tau/n+s.r.random();d=V((math.cos(a),math.sin(a),0));w=V((-d.y,d.x,0))*r*.1;g=s.r.uniform(.6,1.5)
            m=p+d*r*.55+V((0,0,r*.75));e=p+d*r*1.1+V((0,0,r*.35))
            for q in([p-w,p+w,m+w,m-w],[m-w,m+w,e]):
                s.face(mat,q,(g,g,g));s.face(mat,q[::-1],(g*.7,g*.7,g*.7))
    def save(s,path):
        bpy.ops.object.select_all(action='DESELECT') if bpy.data.objects else None
        obs=[];tot=0
        for name,(v,f,uv,col) in s.p.items():
            me=bpy.data.meshes.new(name);me.from_pydata(v,[],[list(x) for x in f])
            me.uv_layers.new(name='UVMap');me.color_attributes.new('Col','FLOAT_COLOR','CORNER');u=me.uv_layers['UVMap'];c=me.color_attributes['Col']
            for l in me.loops:
                u.data[l.index].uv=uv[l.vertex_index];k=col[l.vertex_index];c.data[l.index].color=(*[max(0,x)**2.2 if x<=1 else x for x in k],1)
            tot+=sum(len(x)-2 for x in f)
            tex,k,ro=MATS[name];m=bpy.data.materials.new('q_'+name);m.use_nodes=True;nt=m.node_tree;b=nt.nodes['Principled BSDF'];b.inputs['Roughness'].default_value=ro
            b.inputs['Specular IOR Level'].default_value=.2
            vc=nt.nodes.new('ShaderNodeVertexColor');vc.layer_name='Col';mx=nt.nodes.new('ShaderNodeMix');mx.data_type='RGBA';mx.blend_type='MULTIPLY';mx.inputs[0].default_value=1
            nt.links.new(vc.outputs[0],mx.inputs[7]);nt.links.new(mx.outputs[2],b.inputs['Base Color'])
            if tex:
                t=nt.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(os.path.join(FOLDER,f'quarry_{tex}.jpg'),check_existing=True);nt.links.new(t.outputs[0],mx.inputs[6])
                t=nt.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(os.path.join(FOLDER,f'quarry_{tex}_normal.jpg'),check_existing=True);t.image.colorspace_settings.name='Non-Color'
                nm=nt.nodes.new('ShaderNodeNormalMap');nt.links.new(t.outputs[0],nm.inputs[1]);nt.links.new(nm.outputs[0],b.inputs['Normal'])
            else: mx.inputs[6].default_value=(*k,1)
            if name=='glow': b.inputs['Emission Color'].default_value=(*k,1);b.inputs['Emission Strength'].default_value=2
            me.materials.append(m);o=bpy.data.objects.new(name,me);bpy.context.scene.collection.objects.link(o);o.select_set(True);obs.append(o)
        bpy.ops.export_scene.gltf(filepath=path,use_selection=True,export_tangents=False)
        print('TRI',path.split('/')[-1],tot,{n:sum(len(x)-2 for x in s.p[n][1]) for n in s.p})

def lodge(k,x,y,w,d,h,rise,t=0,front='open'):
    """Loge des tailleurs de pierre : murs en pierre, ardoise, ouverte devant."""
    o=k.m;k.m=o@Matrix.Translation((x,y,0))@Matrix.Rotation(t,4,'Z')
    a,b=w/2,d/2
    k.box('ashlar',(0,b,h/2),(w,.25,h));
    for s in(-1,1):
        k.box('ashlar',(s*a,0,h/2),(.25,d,h));
        q=[V((s*a+s*.125,-b,h)),V((s*a+s*.125,b,h)),V((s*a+s*.125,0,h+rise))];k.face('ashlar',q if s>0 else q[::-1]);k.face('ashlar',[p-V((s*.25,0,0)) for p in (q[::-1] if s>0 else q)],(.6,.6,.6))
    n=max(2,round(w/1.5))
    for i in range(n+1):
        xx=-a+w*i/n;k.box('ashlar',(xx,-b,.2),(.4,.4,.4));k.beam((xx,-b,.4),(xx,-b,h),.18)
        if 0<i<n:
            for s in(-1,1):k.beam((xx,-b,h-.5),(xx+s*.45,-b,h-.05),.1)
    k.beam((-a-.1,-b,h-.16),(a+.1,-b,h-.16),.2)
    k.face('dark',[(-a,b-.2,.1),(a,b-.2,.1),(a,b-.2,h),(-a,b-.2,h)][::1],(1,1,1)) if front=='dark' else None
    k.roof(-a,a,-b,b,h,rise)
    k.block(-a*.45,-.1,.0,.8,.55,.5,.2);k.block(a*.45,.1,0,.7,.55,.45,-.1);k.box('wood',(a*.45,.1,.5),(.5,.1,.08))
    k.m=o
def sheer(k,x,y,z,h=3.2,reach=1.5,load=True):
    """Chèvre de levage à trois mâts."""
    t=V((x,y-reach*.5,z+h))
    for a in((-.95,0),(.95,0),(0,1.7)):k.beam((x+a[0],y+a[1],z),t,.17)
    k.beam((x-.55,y+.0,z+h*.42),(x+.55,y+.0,z+h*.42),.1);k.beam((x-.75,y-.05,z+.75),(x+.75,y-.05,z+.75),.22)
    k.box('iron',t-V((0,0,.12)),(.2,.2,.24))
    if load:
        k.beam(t-V((0,0,.2)),(t.x,t.y,z+1.45),.05,mat='rope');k.block(t.x,t.y,z+.85,.95,.6,.5,.3)
        for s in(-1,1):k.beam((t.x+s*.4,t.y+s*.12,z+1.35),(t.x,t.y,z+1.75),.04,mat='rope')
    k.beam(t-V((0,0,.1)),(x,y,z+.8),.045,mat='rope')
def stacks(k,x,y,n,t=0):
    for i in range(n):
        for j in range(2 if i%3 else 3):
            k.block(x+i*1.02*math.cos(t),y+i*1.02*math.sin(t),j*.47,.92,.62,.45,t+k.r.uniform(-.06,.06))
def sledge(k,x,y,t=0):
    o=k.m;k.m=o@Matrix.Translation((x,y,0))@Matrix.Rotation(t,4,'Z')
    for s in(-1,1):k.beam((-.9,s*.35,.12),(.9,s*.35,.12),.13);k.beam((.9,s*.35,.12),(1.2,s*.35,.32),.12)
    for i in range(4):k.beam((-.7+i*.45,-.45,.22),(-.7+i*.45,.45,.22),.1)
    k.block(0,0,.27,1.1,.6,.5);k.m=o
def grass_line(k,edge,every=2,r=.35):
    for i,p in enumerate(edge):
        if i%every==0 and k.r.random()<.75:k.tuft(p+V((k.r.uniform(-.3,.3),k.r.uniform(.1,.6),-.03)),r*k.r.uniform(.7,1.3))
def rocks(k,l,mat='cliff'):
    for n,c,s,y,q in l:k.scan(n,c,s,y,mat,ratio=q)

def build(path):
    """Galeries étayées sous la falaise, front de taille au-dessus, chèvre et loge."""
    bpy.ops.wm.read_factory_settings(use_empty=True);k=Kit(8);k.floor(0,.4,6.8,4.8,7)
    F=3.4;W=7.4;xs=[-W]
    for a,b,h in((-5.3,-3.0,2.9),(-1.6,1.6,3.6),(3.0,5.2,2.7)):
        k.wall(([(-W,9.6)] if len(xs)==1 else [])+[(xs[-1],F),(a,F)],-.1,h,rough=.07);xs.append(b);D=1.3 if h>3 else .8
        for x,sg in((a,1),(b,-1)):
            q=[(x,F,-.1),(x,F+D,-.1),(x,F+D,h),(x,F,h)];c=[(.62,.6,.56),(.1,.09,.08),(.07,.06,.06),(.4,.38,.35)];k.face('rock',q if sg<0 else q[::-1],c if sg<0 else c[::-1])
        k.face('rock',[(a,F+D,-.1),(b,F+D,-.1),(b,F+D,h),(a,F+D,h)],(.06,.055,.05));k.face('rock',[(a,F,h),(a,F+D,h),(b,F+D,h),(b,F,h)],(.25,.23,.2))
        k.face('dust',[(a,F-.3,.07),(b,F-.3,.07),(b,F+D,.5),(a,F+D,.5)],[(.75,.72,.65)]*2+[(.08,.07,.06)]*2)
        for x in(a+.14,b-.14):k.beam((x,F-.12,0),(x,F-.12,h-.12),.2)
        k.beam((a-.2,F-.14,h-.08),(b+.2,F-.14,h-.08),.26)
        k.box('glow',(a+.32,F-.3,h-.55),(.16,.16,.22));k.beam((a+.32,F-.3,h-.42),(a+.32,F-.3,h-.1),.03,mat='iron')
    k.wall([(xs[-1],F),(W,F),(W,9.6)],-.1,2.7,rough=.07)
    for a,b,h in((-W,-3.0,2.9),(-3.0,-1.6,2.9),(-1.6,1.6,3.6),(1.6,3.,2.7),(3.,W,2.7)):
        e=k.wall(([(-W,9.6)] if a==-W else [])+[(a,F),(b,F)]+([(W,9.6)] if b==W else []),h,4.5,rough=.07,foot=.9);k.top(e,lambda p:V((p.x,max(p.y,5.9),4.5)))
    # Un fond sombre derrière la roche : aucun joint ne laisse voir à travers.
    for a,b,z in((-W,-5.4,0),(-5.4,-2.9,3.),(-2.9,-1.7,0),(-1.7,1.7,3.7),(1.7,2.9,0),(2.9,5.3,2.8),(5.3,W,0)):
        a,b=max(a,.35-W),min(b,W-.35);k.box('rock',((a+b)/2,6.6,(z+4.3)/2),(b-a,5.8,4.3-z),col=(.22,.2,.18))
    U=W-.25;l=[(-U,9.6),(-U,4.7),(-2.2,5.1),(-2.0,4.7),(2.6,4.8),(2.8,5.3),(U,4.7),(U,9.6)]
    e=k.wall(l,4.3,7.2,rough=.14);k.top(e,lambda p:V((p.x,max(p.y,9.6),7.5)));grass_line(k,[p for p in e if p.y<5.6],1,.42)
    k.box('rock',(0,7.8,5.7),(U*2-.7,3.6,2.7),col=(.22,.2,.18))
    # Des éboulis fermés de tous côtés, à demi enterrés au pied des deux bouts.
    B='namaqualand_boulder_05'
    rocks(k,[(B,(-8.1,4.0,.1),(2.4,2.,1.7),1.3,.4),(B,(-8.6,2.4,.0),(1.3,1.2,1.),.2,.3),(B,(8.1,4.2,.1),(2.4,2.,1.7),.6,.4),(B,(8.5,2.5,.0),(1.3,1.2,1.),2.,.3)])
    sheer(k,0,1.6,0,3.1);lodge(k,-2.9,-2.7,2.7,1.8,1.4,.95,.2);stacks(k,1.9,-2.3,3,.1);sledge(k,.3,-.6,1.4);sledge(k,4.2,2.9,1.55)
    k.ladder((2.2,3.0,0),(2.25,3.25,4.6));k.rubble(0,.2,5.4,30);k.save(path)

def share_images(path, target, is_mirrored):
    """Range le modèle avec ses images à côté. Un miroir fait dans Godot retournerait ses normales."""
    data=open(path,'rb').read();n=struct.unpack('<I',data[12:16])[0];model=json.loads(data[20:20+n]);blob=data[28+n:];chunks=[]
    def values(i):
        a=model['accessors'][i];v=model['bufferViews'][a['bufferView']];kind={5126:np.float32,5125:np.uint32,5123:np.uint16,5121:np.uint8}[a['componentType']]
        width={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];return np.frombuffer(blob,kind,a['count']*width,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,width).copy()
    kept=[]
    for mesh in model['meshes']:
        for part in mesh['primitives']:
            for kind,i in list(part['attributes'].items())+[('faces',part['indices'])]:
                v=values(i)
                if is_mirrored and kind in('POSITION','NORMAL'): v[:,0]*=-1
                if is_mirrored and kind=='faces': v=np.ascontiguousarray(v.reshape(-1,3)[:,::-1])
                if kind=='POSITION': model['accessors'][i].update(min=v.min(0).tolist(),max=v.max(0).tolist())
                kept.append((i,v))
    for i,v in kept:
        a=model['accessors'][i];a.pop('byteOffset',None);a['bufferView']=len(chunks);raw=v.tobytes();chunks.append(raw+b'\0'*(-len(raw)%4))
    for image in model['images']:
        name=image['name'].removesuffix('.jpg');image.clear();image.update(name=name,uri=name+'.jpg')
    model['bufferViews']=[];start=0
    for raw in chunks: model['bufferViews'].append({'buffer':0,'byteOffset':start,'byteLength':len(raw)});start+=len(raw)
    model['buffers']=[{'byteLength':start}];text=json.dumps(model,separators=(',',':')).encode();text+=b' '*(-len(text)%4);binary=b''.join(chunks)
    with open(target,'wb') as f:
        f.write(struct.pack('<4sII',b'glTF',2,28+len(text)+len(binary))+struct.pack('<I4s',len(text),b'JSON')+text+struct.pack('<I4s',len(binary),b'BIN\0')+binary)

raw=os.path.join(tempfile.mkdtemp(),'quarry.glb');build(raw)
share_images(raw,os.path.join(FOLDER,'quarry_built.glb'),False);share_images(raw,os.path.join(FOLDER,'quarry_mirrored.glb'),True)
