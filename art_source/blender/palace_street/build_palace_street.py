import bpy, math, json
from mathutils import Vector

# Original low-poly street kit; three 8 m-wide facades and small street props.
# Targets: <6,000 triangles per facade, <1,500 per prop; no textures/rigs/lights.
# Blender front -Y exports as Godot +Z. Every pivot sits on the floor.
ROOT = 'D:/Disco duro/GODOT/TFG_CINEMA'
scene = bpy.data.scenes.new('Palace_Street_Kit')
bpy.context.window.scene = scene
scene.unit_settings.system = 'METRIC'
palette = {}
for name, color in {
    'Sage': (.36,.44,.34), 'Ochre': (.60,.43,.26), 'Rose': (.54,.33,.29),
    'Stone': (.69,.62,.48), 'Cream': (.84,.77,.60), 'Roof': (.38,.16,.095),
    'Iron': (.055,.075,.07), 'Glass': (.10,.18,.20), 'Wood': (.22,.12,.065),
    'Wine': (.31,.055,.065), 'Leaf': (.19,.28,.12), 'LeafLight': (.30,.39,.19),
}.items():
    material = bpy.data.materials.new('Street_' + name)
    material.use_nodes = True
    shader = next(n for n in material.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    shader.inputs['Base Color'].default_value = (*color,1)
    shader.inputs['Roughness'].default_value = .83
    material.diffuse_color = (*color,1)
    palette[name] = material

vertices, faces, face_materials, used_materials = [], [], [], []
def poly(verts, polygons, material):
    offset = len(vertices)
    vertices.extend(verts)
    if material not in used_materials: used_materials.append(material)
    faces.extend(tuple(offset+i for i in face) for face in polygons)
    face_materials.extend([used_materials.index(material)]*len(polygons))

def box(at, size, material):
    x,y,z = at; w,d,h = (v*.5 for v in size)
    poly([(x-w,y-d,z-h),(x+w,y-d,z-h),(x+w,y+d,z-h),(x-w,y+d,z-h),
          (x-w,y-d,z+h),(x+w,y-d,z+h),(x+w,y+d,z+h),(x-w,y+d,z+h)],
         [(3,2,1,0),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)],material)

def cylinder(start, end, radius, material, sides=8, radius_top=None):
    a,b = Vector(start),Vector(end)
    axis = (b-a).normalized()
    u = axis.cross(Vector((0,0,1)))
    if u.length < .01: u = axis.cross(Vector((0,1,0)))
    u.normalize(); v = axis.cross(u)
    verts = []
    for center,r in [(a,radius),(b,radius if radius_top is None else radius_top)]:
        verts.extend(tuple(center+(u*math.cos(i*math.tau/sides)+v*math.sin(i*math.tau/sides))*r) for i in range(sides))
    polys = [tuple(range(sides-1,-1,-1)),tuple(range(sides,sides*2))]
    polys.extend((i,(i+1)%sides,(i+1)%sides+sides,i+sides) for i in range(sides))
    poly(verts,polys,material)

def window(x,z, shutters, balcony):
    box((x,-.055,z),(1.55,.12,2.12),'Stone')
    box((x,-.13,z),(1.27,.06,1.87),'Glass')
    box((x,-.18,z),(.055,.06,1.90),'Cream')
    box((x,-.18,z+.1),(1.3,.06,.07),'Cream')
    box((x,-.20,z-1.08),(1.82,.40,.13),'Stone')
    box((x,-.16,z+1.10),(1.86,.30,.14),'Stone')
    for side in [-1,1]:
        if shutters:
            box((x+side*1.0,-.11,z),(.38,.12,1.96),shutters)
            for k in range(5): box((x+side*1.0,-.185,z-.72+k*.35),(.30,.045,.045),'Iron')
    if balcony:
        bottom = z-1.07
        box((x,-.56,bottom),(1.92,1.05,.14),'Stone')
        box((x,-1.04,bottom+.90),(1.98,.065,.075),'Iron')
        box((x,-1.04,bottom+.15),(1.98,.055,.055),'Iron')
        for k in range(9): box((x-.9+k*.225,-1.04,bottom+.52),(.035,.045,.76),'Iron')
        for side in [-1,1]:
            box((x+side*.94,-.57,bottom+.90),(.055,.95,.075),'Iron')
            box((x+side*.94,-.57,bottom+.52),(.045,.045,.76),'Iron')

