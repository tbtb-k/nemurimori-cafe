"""ゲームの3Dモデルを作るスクリプト（Blender の bpy で動く）。使い方: python make_models.py"""
import bpy, math, os, random
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','models')
T=math.tau
MATS={}
C=dict(bark=(.23,.12,.07),leaf1=(.03,.17,.07),leaf2=(.05,.25,.09),leaf3=(.11,.36,.11),round1=(.12,.27,.06),round2=(.24,.39,.09),
 wood=(.42,.22,.1),wood2=(.55,.32,.16),plank=(.68,.45,.25),cream=(1,.9,.76),roof=(.62,.13,.1),roof2=(.75,.2,.14),stone=(.33,.35,.42),
 red=(.85,.04,.07),green=(.15,.5,.12),gold=(1,.68,.13),white=(1,.97,.92),skin=(1,.72,.52),hair=(.33,.14,.06),apron=(.98,.93,.85),blue=(.12,.3,.55),
 shoe=(.2,.1,.07),black=(.02,.02,.03),pink=(1,.42,.45),fox=(.88,.36,.08),cap=(.36,.2,.55),capdot=(.95,.85,.7),sponge=(.92,.62,.27),plate=(.55,.75,.9),glass=(1,.72,.3),teal=(.1,.42,.42),grass=(.13,.38,.2))
EMIT=dict(glass=3.0,lampcap=1.6)
C['lampcap']=(.25,.85,.8)
def mat(n):
    if n in MATS: return MATS[n]
    m=bpy.data.materials.new(n); m.use_nodes=True
    b=next(x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED'); c=(*C[n],1)
    b.inputs['Base Color'].default_value=c; b.inputs['Roughness'].default_value=.75
    if n in EMIT: b.inputs['Emission Color'].default_value=c; b.inputs['Emission Strength'].default_value=EMIT[n]
    MATS[n]=m; return m
def fin(o,m,bev=0,smooth=False,rot=(0,0,0),sc=None):
    o.rotation_euler=rot
    if sc: o.scale=sc
    o.data.materials.clear(); o.data.materials.append(mat(m))
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    if bev:
        d=o.modifiers.new('b','BEVEL'); d.width=bev; d.segments=2; d.limit_method='ANGLE'
        bpy.ops.object.modifier_apply(modifier='b')
    if smooth: bpy.ops.object.shade_smooth()
    return o
def box(p,s,m,bev=.03,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p); return fin(bpy.context.object,m,bev,False,rot,s)
def cyl(p,r,h,m,r2=None,v=10,bev=0,rot=(0,0,0),smooth=False):
    bpy.ops.mesh.primitive_cone_add(radius1=r,radius2=r if r2 is None else r2,depth=h,location=p,vertices=v); return fin(bpy.context.object,m,bev,smooth,rot)
def ball(p,r,m,sc=(1,1,1),rot=(0,0,0),ico=None):
    if ico: bpy.ops.mesh.primitive_ico_sphere_add(radius=r,location=p,subdivisions=ico)
    else: bpy.ops.mesh.primitive_uv_sphere_add(radius=r,location=p,segments=20,ring_count=12)
    return fin(bpy.context.object,m,0,not ico,rot,sc)
def join(name,parts,origin=(0,0,0)):
    bpy.ops.object.select_all(action='DESELECT')
    for p in parts: p.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    if len(parts)>1: bpy.ops.object.join()
    o=bpy.context.object; o.name=name; o.data.name=name
    bpy.context.scene.cursor.location=origin; bpy.ops.object.origin_set(type='ORIGIN_CURSOR'); return o
def jitter(o,a,seed):
    r=random.Random(seed)
    for v in o.data.vertices: v.co.x+=r.uniform(-a,a); v.co.y+=r.uniform(-a,a); v.co.z+=r.uniform(-a,a)*.6
    return o
def save(name):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,name+'.glb'),export_apply=True,export_yup=True)
def new(): 
    for o in list(bpy.data.objects): bpy.data.objects.remove(o,do_unlink=True)
bpy.ops.wm.read_factory_settings(use_empty=True)

