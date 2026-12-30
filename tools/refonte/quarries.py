import sys;sys.path.insert(0,'/home/user/scratch')
import bpy,math
from kit import *
OUT='/home/user/scratch/q/'
def new(seed): bpy.ops.wm.read_factory_settings(use_empty=True);return Kit(seed)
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
def arc(cx,cy,r,a0,a1,n,sq=1.):
    return [(cx-r*math.cos(math.radians(a)),cy+r*sq*math.sin(math.radians(a))) for a in [a0+(a1-a0)*i/n for i in range(n+1)]]
def grass_line(k,edge,every=2,r=.35):
    for i,p in enumerate(edge):
        if i%every==0 and k.r.random()<.75:k.tuft(p+V((k.r.uniform(-.3,.3),k.r.uniform(.1,.6),-.03)),r*k.r.uniform(.7,1.3))
def rocks(k,l,mat='cliff'):
    for n,c,s,y,q in l:k.scan(n,c,s,y,mat,ratio=q)

def one():
    """Grand amphithéâtre de gradins, rampe et chèvre."""
    k=new(3);k.floor(0,.6,6.2,5.,1)
    lv=[(5.2,1.35),(6.4,2.9),(7.6,4.6),(8.8,6.4)];z=0
    for i,(r,h) in enumerate(lv):
        l=arc(0,.9,r,16,164,11,.72)
        e=k.wall(l,z-.1,h,rough=.13);nr=lv[i+1][0]+.25 if i<3 else r+2.4
        def back(p,nr=nr,h=h):
            d=V((p.x,(p.y-.9)/.72,0)).normalized();return V((d.x*nr,.9+d.y*nr*.72,h-.02))
        k.top(e,back);
        if i==3:grass_line(k,e,1,.5)
        z=h
    # la rampe, à gauche
    rocks(k,[('rock_face_01',(-8.0,2.2,2.2),(5.,4.4,6),.6,.16),('rock_face_01',(8.0,2.2,2.),(5.,4.4,5.6),-.6,.16),('namaqualand_boulder_05',(-6.6,-1.6,.4),(1.8,1.6,1.7),.4,.35),('namaqualand_boulder_05',(6.9,-2.1,.35),(1.5,1.4,1.4),1.4,.35)])
    sheer(k,1.2,3.0,0,3.6);stacks(k,-3.6,-1.9,3,.15);stacks(k,2.6,-2.6,2,-.3);sledge(k,.2,-1.5,.5)
    k.ladder((-1.6,4.0,0),(-1.9,4.7,1.55));k.ladder((2.2,4.9,1.35),(2.4,5.45,3.05));k.block(-.6,5.0,1.35);k.block(-.2,5.9,2.9,1.1);k.block(3.4,4.3,1.35,.9,.6,.5,-.6)
    lodge(k,-4.6,1.3,2.9,1.9,1.45,.95,.55);k.rubble(0,.6,4.2,34);k.save(OUT+'q1.glb')
