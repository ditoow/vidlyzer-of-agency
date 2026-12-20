"""Write a standalone Roblox model and a separate local playtest place."""
import json
from itertools import count
import xml.etree.ElementTree as ET

from pathlib import Path
from vidly import OUT, parts, assets

(OUT/'vidly.json').write_text(json.dumps(parts,separators=(',',':')),encoding='utf8')
ids = count()
xml = ET.Element('roblox', version='4')

def prop(obj, kind, name, value):
    node = ET.SubElement(obj.find('Properties'), kind, name=name)
    if isinstance(value, dict):
        for key,val in value.items():
            ET.SubElement(node,key).text=str(val)
    else:
        node.text = str(value).lower() if isinstance(value,bool) else str(value)
    return node

def item(parent, cls, name):
    obj = ET.SubElement(parent,'Item',{'class':cls,'referent':'RBX'+str(next(ids))})
    ET.SubElement(obj,'Properties')
    prop(obj,'string','Name',name)
    return obj

def color(obj, name, hexcode):
    prop(obj,'Color3',name,dict(zip('RGB',[c/255 for c in bytes.fromhex(hexcode)])))

def cframe(obj, name, coords, matrix):
    fields = ['X','Y','Z']+['R%d%d'%(i,j) for i in range(3) for j in range(3)]
    prop(obj,'CoordinateFrame',name,dict(zip(fields,[*coords,*matrix])))

def geometry(parent, spec):
    _,name,pos,size,paint,rotation,shape,collide,alpha,material,text,fg,light,cls = spec
    if shape=='Mesh':
        cls='MeshPart'
    p=item(parent,cls,name)
    if cls=='MeshPart':
        asset=assets['meshes'][name]
        prop(p,'Content','MeshId',dict(url=asset['mesh']))
        prop(p,'Content','TextureID',dict(url=asset['texture']))
        prop(p,'Vector3','InitialSize',dict(zip('XYZ',size)))
        if name in ('chair','bean','sofa'):
            sa=item(p,'SurfaceAppearance','SurfaceAppearance')
            prop(sa,'Content','ColorMap',dict(url=asset['texture']))
            prop(sa,'Content','RoughnessMap',dict(url=assets['materials']['VidlyClay']['RoughnessMap']))
    if material=='Plaster':
        prop(p,'string','MaterialVariant','VidlyClay')
    if material=='Metal':
        prop(p,'float','Reflectance',.57)
    if name.startswith('Step') or name in ('Enamel','espresso','lamp'):
        prop(p,'float','Reflectance',.08 if name=='lamp' else .06)
    prop(p,'bool','CanQuery',collide)
    for key,value in [('Anchored',True),('CanCollide',collide),('CanTouch',cls=='Seat'),
                      ('CastShadow',alpha==0 and material!='Neon')]:
        prop(p,'bool',key,value)
    prop(p,'Vector3','size',dict(zip('XYZ',size)))
    cframe(p,'CFrame',pos,rotation)
    prop(p,'Color3uint8','Color3uint8',int('FF'+paint,16))
    prop(p,'float','Transparency',alpha)
    if material=='Glass':
        prop(p,'float','Reflectance',.28)
    prop(p,'token','Material',{'SmoothPlastic':272,'Wood':512,'Neon':288,'Fabric':1312,'Metal':1088,'Plaster':2310,'Glass':1568}[material])
    for face in ['TopSurface','BottomSurface']:
        prop(p,'token',face,0)
    if cls=='Part':
        prop(p,'token','shape',2 if shape=='Cylinder' else 1)
    if shape=='Ball':
        prop(item(p,'SpecialMesh','Mesh'),'token','MeshType',3)
    if text:
        gui=item(p,'SurfaceGui','SurfaceGui')
        prop(gui,'token','Face',2)
        prop(gui,'token','SizingMode',1)
        prop(gui,'float','PixelsPerStud',48)
        prop(gui,'float','LightInfluence',.12)
        label=item(gui,'TextLabel','TextLabel')
        for key,x,y in [('Size',.96,.94),('Position',.02,.03)]:
            prop(label,'UDim2',key,dict(XS=x,XO=0,YS=y,YO=0))
        prop(label,'float','BackgroundTransparency',1)
        prop(label,'bool','TextScaled',True)
        prop(label,'string','Text',text)
        font=prop(label,'Font','FontFace',{})
        ET.SubElement(ET.SubElement(font,'Family'),'url').text='rbxasset://fonts/families/GothamSSm.json'
        ET.SubElement(font,'Weight').text='900'
        ET.SubElement(font,'Style').text='Normal'
        color(label,'TextColor3',fg)
    if light:
        is_spot = name in ('Spot lens', 'Diffuser')
        kind = 'SpotLight' if is_spot else 'PointLight'
        lamp = item(p, kind, kind)
        hero_zones = ('02 Cafe/Retro espresso', '02 Cafe/WFC for 10', '04 Studio/Team for 10', '04 Studio/Pitch room')
        is_hero = name in ('Spot lens', 'lamp', 'Glow', 'Shelter lamp') or (name == 'Diffuser' and spec[0] in hero_zones)
        if is_spot:
            prop(lamp, 'token', 'Face', 3)
            prop(lamp, 'float', 'Angle', 82 if name == 'Spot lens' else (118 if is_hero else 112))
        prop(lamp, 'bool', 'Shadows', is_hero)
        prop(lamp, 'float', 'Brightness', light[0] if (is_hero or name != 'Diffuser') else 2.2)
        prop(lamp, 'float', 'Range', light[1] if (is_hero or name != 'Diffuser') else 22)
        color(lamp, 'Color', light[2])
        if name == 'Diffuser':
            bounce = item(p, 'PointLight', 'SoftBounce')
            prop(bounce, 'bool', 'Shadows', False)
            prop(bounce, 'float', 'Brightness', .35)
            prop(bounce, 'float', 'Range', 9)
            color(bounce, 'Color', 'FFC686')
        if name == 'lamp':
            pool = item(p, 'SpotLight', 'TablePoolLight')
            prop(pool, 'token', 'Face', 3)
            prop(pool, 'float', 'Angle', 128)
            prop(pool, 'bool', 'Shadows', True)
            prop(pool, 'float', 'Brightness', 2.6)
            prop(pool, 'float', 'Range', 14)
            color(pool, 'Color', 'FFB86A')

