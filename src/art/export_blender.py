"""Run in Blender 5 after export_roblox.py. One Blender unit per stud."""
from pathlib import Path
import json
import sys
import math
import bpy
import bmesh
from mathutils import Matrix, Vector

out = Path(__file__).resolve().parents[2] / 'target'
specs = json.loads((out/'vidly.json').read_text())
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 12
scene.render.resolution_x, scene.render.resolution_y = 1440, 900
scene.view_settings.view_transform = 'AgX'
scene.view_settings.look = 'AgX - Medium High Contrast'
scene.render.image_settings.file_format = 'PNG'
scene.world = bpy.data.worlds.new('Day')
scene.world.color = (.55,.74,.93)
scene.world.node_tree.nodes.get('Background').inputs['Color'].default_value = (.67,.81,1,1)
scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value = .84
convert = Matrix.Rotation(math.pi/2, 4, 'X')
groups = {'':scene.collection}
mats = {}
meshes = {}

def collection(path):
    if path not in groups:
        parent,_,name = path.rpartition('/')
        group = bpy.data.collections.new(name)
        collection(parent).children.link(group)
        groups[path] = group
    return groups[path]

def material(code, alpha=0, surface='SmoothPlastic'):
    key = code, alpha, surface
    if key in mats:
        return mats[key]
    m = bpy.data.materials.new(f'{surface} #{code}')
    col = tuple((v/255)**2.2 for v in bytes.fromhex(code)) + (1,)
    m.diffuse_color = (*col[:3], 1-alpha)
    shader = m.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = col
    roughness = {'Fabric': .88, 'Wood': .76, 'Plaster': .84, 'Floor': .81,
                 'Metal': .26, 'Mirror': .07, 'Foliage': .68}.get(surface, .32)
    shader.inputs['Roughness'].default_value = roughness
    shader.inputs['Metallic'].default_value = {'Metal': .74, 'Mirror': .98}.get(surface, 0)
    shader.inputs['Alpha'].default_value = 1-alpha
    if surface == 'Neon':
        shader.inputs['Emission Color'].default_value = col
        shader.inputs['Emission Strength'].default_value = 1.8
    mats[key] = m
    return m

def geometry(shape, size, mat):
    key = shape, tuple(size), mat.name
    if key in meshes:
        return meshes[key]
    bm = bmesh.new()
    if shape == 'Ball':
        bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=20, radius=.5)
    elif shape in ('Cylinder', 'Post'):
        bmesh.ops.create_cone(bm, cap_ends=True, segments=40, radius1=.5, radius2=.5, depth=1)
        bm.transform(Matrix.Rotation(math.pi/2, 4, 'Y' if shape == 'Cylinder' else 'X'))
    else:
        bmesh.ops.create_cube(bm, size=1)
    for face in bm.faces:
        face.smooth = shape == 'Ball' or (shape != 'Block' and len(face.verts) == 4)
    bm.transform(Matrix.Diagonal(Vector([*size, 1])))
    mesh = bpy.data.meshes.new(shape)
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(mat)
    meshes[key] = mesh
    return mesh

def link(group, name, data, matrix):
    obj = bpy.data.objects.new(name, data)
    group.objects.link(obj)
    obj.matrix_world = matrix
    return obj

def piece(group, name, matrix, shape, size, mat, radius=None):
    obj = link(group, name, geometry(shape, size, mat), matrix)
    if shape != 'Ball' and min(size) > .035:
        bevel = obj.modifiers.new('Soft edge', 'BEVEL')
        bevel.width = min(.065, min(size)*.13) if radius is None else min(size)*radius
        bevel.segments = 5 if radius else 3
        bevel.harden_normals = True
    return obj