def two():
    """Front de taille droit, et la grande roue de carrier sur sa halle de pierre."""
    k=new(5);k.floor(0,.4,6.8,5.,4)
    l=[(-7.4,2.6),(-4.4,3.2),(-4.2,4.4),(-.4,4.6),(-.2,3.7),(3.2,3.6),(3.4,4.6),(7.4,3.4)]
    e=k.wall(l,-.1,2.2,rough=.07);k.top(e,lambda p:V((p.x*1.02,6.1,2.18)))
    l=[(-7.4,4.6),(-3.4,5.4),(-3.2,6.1),(2.0,6.1),(2.2,5.2),(5.2,5.0),(5.4,5.9),(7.6,5.0)]
    e=k.wall(l,2.1,6.3,rough=.08);k.top(e,lambda p:V((p.x*1.02,9.4,6.6)));grass_line(k,e,1,.5)
    rocks(k,[('rock_face_02',(-8.1,3.6,2.4),(5.,4.2,6),.5,.13),('rock_face_01',(8.3,3.6,2.4),(5,4.2,6),-.5,.15),('namaqualand_boulder_05',(-7,-.9,.4),(1.7,1.5,1.6),.4,.35)])
    # la halle : quatre piles, un étage, la roue
    o=k.m;k.m=o@Matrix.Translation((-.6,1.4,0))
    for x in(-1.9,1.9):
        for y in(-1.15,1.15):k.box('ashlar',(x,y,1.05),(.55,.55,2.1),bevel=.04)
    for y in(-1.15,1.15):k.beam((-2.7,y,2.2),(2.7,y,2.2),.26)
    for i in range(9):k.box('wood',(-2.2+i*.55,0,2.38),(.5,2.9,.1),col=(.95,.9,.85))
    k.wheel((-.55,0,4.0),1.5,.95)
    for x in(-1.35,.25):
        for s in(-1,1):k.beam((x,s*1.2,2.4),(x,0,4.05),.17)
    for y in(-1.2,1.2):
        for x in(-2.1,2.1):k.beam((x,y,2.4),(x,y,4.75),.17)
        k.beam((-2.1,y,4.7),(2.1,y,4.7),.18)
    k.roof(-2.1,2.1,-1.2,1.2,5.5,1.0,.35)
    for y in(-1.2,1.2):
        for x in(-2.1,2.1):k.beam((x,y,4.7),(x,y,5.5),.16)
    k.beam((.9,0,4.05),(3.9,0,4.75),.2);k.beam((2.1,0,2.4),(3.5,0,4.6),.16);k.box('iron',(3.85,0,4.6),(.2,.2,.24))
    k.beam((3.85,0,4.5),(3.85,0,1.75),.05,mat='rope');k.block(3.85,0,.95,1.05,.65,.55,.3)
    for s in(-1,1):k.beam((3.85+s*.4,s*.1,1.5),(3.85,0,2.0),.04,mat='rope')
    k.ladder((-2.9,-.6,0),(-2.35,-.6,2.4));k.block(-.7,0,0);k.block(.6,.2,0,.8);k.m=o
    stacks(k,-6.2,-2.1,3,.1);stacks(k,1.2,-2.8,3,-.12);sledge(k,3.6,-1.4,.3);k.ladder((5.2,3.6,0),(5.2,4.3,2.35));sheer(k,-5.6,4.0,2.15,2.4,1.2,False)
    k.rubble(0,-.4,5.6,34);k.save(OUT+'q2.glb')
def three():
    """Carrière en galeries : piliers et chambres noires dans la falaise."""
    k=new(8);k.floor(0,.4,6.8,4.8,7)
    H=6.4;F=3.4;op=[(-5.3,-3.0,2.9),(-1.6,1.6,3.6),(3.0,5.2,2.7)]
    xs=[-7.6];
    for a,b,h in op:
        k.wall([(xs[-1],F+.0),(a,F)],-.1,h,rough=.07);xs.append(b)
        # chambre
        D=2.6
        k.wall([(a,F),(a,F+D)],-.1,h,rough=.03);k.wall([(b,F+D),(b,F)],-.1,h,rough=.03)
        k.face('rock',[(a,F+D,-.1),(b,F+D,-.1),(b,F+D,h),(a,F+D,h)],(.13,.11,.1));k.face('rock',[(a,F,h),(a,F+D,h),(b,F+D,h),(b,F,h)],(.25,.23,.2))
        k.face('dust',[(a,F-.3,.07),(b,F-.3,.07),(b,F+D,.07),(a,F+D,.07)],[(.75,.72,.65)]*2+[(.16,.13,.1)]*2)
        for x in(a+.14,b-.14):k.beam((x,F-.12,0),(x,F-.12,h-.12),.2)
        k.beam((a-.2,F-.14,h-.08),(b+.2,F-.14,h-.08),.26)
        k.box('glow',(a+.32,F-.3,h-.55),(.16,.16,.22));k.beam((a+.32,F-.3,h-.42),(a+.32,F-.3,h-.1),.03,mat='iron')
    k.wall([(xs[-1],F),(7.6,F)],-.1,2.7,rough=.07)
    hs=[(-7.6,2.9),(-3.0,2.9),(-2.99,2.9),(-1.6,3.6),(1.6,3.6),(3.,2.7),(7.6,2.7)]
    for a,b,h in((-7.6,-3.0,2.9),(-3.0,-1.6,2.9),(-1.6,1.6,3.6),(1.6,3.,2.7),(3.,7.6,2.7)):
        e=k.wall([(a,F),(b,F)],h,4.5,rough=.07,foot=.9);k.top(e,lambda p:V((p.x,5.1,4.5)))
    l=[(-7.6,4.7),(-2.2,5.1),(-2.0,4.7),(2.6,4.8),(2.8,5.3),(7.6,4.7)];e=k.wall(l,4.4,7.2,rough=.14);k.top(e,lambda p:V((p.x*1.02,9.4,7.6)));grass_line(k,e,1,.55)
    rocks(k,[('rock_face_01',(-8.2,3.2,2.6),(4.8,4.2,6.6),.5,.15),('rock_face_02',(8.4,3.2,2.6),(5,4.2,6.6),-.5,.13),('namaqualand_boulder_05',(6.9,-.7,.4),(1.8,1.6,1.7),.4,.35)])
    sheer(k,0,1.6,0,3.1);lodge(k,-4.3,-1.5,2.7,1.8,1.4,.95,.25);stacks(k,2.2,-2.2,3,.1);sledge(k,.3,-.6,1.4);sledge(k,4.2,2.9,1.55)
    k.ladder((2.2,3.0,0),(2.25,3.25,4.6));k.rubble(0,.2,5.4,30);k.save(OUT+'q3.glb')