model=item(xml,'Model','VidlyAgency')
groups={'':model}
for spec in parts:
    path=''
    for name in spec[0].split('/'):
        key=path+'/'+name
        if key not in groups:
            groups[key]=item(groups[path],'Model',name)
        path=key
    geometry(groups[path],spec)
ET.ElementTree(xml).write(OUT/'VidlyAgency.rbxmx',encoding='utf-8')

xml.remove(model)
world=item(xml,'Workspace','Workspace')
world.append(model)
geometry(world,('', 'SpawnLocation',[0,.5,0],[12,1,12],'FFFFFF',
         [1,0,0,0,1,0,0,0,1],'Block',True,1,'SmoothPlastic','','',[],'SpawnLocation'))
camera=item(world,'Camera','Camera')
prop(camera,'float','FieldOfView',48)
cframe(camera,'CFrame',[30,23,52],[.9314574,-.00847049,.36375195,0,.9997291,.02328013,-.36385056,-.02168445,.931205])
prop(world,'Ref','CurrentCamera',camera.get('referent'))
lighting=item(xml,'Lighting','Lighting')
prop(lighting,'string','TimeOfDay','17:16:48')
prop(lighting,'float','GeographicLatitude',18)
prop(lighting,'float','Brightness',2.65)
prop(lighting,'float','ExposureCompensation',.02)
prop(lighting,'bool','GlobalShadows',True)
color(lighting,'Ambient','5E4A44')
color(lighting,'OutdoorAmbient','8A6A5E')
color(lighting,'ColorShift_Top','FFBA78')
color(lighting,'ColorShift_Bottom','88625C')
prop(lighting,'float','EnvironmentDiffuseScale',.78)
prop(lighting,'float','EnvironmentSpecularScale',.85)
prop(lighting,'token','LightingStyle',0)
prop(lighting,'bool','PrioritizeLightingQuality',True)
prop(lighting,'float','ShadowSoftness',.34)
sky=item(lighting,'Sky','VidlyHyperSunsetSky')
for face,aid in [('SkyboxBk','653719502'),('SkyboxDn','653718790'),('SkyboxFt','653719067'),
                 ('SkyboxLf','653719190'),('SkyboxRt','653718931'),('SkyboxUp','653719321')]:
    prop(sky,'Content',face,dict(url='rbxassetid://'+aid))