def proxy(group, key, matrix, size, paint):
    # Local coordinates are fractions of the asset bounds, measured up from its base.
    root = link(group, key, None, matrix)
    root.empty_display_size = .15
    def add(shape, color, center, extent, finish='SmoothPlastic', radius=.22):
        delta = Vector((center[0], center[1]-.5, center[2]))
        local = Matrix.Translation(Vector(size)*delta)
        dims = tuple(Vector(size)*Vector(extent))
        obj = piece(group, key+' '+shape, local, shape, dims, material(color, 0, finish), radius)
        obj.parent = root

    white, red, blue, gold = 'FFF4DC', 'F54B30', '2352C9', 'FFB51C'
    oak, dark, steel = 'D99551', '392C39', 'BCC9D3'
    if key in ('chair', 'bench'):
        bench = key == 'bench'
        color = oak if bench else paint
        for x in (-.36, .36):
            for z in (-.32, .32):
                add('Post', dark if bench else oak, (x,.21,z), (.06 if bench else .1,.42,.1), 'Wood')
            add('Post', color, (x,.63,.37), (.05 if bench else .09,.46,.09))
        add('Block', color, (0,.44,0), (1,.14,1), radius=.44)
        add('Block', color, (0,.84,.38), (1,.32,.21), radius=.43)
    elif key == 'sofa':
        add('Block', 'CE392B', (0,.17,0), (.98,.34,.95), 'Fabric', .47)
        for i in range(-2,3):
            add('Block', red, (i*.19,.31,-.09), (.24,.37,.82), 'Fabric', .46)
            add('Block', red, (i*.19,.62,.28), (.24,.76,.44), 'Fabric', .47)
    elif key == 'bean':
        add('Ball', paint, (0,.31,0), (1,.62,1), 'Fabric')
        add('Ball', paint, (0,.58,.21), (.91,.84,.58), 'Fabric')
    elif key in ('tree', 'plant'):
        if key == 'tree':
            add('Post', '915338', (0,.31,0), (.12,.62,.12), 'Wood')
            add('Ball', '3B9156', (0,.63,0), (1,.52,1), 'Foliage')
            add('Ball', '75B849', (-.08,.81,0), (.68,.38,.76), 'Foliage')
            add('Ball', '9AC953', (.27,.68,-.17), (.46,.39,.5), 'Foliage')
        else:
            add('Post', 'EB7149', (0,.18,0), (.56,.36,.68), radius=.14)
            add('Post', oak, (0,.35,0), (.61,.08,.73))
            for i in range(7):
                a = i*math.tau/7
                add('Ball', ('287953','70B84F','A2CC58')[i%3],
                    (.29*math.cos(a),.55,.29*math.sin(a)), (.39,.48,.42), 'Foliage')
            add('Ball', '369769', (0,.68,0), (.45,.64,.49), 'Foliage')
    elif key == 'espresso':
        add('Block', red, (0,.5,.2), (1,1,.6))
        add('Block', red, (0,.78,0), (1,.44,1))
        add('Block', steel, (0,.09,0), (1,.18,1), 'Metal')
        for x in (-.28,0,.28):
            add('Post', steel, (x,.51,-.28), (.17,.18,.26), 'Metal')
            add('Ball', white, (x,.76,-.49), (.12,.14,.02))
    elif key == 'mug':
        add('Post', white, (-.09,.5,0), (.82,1,1), radius=.12)
        add('Post', '583123', (-.09,.996,0), (.66,.008,.81))
        add('Ball', white, (.33,.55,0), (.34,.56,.24))
    elif key in ('lamp', 'streetlamp'):
        tall = key == 'streetlamp'
        color = dark if tall else gold
        add('Post', color, (0,.06,0), (.57,.12,.57))
        add('Post', color, (0,.45,0), (.14,.8,.14))
        add('Ball', 'FFE4A0', (0,.88 if tall else .68,0), (.81,.21,.81), 'Neon')
        add('Block' if tall else 'Ball', color, (0,.96 if tall else .82,0),
            (1,.08 if tall else .36,1))
    elif key == 'train':
        add('Block', white, (0,.5,0), (.98,1,1), radius=.18)
        add('Block', blue, (0,.3,0), (1,.1,.98))
        for i in range(-2,3):
            add('Block', dark, (0,.62,i*.175), (1,.34,.15))
    elif key == 'bunny':
        add('Ball', white, (0,.25,0), (.82,.5,.94), 'Fabric')
        add('Ball', white, (0,.54,0), (1,.48,1), 'Fabric')
        for x in (-.21,.21):
            add('Ball', white, (x,.81,0), (.27,.38,.26), 'Fabric')
            add('Ball', 'FF97AD', (x,.84,-.08), (.14,.25,.12))
            add('Ball', dark, (x,.54,-.45), (.1,.07,.1))
    else:
        raise ValueError(f'Unknown asset {key}')