# --- 森 ---
new(); ps=[cyl((0,0,.5),.2,1.0,'bark',.14,7)]
for i,(z,r,h,m) in enumerate([(1.35,1.15,1.3,'leaf1'),(2.15,.92,1.2,'leaf2'),(2.9,.64,1.1,'leaf3')]): ps.append(jitter(cyl((0,0,z),r,h,m,.04,9,rot=(0,0,i*.4)),.05,i))
join('pine',ps); save('pine')
new(); ps=[cyl((0,0,.6),.2,1.2,'bark',.15,7)]
for i,(p,r,m) in enumerate([((0,0,1.95),1.0,'round1'),((.55,.2,1.6),.62,'round1'),((-.5,-.25,1.7),.66,'round2'),((.1,-.3,2.5),.6,'round2')]): ps.append(jitter(ball(p,r,m,(1,1,.9),ico=2),.05,i+9))
join('roundtree',ps); save('roundtree')
new(); join('rock',[jitter(ball((0,0,.22),.5,'stone',(1.15,.9,.7),ico=2),.06,3),jitter(ball((.5,.15,.1),.25,'stone',(1,1,.75),ico=1),.03,5)]); save('rock')
new(); r=random.Random(4); ps=[]
for i in range(6):
    a=i*T/6+r.uniform(-.3,.3); ps.append(cyl((.1*math.cos(a),.1*math.sin(a),.16),.035,.34,'grass',.0,4,rot=(.35*-math.sin(a),.35*math.cos(a),0)))
join('grass',ps); save('grass')
new(); join('lampshroom',[cyl((0,0,.3),.1,.6,'white',.07,10,smooth=True),ball((0,0,.6),.36,'lampcap',(1,1,.6)),cyl((.3,.1,.14),.05,.28,'white',.04,8),ball((.3,.1,.29),.16,'lampcap',(1,1,.6))]); save('lampshroom')

# --- カフェ ---
new(); ps=[box((0,0,.1),(6.4,4.6,.2),'stone',.05)]
for i in range(9): ps.append(box((-2.8+i*.7,0,.22),(.66,4.4,.06),'wood2' if i%2 else 'plank',.015))
ps+=[box((0,2.1,1.6),(6,.2,2.8),'cream',.03),box((-2.9,.95,1.6),(.2,2.5,2.8),'cream',.03),box((2.9,.95,1.6),(.2,2.5,2.8),'cream',.03)]
for x in(-2.95,2.95):
    for y in(-2.05,-.35,2.1): ps.append(box((x,y,1.6),(.24,.24,2.9),'wood',.04))
ps+=[box((0,-2.05,3.0),(6.3,.24,.28),'wood',.04),box((0,2.15,3.0),(6.3,.24,.28),'wood',.04)]
for s in(-1,1):
    ps.append(box((0,s*1.35,3.75),(6.9,3.15,.16),'roof',.04,rot=(-s*.52,0,0)))
    for k in range(4): 
        d=.35+k*.72; ps.append(box((0,s*(.08+d*math.cos(.52)),4.6-d*math.sin(.52)),(6.95,.12,.1),'roof2',.02,rot=(-s*.52,0,0)))
ps+=[box((0,0,4.62),(7,.3,.2),'wood',.05),box((2.0,1.1,4.6),(.6,.6,1.3),'stone',.05),box((2.0,1.1,5.3),(.74,.74,.16),'wood',.03)]
for x in(-1.5,1.5): ps+=[box((x,1.98,1.8),(1.1,.08,1.0),'glass',.02),box((x,1.95,1.8),(.08,.12,1.05),'wood',.01),box((x,1.95,1.8),(1.15,.12,.08),'wood',.01),box((x,1.93,1.26),(1.3,.2,.1),'wood',.02)]
ps+=[box((0,1.86,1.0),(5.4,.42,.08),'wood',.02)]
r=random.Random(2)
for i in range(14): 
    x=-2.4+i*.37; m=r.choice(['red','teal','gold','blue','cream','pink']); ps.append(cyl((x,1.85,1.17),.1,.26,m,.08,10))