prop(sky,'float','SunAngularSize',18)
prop(sky,'bool','CelestialBodiesShown',True)
air=item(lighting,'Atmosphere','VidlyAtmosphere')
prop(air,'float','Density',.31)
prop(air,'float','Offset',.16)
color(air,'Color','FFC290')
color(air,'Decay','D8866C')
prop(air,'float','Glare',.62)
prop(air,'float','Haze',2.0)
bloom=item(lighting,'BloomEffect','VidlyBloom')
prop(bloom,'bool','Enabled',True)
prop(bloom,'float','Intensity',.34)
prop(bloom,'float','Size',34)
prop(bloom,'float','Threshold',1.28)
cc=item(lighting,'ColorCorrectionEffect','VidlyColorCorrection')
prop(cc,'bool','Enabled',True)
color(cc,'TintColor','FFF0DE')
prop(cc,'float','Brightness',.01)
prop(cc,'float','Contrast',.09)
prop(cc,'float','Saturation',.06)
rays=item(lighting,'SunRaysEffect','VidlySunRays')
prop(rays,'bool','Enabled',True)
prop(rays,'float','Intensity',.20)
prop(rays,'float','Spread',.90)
dof=item(lighting,'DepthOfFieldEffect','VidlyDepthOfField')
prop(dof,'bool','Enabled',True)
prop(dof,'float','FocusDistance',48)
prop(dof,'float','InFocusRadius',72)
prop(dof,'float','NearIntensity',0)
prop(dof,'float','FarIntensity',.16)
materials=item(xml,'MaterialService','MaterialService')
for name,spec in assets['materials'].items():
    variant=item(materials,'MaterialVariant',name)
    prop(variant,'token','BaseMaterial',spec['id'])
    for key in ('ColorMap','NormalMap','RoughnessMap','MetalnessMap'):
        if spec[key]:
            prop(variant,'Content',key,dict(url=spec[key]))

shared=item(item(xml,'ReplicatedStorage','ReplicatedStorage'),'Folder','Shared')
starter=item(item(xml,'StarterPlayer','StarterPlayer'),'StarterPlayerScripts','StarterPlayerScripts')
client=item(starter,'Folder','Client')
for folder,cls,name,path in [(shared,'ModuleScript','VidlyMoods','shared/VidlyMoods.luau'),
                             (client,'LocalScript','VidlySky','client/VidlySky.client.luau'),
                             (client,'LocalScript','VidlyBarista','client/VidlyBarista.client.luau')]:
    source=(Path(__file__).resolve().parents[1]/path).read_text(encoding='utf8')
    prop(item(folder,cls,name),'ProtectedString','Source',source)
ET.ElementTree(xml).write(OUT/'VidlyAgency.rbxlx',encoding='utf-8')
# Let Rojo validate the serialized model independently of the team's live project.
(OUT/'check.project.json').write_text(json.dumps({'name':'Check','tree':{
    '$className':'DataModel','Workspace':{'$className':'Workspace',
    'VidlyAgency':{'$path':'VidlyAgency.rbxmx'}}}}))