def text_mesh(text, at, width, material):
    data = bpy.data.curves.new('ShopLettering','FONT')
    data.body=text; data.align_x='CENTER'; data.align_y='CENTER'
    data.size=.38; data.extrude=.004; data.resolution_u=2
    ob=bpy.data.objects.new('ShopLettering',data); scene.collection.objects.link(ob)
    ob.location=at; ob.rotation_euler.x=math.pi/2
    data.materials.append(palette[material]); bpy.context.view_layer.update()
    if ob.dimensions.x>width: ob.scale.x=width/ob.dimensions.x
    bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.context.view_layer.objects.active=ob
    bpy.ops.object.convert(target='MESH'); bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    return bpy.context.object

def facade(style):
    plaster=['Sage','Ochre','Rose'][style]
    box((0,3,5.2),(8,6,10.4),plaster)
    box((0,-.08,.32),(8.04,.22,.64),'Stone')
    for h in [3.18,6.42,9.75,10.45]: box((0,-.12,h),(8.14,.30,.16),'Stone')
    for x in [-3.83,3.83]:
        box((x,-.10,5.28),(.25,.25,10.3),'Stone')
        for h in [1.0,2.3,3.6,4.9,6.2,7.5,8.8]: box((x,-.25,h),(.29,.12,.07),'Cream')
    # Separate entrance and deep, opaque shop-window recesses.
    box((-2.9,-.08,1.45),(1.45,.22,2.7),'Stone')
    box((-2.9,-.22,1.40),(1.18,.09,2.50),'Wood')
    for h in [.65,1.70]: box((-2.9,-.275,h),(.87,.04,.70),'Iron')
    cylinder((-2.5,-.33,1.0),(-2.5,-.33,1.37),.025,'Cream',6)
    box((.83,-.10,1.47),(5.17,.25,2.65),'Iron')
    for x in [-.83,.83,2.49]:
        box((x,-.27,1.54),(1.48,.07,2.15),'Glass')
        box((x,-.33,.55),(1.45,.07,.28),'Wood')
        box((x,-.33,2.15),(1.45,.05,.055),'Cream')
        box((x-.78,-.34,1.55),(.065,.06,2.27),'Wood')
    box((.83,-.24,3.04),(5.3,.22,.47),'Wine' if style!=1 else 'Iron')
    lettering=text_mesh(['LIBRERIA LUNA','PAN Y CAFE','ULTRAMARINOS'][style],(.83,-.365,3.04),4.8,'Cream')
    if style != 2:
        # Broad striped canvas awning, not a transparency texture.
        for i in range(12):
            x=-1.83+i*.445
            poly([(x,-.12,2.87),(x+.445,-.12,2.87),(x+.445,-1.03,2.62),(x,-1.03,2.62)],[(0,1,2,3)],'Cream' if i%2 else ('Wine' if style==0 else 'Sage'))
            box((x+.2225,-1.02,2.54),(.445,.05,.18),'Cream' if i%2 else ('Wine' if style==0 else 'Sage'))
    else:
        # A closed side shutter and a narrow ventilation strip add variety.
        box((-2.90,-.32,1.41),(1.12,.07,2.42),'Stone')
        for i in range(14): box((-2.90,-.37,.28+i*.166),(1.08,.045,.04),'Iron')
    for row,z in enumerate([4.72,7.93]):
        for column,x in enumerate([-2.58,0,2.58]):
            window(x,z,'Sage' if style!=0 else 'Wood', (column==1 or (style==1 and row==0)))
    # Gutters, pitched terracotta roofs or a parapet; intentionally uneven silhouettes.
    for x in [-3.7,3.7]: cylinder((x,-.30,.22),(x,-.30,10.50),.055,'Iron',6)
    if style!=2:
        poly([(-4.15,-.32,10.48),(4.15,-.32,10.48),(-4.15,3,11.60),(4.15,3,11.60),(-4.15,6.32,10.48),(4.15,6.32,10.48)],[(0,1,3,2),(2,3,5,4),(0,2,4),(5,3,1)],'Roof')
        for k in range(11):
            x=-4.05+k*.81
            cylinder((x,-.30,10.51),(x,3,11.63),.026,'Stone',4)
        cylinder((-4.18,-.34,10.46),(4.18,-.34,10.46),.09,'Iron',8)
        box((2.2,4.5,11.1),(.7,.65,1.6),'Stone')
        box((2.2,4.5,11.94),(.9,.85,.13),'Roof')
    else:
        box((0,3,10.50),(8.22,6.2,.25),'Stone')
        box((0,-.04,10.8),(8.10,.24,.60),plaster)
        for x in [-3.8,-1.9,0,1.9,3.8]: box((x,-.08,11.16),(.36,.40,.14),'Stone')
    return lettering