# かんばん
ps+=[box((0,-2.22,3.42),(2.6,.12,.7),'wood2',.05),cyl((-.75,-2.31,3.38),.2,.05,'white',.2,16,rot=(math.pi/2,0,0)),box((.3,-2.31,3.5),(1.1,.04,.09),'cream',.01),box((.2,-2.31,3.28),(.9,.04,.09),'cream',.01)]
join('cafe',ps); save('cafe')
new(); ps=[box((0,0,.5),(3.2,.8,1.0),'wood2',.05),box((0,0,1.04),(3.5,1.05,.12),'plank',.04)]
for i in range(4): ps.append(box((-1.2+i*.8,-.41,.5),(.62,.05,.72),'wood',.02))
ps+=[cyl((-1.2,0,1.16),.3,.12,'plate',.34,18),cyl((1.15,.05,1.3),.22,.38,'cream',.26,16),cyl((1.38,.05,1.33),.05,.28,'cream',.05,8),box((.35,.1,1.14),(.6,.4,.06),'wood',.02),box((0,.9,.65),(1.3,.7,1.0),'stone',.06),box((0,.53,.55),(.8,.04,.5),'glass',.02)]
join('counter',ps); save('counter')
new(); ps=[cyl((0,0,.72),.75,.08,'plank',.75,20,.02),cyl((0,0,.36),.08,.7,'wood',.08,8),cyl((0,0,.05),.4,.08,'wood',.3,14)]
join('table',ps); save('table')
new(); join('stool',[cyl((0,0,.42),.3,.1,'red',.3,16,.03),cyl((0,0,.2),.06,.4,'wood',.06,8),cyl((0,0,.04),.24,.06,'wood',.2,12)]); save('stool')
new(); join('lantern',[cyl((0,0,1.0),.05,2.0,'wood',.04,8),box((.2,0,1.95),(.5,.06,.06),'wood',.01),box((.4,0,1.7),(.24,.24,.32),'glass',.03),box((.4,0,1.9),(.32,.32,.06),'wood',.02),box((.4,0,1.52),(.3,.3,.05),'wood',.02)]); save('lantern')
new(); ps=[]
for x in(-.8,0,.8): ps.append(box((x,0,.35),(.14,.12,.75),'wood2',.03))
ps+=[box((0,-.02,.52),(1.9,.07,.12),'plank',.02),box((0,-.02,.26),(1.9,.07,.12),'plank',.02)]
join('fence',ps); save('fence')

# --- 食材とケーキ ---
new(); ps=[ball((0,0,.3),.26,'red',(1,1,1.12))]
for i in range(6): a=i*T/6; ps.append(cyl((.12*math.cos(a),.12*math.sin(a),.57),.07,.2,'green',0,5,rot=(1.2*-math.sin(a),1.2*math.cos(a),0)))
for i in range(16):
    a=i*2.4; z=.12+.36*(i/16); rr=.26*math.sqrt(max(0,1-((z-.3)/.3)**2)); ps.append(ball((rr*math.cos(a),rr*math.sin(a),z),.018,'gold',ico=1))
join('strawberry',ps); save('strawberry')
new(); ps=[]
for k,(dx,lean) in enumerate([(-.12,-.2),(0,0),(.12,.2)]):
    ps.append(cyl((dx*.6,0,.3),.018,.6,'gold',.012,5,rot=(0,lean,0)))
    for i in range(4):
        for s in(-1,1): ps.append(ball((dx*.6+lean*(.55+i*.09-.3)+s*.045,0,.55+i*.09),.05,'gold',(.8,.7,1.4),rot=(0,s*.4+lean,0),ico=1))
join('wheat',ps); save('wheat')
new(); ps=[cyl((0,0,.03),.5,.06,'plate',.52,28,.015),cyl((0,0,.14),.34,.14,'sponge',.34,28,.02),cyl((0,0,.225),.35,.05,'white',.35,28,.02),cyl((0,0,.31),.34,.13,'sponge',.34,28,.02),cyl((0,0,.4),.36,.08,'white',.36,28,.03)]
for i in range(7): a=i*T/7; ps.append(cyl((.26*math.cos(a),.26*math.sin(a),.48),.055,.11,'white',0,10))
ps+=[ball((0,0,.53),.11,'red',(1,1,1.1))]
join('cake',ps); save('cake')