def four():
    """Falaise naturelle entamée, four à chaux et halle."""
    k=new(12);k.floor(0,.4,6.8,5.,9)
    rocks(k,[('rock_face_01',(-4.9,5.2,3.),(8.4,4.6,7.6),.12,.32),('rock_face_01',(6.9,4.6,2.6),(6.2,4.4,6.4),-.45,.2),('namaqualand_cliff_02',(1.2,7.6,3.6),(9,5,8),0,.12),('namaqualand_boulder_05',(-7,-.5,.4),(1.9,1.7,1.8),.4,.35),('namaqualand_boulder_05',(2.6,-3.4,.3),(1.2,1.1,1.1),2,.35)])
    l=[(-2.6,4.2),(-2.4,3.3),(.6,3.2),(.8,3.9),(3.6,3.9),(3.8,3.2),(5,3.4)];e=k.wall(l,-.1,1.7,rough=.07);k.top(e,lambda p:V((p.x,5.4,1.68)))
    l=[(-2.0,5.6),(-1.8,4.9),(2.2,4.9),(2.4,5.5),(4.2,5.5)];e=k.wall(l,1.6,3.7,rough=.07);k.top(e,lambda p:V((p.x,7.4,3.7)));grass_line(k,e,1,.5)
    # four à chaux : tour ronde évasée
    n=20;cx,cy=-4.4,1.6;R=[(0,1.65),(1.3,1.5),(2.7,1.32),(3.3,1.28),(3.32,1.45),(3.6,1.45)]
    def P(i,j):a=i*math.tau/n;return V((cx+math.cos(a)*R[j][1],cy+math.sin(a)*R[j][1],R[j][0]))
    for j in range(5):
        for i in range(n):
            u=lambda i,j:(i*math.tau/n*1.5/4.2,R[j][0]/4.2);g=[.72,.9,1,1,1,.8]
            k.face('ashlar',[P(i,j),P(i+1,j),P(i+1,j+1),P(i,j+1)],[(g[j],)*3]*2+[(g[j+1],)*3]*2,[u(i,j),u(i+1,j),u(i+1,j+1),u(i,j+1)])
    for i in range(n):
        a,b=P(i,5),P(i+1,5);c=V((cx,cy,3.6));k.face('ashlar',[a,b,b.lerp(c,.3),a.lerp(c,.3)]);k.face('dark',[a.lerp(c,.3),b.lerp(c,.3),c-V((0,0,.3))])
    # gueule du four
    k.box('ashlar',(cx+.35,cy-1.5,.75),(1.5,.7,1.5),bevel=.04);k.box('dark',(cx+.35,cy-1.86,.5),(.8,.06,1.));k.box('glow',(cx+.35,cy-1.9,.2),(.5,.05,.3))
    k.box('wood',(cx+1.9,cy+1.3,3.35),(2.6,1.1,.1));k.beam((cx+2.9,cy+.9,0),(cx+2.9,cy+.9,3.3),.16);k.beam((cx+2.9,cy+1.7,0),(cx+2.9,cy+1.7,3.3),.16);k.ladder((cx+3.6,cy+1.3,0),(cx+3.1,cy+1.3,3.4))
    lodge(k,4.6,.2,3.3,2.1,1.5,1.,-.3);sheer(k,1.0,2.0,0,3.1);stacks(k,-1.4,-2.2,3,.12);sledge(k,2.2,-1.5,.4);k.rubble(0,0,5.4,30)
    k.save(OUT+'q4.glb')
for f in (one,two,three,four):
    if len(sys.argv)<7 or f.__name__ in sys.argv: f()