def railing():
    for x in [-1.3,1.3]:
        cylinder((x,0,0),(x,0,1.30),.065,'Iron',8)
        cylinder((x,0,1.30),(x,0,1.40),.085,'Cream',8,.035)
        box((x,0,.04),(.21,.21,.08),'Iron')
    for h in [.23,1.14]: box((0,0,h),(2.6,.07,.085),'Iron')
    for k in range(10): box((-1.16+k*2.32/9,0,.69),(.035,.045,.89),'Iron')

def lamp():
    cylinder((0,0,0),(0,0,.18),.23,'Iron',10,.19)
    cylinder((0,0,.18),(0,0,3.8),.10,'Iron',8,.055)
    for h in [.8,3.6]: cylinder((0,0,h),(0,0,h+.12),.13,'Iron',8)
    cylinder((0,0,3.80),(0,0,4.05),.21,'Iron',4,.34)
    cylinder((0,0,4.05),(0,0,4.65),.30,'Cream',4,.36)
    for x in [-.24,.24]:
        for y in [-.24,.24]: box((x,y,4.34),(.045,.045,.67),'Iron')
    cylinder((0,0,4.65),(0,0,4.94),.48,'Iron',4,.06)
    cylinder((0,0,4.94),(0,0,5.05),.07,'Iron',6,.01)

def planter():
    cylinder((0,0,.05),(0,0,.75),.49,'Stone',8,.58)
    cylinder((0,0,.75),(0,0,.87),.62,'Cream',8)
    cylinder((0,0,.86),(0,0,.90),.54,'Wood',8)
    # Low-poly, broad leafy clumps; no wind simulation, alpha or particle system.
    for i in range(7):
        angle=i*math.tau/7
        x=math.cos(angle)*.29; y=math.sin(angle)*.29
        cylinder((x,y,.89),(x*.6,y*.6,1.26+(i%3)*.12),.29,'Leaf' if i%2 else 'LeafLight',5,.06)

exports=[]
for index,name in enumerate(['street_facade_sage','street_facade_ochre','street_facade_rose','street_railing','street_lantern','street_planter']):
    vertices,faces,face_materials,used_materials=[],[],[],[]
    lettering=facade(index) if index<3 else None
    if index==3: railing()
    elif index==4: lamp()
    elif index==5: planter()
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(vertices,[],faces); mesh.update()
    for material in used_materials: mesh.materials.append(palette[material])
    for polygon,material_id in zip(mesh.polygons,face_materials): polygon.material_index=material_id
    ob=bpy.data.objects.new(name,mesh); scene.collection.objects.link(ob)
    bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True)
    if lettering is not None: lettering.select_set(True)
    bpy.context.view_layer.objects.active=ob
    if lettering is not None: bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    # Recalculate outward normals for custom roofs and multi-material solids.
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    ob.data.validate(verbose=True); ob.data.update()
    triangles=sum(len(p.vertices)-2 for p in ob.data.polygons)
    print(json.dumps({'asset':name,'triangles':triangles,'materials':len(ob.data.materials),'textures':0,'dimensions':list(ob.dimensions)}))
    bpy.ops.export_scene.gltf(filepath=ROOT+'/assets/pipeline/environment/palace_street/'+name+'.glb',export_format='GLB',use_selection=True,use_active_scene=True)
    exports.append(ob)

# A separated inspection layout is only in the .blend; exported pivots stay zero.
for i,ob in enumerate(exports): ob.location.x=(i if i<3 else i-3)*10; ob.location.y=0 if i<3 else -5
bpy.ops.object.select_all(action='DESELECT')
for ob in exports: ob.select_set(True)
bpy.context.view_layer.objects.active=exports[0]
bpy.ops.wm.save_as_mainfile(filepath=ROOT+'/art_source/blender/palace_street/palace_street_kit.blend',copy=True)
print('PALACE_STREET_KIT_EXPORTED')
