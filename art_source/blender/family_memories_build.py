import bpy, math, random, textwrap, json
from mathutils import Vector

ROOT = 'D:/Disco duro/GODOT/TFG_CINEMA'
OUT = ROOT + '/assets/pipeline/collectibles/family_photos'
scene = bpy.data.scenes.new('Palace_Family_Memories')
bpy.context.window.scene = scene
scene.unit_settings.system = 'METRIC'
font = bpy.data.fonts.load('C:/Windows/Fonts/segoepr.ttf')
notes = [
    'Nuestra primera foto al abrir el cine. Clara no soltaba las palomitas y Elena decía que el cartel había quedado torcido.\n\nHoy he vuelto a mirar el resultado del médico. Después he buscado esta foto. Todavía recuerdo aquel día. Quería dejarlo escrito.\n\n—Mateo',
    'Elena me llamó para que saliera en la foto. Dije que terminaba una cosa y enseguida iba. Al final salí desde la puerta.\n\nPor mucho tiempo que pasara en ese despacho, pensaba en vosotras. Ojalá hubiera entendido antes que también tenía que salir de él.\n\nLo siento.\n—Mateo',
    'Aquella noche cerramos la taquilla y elegisteis vosotras la película. No recuerdo cuál era.\n\nRecuerdo que Clara se sentó entre los dos. Que Elena me cogió la mano. Y que, por una vez, dejé todo lo demás para después.\n\nSi algún día olvido esta noche, guardadme la foto.\n\n—Mateo',
]
def material(name, color, image=None, emission=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    n = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    n.inputs['Base Color'].default_value = (*color, 1)
    n.inputs['Roughness'].default_value = .92
    if image:
        tex = m.node_tree.nodes.new('ShaderNodeTexImage')
        tex.image = image
        m.node_tree.links.new(tex.outputs['Color'], n.inputs['Base Color'])
    if emission:
        n.inputs['Emission Color'].default_value = (*color, 1)
        n.inputs['Emission Strength'].default_value = 1
    return m
paper = material('Memory_Paper_Edge', (.64,.49,.30))
ink = material('Mateo_Handwriting', (.12,.085,.055), emission=True)
backpaper = material('Old_Photo_Back', (.78,.68,.48), emission=True)
# Bake handwritten lettering and crossed-out doodles in Blender; no external font
# is distributed, only the rendered texture. Separate scene keeps original work intact.
bake = bpy.data.scenes.new('Memory_Back_Bake')
bpy.context.window.scene = bake
try:
    bake.render.engine = 'BLENDER_EEVEE'
except TypeError:
    bake.render.engine = 'CYCLES'
    bake.cycles.samples = 1
bake.render.resolution_x = 1024
bake.render.resolution_y = 768
bake.render.resolution_percentage = 100
bake.render.image_settings.file_format = 'PNG'
bake.view_settings.view_transform = 'Standard'
bake.world = bpy.data.worlds.new('MemoryBakeWorld')
bake.world.color = (.8,.7,.5)
bpy.ops.mesh.primitive_plane_add(size=2)
base = bpy.context.object
base.scale = (2,1.5,1)
base.data.materials.append(backpaper)
bpy.ops.object.camera_add(location=(0,0,3))
cam = bpy.context.object
cam.data.type = 'ORTHO'
cam.data.ortho_scale = 4
bake.camera = cam
text_objects = []
for i, note in enumerate(notes):
    for obj in text_objects:
        bpy.data.objects.remove(obj, do_unlink=True)
    text_objects = []
    lines = []
    for para in note.split('\n'):
        lines.extend(textwrap.wrap(para, width=45) if para else [''])
    line_step = min(.215, 2.35 / max(len(lines),1))
    for j,line in enumerate(lines):
        data=bpy.data.curves.new('Handwritten_Line','FONT')
        data.body=line
        data.font=font
        data.size=.19
        obj=bpy.data.objects.new('MateoInk',data)
        bake.collection.objects.link(obj)
        obj.location=(-1.75,1.12-j*line_step,.012)
        obj.rotation_euler.z=math.radians(math.sin(j*2.7)*.55)
        data.materials.append(ink)
        text_objects.append(obj)
    # A small crossed-out hesitation and loose pen strokes in the bottom margin.
    for j in range(3):
        curve=bpy.data.curves.new('Pen_Scratch','CURVE')
        curve.dimensions='3D'; curve.bevel_depth=.003; curve.bevel_resolution=0
        spline=curve.splines.new('POLY'); spline.points.add(5)
        for k,pt in enumerate(spline.points):
            pt.co=(-1.65+k*.09, -1.27+math.sin(k*2+j)*.025+j*.025,.015,1)
        ob=bpy.data.objects.new('CrossedOutInk',curve)
        bake.collection.objects.link(ob); curve.materials.append(ink); text_objects.append(ob)
    bake.render.filepath=OUT+'/photo_%02d_back.png'%(i+1)
    bpy.ops.render.render(write_still=True)
bpy.context.window.scene=scene
front_names=['01_familia_frente_palace_v2.png','02_elena_hija_selfie_v2.png','03_familia_sala_1_selfie_v2.png']
assets=[]
for num, front in enumerate(front_names,1):
    frontmat=material('Photo_%02d_Front'%num,(1,1,1),bpy.data.images.load(OUT+'/'+front))
    backmat=material('Photo_%02d_Back'%num,(1,1,1),bpy.data.images.load(OUT+'/photo_%02d_back.png'%num))
    verts=[]; faces=[]; uvfaces=[]; mats=[]
    nx,nz=8,6
    for side in range(2):
        start=len(verts)
        for z in range(nz+1):
            for x in range(nx+1):
                u=x/nx; v=z/nz
                curl=.006*(u-.5)**2 + .012*max(0,(u-.78)/.22)*max(0,(v-.70)/.30)
                verts.append(((u-.5)*.42, curl+(-.0009 if side==0 else .0009),(v-.5)*.315))
        for z in range(nz):
            for x in range(nx):
                ids=[start+z*(nx+1)+x,start+z*(nx+1)+x+1,start+(z+1)*(nx+1)+x+1,start+(z+1)*(nx+1)+x]
                if side: ids.reverse()
                faces.append(ids); mats.append(side)
                uvfaces.append([((1-(vtx%(nx+1))/nx) if side else (vtx%(nx+1))/nx, (vtx-start)//(nx+1)/nz) for vtx in ids])
    # Paper thickness around perimeter.
    stride=(nx+1)*(nz+1)
    ring=list(range(nx+1))+[z*(nx+1)+nx for z in range(1,nz+1)]+[nz*(nx+1)+x for x in range(nx-1,-1,-1)]+[z*(nx+1) for z in range(nz-1,0,-1)]
    for a,b in zip(ring,ring[1:]+ring[:1]):
        faces.append([a,b,b+stride,a+stride]); mats.append(2); uvfaces.append([(0,0),(1,0),(1,1),(0,1)])
    mesh=bpy.data.meshes.new('CurledPhotoMesh_%02d'%num); mesh.from_pydata(verts,[],faces); mesh.update()
    ob=bpy.data.objects.new('FamilyPhoto_%02d'%num,mesh); scene.collection.objects.link(ob)
    for m in [frontmat,backmat,paper]:mesh.materials.append(m)
    uv=mesh.uv_layers.new(name='UVMap')
    for poly,uvs,mi in zip(mesh.polygons,uvfaces,mats):
        poly.material_index=mi
        for li,coord in zip(poly.loop_indices,uvs):uv.data[li].uv=coord
    bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.context.view_layer.objects.active=ob
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    bpy.ops.export_scene.gltf(filepath=OUT+'/family_photo_%02d.glb'%num,export_format='GLB',use_selection=True,use_active_scene=True)
    assets.append({'asset':ob.name,'triangles':sum(len(p.vertices)-2 for p in mesh.polygons),'materials':3,'dimensions_m':list(ob.dimensions)})
    ob.location.x=(num-2)*.55
# Shelf, top surface at origin, center pivot against back wall.
wood=material('MemoryShelf_WornWalnut',(.16,.095,.055))
iron=material('MemoryShelf_Brackets',(.045,.038,.033))
shelfobjs=[]
for name,loc,scale,mat in [('ShelfBoard',(0,-.13,-.025),(2.75,.26,.05),wood),('BracketLeft',(-1.05,-.1,-.11),(.035,.19,.17),iron),('BracketRight',(1.05,-.1,-.11),(.035,.19,.17),iron)]:
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc)
    ob=bpy.context.object;ob.name=name;ob.dimensions=scale;ob.data.materials.append(mat)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    bevel=ob.modifiers.new('SoftWornEdges','BEVEL');bevel.width=.006;bevel.segments=1
    bpy.ops.object.modifier_apply(modifier=bevel.name)
    shelfobjs.append(ob)
bpy.ops.object.select_all(action='DESELECT')
for ob in shelfobjs:ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT+'/memory_shelf.glb',export_format='GLB',use_selection=True,use_active_scene=True)
assets.append({'asset':'memory_shelf','triangles':sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in shelfobjs),'materials':2,'dimensions_m':[2.75,.26,.22]})
for im in bpy.data.images:
    if im.source=='FILE' and im.filepath.startswith(OUT):im.pack()
bpy.ops.wm.save_as_mainfile(filepath=ROOT+'/art_source/blender/family_memories.blend',copy=True)
print(json.dumps(assets))
