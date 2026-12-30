"""Petite boîte à outils Blender : pierre taillée, charpente, toits. +Y = fond, Z = haut."""
import bpy, math, random
from mathutils import Vector as V, Matrix, noise
T='/home/user/scratch/t5/'
MATS={'rock':('marble_cliff_04',9.,1.),'cliff':('marble_cliff_01',9.,1.),'ashlar':('sandstone_blocks_05',4.2,1.),
 'slate':('grey_roof_tiles_02',3.2,.85),'wood':('planks',2.6,.9),'dark':(None,(.012,.01,.012),1.),'iron':(None,(.05,.05,.055),.6),
 'rope':(None,(.42,.33,.2),1.),'cloth':(None,(.78,.70,.55),1.),'dust':('dust',4.,1.),'glow':(None,(1.,.55,.15),1.),'leaf':(None,(.16,.26,.05),1.),'hay':(None,(.7,.5,.16),1.)}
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
    def scan(s,name,c,size,yaw=0,mat='cliff',tint=1,folder='/home/user/scratch/scan/',tilt=0,ratio=1.):
        b=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=folder+name+'.glb')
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
    def wheel(s,c,r,width,n=16,axis='X'):
        """Roue de carrier : on marche dedans pour lever la pierre."""
        c=V(c)
        def P(a,rr,x): return c+(V((x,math.cos(a)*rr,math.sin(a)*rr)) if axis=='X' else V((math.cos(a)*rr,x,math.sin(a)*rr)))
        for x in(-width/2,width/2):
            for i in range(n):
                a,b=i*math.tau/n,(i+1.05)*math.tau/n;s.beam(P(a,r,x),P(b,r,x),.13,.17)
            for i in range(4):
                a=i*math.pi/4;s.beam(P(a,r,x),P(a+math.pi,r,x),.11)
        for i in range(n*2):
            a=i*math.pi/n;s.beam(P(a,r-.02,-width/2),P(a,r-.02,width/2),.09,.16,col=(.85,.8,.75))
        s.beam(P(0,0,-width/2-.7),P(0,0,width/2+.7),.26)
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
    def tuft(s,p,r=.4,n=7,mat='leaf'):
        p=V(p)
        for i in range(n):
            a=i*math.tau/n+s.r.random();d=V((math.cos(a),math.sin(a),0));w=V((-d.y,d.x,0))*r*.22;g=s.r.uniform(.6,1.4)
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
                t=nt.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(T+tex+'_d.jpg',check_existing=True);nt.links.new(t.outputs[0],mx.inputs[6])
                t=nt.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(T+tex+'_n.jpg',check_existing=True);t.image.colorspace_settings.name='Non-Color'
                nm=nt.nodes.new('ShaderNodeNormalMap');nt.links.new(t.outputs[0],nm.inputs[1]);nt.links.new(nm.outputs[0],b.inputs['Normal'])
            else: mx.inputs[6].default_value=(*k,1)
            if name=='glow': b.inputs['Emission Color'].default_value=(*k,1);b.inputs['Emission Strength'].default_value=2
            me.materials.append(m);o=bpy.data.objects.new(name,me);bpy.context.scene.collection.objects.link(o);o.select_set(True);obs.append(o)
            if name in('rock','cliff'):
                pass
        bpy.ops.export_scene.gltf(filepath=path,use_selection=True,export_tangents=False)
        print('TRI',path.split('/')[-1],tot,{n:sum(len(x)-2 for x in s.p[n][1]) for n in s.p})
