"""Run in Blender 5 after export_roblox.py. One Blender unit per stud."""
from pathlib import Path
import json
import math
import bpy
import bmesh
from mathutils import Matrix, Vector

out = Path(__file__).resolve().parents[2] / 'target'
specs = json.loads((out/'vidly.json').read_text())
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 8
scene.render.resolution_x, scene.render.resolution_y = 1440, 900
scene.view_settings.view_transform = 'Standard'
scene.render.image_settings.file_format = 'PNG'
scene.world = bpy.data.worlds.new('Day')
scene.world.color = (.55,.74,.93)
scene.world.use_nodes = True
scene.world.node_tree.nodes.get('Background').inputs['Color'].default_value = (.67,.81,1,1)
scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value = .65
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

def material(code, alpha=0, neon=False, outline=False):
    key=code,alpha,neon,outline
    if key in mats:
        return mats[key]
    m=bpy.data.materials.new('Cocoa outline' if outline else '#'+code)
    m.use_nodes=True
    col=tuple((v/255)**2.2 for v in bytes.fromhex(code))+(1,)
    m.diffuse_color=(*col[:3],1-alpha)
    tree=m.node_tree
    shader=tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value=col
    shader.inputs['Roughness'].default_value=.83
    shader.inputs['Alpha'].default_value=1-alpha
    if neon:
        shader.inputs['Emission Color'].default_value=col
        shader.inputs['Emission Strength'].default_value=1.25
    if outline:
        m.use_backface_culling=True
        geometry=tree.nodes.new('ShaderNodeNewGeometry')
        path=tree.nodes.new('ShaderNodeLightPath')
        combine=tree.nodes.new('ShaderNodeMath')
        combine.operation='LESS_THAN'
        mix=tree.nodes.new('ShaderNodeMixShader')
        trans=tree.nodes.new('ShaderNodeBsdfTransparent')
        tree.links.new(geometry.outputs['Backfacing'],combine.inputs[0])
        tree.links.new(path.outputs['Is Camera Ray'],combine.inputs[1])
        tree.links.new(combine.outputs[0],mix.inputs[0])
        tree.links.new(trans.outputs[0],mix.inputs[1])
        tree.links.new(shader.outputs[0],mix.inputs[2])
        tree.links.new(mix.outputs[0],tree.nodes.get('Material Output').inputs[0])
    mats[key]=m
    return m

def geometry(shape,size,mat,outline):
    key=(shape,tuple(size),mat.name,outline)
    if key in meshes:
        return meshes[key]
    bm=bmesh.new()
    if shape=='Ball':
        bmesh.ops.create_uvsphere(bm,u_segments=16,v_segments=10,radius=.5)
    elif shape=='Cylinder':
        bmesh.ops.create_cone(bm,cap_ends=True,segments=24,radius1=.5,radius2=.5,depth=1)
        bm.transform(Matrix.Rotation(math.pi/2,4,'Y'))
    else:
        bmesh.ops.create_cube(bm,size=1)
    bm.transform(Matrix.Diagonal(Vector([*size,1])))
    mesh=bpy.data.meshes.new(shape)
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(mat)
    if outline:
        mesh.materials.append(material('4A352F',outline=True))
    meshes[key]=mesh
    return mesh

def link(group,name,data,matrix):
    obj=bpy.data.objects.new(name,data)
    group.objects.link(obj)
    obj.matrix_world=matrix
    return obj

fontpath=Path('C:/Windows/Fonts/ariblk.ttf')
font=bpy.data.fonts.load(str(fontpath)) if fontpath.exists() else None
for path,name,pos,size,paint,rot,shape,solid,alpha,surface,text,fg,light,cls in specs:
    group=collection(path)
    matrix=convert @ Matrix.Translation(Vector(pos)) @ Matrix([rot[i:i+3] for i in (0,3,6)]).to_4x4()
    if alpha<1:
        outlined=path[:2] in ('02','03','04') and min(size)>.17 and max(size)<10 and not alpha and not text
        mat=material(paint,alpha,surface=='Neon')
        obj=link(group,name,geometry(shape,size,mat,outlined),matrix)
        if outlined and shape!='Ball':
            b=obj.modifiers.new('Rounded edge','BEVEL')
            b.width=min(.06,min(size)*.14)
            b.segments=2
        if outlined:
            m=obj.modifiers.new('Inverted hull','SOLIDIFY')
            m.thickness=-min(.034,min(size)*.09)
            m.offset=-1
            m.use_flip_normals=True
            m.material_offset=1
            m.use_rim=False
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
        data=bpy.data.lights.new('Warm light','POINT')
        data.energy=light[0]*460
        data.shadow_soft_size=.72
        data.color=material(light[2]).diffuse_color[:3]
        link(group,'Warm light',data,Matrix.Translation((0,0,-.43)) @ matrix)

def aim(name,data,eye,target):
    v=Vector(eye)
    mat=(Vector(target)-v).to_track_quat('-Z','Y').to_matrix().to_4x4()
    mat.translation=v
    return link(collection('Views'),name,data,mat)

sun=bpy.data.lights.new('Afternoon','SUN')
sun.energy=2.15
sun.angle=.16
sun.color=(1,.84,.69)
aim('Afternoon',sun,(-35,-33,53),(0,20,0))
for name,eye,target,lens in [('Street',(25,-34,17.2),(0,30,15.6),28),
                             ('Cafe',(-8,25,7.5),(1,48,6),26),
                             ('Studio',(15,28,24),(-6,44,21),26)]:
    camera=bpy.data.cameras.new(name)
    camera.lens=lens
    obj=aim(name,camera,eye,target)
    if name=='Street':
        scene.camera=obj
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
            space.region_3d.view_location=(0,30,15)
            space.region_3d.view_perspective='CAMERA'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out/'VidlyAgency.blend'),compress=True)
print('Objects:',len(scene.objects))