# --- 主人公（体・頭・手足を別々にして、歩く動きをつける） ---
new()
join('body',[cyl((0,0,.5),.25,.5,'blue',.17,16,.03),box((0,-.2,.46),(.3,.06,.36),'apron',.02,rot=(-.12,0,0)),cyl((0,0,.74),.18,.06,'red',.17,14,.01)],(0,0,.3))
hd=[ball((0,0,1.02),.31,'skin',(1,.95,.95)),ball((0,.05,1.08),.325,'hair',(1,.95,.88)),box((0,-.21,1.2),(.42,.12,.1),'hair',.04)]
for s in(-1,1): hd+=[ball((s*.11,-.285,1.0),.036,'black',(1,.6,1.5)),ball((s*.19,-.245,.91),.045,'pink',(1,.4,.6)),ball((s*.27,.05,.93),.12,'hair')]
hd+=[cyl((0,.02,1.36),.2,.16,'white',.22,16,.02),ball((0,.02,1.5),.27,'white',(1,1,.68)),ball((.13,-.04,1.52),.15,'white'),ball((-.13,-.02,1.53),.16,'white')]
join('head',hd,(0,0,.78))
for s,n in((-1,'R'),(1,'L')):
    join('arm'+n,[cyl((s*.24,0,.56),.065,.28,'blue',.055,10,rot=(0,-s*.35,0)),ball((s*.29,0,.41),.075,'skin')],(s*.19,0,.68))
    join('foot'+n,[cyl((s*.1,0,.18),.06,.2,'skin',.06,10),ball((s*.1,-.04,.06),.1,'shoe',(1,1.35,.65))],(s*.1,0,.28))
save('player')
# --- お客さんのきつね ---
new()
join('body',[ball((0,0,.42),.34,'fox',(1,.9,1.2)),ball((0,-.12,.38),.25,'white',(.9,.85,1.15)),ball((-.17,-.24,.1),.11,'shoe',(1,1.3,.7)),ball((.17,-.24,.1),.11,'shoe',(1,1.3,.7)),cyl((0,0,.75),.23,.08,'teal',.2,14,.02),box((.1,-.23,.64),(.12,.05,.26),'teal',.02)],(0,0,0))
hd=[ball((0,0,1.05),.36,'fox',(1.08,.92,.88)),ball((0,-.2,.95),.2,'white',(1.25,.9,.72)),ball((0,-.38,.97),.045,'black')]
for s in(-1,1): hd+=[cyl((s*.21,.02,1.4),.13,.3,'fox',0,8,rot=(0,s*.25,0)),cyl((s*.21,-.03,1.38),.075,.2,'white',0,8,rot=(0,s*.25,0)),ball((s*.15,-.31,1.09),.038,'black',(1,.6,1.4)),ball((s*.25,-.26,.99),.05,'pink',(1,.4,.6))]
join('head',hd,(0,0,.8))
join('tail',[ball((0,.42,.4),.2,'fox',(.85,1.6,.85),rot=(.6,0,0)),ball((0,.66,.57),.13,'white',(.85,1.2,.85),rot=(.6,0,0))],(0,.25,.25))
save('fox')
# --- ねぼけキノコ ---
new()
join('body',[cyl((0,0,.26),.22,.5,'white',.17,16,.04,smooth=False),ball((-.1,-.12,.04),.1,'cap',(1,1.3,.6)),ball((.1,-.12,.04),.1,'cap',(1,1.3,.6)),box((-.085,-.205,.36),(.09,.03,.022),'black',.005,rot=(0,.15,0)),box((.085,-.205,.36),(.09,.03,.022),'black',.005,rot=(0,-.15,0)),ball((0,-.215,.26),.035,'black',(1,.5,1.2))])
hd=[ball((0,0,.55),.48,'cap',(1,1,.62)),cyl((0,0,.5),.4,.05,'white',.46,18)]
for i in range(7):
    a=i*T/7; hd.append(ball((.36*math.cos(a),.36*math.sin(a),.72 if i%2 else .66),.07,'capdot',(1,1,.6)))
hd.append(ball((0,0,.84),.09,'capdot',(1,1,.5)))
join('head',hd,(0,0,.5)); save('mushroom')
print('MODELS',len(os.listdir(OUT)))