fontpath=Path('C:/Windows/Fonts/ariblk.ttf')
font=bpy.data.fonts.load(str(fontpath)) if fontpath.exists() else None
for path,name,pos,size,paint,rot,shape,solid,alpha,surface,text,fg,light,cls in specs:
    group=collection(path)
    matrix=convert @ Matrix.Translation(Vector(pos)) @ Matrix([rot[i:i+3] for i in (0,3,6)]).to_4x4()
    if shape == 'Mesh':
        accent = 'F54B30'
        if name == 'bean':
            accent = '2352C9' if pos[0] < -4 else 'FFB51C' if pos[0] > 0 else '8338EC'
        proxy(group, name, matrix, size, accent)
    elif alpha < 1:
        finish = {'Air duct': 'Metal', 'Convex mirror': 'Mirror', 'Cafe 64x44': 'Floor',
                  'Rug': 'Fabric', 'Plaza': 'Floor'}.get(name, surface)
        piece(group, name, matrix, shape, size, material(paint, alpha, finish))
    if text:
        data=bpy.data.curves.new(text,'FONT')
        data.body=text
        if font:
            data.font=font
        data.align_x='CENTER'
        data.align_y='CENTER'
        data.size=min(size[1]*1.05,size[0]*1.28/len(text))
        data.extrude=.008
        data.materials.append(material(fg))
        link(group,text,data,matrix @ Matrix.Translation((0,0,size[2]/2+.015)))
    if light:
        spot = name == 'Spot lens'
        data = bpy.data.lights.new(name, 'SPOT' if spot else 'POINT')
        data.energy = light[0] * (650 if spot else 510)
        data.shadow_soft_size = .27 if spot else .6
        data.color = material(light[2]).diffuse_color[:3]
        data.use_custom_distance = True
        data.cutoff_distance = light[1]
        if spot:
            data.spot_size = math.radians(83)
            data.spot_blend = .62
        # Blender lights face down -Z. Cylindrical lenses have a rotated local frame.
        link(group, name, data, Matrix.Translation(matrix.translation + Vector((0,0,-.42))))

def aim(name,data,eye,target):
    v=Vector(eye)
    mat=(Vector(target)-v).to_track_quat('-Z','Y').to_matrix().to_4x4()
    mat.translation=v
    return link(collection('Views'),name,data,mat)

sun = bpy.data.lights.new('Golden hour 16:15', 'SUN')
sun.energy = 3.4
sun.angle = .105
sun.color = (1,.73,.48)
aim(sun.name, sun, (41,-18,38), (0,51,0))
cameras = {}
for name,eye,target,lens in [('Street',(27,-53,23),(0,44,19),30),
                             ('Cafe',(17,31,10),(-7,51,5.3),23),
                             ('Studio',(-13,44,30.5),(-11,61,23),15),
                             ('Lounge',(10,12,29.5),(10,40,25.4),22)]:
    camera = bpy.data.cameras.new(name)
    camera.lens = lens
    if name == 'Lounge':
        camera.clip_start = 19.05  # Cut through the front glazing.
    cameras[name] = obj = aim(name, camera, eye, target)
    obj.rename(name, mode='ALWAYS')
    if name == 'Street':
        scene.camera = obj
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            space=area.spaces.active
            space.overlay.show_overlays=False
            space.shading.color_type='MATERIAL'
            space.shading.show_backface_culling=True
            space.shading.show_shadows=True
            space.shading.show_cavity=True
            space.region_3d.view_distance=65
            space.region_3d.view_location=(0,51,19)
            space.region_3d.view_perspective='CAMERA'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out/'VidlyAgency.blend'),compress=True)
print('Objects:',len(scene.objects))

if '--preview' in sys.argv:
    scene.render.resolution_percentage = 70
    scene.cycles.use_denoising = True
    for name, camera in cameras.items():
        scene.camera = camera
        scene.render.filepath = str(out / (name+'.png'))
        bpy.ops.render.render(write_still=True)
