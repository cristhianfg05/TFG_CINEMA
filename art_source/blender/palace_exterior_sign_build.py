import bpy, math, json

# One unique facade sign, about 6.4 x 0.3 x 2.3 m; target < 6000 triangles.
# Isolated scene preserves the already approved family-photo source scene.
ROOT='D:/Disco duro/GODOT/TFG_CINEMA'
scene=bpy.data.scenes.new('Palace_Exterior_Sign')
bpy.context.window.scene=scene
scene.unit_settings.system='METRIC'
def mat(name,color,metal=.0):
    m=bpy.data.materials.new(name);m.use_nodes=True
    n=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
    n.inputs['Base Color'].default_value=(*color,1)
    n.inputs['Metallic'].default_value=metal;n.inputs['Roughness'].default_value=.7
    return m
red=mat('Palace_Burgundy',(.28,.045,.058))
gold=mat('Palace_Gold',(.83,.43,.075),.18)
dark=mat('Palace_Charcoal',(.025,.023,.024))
cream=mat('Palace_Letters',(.92,.79,.51))
def plate(name,points,front,depth,material):
    n=len(points)
    verts=[(x,front,z) for x,z in points]+[(x,front+depth,z) for x,z in points]
    faces=[tuple(range(n)),tuple(range(n*2-1,n-1,-1))]
    for i in range(n):faces.append((i,i+n,(i+1)%n+n,(i+1)%n))
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update()
    ob=bpy.data.objects.new(name,mesh);scene.collection.objects.link(ob);mesh.materials.append(material)
    return ob
points=[(-3.4,-.75),(3.4,-.75),(3.4,.05),(3.06,.05),(3.06,.25),(2.72,.25),(2.72,.43),(2.35,.43)]
for i in range(1,25):
    a=math.pi*i/24
    points.append((2.35*math.cos(a),.43+.65*math.sin(a)))
points.extend([(-2.72,.43),(-2.72,.25),(-3.06,.25),(-3.06,.05),(-3.4,.05)])
plate('Sign_Burgundy_Back',points,0,.22,red)
plate('Sign_Gold_Border',[(x*.96,z*.91) for x,z in points],-.035,.045,gold)
plate('Sign_Dark_Inset',[(x*.924,z*.78) for x,z in points],-.055,.035,dark)
rays=[ [(-.23,.60),(.23,.60),(.30,1.70),(-.30,1.70)],
       [(-.58,.60),(-.27,.60),(-.40,1.49),(-.98,1.31)],
       [(.27,.60),(.58,.60),(.98,1.31),(.40,1.49)] ]
for i,poly in enumerate(rays):
    plate('FanRed_%d'%i,poly,-.10,.075,red)
    cx=sum(x for x,z in poly)/4;cz=sum(z for x,z in poly)/4
    plate('FanGold_%d'%i,[(cx+(x-cx)*.78,cz+(z-cz)*.84) for x,z in poly],-.135,.045,gold)
font=bpy.data.fonts.load('C:/Windows/Fonts/ariblk.ttf')
data=bpy.data.curves.new('PALACE_Raised_Letters','FONT')
data.body='PALACE';data.font=font;data.align_x='CENTER';data.align_y='CENTER'
data.size=1.1;data.extrude=.025;data.bevel_depth=.003;data.bevel_resolution=0;data.resolution_u=2
text=bpy.data.objects.new('PALACE_Raised_Letters',data);scene.collection.objects.link(text)
text.rotation_euler.x=math.pi/2
text.location=(0,-.10,-.13);data.materials.append(cream)
bpy.context.view_layer.update()
bpy.ops.object.select_all(action='DESELECT');text.select_set(True);bpy.context.view_layer.objects.active=text
bpy.ops.object.convert(target='MESH')
text=bpy.context.object
bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
xs=[v.co.x for v in text.data.vertices];zs=[v.co.z for v in text.data.vertices]
cx=(min(xs)+max(xs))/2;cz=(min(zs)+max(zs))/2
width=max(xs)-min(xs);height=max(zs)-min(zs)
for vertex in text.data.vertices:
    vertex.co.x=(vertex.co.x-cx)*5.25/width
    vertex.co.z=(vertex.co.z-cz)*.77/height
# Deliberate broad wear marks; no external textures or microdetail.
for i,(x,z,w) in enumerate([(-3.12,-.60,.14),(2.96,.09,.13),(-2.7,-.64,.11),(1.96,.58,.10)]):
    plate('WornGoldEdge_%d'%i,[(x,z),(x+w,z+.013),(x+w*.75,z+.035),(x+.02,z+.025)],-.074,.004,cream)
for ob in scene.objects:
    ob.select_set(True)
    ob.scale*=6.4/6.8
    ob.location*=6.4/6.8
    bpy.context.view_layer.objects.active=ob
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
triangles=sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in scene.objects if o.type=='MESH')
print(json.dumps({'triangles':triangles,'materials':4,'textures':0,'width_m':6.4,'front':'-Y Blender / +Z Godot','pivot':'centre of sign backing'}))
bpy.ops.export_scene.gltf(filepath=ROOT+'/assets/pipeline/props/palace_exterior_sign.glb',export_format='GLB',use_selection=True,use_active_scene=True)
bpy.ops.wm.save_as_mainfile(filepath=ROOT+'/art_source/blender/palace_exterior_sign.blend',copy=True)
