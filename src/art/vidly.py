"""Generate the editable Vidlyzer scene. Coordinates in studs, +Z faces the street."""
from math import cos, sin, radians, sqrt, pi, atan2, degrees, dist
from pathlib import Path
import json
import random

OUT = Path(__file__).resolve().parents[2] / 'target'
OUT.mkdir(exist_ok=True)
rng = random.Random(48)
parts = []
ink, dark, cream, white = '654439', '30273C', 'FFEBCB', 'FFF9EC'
oak, wood, teak, clay = 'E7AB69', 'BB7042', '935336', 'DD693F'
red, blue, yellow, mint = 'F54B30', '2352C9', 'FFBB14', '9AD9C4'
violet, lime, pink, glow = '8338EC', 'C4F135', 'F62685', 'FFE4A0'
leaves = ['267557','469865','78B857','ABCC64']
origin = (0, 1.14, -51)
area = ''
offset = (0,0,0)
assets = json.loads(Path(__file__).with_name('assets.json').read_text())
variants = assets['materials']

def group(name):
    global area
    area = name

def rot(yaw=0, pitch=0, roll=0):
    a,b,c = map(radians,(yaw,pitch,roll))
    u,v,w = cos(a),cos(b),cos(c)
    i,j,k = sin(a),sin(b),sin(c)
    return [u*w+i*j*k,-u*k+i*j*w,i*v, v*k,v*w,-j, -i*w+u*j*k,i*k+u*j*w,u*v]

def box(name, x,y,z, w,h,d, color, *, angle=(), shape='Block', solid=False,
        alpha=0, mat='SmoothPlastic', label='', fg=white, light=(), cls='Part'):
    assert min(w,h,d) >= .001 and len(color)==6, (name,w,h,d,color)
    x,y,z = [a+b for a,b in zip((x,y,z),offset)]
    if mat=='SmoothPlastic' and shape=='Block' and color in (oak,wood,teak):
        mat='Wood'
    parts.append([area,name,[round(t+s,4) for t,s in zip((x,y,z),origin)],
                  [round(n,4) for n in (w,h,d)],color,[round(n,7) for n in rot(*angle)],
                  shape,solid,alpha,mat,label,fg,light,cls])

def post(name,x,y,z,h,dia,c,**opts):
    box(name,x,y,z,h,dia,dia,c,shape='Cylinder',angle=(0,0,90),**opts)

def ball(name,x,y,z,w,h,d,c,**opts):
    box(name,x,y,z,w,h,d,c,shape='Ball',**opts)

def rod(name,a,b,r,c,flat=False,**opts):
    x,y,z = [v-u for u,v in zip(a,b)]
    box(name,*[(u+v)/2 for u,v in zip(a,b)],dist(a,b),r,r,c,
        angle=(degrees(atan2(-z,x)),0,degrees(atan2(y,sqrt(x*x+z*z)))),
        shape='Block' if flat else 'Cylinder',**opts)

def sign(text,x,y,z,w,h,fg=white,bg=ink,yaw=0,depth=.08,**opts):
    box('Sign '+text,x,y,z,w,h,depth,bg or white,angle=(yaw,),label=text,fg=fg,
        alpha=0 if bg else 1,**opts)

def glass(x,y,z,w,h,d,solid=True,alpha=.8):
    box('Glazing',x,y,z,w,h,d,'9AD4DB',solid=solid,alpha=alpha)


def mesh(key,x,y,z,w,h,d,yaw=0):
    # The asset library faces local -Z. Placement uses floor height.
    box(key,x,y+h/2,z,w,h,d,white,shape='Mesh',angle=(yaw,))

def pot(x,y,z,s=1,c=clay):
    mesh('plant',x,y,z,3.6*s,4.4*s,2.85*s)

_cup_idx = 0
def cup(x,y,z,c):
    global _cup_idx
    _cup_idx += 1
    if _cup_idx % 2 == 1:
        # Realistic Dirty Latte in 133ml clear faceted Gibraltar glass
        post('GlassBody',x,y+.34,z,.66,.56,'ECF5FA',alpha=.76,mat='Glass')
        post('GlassBase',x,y+.055,z,.11,.46,'E0ECF4',alpha=.58,mat='Glass')
        post('MilkBottom',x,y+.21,z,.20,.45,'F2E8D8')
        post('MilkWarm',x,y+.33,z,.06,.47,'D6BA98')
        post('CaramelSwirl',x,y+.39,z,.08,.485,'9C663A')
        post('EspressoRich',x,y+.48,z,.12,.50,'4E2410')
        post('CremaSurface',x,y+.555,z,.035,.506,'C28A50')
        post('CremaHighlight',x,y+.570,z,.012,.36,'E2C29A')
    else:
        # Realistic Mont Blanc (deep cold brew + cream foam + orange zest & nutmeg) in clear rocks glass
        post('GlassWall',x,y+.33,z,.64,.585,'ECF5FA',alpha=.76,mat='Glass')
        post('GlassBase',x,y+.045,z,.09,.57,'E0ECF4',alpha=.56,mat='Glass')
        post('ColdBrew',x,y+.255,z,.34,.532,'220D06')
        post('CreamBleed',x,y+.43,z,.025,.534,'AC8668')
        post('CreamFoam',x,y+.515,z,.155,.538,'FAF5EE')
        for i,(ox,oz,w,d,ang) in enumerate([(0,0,.09,.05,12),(.055,.03,.075,.04,63),(-.055,.025,.08,.038,-40),(.02,-.055,.075,.04,45),(-.045,-.045,.07,.035,115)]):
            box('OrangeZest',x+ox,y+.598,z+oz,w,.03,d,'FF8A10' if i%2 else 'EE680A',angle=(ang,))
        for i in range(10):
            a=i*.63+.15
            r=.11 if i%2==0 else .17
            ball('NutmegDust',x+cos(a)*r,y+.594,z+sin(a)*r,.024,.012,.024,'603418' if i%2==0 else '8A4C26')

def chair(x,y,z,yaw,c,office=False):
    box('Seat',x,y+1.52,z,2,.36,1.89,c,angle=(yaw,),solid=True,cls='Seat',alpha=1)
    if not office:
        mesh('chair',x,y,z,2.1,3.5,2.35,yaw)
        return
    # QUIGON PC ergonomic office chair (preserves existing chair color c on seat cushion & foam headrest)
    a=radians(yaw)
    ca,sa=cos(a),sin(a)
    charcoal,wheel_c,piston_c='222428','181A1E','2E3138'
    frame_g,mesh_g,lumbar_d,silver,arm_p='C8CCD2','D9DDE3','2A2D33','D8DCE2','27292F'
    def pt(lx,ly,lz):
        return (x+lx*ca+lz*sa, y+ly, z-lx*sa+lz*ca)
    def lbox(name,lx,ly,lz,w,h,d,col,pitch=0,roll=0,**opts):
        wx,wy,wz=pt(lx,ly,lz)
        box(name,wx,wy,wz,w,h,d,col,angle=(yaw,pitch,roll),**opts)
    def lball(name,lx,ly,lz,w,h,d,col,pitch=0,**opts):
        wx,wy,wz=pt(lx,ly,lz)
        box(name,wx,wy,wz,w,h,d,col,angle=(yaw,pitch),shape='Ball',**opts)
    def lrod(name,p0,p1,r,col,flat=False,**opts):
        rod(name,pt(*p0),pt(*p1),r,col,flat=flat,**opts)
    # 1. 5-star caster wheelbase & dual wheels
    post('BaseHub',*pt(0,.36,0),.30,.34,charcoal)
    for k in range(5):
        ang=radians(k*72+180)
        dx,dz=sin(ang),cos(ang)
        lrod('StarLeg',(dx*.12,.36,dz*.12),(dx*1.00,.22,dz*1.00),.11,charcoal,True)
        post('CasterSocket',*pt(dx*1.00,.19,dz*1.00),.13,.15,charcoal)
        lball('CasterWheel',dx*1.00,.105,dz*1.00,.18,.21,.21,wheel_c)
    # 2. Pneumatic gas lift, tilt mechanism & right adjustment lever
    post('GasSleeve',*pt(0,.72,0),.58,.22,wheel_c)
    post('GasPiston',*pt(0,1.04,0),.36,.15,piston_c,mat='Metal')
    lbox('TiltMech',0,1.27,.06,.68,.22,.84,charcoal)
    post('TensionKnob',*pt(0,1.12,-.22),.22,.20,wheel_c)
    lrod('LeverRod',(.28,1.24,.08),(.76,1.14,.18),.045,wheel_c)
    lbox('LeverPaddle',.84,1.13,.20,.24,.045,.13,wheel_c)
    # 3. Dark under-seat pan & contoured upholstered seat cushion (color c)
    lbox('SeatPan',0,1.40,.02,1.78,.12,1.68,charcoal)
    lbox('SeatCushion',0,1.54,-.02,1.70,.23,1.58,c,mat='Fabric')
    lrod('SeatFrontRoll',(-.83,1.52,-.80),(.83,1.52,-.80),.23,c,mat='Fabric')
    lrod('SeatBackRoll',(-.83,1.54,.76),(.83,1.54,.76),.22,c,mat='Fabric')
    lrod('SeatBolsterL',(-.84,1.55,-.78),(-.84,1.55,.74),.23,c,mat='Fabric')
    lrod('SeatBolsterR',(.84,1.55,-.78),(.84,1.55,.74),.23,c,mat='Fabric')
    for sx in (-.83,.83):
        for sz in (-.79,.75):
            lball('SeatCorner',sx,1.535,sz,.23,.23,.23,c,mat='Fabric')
    lball('SeatCrown',0,1.61,-.04,1.78,.17,1.68,c,mat='Fabric')
    # 4. Rear spine bracket
    lrod('SpineLower',(0,1.32,.42),(0,1.46,.88),.16,charcoal,True)
    lrod('SpineUpper',(0,1.45,.88),(0,1.98,.94),.15,charcoal,True)
    # 5. Reclined light-grey tapered frame & breathable translucent mesh backrest
    tilt=radians(9.5)
    ct,st=cos(tilt),sin(tilt)
    def bp(bx,by,bz):
        return (bx, 1.60+by*ct-bz*st, .84+by*st+bz*ct)
    hback,wbot,wtop=2.02,.81,.68
    for s in (-1,1):
        lrod('FrameSide',bp(s*wbot,0,0),bp(s*wtop,hback,0),.12,frame_g,True)
        lball('FrameCornerB',*bp(s*wbot,0,0),.13,.13,.12,frame_g)
        lball('FrameCornerT',*bp(s*wtop,hback,0),.13,.13,.12,frame_g)
    lrod('FrameBottom',bp(-wbot,0,0),bp(wbot,0,0),.12,frame_g,True)
    lrod('FrameTop',bp(-wtop,hback,0),bp(wtop,hback,0),.12,frame_g,True)
    lbox('BackMeshMain',*bp(0,hback*.5,0),wtop*2-.02,hback-.04,.035,mesh_g,pitch=-9.5,alpha=.24,mat='Fabric')
    # 6. Adjustable dark lumbar support & silver slider behind lower mesh
    lbox('LumbarPad',*bp(0,.68,.048),1.06,.42,.05,lumbar_d,pitch=-9.5)
    lbox('LumbarRail',*bp(0,.70,.095),.22,.78,.065,charcoal,pitch=-9.5)
    lbox('LumbarSlider',*bp(0,.70,.135),.085,.18,.03,'AEB4BD',pitch=-9.5)
    # 7. Contoured foam headrest (color c) + dark rear shell
    lbox('HeadrestShell',*bp(0,hback+.14,.075),1.08,.44,.065,lumbar_d,pitch=-5.5)
    lbox('HeadrestBody',*bp(0,hback+.17,-.02),.96,.36,.18,c,pitch=-5.5,mat='Fabric')
    lrod('HeadrestTopRoll',bp(-.48,hback+.35,-.02),bp(.48,hback+.35,-.02),.18,c,mat='Fabric')
    lrod('HeadrestBotRoll',bp(-.48,hback-.01,-.02),bp(.48,hback-.01,-.02),.18,c,mat='Fabric')
    lball('HeadrestCrown',*bp(0,hback+.17,-.03),1.12,.52,.22,c,pitch=-5.5,mat='Fabric')
    # 8. Black T-shaped adjustable armrests with silver collar trim (clears desk underside cleanly)
    for s in (-1,1):
        lrod('ArmMount',(s*.80,1.40,.06),(s*1.04,1.44,.06),.11,charcoal,True)
        lrod('ArmPost',(s*1.04,1.44,.06),(s*1.04,2.14,-.02),.12,charcoal,True)
        lbox('ArmSilverTrim',s*1.04,2.06,-.01,.125,.055,.155,silver,pitch=6,mat='Metal')
        lbox('ArmPad',s*1.04,2.20,-.05,.24,.095,.68,arm_p)
        post('ArmPadFront',*pt(s*1.04,2.20,-.39),.095,.24,arm_p)
        post('ArmPadBack',*pt(s*1.04,2.20,.29),.095,.24,arm_p)

def rounded(name,x,y,z,w,h,d,r,c,solid=False):
    box(name,x,y,z,w-2*r,h,d,c,solid=solid)
    for s in (-1,1):
        u=x+s*(w/2-r)
        box('Return',u+s*r/2,y,z,r,h-.008,d-2*r,c,solid=solid)
        for j in (-1,1):
            post('Radius',u,y,z+j*(d/2-r),h-.018,2*r,c,solid=solid)

def art(x,y,z,s):
    box('Framed print',x,y,z,9.4*s,8.4*s,.18,ink)
    box('Paper',x,y,z+.11,9*s,8*s,.08,white)
    box('Ultramarine',x-2*s,y,z+.17,4*s,7*s,.08,blue)
    box('Poppy',x+2*s,y+1.75*s,z+.17,4*s,3.5*s,.08,red)
    ball('Sun',x+.5*s,y+.5*s,z+.24,4.3*s,4.3*s,.08,yellow)
    for i in range(4):
        box('Speed',x+(1+i*.65)*s,y-1.8*s,z+.29,.39*s,3.2*s,.08,
            [ink,mint,ink,mint][i],angle=(0,0,-24))
    for a in range(0,180,45):
        box('Bloom',x-2*s,y-1.6*s,z+.32,3.1*s,.53*s,.08,cream,angle=(0,0,a))

def pendant(x,y,z,c):
    post('Drop',x,y+(17.6-y%19)/2,z,17.6-y%19,.085,ink)
    post('Socket',x,y+.42,z,.63,.49,ink)
    ball('Bell',x,y,z,2.15,1.22,2.15,c)
    post('Shade',x,y-.26,z,.2,2.38,c)
    post('Diffuser',x,y-.625,z,.07,1.47,'FFDA9E',mat='Neon',light=(3.0,26,'FFBE74'))


def shell():
    group('01 Structure/Ground')
    box('Cafe 64x44',0,-.45,0,64,.9,44,'E9CEAD',solid=True)
    box('Plaster',0,18.5,-21.75,64,37,.5,cream,solid=True,mat='Plaster')
    box('Plaster',-31.75,9,0,.5,18,44,cream,solid=True,mat='Plaster')
    for x in range(-30,32,4):
        box('Joint',x,.006,0,.027,.012,44,'CDAF95')
    for z in range(-18,22,4):
        box('Joint',0,.007,z,64,.014,.027,'CDAF95')
    for z in range(-10,46,2):
        box('Queue',-20,.17 if z>=22 else .029,z+1,6,.046,1.97,cream)
        if z%6==0:
            for s in (-1,1):
                box('Chevron',-20+s*.4,.21 if z>=22 else .06,z+1,1,.02,.27,clay,angle=(-s*35,))
    group('01 Structure/Gallery')
    for x,z,w,d in [(-6,0,52,44),(31,0,2,44),(25,-19,10,6),(25,11,10,22)]:
        box('Mezzanine',x,18.5,z,w,1,d,oak,solid=True,mat='Wood')
    for x in (-31.3,31.3):
        for z in (-21.3,0,21.3):
            post('Column',x,18.5,z,37,1.45,white,solid=True)
            post('Tile base',x,1.45,z,2.9,1.54,clay)
        box('Apron',x,20,0,.75,2,44,mint,solid=True)
        glass(x,29,0,.14,16,44)
        for z in range(-22,23,4):
            box('Mullion',x,29,z,.43,16,.29,ink)
        for y in (21,33,36.95):
            box('Transom',x,y,0,.5,.32,44,ink)
    box('Apron',0,20,21.55,64,2,.88,white,solid=True)
    glass(0,29,21.61,64,16,.12,alpha=.86)
    for x in range(-32,33,4):
        box('Mullion',x,29,21.66,.28,16,.43,ink)
    for y in (21,33,36.95):
        box('Transom',0,y,21.65,64,.29,.51,ink)
    rounded('Roof',0,37.52,0,67,1.07,47,1.3,cream,True)
    rounded('Cornice',0,38.39,0,68,.74,48,1.64,wood)
    rounded('Cornice',0,39.31,0,68.4,1.17,48.4,1.75,white)
    group('01 Structure/Exposed ceiling')
    for y in (18,37):
        for z in (-18,-8,2,12,20):
            short=y==18 and z==-8
            box('Joist',-6 if short else 0,y-.32,z,52 if short else 63,.63,.5,ink)
        for x,c in ((-25,red),(-24.15,ink),(13,red),(14.3,'ABA39B')):
            rod('Air duct',(x,y-1.02,-21),(x,y-1.02,21),1.24 if x==14.3 else .46,c)
            for z in (-18,-8,2,12):
                box('Clamp',x,y-.74,z,.51,1.16,.13,ink)
        for x in (-17,1,15):
            for z in (-11,9):
                box('Strip',x,y-.84,z,8,.15,.48,'FFDFB0',mat='Neon',light=(.32,16,'FFD6A2'))
    group('01 Structure/Sunflower stairs')
    for i in range(30):
        z=10-(i+.5)*26/30
        h=(i+1)*19/30
        box('Step %02d'%(i+1),25,h-.36,z,9,.72,.89,yellow,solid=True)
        rod('Bullnose',(20.49,h-.08,z+.436),(29.51,h-.08,z+.436),.16,'FFDD64')
    for x in (20.64,29.36):
        rod('Stringer',(x,-.36,10),(x,18.64,-16),.55,'EC8D13',True)
        for i in range(0,31,3):
            post('Baluster',x,1.9+i*19/30,10-i*26/30,3.8,.19,yellow,solid=True)
        for h in (1.94,3.81):
            rod('Rail',(x,h,10),(x,19+h,-16),.28,wood if h>3 else yellow,solid=True)
    for a,b in [((20,-16),(20,0)),((20,0),(30,0)),((30,0),(30,-16))]:
        glass((a[0]+b[0])/2,20.7,(a[1]+b[1])/2,abs(b[0]-a[0]) or .16,3.4,abs(b[1]-a[1]) or .16)
        rod('Guard',(a[0],22.4,a[1]),(b[0],22.4,b[1]),.28,wood,solid=True)
    art(24,26.7,-21.3,1.27)
    sign('02   /   STUDIO',25,16,-21.27,10,1.63,ink,yellow)

def sharing(path,x,y,z,office=False):
    group(path)
    rounded('Community table',x,y+2.72,z,22,.48,5.8,.78,oak,True)
    for j in (-1,1):
        box('Trestle',x+j*8,y+1.27,z,.52,2.54,4.46,wood,solid=True)
        box('lamp',x+j*6,y+2.96+.69,z,1.92,1.38,1.92,white,shape='Mesh',light=(1.05,13,'FF964A'))
    for i in range(-2,3):
        u=x+i*4.2
        for s in (-1,1):
            chair(u,y,z+s*4,0 if s==1 else 180,red,office=office)
            if (s+i)%3==0:
                cup(u+1,y+2.96,z+1.7*s,white)
        if i%2==0:
            pot(u,y+2.96,z,.31)
    for j in (-1,0,1):
        pendant(x+j*7,y+10.8,z,blue if j else yellow)

def cafe_table(i,x,z,outside=False):
    group(('03 Terrace' if outside else '02 Cafe')+'/Bistro %02d'%i)
    y=.12 if outside else .02
    post('Pedestal',x,y+1.3,z,2.6,.43,ink)
    post('Foot',x,y+.1,z,.2,1.92,ink)
    post('Edge',x,y+2.55,z,.34,4.26,wood,solid=True)
    post('Oak top',x,y+2.72,z,.17,4.3,oak if i%2 else cream)
    for j in (-1,1):
        chair(x+j*2.76,y,z,90*j,[red,blue,yellow,mint][(i+j)%4])
    cup(x-.62,y+2.81,z+.25,red)
    pot(x+.54,y+2.81,z-.19,.27,white)

def cafe():
    global offset
    offset=(-10,0,-6)
    group('02 Cafe/Bar')
    for x,z,w,d in ((-10,-7.7,17,3.3),(-17,-12,3,5.3)):
        box('Counter',x,1.62,z,w,3.24,d,teak,solid=True)
        box('Stone',x,3.34,z,w+.28,.29,d+.31,cream,solid=True)
        box('Kick',x,.18,z,w+.08,.36,d+.08,ink)
    for i in range(40):
        box('Fluted oak',-18.2+i*.42,1.75,-5.99,.33,2.79,.19,wood if i%3 else oak)
    sign('VIDLY   /   COFFEE',-10,1.93,-5.83,8,.93,white,ink)
    box('Tile splash',-10,3.2,-15.42,18.8,6.4,.21,clay)
    box('Back bar',-10,1.58,-14.31,18.8,3.16,2.21,wood,solid=True)
    for y in (5.35,7.47):
        box('Floating shelf',-15.85,y,-14.7,6,.22,1.51,ink)
        for i in range(6):
            post('Jar',-18.17+i*.9,y+.73,-14.69,1.2,.72,[cream,red,blue,oak][i%4])
            post('Lid',-18.17+i*.9,y+1.39,-14.69,.13,.78,ink)
    for i,t in enumerate(('ESPRESSO    18','OAT LATTE   26','MATCHA       28','KOPI SUSU    22')):
        sign(t,-6.85,10.23-1.12*i,-15.13,9.8,1.12,cream,ink)
    sign('KOPI   &   KARYA',-10.1,11.98,-15.24,16,1.6,red,None)
    group('02 Cafe/Retro espresso')
    mesh('espresso',-6.18,3.49,-7.63,3.8,3.17,2.75,180)
    for x in (-14.8,-13.38):
        post('Grinder',x,4.17,-7.65,1.35,1.12,blue)
        post('Beans',x,5.24,-7.65,.85,.96,ink)
        post('Lid',x,5.7,-7.65,.09,1.08,yellow)
    box('Register',-10,4.27,-7.08,2.01,1.5,.36,ink,angle=(0,-12))
    sign('ORDER',-10,4.29,-6.83,1.86,.59,lime,dark)
    for x in (-15,-10,-5):
        pendant(x,12.7,-6.3,yellow)
    pot(-2.64,3.49,-7.67,.62,blue)
    group('02 Cafe/Wall')
    art(7,8.54,-15.34,1.63)
    box('Banquette',-18.1,.77,4,2.81,1.54,19,clay,solid=True)
    box('Cushion',-18.05,1.71,4,2.85,.36,19,oak)
    box('Upholstery',-19.21,2.82,4,.52,2.42,19,clay)
    for z in (-2,4,10):
        post('Cafe pedestal',-15.22,1.34,z,2.67,.36,ink)
        post('Bistro',-15.22,2.7,z,.27,3.45,cream,solid=True)
        cup(-15.22,2.84,z,blue)
        pendant(-16.8,10.53,z,red)
    offset=(0,0,0)
    sharing('02 Cafe/WFC for 10',1,0,9)
    for i,(x,z) in enumerate([(-7,-4),(6,-4),(14,-15),(-26,31),(-9,31),(10,34),(18.5,25.5)]):
        cafe_table(i+1,x,z,i>=3)
    for x,z in [(-29,18),(-10,-12),(12,17),(18,-18)]:
        pot(x,0,z,1.23)
    group('02 Cafe/Art')
    sign('GOOD IDEAS',10,10.5,-21.32,13,2.12,blue,None)
    sign('TAKE TIME.',10,7.81,-21.32,13,2.12,red,None)
    for x in (6,10,14):
        ball('Dot',x,4.76,-21.28,1.63,1.63,.13,yellow)


def desk(i,x,z,window=False):
    group('04 Studio/'+('Window bar ' if window else 'Desk ')+str(i))
    s=-1 if window else 1
    c=[blue,red,yellow,blue,red,mint][i-1]
    box('Lip',x,18.57,z,6.53,.29,2.94,wood)
    rounded('Oak desktop',x,18.76,z,6.6,.32,3,.31,oak,True)
    for j in (-1,1):
        box('Trestle',x+j*2.87,17.28,z,.26,2.56,2.49,white,solid=True)
    chair(x,16.04,z+s*2.47,180 if window else 0,c,True)
    box('Monitor foot',x,18.99,z-s*.69,1.33,.15,.68,ink)
    box('Arm',x,19.52,z-s*.8,.24,1.14,.28,ink)
    box('Display',x,20.56,z-s*.73,3.36,1.99,.28,dark)
    box('Screen',x,20.56,z-s*.73+s*.15,3.1,1.74,.04,[violet,blue,'218070'][i%3])
    for j in range(4):
        w=(1.11,.78,1.55,.99)[j]
        box('Code',x+s*(-1.28+w/2),21.06-j*.29,z-s*.73+s*.18,w,.1,.025,[lime,cream,mint,cream][j])
    box('Keys',x,18.99,z+s*.73,2.28,.13,.74,cream)
    for row in (-1,0,1):
        box('Row',x,19.06,z+s*.73+row*.21,2.05,.02,.076,ink)
    ball('Mouse',x+1.67,19.06,z+s*.74,.44,.25,.67,white)
    post('Task lamp',x-2.6,19.02,z-.61,.15,.91,c)
    rod('Anglepoise',(x-2.6,19,z-.61),(x-2.84,20.5,z-.61),.1,ink)
    rod('Anglepoise',(x-2.84,20.5,z-.61),(x-2.24,21.19,z-.61),.1,ink)
    ball('Shade',x-2.22,21.08,z-.61,.87,.68,.87,c)
    post('Lamp',x-2.22,20.89,z-.61,.1,.81,'FFDA9E',mat='Neon',light=(.85,10,'FFC278'))
    if i%2:
        pot(x+2.53,18.92,z-.54,.35,cream)
    else:
        cup(x+2.49,18.92,z-.33,blue)

def studio():
    global offset
    offset=(-12,3,-6)
    group('04 Studio/Pitch room')
    box('Rug',-12,16.035,-9,15.2,.07,13.5,'67AC9B')
    for x,w in ((-15,10),(-4.55,1.1)):
        glass(x,22,-2,w,12,.14,alpha=.72)
        box('Frost',x,20.46,-2,w,1.44,.18,white,alpha=.42)
    glass(-4,22,-9,.14,12,14,alpha=.72)
    box('Frost',-4,20.46,-9,.18,1.44,14,white,alpha=.42)
    for x in (-19.7,-15,-10,-5.1,-4):
        box('Frame',x,22,-2,.2,12,.24,ink,solid=True)
    for z in (-15.5,-11,-6.5):
        box('Frame',-4,22,z,.25,12,.2,ink)
    for y in (16.2,25.1,28):
        box('Track',-4,y,-9,.32,.28,14,ink)
        if y>17:
            box('Door runner',-12,y,-2,16,.28,.32,ink)
    sign('PITCHING',-13.9,20.48,-1.88,6,1,ink,None)
    sign('ON AIR',-7.5,25.97,-1.85,4.77,1.37,white,red)
    box('Meeting table',-12,18.76,-9,8.8,.36,3.6,oak,solid=True)
    for x in (-14.4,-9.6):
        post('Base',x,17.33,-9,2.66,1.14,ink)
        for s in (-1,1):
            chair(x,16.08,-9+s*2.96,0 if s==1 else 180,blue if s==1 else red,True)
    box('Projection',-12,22.45,-15.39,11,6,.23,dark)
    sign('MAKE IT POP.',-12,22.45,-15.21,9,1.78,lime,None)
    pendant(-12,26.41,-9,yellow)
    pot(-17.83,16.07,-4.35,1.08,white)
    offset=(6,3,-6)
    group('04 Studio/Focus wall')
    box('Clock casing',2.94,25.6,-15.27,10.9,4.9,.48,ink)
    sign('25:00',2.94,25.31,-14.99,9.9,3.23,lime,dark)
    sign('P O M O D O R O',2.94,27.29,-14.98,9,.73,white,dark)
    box('Kanban',2.94,20.25,-15.24,10.9,5,.26,white)
    for i,title in enumerate(('IDEAS','IN PROGRESS','DONE')):
        x=-.56+i*3.5
        sign(title,x,22.12,-15.06,3.14,.59,ink,mint)
        for j in range(5-i):
            box('Sticky',x-1+j%3,21.02-(j//3)*1.28,-15.04,.89,.91,.07,[yellow,mint,'FF9073'][(i+j)%3],angle=(0,0,rng.uniform(-8,8)))
    offset=(0,3,0)
    box('Focus rug',-22,16.026,9,18,.05,21,'8BC8B7',mat='Fabric')
    for i,(x,z) in enumerate([(-27,0),(-18,0),(-27,8),(-18,8),(-27,19),(-18,19)]):
        desk(i+1,x,z,i>=4)
    offset=(0,0,0)
    sharing('04 Studio/Team for 10',-2,19,-12,office=True)
    pot(16,19,-17,1.29)
    pot(-12,19,17,1.21)

def logo(x,y,z,s):
    # Hand-built two-row monogram, with a dark offset extrusion.
    glyphs = [
        [(-.43,.43),(0,-.42),(.43,.43)],
        [(-.41,-.39),(-.02,.39),(.16,.39),(.39,.23),(.4,-.05),(.27,-.27),(.03,-.39),(-.41,-.39)],
        [(-.3,.43),(-.3,-.39),(.39,-.39)],
        [(-.44,.42),(0,0),(.44,.42), (0,0),(0,-.44)],
        [(-.36,.39),(.36,.39),(-.36,-.39),(.36,-.39)],
        [(-.4,-.41),(.01,.39),(.28,.39),(.43,.21),(.33,.02),(-.14,-.01),(.1,-.01),(.43,-.43)]
    ]
    for i,path in enumerate(glyphs):
        for offset,r,c in ((-.053,.254,dark),(0,.146,lime if i==0 else white)):
            def pt(v):
                return (x+(i%3-1+v[0]-offset)*s,y+(.54-i//3*1.08+v[1]+offset)*s,z+offset*2.45*s)
            for j,(a,b) in enumerate(zip(path,path[1:])):
                if (i,j) in ((3,2),(5,5)):
                    continue
                rod('Letter',pt(a),pt(b),r*s,c,True)


def lounge():
    global offset
    group('09 Lounge/Reading platform')
    rounded('Stage',20.6,19.31,13.73,20.5,.62,14.54,.61,oak,True)
    box('Underlight',20.6,19.19,6.42,19.32,.13,.09,'FFCE86',mat='Neon',light=(.95,12,'FFB25C'))
    box('Underlight',10.31,19.19,13.7,.09,.13,13.4,'FFCE86',mat='Neon',light=(.95,12,'FFB25C'))
    y=19.62
    group('09 Lounge/Book portals')
    # Circular cutout and walk-through arch are open throughout the shelf depth.
    for x,r,arch,c in [(15,3.86,False,'FF9221'),(25,3.22,True,blue)]:
        cy=y+(5.65 if arch else 4.84)
        for i in range(32):
            a=i*pi/16
            if not arch or i<16:
                def pt(t):
                    return x+r*cos(t),cy+r*sin(t),8
                a1,a2=pt(a),pt(a+pi/16)
                box('Portal lining',(a1[0]+a2[0])/2,(a1[1]+a2[1])/2,8,
                    dist(a1,a2)+.08,.47,2.3,c,angle=(0,0,90+degrees(a+pi/32)))
        if arch:
            for j in (-1,1):
                box('Blue jamb',x+j*r,y+2.83,8,.47,5.66,2.3,c,solid=True)
        for i in range(32):
            u=-r+(i+.5)*r/16
            dy=sqrt(r*r-u*u)
            for lo,hi in [(cy+dy,y+10)]+([] if arch else [(y,cy-dy)]):
                box('Oak infill',x+u,(hi+lo)/2,8,r/16+.003,hi-lo,1.92,oak,solid=True)
    for x,w in [(10.66,.97),(20.32,2.92),(29.36,2.28)]:
        box('Shelf side',x,y+5,8,w,10,1.92,oak,solid=True)
    for i in range(3):
        h=y+10+i*2.69
        box('Shelf',20.35,h,8,20.54,.21,2.15,oak)
        if i==2:
            break
        for j in range(7):
            x=10.2+j*3.38
            box('Divider',x,h+1.34,8,.18,2.64,2.1,wood)
            if j==6:
                continue
            if (j+i)%3==1:
                mesh('bunny',x+1.69,h+.11,8,1.28,2.11,1.4,180 if j%2 else 0)
            else:
                for k in range(6):
                    height=rng.uniform(1.45,2.25)
                    u=x+.39+k*.5
                    box('Book',u,h+.11+height/2,8,.45,height,1.48,rng.choice([mint,red,blue,cream,yellow,violet]))
                    box('Foil',u,h+.56,8,.33,.14,8*.19,cream)
    box('Track',20.5,36.3,11,18,.28,.34,ink)
    for x in (13,20,27):
        post('Spotlight',x,35.81,11,.84,.82,dark)
        post('Spot lens',x,35.36,11,.08,.74,'FFE0A8',mat='Neon',light=(3.4,23,'FFC27A'))
    ball('Convex mirror rim',29.67,29.1,9.13,3.13,3.13,.62,ink)
    ball('Convex mirror',29.67,29.1,9.32,2.88,2.88,.76,'BBCDD8',mat='Metal')
    group('09 Lounge/Book club')
    offset=(-2.32,0,0)
    mesh('sofa',20,y,18.58,7.5,3.26,3.86)
    for x in (18.53,21.47):
        box('Sofa seat',x,y+1.29,18.1,2.65,.27,2,red,cls='Seat',solid=True,alpha=1)
    post('Table base',20,y+.84,13.65,1.68,1.13,wood)
    post('Reading table',20,y+1.81,13.65,.34,4.75,oak,solid=True)
    for j in (-1,1):
        chair(20+j*3.59,y,13.65,90*j,red)
    offset=(0,0,0)
    for j in (-1,1):
        post('Stool',27+j*1.39,y+.86,17,1.72,2.04,oak,solid=True)
    offset=(-2.32,0,0)
    for j,c in enumerate([blue,yellow,red]):
        box('Book stack',19.5,y+2.09+j*.21,13.61,1.82,.21,1.32,c,angle=(j*10,))
    cup(21,y+1.98,13.6,white)
    offset=(0,0,0)
    pot(29,y,12,1.17)
    group('09 Lounge/Chill Corner')
    box('Thick rug',-2,19.09,12,17,.18,15,'F4AC76',mat='Fabric')
    rounded('TV console',-2,20.22,4.5,13,2.42,2.42,.5,oak,True)
    for x in (-6,-2,2):
        box('Sliding door',x,20.26,5.73,3.8,1.94,.07,wood)
        ball('Knob',x+1.15,20.28,5.85,.22,.22,.22,cream)
    box('TV',-2,24.76,4.52,10.6,6.53,.42,dark,solid=True)
    box('Screen',-2,24.76,4.77,10.13,6,.13,'5843B8',mat='Neon',light=(.9,16,'9C78FF'))
    ball('Sunset',-2,25.38,4.86,3.46,3.46,.08,'FFAB59',mat='Neon')
    for i in range(19):
        h=1.13+1.44*(.5+.5*sin(i*4.4))
        box('Skyline',-6.79+i*.53,21.76+h/2,4.92,.54,h,.08,'33266A')
    sign('VIDLY   /   LO-FI',-2,22.43,5.01,6,.74,white,None)
    mesh('sofa',-2,19.18,17.6,8,3.5,4)
    for i in (-1,0,1):
        x=-2+5.41*i
        z=10+1.4*abs(i)
        mesh('bean',x,19.18,z,4.16,3.28,4.33,i*27)
        box('Beanbag seat',x,20.33,z,2.66,.31,2.46,blue,angle=(i*27,),alpha=1,solid=True,cls='Seat')
        if i:
            box('Sofa seat',-2+i*1.55,20.56,17.12,2.61,.27,2.39,red,alpha=1,solid=True,cls='Seat')
    pot(-10.5,19,4.8,1.03)
    box('lamp',4.18,21.43+.595,4.84,1.65,1.19,1.65,white,shape='Mesh',light=(1.05,13,'FF964A'))

def frontage():
    group('05 Facade/Canopy')
    rounded('Belt',0,18.61,22.4,66,1.67,2.2,.59,cream)
    for x,c,title in [(-16,blue,'VIDLY COFFEE'),(11,yellow,'STUDIO   02')]:
        w=32 if x<0 else 22
        box('Canvas',x,16.39,24.75,w,.31,6.82,c,angle=(0,23),mat='Fabric')
        box('Valance',x,14.45,27.84,w,1.47,.29,c,mat='Fabric')
        for i in range(w//2):
            ball('Scallop',x-w/2+1+i*2,13.76,27.84,2.04,1.49,.28,c,mat='Fabric')
        sign(title,x,14.5,28.02,w*.72,1.16,white if x<0 else ink,None)
        for s in (-1,1):
            u=x+s*(w/2-.2)
            rod('Piping',(u,17.87,21.61),(u,15.2,27.89),.12,white)
            rod('Bracket',(u,13,21.64),(u,15,27.82),.19,wood)
    for x in (-30,-29,19,20):
        glass(x,6.94,19.54,.09,13.81,4.74)
        for z in (17.17,21.91):
            box('Folding frame',x,6.94,z,.22,13.9,.22,wood)
    for x in (4,18):
        post('Pier',x,9,21.33,18,1,white,solid=True)
    glass(11,7,21.34,13.5,14,.17)
    sign('V I D L Y',11,7.86,21.49,10,2.74,white,None)
    sign('BREW CLUB',11,5.8,21.49,7,.96,white,None)
    mesh('bench',11,.16,23.22,9,3.46,2.75,180)
    group('05 Facade/Lightbox')
    box('Marquee',-2,38.68,24.3,36,3.81,.56,dark)
    sign('AGENCY OF VIDLY',-2,38.74,24.61,33,3.05,white,None)
    for x in (-22,18):
        for a in range(0,180,45):
            box('Spark',x,38.72,24.48,3,.64,.28,lime,angle=(0,0,a))
    for x in (23,29):
        box('Mount',x,20.9,23.41,.38,4,3,ink)
    rounded('Case',26,20.33,25,10.95,9.62,1.95,.57,violet)
    box('Neon rim',26,20.33,26,10.76,9.41,.16,pink,mat='Neon')
    box('Enamel',26,20.33,26.13,10.33,8.97,.15,violet)
    logo(26,20.33,26.93,2.96)
    group('05 Facade/Flower boxes')
    for i in range(5):
        x=-26+i*10.3
        rounded('Trough',x,20.06,22.74,9.97,1.22,1.58,.36,wood)
        for j in range(11):
            u=x-4.52+j*.9
            ball('Hedge',u,20.94,22.85,1.54,1.24+.39*sin(j+i),1.36,leaves[(j+i)%4])
            if j%3==0:
                for k in range(3+j%2):
                    ball('Ivy',u+.16*cos(k*3),20.64-k*.41,23.54,.58,.79,.41,leaves[(i+k+j)%4])
                ball('Flower',u,21.48,23.18,.54,.48,.49,[red,cream,yellow][(i+j//3)%3])
    group('03 Terrace/Deck')
    box('Terrace 64x24',0,-.17,34,64,.56,24,wood,solid=True)
    for z in range(22,46):
        box('Board',0,.11,z+.5,64,.08,.972,oak if z%3 else 'D49C66')
    for x in (-31,31):
        post('Festoon pole',x,6.44,45,12.88,.27,wood,solid=True)
        def cable(t):
            return (x,16.8-3.92*t-1.92*sin(pi*t),22+23*t)
        for i in range(11):
            a,b=cable(i/11),cable((i+1)/11)
            rod('Cable',a,b,.083,ink)
            post('Socket',*b,.41,.19,ink)
            ball('Festoon',b[0],b[1]-.36,b[2],.56,.6,.56,'FFD694',mat='Neon',
                 light=(.85,13,'FFB866') if i%2==0 else ())
    for x,z in [(-29,43),(-13,41),(15,42),(29,43),(2,24),(17,24),(-28,24)]:
        pot(x,.15,z,1.28)
    for i in (-1,1):
        box('A-frame',-6,2.64,42+i*.69,3.89,5.24,.28,wood,angle=(0,-i*16))
    sign('OPEN',-6,3.05,43.12,3.63,1.51,white,red)
    sign('08  -  22',-6,1.65,43.5,3.63,1.28,white,red)
    dj_booth()

def dj_booth():
    # Minimalist open folding wooden DJ stand ("RADHIMIZ MUZIKK") + small portable speakers, warm lighting only.
    group('03 Terrace/DJ Booth')
    bx,by,bz,yaw=25.5,.15,34.5,-58
    a=radians(yaw)
    ca,sa=cos(a),sin(a)
    espresso,metal_d,chassis,platter,knob_c,silver,bronze='3A261E','1F2126','1B1D22','2D3038','363A42','C4C9D0','C98A4E'
    w_amber,w_gold,w_honey,w_deep,w_cream='FFBE68','FFD894','FFA24C','FF742E','FFE8B8'
    def pt(lx,ly,lz):
        return (bx+lx*ca+lz*sa, by+ly, bz-lx*sa+lz*ca)
    def lbox(name,lx,ly,lz,w,h,d,col,dyaw=0,pitch=0,**opts):
        wx,wy,wz=pt(lx,ly,lz)
        box(name,wx,wy,wz,w,h,d,col,angle=(yaw+dyaw,pitch),**opts)
    def lpost(name,lx,ly,lz,h,dia,col,**opts):
        post(name,*pt(lx,ly,lz),h,dia,col,**opts)
    def lrod(name,p0,p1,r,col,flat=False,**opts):
        rod(name,pt(*p0),pt(*p1),r,col,flat=flat,**opts)
    # 1. Slim open folding wooden table + compact hanging front nameplate ("RADHIMIZ MUZIKK")
    tw,td,ty=5.6,2.15,3.04
    lbox('TableFrame',0,ty,0,tw,.14,td,teak,solid=True,mat='Wood')
    for i in range(-3,4):
        lbox('TopSlat',0,ty+.06,i*.285,tw-.16,.05,.24,oak if i%2==0 else wood,mat='Wood')
    lbox('FoldSeam',0,ty+.075,0,.04,.03,td-.12,metal_d,mat='Metal')
    lx,lz=tw*.5-.16,td*.5-.14
    for sx in (-1,1):
        for sz in (-1,1):
            lbox('FoldLeg',sx*lx,ty*.5,sz*lz,.13,ty,.13,teak,solid=True,mat='Wood')
            lbox('LegFoot',sx*lx,.05,sz*lz,.15,.10,.15,chassis)
        lbox('SideTieLow',sx*lx,.62,0,.10,.10,lz*2,teak,mat='Wood')
        lrod('FoldBrace',(sx*lx,ty-.12,-lz+.1),(sx*lx,ty-.72,-lz+.75),.055,metal_d,mat='Metal')
        lrod('FoldBraceF',(sx*lx,ty-.12,lz-.1),(sx*lx,ty-.72,lz-.75),.055,metal_d,mat='Metal')
    lbox('BottomBar',0,.62,0,lx*2,.10,.10,teak,mat='Wood')
    sy,sz=ty-.48,td*.5-.06
    lbox('SignBoardFrame',0,sy,sz,4.85,.82,.08,oak,mat='Wood')
    wx,wy,wz=pt(0,sy,sz+.03)
    sign('RADHIMIZ MUZIKK',wx,wy,wz,4.68,.68,'FFF5DF',espresso,yaw=yaw,depth=.05)
    # 2. 2-Deck DJ Controller (warm amber/gold LEDs only — no RGB)
    topy=ty+.085
    cx,cz=.28,-.08
    lbox('ControllerBody',cx,topy+.09,cz,3.04,.18,1.42,chassis)
    lbox('ControllerFace',cx,topy+.182,cz,2.92,.015,1.32,metal_d,mat='Metal')
    for sx in (-1,1):
        jx=cx+sx*.92
        lpost('JogRingGlow',jx,topy+.195,cz+.06,.035,.80,w_amber,mat='Neon')
        lpost('JogPlatter',jx,topy+.22,cz+.06,.06,.72,platter,mat='Metal')
        lpost('JogCap',jx,topy+.252,cz+.06,.018,.22,chassis)
        lpost('JogCenterLED',jx,topy+.262,cz+.06,.01,.085,w_gold,mat='Neon')
        for row in range(2):
            for col_i in range(4):
                lbox('PerfPad',jx-.285+col_i*.19,topy+.198,cz-.42-row*.145,.14,.028,.10,
                     w_honey if (row+col_i)%2==0 else w_gold,mat='Neon')
        lpost('PlayBtn',jx-.42,topy+.198,cz-.25,.025,.085,w_gold,mat='Neon')
        lpost('CueBtn',jx-.42,topy+.198,cz-.13,.025,.085,w_deep,mat='Neon')
        lbox('TempoSlot',cx+sx*1.36,topy+.194,cz+.08,.04,.015,.56,chassis)
        lbox('TempoCap',cx+sx*1.36,topy+.215,cz+.08+sx*.08,.10,.04,.07,silver)
    lbox('CrossfaderSlot',cx,topy+.194,cz-.50,.54,.015,.04,chassis)
    lbox('CrossfaderCap',cx-.04,topy+.22,cz-.50,.07,.05,.12,'FFF5DF')
    for sx in (-.21,.21):
        lbox('FaderSlot',cx+sx,topy+.194,cz-.17,.04,.015,.42,chassis)
        lbox('FaderCap',cx+sx,topy+.22,cz-.12+sx*.24,.10,.05,.07,silver)
        for k in range(4):
            kz=cz+.15+k*.14
            lpost('EQKnob',cx+sx,topy+.225,kz,.08,.08,knob_c)
            lpost('EQTip',cx+sx,topy+.268,kz,.012,.05,w_cream)
    for vx in (-.055,.055):
        for b in range(6):
            vcol=w_cream if b<3 else (w_honey if b<5 else w_deep)
            lbox('VUMeterBar',cx+vx,topy+.196,cz-.30+b*.072,.05,.018,.04,vcol,mat='Neon')
    lbox('WarmDeckLight',cx,topy+.45,cz,.1,.1,.1,w_amber,alpha=1,light=(.65,8,'FFC072'))
    # 3. Laptop on Angled Stand + Warm Waveforms & Lid Stickers + Headphones
    lbox('StandBase',-1.95,topy+.025,.08,.88,.05,.80,platter,dyaw=-14,mat='Metal')
    lbox('LaptopBase',-1.95,topy+.58,.06,1.34,.06,.92,platter,dyaw=-14,pitch=-14,mat='Metal')
    lbox('LaptopLid',-1.84,topy+1.01,.47,1.34,.86,.05,platter,dyaw=-14,pitch=16,mat='Metal')
    lbox('LaptopScreen',-1.83,topy+1.01,.44,1.24,.76,.02,espresso,dyaw=-14,pitch=16)
    lbox('WaveGlowA',-1.83,topy+1.15,.42,1.06,.11,.015,w_gold,dyaw=-14,pitch=16,mat='Neon')
    lbox('WaveGlowB',-1.83,topy+.90,.42,1.06,.10,.015,w_honey,dyaw=-14,pitch=16,mat='Neon')
    for sx in (-.25,.25):
        lpost('EarCup',2.15+sx,topy+.10,-.48,.14,.30,chassis)
        lpost('EarTrim',2.15+sx,topy+.13,-.48,.035,.32,bronze,mat='Metal')
    lrod('HeadbandTop',(1.93,topy+.14,-.70),(2.37,topy+.14,-.70),.08,metal_d,True)
    # 4. Small Compact Portable Speakers (tabletop + low side stool + mini cylinder row + power strip)
    lbox('MiniSpeakerCab',2.26,topy+.56,.22,.76,1.12,.68,metal_d,dyaw=-14)
    lbox('MiniSpeakerGrille',2.18,topy+.56,.54,.66,.98,.04,chassis,dyaw=-14,mat='Fabric')
    lbox('MiniSpeakerLED',2.40,topy+.96,.56,.06,.035,.02,w_amber,dyaw=-14,mat='Neon')
    for i in range(4):
        mcx=-.68+i*.34
        lpost('MiniCylSpeaker',mcx,topy+.46,.78,.92,.26,chassis,mat='Fabric')
        lpost('MiniCylCapTop',mcx,topy+.93,.78,.03,.25,platter,mat='Metal')
        lbox('MiniCylBadge',mcx,topy+.50,.915,.09,.22,.015,bronze)
    # Low side stool on the left + 2nd compact portable speaker + power strip
    lpost('SideStoolTop',-3.75,1.72,-.15,.10,1.48,teak,solid=True,mat='Wood')
    for k in range(3):
        ka=radians(k*120+25)
        lrod('SideStoolLeg',(-3.75+sin(ka)*.42,1.68,-.15+cos(ka)*.42),(-3.75+sin(ka)*.56,.04,-.15+cos(ka)*.56),.08,metal_d,mat='Metal')
    lbox('MiniSpeakerCab2',-3.75,2.33,-.15,.82,1.12,.72,metal_d,dyaw=14)
    lbox('MiniSpeakerGrille2',-3.66,2.33,.19,.72,.98,.04,chassis,dyaw=14,mat='Fabric')
    lbox('MiniSpeakerLED2',-3.42,2.73,.21,.06,.035,.02,w_amber,dyaw=14,mat='Neon')
    lbox('PowerStrip',-2.35,.06,.35,.72,.11,.24,'FFF5DF',dyaw=18)
    lrod('PowerCable',(-2.35,.04,.35),(-3.75,.04,-.15),.045,chassis)

def district():
    group('06 Blok M/Plaza')
    box('Plaza',0,-.6,4,194,1.08,112,'E3CEB6',solid=True)
    for x in range(-95,96,5):
        box('Joint',x,-.05,4,.043,.015,112,'C1A994')
    for z in range(-51,60,5):
        box('Joint',0,-.051,z,194,.015,.047,'C1A994')
    box('Street',0,-.56,70,194,1,20,'716D78',solid=True)
    for i in range(-10,11):
        box('Traffic',i*9,-.035,70,4,.03,.32,cream)
    for i in range(9):
        box('Crossing',-20,-.034,61+i*2.19,9,.03,1.26,white)
    group('06 Blok M/Garden')
    for i,(x,z) in enumerate([(-41,33),(43,29),(-48,5),(45,-10),(-55,43),(57,46),(-64,8),(62,4),(-36,54),(46,54)]):
        s=1+.16*(i%3)
        post('Kerb',x,.37,z,.84,7*s,cream,solid=True)
        post('Grass',x,.83,z,.13,6.58*s,leaves[1])
        mesh('tree',x,.84,z,16*s,20*s,15*s,i*37)
        post('Trunk collider',x,4,z,8,1.78,wood,alpha=1,solid=True)
        for j in range(7):
            ball('Shrub',x+2.4*s*cos(j*.9),1.45,z+2.4*s*sin(j*.9),2.72,2.14,2.85,leaves[j%4])
    for x in (-33,26,-59,53):
        mesh('streetlamp',x,0,52,2.6,13,2.6)
        sign('BLOK M',x,7.29,52.4,4,1.27,white,blue)
        ball('Glow',x,11.84,52,.38,.38,.38,glow,alpha=1,light=(1.75,22,'FFB86A'))
    rounded('Pond',-41,.14,19,13,.43,13,2,cream,True)
    rounded('Water',-41,.39,19,12,.11,12,2,'75CBCD')
    for i in range(9):
        post('Lily',rng.uniform(-45,-37),.49,rng.uniform(15,23),.07,1.35,leaves[i%4])
    for x in (57,):
        box('Mural',x,10,-24,45,20,1,clay,solid=True)
        for j in (-1,0,1):
            art(x+j*14,9,-23.27,1.52)
        sign('B L O K   M',x,17.53,-23.28,19,2,white,blue)
    group('07 MRT')
    for x in range(-110,116,31):
        post('Pier',x,10,-38,20,4,cream,solid=True)
    box('Track',0,20.5,-38,245,2.4,11,cream,solid=True)
    box('Ribbon',0,20.5,-32.42,245,.69,.18,mint)
    for i in range(-5,6):
        mesh('train',i*20,21.73,-38,8,9,19,90)
    group('08 Skyline')
    for i in range(-10,11):
        x=i*17
        h=rng.randrange(31,80)
        rounded('Tower',x,h/2,-86,16.87,h,24,1.68,rng.choice(['C3C9D8','D6CDCA','A2C3CD','E5BFAD']))
        for y in range(5,h-1,6):
            box('Ribbon window',x,y,-73.95,13.51,3,.17,'86A5B4')

def literacy_park():
    # The original plaza spans x ±97 and z -52..60. Extend it flush on three sides.
    group('11 Taman Literasi/Paths')
    grass, paving, iron = '91B874', 'F6E4C5', '292D35'
    for x in (-115,115):
        box('Side lawn',x,-.6,4,36,1.08,112,grass,solid=True)
    box('North lawn',0,-.6,-63,266,1.08,22,grass,solid=True)
    for x,z,w,d in [(-77,32,66,12),(-104,-17.5,12,87),(-60,-66,76,10),
                    (14,-60,20,18),(-14.5,-48,37,6),(14,-48,20,6),
                    (-38,-24,10,54),(53,-63,58,10),(108,2,12,100),(98,-58,32,20),
                    (98,42,8,12)]:
        box('Cream paving',x,0,z,w,.12,d,paving,solid=True)
    # Align the return path to the outside of the building and between the rail piers.
    for x in range(-106,-45,5):
        box('Paver seam',x,.065,32,.04,.012,12,'DCC7A4')
    for z in range(-67,-41,5):
        box('Paver seam',14,.065,z,22,.012,.04,'DCC7A4')
    for x,z in [(-91,40),(-116,17),(-117,-13),(-85,-49),(-58,-72),
                (-11,-68),(32,-62),(72,-62),(117,-42),(119,7),(118,47)]:
        mesh('tree',x,0,z,14,18,13,x*7)
        post('Trunk',x,3,z,6,1.8,wood,solid=True)
    for x,z in [(-81,21),(-66,21),(-81,42),(-116,33),(-116,-29),(-76,-73),
                (-20,-72),(15,-70),(33,-55),(83,15),(84,38),(84,-11),
                (120,28),(119,-22),(59,-55),(-17,-28),(10,-28)]:
        rounded('Planting bed',x,.21,z,13,.54,5,1.95,'B9CD89')
        for i in range(7):
            u=x+(i-3)*1.68
            ball('Foliage',u,1.15,z+sin(i),2.97,2.1+.71*cos(i),2.88,leaves[i%4])
            if i%2:
                ball('Bloom',u,2.12,z+sin(i)+.55,.63,.56,.6,cream if i==3 else yellow)
    for x,z in [(-67,39),(-97,25),(-99,-29),(-42,-47),(21,-48),(95,34)]:
        post('Bollard',x,1.35,z,2.7,.48,iron,solid=True)
        post('Lantern',x,2.83,z,.52,.48,glow,mat='Neon',light=(.75,12,'FFC483'))
        post('Cap',x,3.14,z,.1,.55,iron)
    for x,z,yaw in [(-78,39,0),(16,-68,180),(94,24,90)]:
        mesh('bench',x,0,z,7,3.4,2.5,yaw)
        for j in (-1,1):
            box('Park seat',x+1.52*j*cos(radians(yaw)),1.49,z-1.52*j*sin(radians(yaw)),
                2.6,.34,2,oak,angle=(yaw,),solid=True,alpha=1,cls='Seat')
    group('11 Taman Literasi/Wayfinding')
    box('Monument',-56,5.45,25,1.1,10.9,5.8,iron,solid=True)
    box('Stone base',-56,1,25,1.18,2,5.88,cream)
    for text,y,h,fg in [('Taman',7.25,1.34,white),('Literasi',5.94,1.28,white),
                        ('Vidly',4.69,1.13,yellow),('DEK MRT  >',3.13,.82,white)]:
        sign(text,-55.4,y,25,4.92,h,fg,None,90)
    ball('Sun',-55.4,9.36,25,.12,2.16,2.16,cream)
    for j in (-1,1):
        box('Book',-55.3,9.22,25+j*.32,.09,1.03,.48,iron,angle=(j*13,))

    def rail(a,b):
        # Handrails and midrails follow each slope. Only the raised walk has railings.
        def lifted(pt,h):
            return pt[0],pt[1]+h,pt[2]
        for h in (1.24,2.27,3.6):
            rod('Guard rail',lifted(a,h),lifted(b,h),.17 if h<3 else .26,iron,solid=True)
        n=max(1,round(dist(a,b)/2.35))
        for i in range(n+1):
            x,y,z=[u+(v-u)*i/n for u,v in zip(a,b)]
            post('Baluster',x,y+1.74,z,3.72,.15,iron)

    def flight(x,y,z,dx,dz,steps,rise):
        # One-stud treads. The deck and first/last risers meet without a gap.
        for i in range(steps):
            h=y+rise*(i+1)/steps
            box('Oak step',x+dx*(i+.5),h-.4,z+dz*(i+.5),
                1 if dx else 10.2,.8,10.2 if dx else 1,'AA6941' if i%2 else 'B5784D',
                mat='Wood',solid=True)
        for s in (-5.17,5.17):
            a=(x+s*abs(dz),y,z+s*abs(dx))
            b=(a[0]+dx*steps,y+rise,a[2]+dz*steps)
            rail(a,b)
            for h in (-.86,-.24,.38):
                rod('White stringer',(a[0],y+h,a[2]),(b[0],y+rise+h,b[2]),.72,white,True,solid=True)
        rod('Soffit',(x,y-.73,z),(x+dx*steps,y+rise-.73,z+dz*steps),.8,white,True)

    def deck(x,y,z,w,d):
        box('Ivory fascia',x,y-.78,z,w,1.12,d,white,solid=True)
        box('Timber deck',x,y-.11,z,w,.22,d,oak,mat='Wood',solid=True)

    group('11 Taman Literasi/West stairs')
    flight(-104,0,26,0,-1,40,24)
    deck(-98,24,-20,24,12)
    rail((-109.5,24,-14),(-109.5,24,-25.5))
    rail((-109.5,24,-25.5),(-86,24,-25.5))
    rail((-98.83,24,-14.5),(-86,24,-14.5))
    flight(-86,24,-20,1,0,18,11)
    group('11 Taman Literasi/MRT crossing')
    deck(-62,35,-38,12,48)
    rail((-67.5,35,-25.17),(-67.5,35,-61.5))
    rail((-56.5,35,-14.5),(-56.5,35,-50.83))
    for z in (-14.5,-61.5):
        rail((-67.5,35,z),(-56.5,35,z))
    for z in (-28,-48):
        for x in (-66,-58):
            post('Bridge pier',x,16.88,z,33.76,1.25,white,solid=True)
    group('11 Taman Literasi/North stairs')
    flight(-56,35,-56,1,0,60,-35)
    for x,z,h in [(-108,-24,24),(-88,-24,24),(-88,-16,24),(-104,6,12),
                  (-38,-56,24),(-18,-56,12.3)]:
        post('Support',x,h/2-.45,z,h-.9,1.44,white,solid=True)
    for x,y,z in [(-97,24,-25.5),(-67.5,35,-31),(-56.5,35,-44),(-56,35,-61.5)]:
        post('Marker',x,y+3.91,z,.47,.43,glow,mat='Neon',light=(.55,10,'FFD6A3'))

def boundaries():
    def fence_run_x(z, x0, x1):
        length = x1 - x0
        xc = (x0 + x1) / 2
        box('South plinth', xc, .5, z, length, 1.0, 1.65, clay, solid=True)
        box('South wall', xc, 2.6, z, length, 3.2, 1.6, cream, solid=True, mat='Plaster')
        box('South coping', xc, 4.3, z, length, .28, 1.85, oak, solid=True)
        box('Acoustic glass', xc, 7.85, z, length, 7.1, .32, 'C5E2E6', solid=True, alpha=.55)
        box('Pergola beam', xc, 11.6, z, length + 1.2, .78, 1.9, oak, solid=True)
        box('Mid rail', xc, 7.9, z, length, .28, .95, ink, solid=True)
        x = x0 + 1.4
        while x < x1 - .6:
            box('Wood slat', x, 7.85, z, .44, 7.0, .68, wood, solid=True)
            x += 2.8
        steps = max(2, int(round(length / 16.5)))
        for i in range(steps + 1):
            px = x0 + i * length / steps
            post('Boulevard pier', px, 6.0, z, 12.0, 2.1, white, solid=True, mat='Plaster')
            post('Pier cap', px, 12.18, z, .38, 2.38, clay, solid=True)
            if i % 2 == 1 and abs(px - 20) > 10 and abs(px - (-24)) > 8:
                ball('Boulevard lantern', px, 12.85, z, 1.05, 1.05, 1.05, glow, mat='Neon',
                     light=(.75, 18, 'FFD49B'))
        # Lush puffy park hedges along the outer (+Z) boulevard edge
        x = x0 + 3.0
        idx = 0
        while x < x1 - 2.0:
            ball('Park hedge', x, 2.6 + .35 * sin(idx), z + 2.2, 4.4, 4.8 + .7 * cos(idx), 3.6,
                 leaves[idx % 4], solid=True)
            x += 3.9
            idx += 1

    # 3. Street Gates: Blok M Pedestrian Zone archways blocking both ends of the asphalt street
    group('10 Boundaries/Street Gates')
    for x in (-74, 74):
        inward = 1 if x < 0 else -1
        yaw = 90 if x < 0 else -90
        for pz in (59.2, 80.5):
            post('Gate tower', x, 7.25, pz, 14.5, 2.6, white, solid=True, mat='Plaster')
            post('Tower base', x, 1.2, pz, 2.4, 2.9, blue, solid=True)
            post('Tower cap', x, 14.75, pz, .55, 2.95, yellow, solid=True)
        # Overhead pedestrian zone arch beam
        rounded('Gate arch', x, 13.6, 69.85, 2.2, 2.4, 23.8, .55, blue, True)
        box('Arch stripe', x + inward * .98, 12.65, 69.85, .28, .42, 21.6, yellow)
        sign('BLOK M PEDESTRIAN', x + inward * 1.16, 13.65, 69.85, 18.2, 1.55, white, blue, yaw=yaw)
        # Closed wood-slat & visible frosted-acrylic street barrier (11.4 studs solid)
        box('Barrier glass', x, 5.7, 69.85, .36, 11.4, 21.3, 'C5E2E6', solid=True, alpha=.45)
        box('Barrier base', x, 1.4, 69.85, 1.5, 2.8, 21.3, cream, solid=True, mat='Plaster')
        box('Barrier rail', x, 6.2, 69.85, 1.1, .55, 21.3, blue, solid=True)
        box('Barrier top', x, 11.2, 69.85, 1.35, .65, 21.3, yellow, solid=True)
        for j in range(9):
            sz = 61.1 + j * 2.18
            box('Gate slat', x, 6.9, sz, .72, 8.6, .48, oak, solid=True)
        # Cute chibi striped road bollards + chunky planters on the street side
        for j in range(5):
            bz = 62.0 + j * 3.9
            post('Bollard', x + inward * 2.3, 1.5, bz, 3.0, .95, red, solid=True)
            post('Bollard stripe', x + inward * 2.3, 1.95, bz, .55, 1.0, white)
            ball('Bollard cap', x + inward * 2.3, 3.0, bz, .98, .65, .98, red)
        for pz in (60.6, 79.1):
            rounded('Gate planter', x + inward * 2.8, 1.1, pz, 2.6, 2.2, 2.8, .45, clay, True)
            ball('Gate shrub', x + inward * 2.8, 2.9, pz, 3.0, 2.6, 3.0, leaves[1 if pz < 70 else 2], solid=True)

    # 4. South Boulevard Park Wall & Promenade (z = 80.5, behind the asphalt street)
    group('10 Boundaries/South Boulevard')
    box('South sidewalk', 0, -.56, 84.5, 194, 1.0, 9.0, 'E3CEB6', solid=True)
    fence_run_x(80.5, -74, 74)
    for i, tx in enumerate((-56, -40, -4, 42, 58)):
        mesh('tree', tx, .05, 90.0, 16, 20, 15, i * 47)

    # 5. Hero Feature: Halte Blok M (chibi bus shelter facing -Z toward the agency)
    group('10 Boundaries/Halte Blok M')
    hx, hz = 20.0, 77.6
    rounded('Shelter floor', hx, .22, hz, 16.4, .44, 5.2, .6, cream, True)
    for s in (-1, 1):
        post('Shelter post', hx + s * 7.2, 5.5, hz - 1.9, 10.6, .75, blue, solid=True)
        post('Shelter rear post', hx + s * 7.2, 6.8, hz + 2.1, 13.2, .85, blue, solid=True)
    # Chunky blue & yellow scalloped shelter canopy + tall rear trellis screen (anti-parkour)
    rounded('Shelter roof', hx, 11.2, hz, 17.6, 1.1, 6.4, .55, blue, True)
    box('Shelter backstop', hx, 13.8, 80.5, 18.2, 4.8, 1.2, wood, solid=True)
    box('Shelter rear cap', hx, 16.3, 80.5, 18.6, .5, 1.6, oak, solid=True)
    for i in range(11):
        ball('Shelter scallop', hx - 7.5 + i * 1.5, 10.62, hz - 3.05, 1.55, 1.1, .65, yellow if i % 2 else blue)
    sign('HALTE BLOK M', hx, 11.25, hz - 3.24, 10.6, .88, white, blue, yaw=180)
    # Bench & glowing route map inside shelter
    mesh('bench', hx - 1.8, .44, hz + .5, 8.6, 3.3, 2.6, 0)
    box('Shelter seat', hx - 1.8, 1.95, hz + .5, 8.0, .35, 1.8, blue, solid=True, cls='Seat', alpha=1)
    box('Route board', hx + 4.8, 4.6, hz + 1.95, 3.6, 4.2, .24, white, solid=True)
    sign('BLOK M - SCBD', hx + 4.8, 6.1, hz + 1.8, 3.2, .62, white, blue, yaw=180)
    box('Map accent', hx + 4.8, 4.1, hz + 1.81, 2.8, 2.2, .06, mint)
    box('Shelter lamp', hx, 10.55, hz, 8.0, .18, .46, glow, mat='Neon', light=(.9, 18, 'FFE2AE'))

    # 6. Hero Feature: Blok M Indie Zine Kiosk Facade (facing -Z toward the agency)
    group('10 Boundaries/Blok M Zine Kiosk')
    kx, kz = -24.0, 77.9
    rounded('Kiosk body', kx, 6.4, kz + .9, 13.4, 12.8, 3.6, .55, clay, True)
    rounded('Kiosk roof', kx, 13.6, kz + .6, 14.6, 1.8, 4.8, .75, red, True)
    rounded('Kiosk ridge', kx, 14.8, kz + .8, 13.2, 1.1, 3.0, .5, yellow, True)
    box('Kiosk counter', kx, 2.0, kz - .95, 12.6, 3.8, .65, cream, solid=True, mat='Plaster')
    box('Kiosk sill', kx, 3.98, kz - 1.0, 13.0, .32, .85, oak, solid=True)
    box('Display back', kx, 6.3, kz - .94, 10.6, 4.2, .12, 'FFF3DC')
    glass(kx, 6.3, kz - 1.24, 10.6, 4.2, .12, alpha=.68)
    for i in range(9):
        box('Zine', kx - 4.4 + i * 1.1, 5.3 + (i % 2) * 1.5, kz - 1.08, .75, 1.1, .16,
            [red, blue, yellow, violet, mint][i % 5])
    # Scalloped red & cream mini kiosk awning
    box('Kiosk awning', kx, 9.15, kz - 1.8, 13.6, .65, 2.6, red, angle=(0, -14))
    for i in range(9):
        ball('Kiosk scallop', kx - 5.6 + i * 1.4, 8.65, kz - 3.05, 1.45, 1.0, .6, cream if i % 2 else red)
    sign('BLOK M ZINE', kx, 11.2, kz - .95, 9.2, 1.05, white, dark, yaw=180)
    box('Kiosk glow', kx, 8.15, kz - .7, 8.8, .18, .3, glow, mat='Neon', light=(.75, 15, 'FFDCA8'))

def world_border_and_city():
    # Physical diegetic world border around the full expanded Taman Literasi footprint (0 invisible blocks)
    # + 360-degree Blok M / Melawai surrounding buildings & skyline towers.
    def border_run_z(x, z0, z1, inward):
        length = z1 - z0
        zc = (z0 + z1) / 2
        box('Border plinth', x, .5, zc, 1.65, 1.0, length, clay, solid=True)
        box('Border wall', x, 2.65, zc, 1.6, 3.3, length, cream, solid=True, mat='Plaster')
        box('Border coping', x, 4.42, zc, 1.85, .28, length, oak, solid=True)
        # Visible architectural frosted glass + warm oak vertical slats up to 11.8 studs (flush & unjumpable)
        box('Border glass', x, 8.05, zc, .32, 7.2, length, 'C5E2E6', solid=True, alpha=.48)
        box('Border beam', x, 11.85, zc, 1.88, .76, length + 1.2, oak, solid=True)
        box('Border rail', x, 8.1, zc, .92, .26, length, ink, solid=True)
        z = z0 + 2.0
        while z < z1 - 1.0:
            box('Border slat', x, 8.05, z, .62, 7.1, .42, wood, solid=True)
            z += 4.2
        steps = max(2, int(round(length / 22.0)))
        for i in range(steps + 1):
            pz = z0 + i * length / steps
            post('Border pier', x, 6.1, pz, 12.2, 2.05, white, solid=True, mat='Plaster')
            post('Border cap', x, 12.35, pz, .38, 2.35, clay, solid=True)
            if i % 2 == 1:
                ball('Border lantern', x + inward * .45, 12.95, pz, .95, .95, .95, glow, mat='Neon')

    def border_run_x(z, x0, x1, inward_z):
        length = x1 - x0
        xc = (x0 + x1) / 2
        box('Border plinth', xc, .5, z, length, 1.0, 1.65, clay, solid=True)
        box('Border wall', xc, 2.65, z, length, 3.3, 1.6, cream, solid=True, mat='Plaster')
        box('Border coping', xc, 4.42, z, length, .28, 1.85, oak, solid=True)
        box('Border glass', xc, 8.05, z, length, 7.2, .32, 'C5E2E6', solid=True, alpha=.48)
        box('Border beam', xc, 11.85, z, length + 1.2, .76, 1.88, oak, solid=True)
        box('Border rail', xc, 8.1, z, length, .26, .92, ink, solid=True)
        x = x0 + 2.0
        while x < x1 - 1.0:
            box('Border slat', x, 8.05, z, .42, 7.1, .62, wood, solid=True)
            x += 4.2
        steps = max(2, int(round(length / 24.0)))
        for i in range(steps + 1):
            px = x0 + i * length / steps
            post('Border pier', px, 6.1, z, 12.2, 2.05, white, solid=True, mat='Plaster')
            post('Border cap', px, 12.35, z, .38, 2.35, clay, solid=True)
            if i % 2 == 1:
                ball('Border lantern', px, 12.95, z + inward_z * .45, .95, .95, .95, glow, mat='Neon')

    # 1. Closed Physical Perimeter around full expanded world (preserves 100% playable Taman Literasi!)
    group('10 Boundaries/Outer Park Border')
    border_run_z(-133.8, -74.8, 60.2, 1)    # West edge of West lawn
    border_run_z(133.8, -74.8, 60.2, -1)    # East edge of East lawn
    border_run_x(-74.8, -133.8, 133.8, 1)   # North edge of North lawn
    border_run_x(60.2, -133.8, -73.2, -1)   # South-West return joining West Street Gate
    border_run_x(60.2, 73.2, 133.8, -1)     # South-East return joining East Street Gate

    # 2. Outer City Ground Apron (eliminates floating void cracks beneath surrounding buildings)
    group('12 Surrounding Buildings/City Ground')
    for cx, cz, w, d in [
        (-174, 10, 82, 250), (174, 10, 82, 250),
        (0, -104, 430, 60), (0, 114, 430, 68),
        (-104, 71, 60, 22), (104, 71, 60, 22),
    ]:
        box('City apron', cx, -.68, cz, w, 1.0, d, 'D8C7B2', solid=True)

    # 3. Stylized Blok M / Melawai Shophouses & Creative Lofts
    def shophouse(cx, cz, w, h, d, body_c, podium_c, awning_c, facing, title=''):
        # facing: '+X' (West side), '-X' (East side), '-Z' (South side)
        yaw = {'+X': 90, '-X': -90, '-Z': 180, '+Z': 0}[facing]
        # Ground-floor podium + upper plaster body + soft roof cornice + parapet
        pod_h = 10.5
        box('Podium', cx, pod_h / 2, cz, w, pod_h, d, podium_c, solid=True, mat='Plaster')
        box('Upper body', cx, pod_h + (h - pod_h) / 2, cz, w - .4, h - pod_h, d - .4, body_c, solid=True, mat='Plaster')
        box('Cornice', cx, h + .45, cz, w + .9, .95, d + .9, white)
        box('Roof cap', cx, h + 1.25, cz, w + .2, .75, d + .2, wood)
        box('Penthouse', cx, h + 2.8, cz, w * .45, 2.5, d * .45, cream)

        # Street-facing facade details: shopfront window, awning, multi-story warm/glass windows & sign
        front_off = (w / 2 + .12) if facing in ('+X', '-X') else (d / 2 + .12)
        span = d if facing in ('+X', '-X') else w
        fx, fz = cx, cz
        if facing == '+X': fx = cx + front_off
        elif facing == '-X': fx = cx - front_off
        elif facing == '-Z': fz = cz - front_off
        else: fz = cz + front_off

        def fpos(along, y, out=0.0):
            if facing == '+X': return (fx + out, y, cz + along)
            if facing == '-X': return (fx - out, y, cz - along)
            if facing == '-Z': return (cx - along, y, fz - out)
            return (cx + along, y, fz + out)

        def fdims(along_w, y_h, thick):
            return (thick, y_h, along_w) if facing in ('+X', '-X') else (along_w, y_h, thick)

        # Ground floor showcase window & warm interior glow
        box('Shopfront glass', *fpos(0, 5.0, .06), *fdims(span * .76, 6.2, .22), '7CA9B8', alpha=.35)
        box('Shopfront glow', *fpos(0, 5.0, -.08), *fdims(span * .70, 5.4, .18), 'FFD99B', mat='Neon')
        # Angled fabric awning above shopfront
        box('Shop awning', *fpos(0, 9.6, 1.35), *fdims(span * .84, .65, 2.8), awning_c, mat='Fabric')
        box('Awning lip', *fpos(0, 9.15, 2.65), *fdims(span * .84, .55, .28), white, mat='Fabric')
        # Upper floors ribbon/bay windows (mix of sunset reflection glass & cozy lit amber panes)
        floors = max(1, int((h - 12) // 7.5))
        cols = max(2, int(span // 6.5))
        for fl in range(floors):
            wy = 14.5 + fl * 7.2
            if wy > h - 3.2:
                break
            box('Floor band', *fpos(0, wy - 2.6, .08), *fdims(span + .15, .42, .35), oak)
            for ci in range(cols):
                along = -span * .34 + ci * (span * .68 / max(1, cols - 1))
                lit = (fl + ci + int(abs(cx + cz))) % 3 == 0
                box('Window frame', *fpos(along, wy, .06), *fdims(3.5, 4.0, .24), ink)
                box('Window pane', *fpos(along, wy, .14), *fdims(3.0, 3.4, .12),
                    'FFD694' if lit else '84A8B8', mat='Neon' if lit else 'SmoothPlastic')
        if title:
            sign(title, *fpos(0, 11.4, .22), min(span * .68, 12.5), 1.35, white, ink, yaw=yaw)

    # West District Shophouses (lined cleanly behind West border at X=-148, facing +X)
    group('12 Surrounding Buildings/West District')
    west_specs = [
        (-148, -60, 20, 32, 24, 'F5E2CA', clay, blue, 'MELAWAI BOOKS'),
        (-148, -14, 20, 26, 22, 'D4E1D6', 'E9CEAD', red, 'KOPI MELAWAI'),
        (-148, 12,  20, 38, 22, 'EFE0CE', 'C98B6B', yellow, 'RECORD SHOP'),
        (-148, 36,  20, 28, 22, 'D8D4E6', cream, blue, 'BLOK M GALLERY'),
        (-148, 58,  20, 34, 20, 'F1D8C2', clay, red, 'STUDIO 09'),
    ]
    for cx, cz, w, h, d, bc, pc, ac, ttl in west_specs:
        shophouse(cx, cz, w, h, d, bc, pc, ac, '+X', ttl)
    # South-West corner building behind SW border wall (facing -Z)
    shophouse(-104, 72, 34, 30, 18, 'F0DEC6', clay, yellow, '-Z', 'MELAWAI BAKERY')

    # East District Shophouses (lined cleanly behind East border at X=+148, facing -X)
    group('12 Surrounding Buildings/East District')
    east_specs = [
        (148, -60, 20, 34, 24, 'EFE0CE', clay, blue, 'M BLOC HALL'),
        (148, -14, 20, 28, 22, 'F4DFC8', 'D8B696', yellow, 'VINYL & TEA'),
        (148, 12,  20, 40, 22, 'CFE0D8', cream, red, 'ATELIER 04'),
        (148, 36,  20, 30, 22, 'E8D1C2', 'C98B6B', blue, 'ROASTERY'),
        (148, 58,  20, 36, 20, 'DDD7E8', cream, red, 'INDIE PRESS'),
    ]
    for cx, cz, w, h, d, bc, pc, ac, ttl in east_specs:
        shophouse(cx, cz, w, h, d, bc, pc, ac, '-X', ttl)
    # South-East corner building behind SE border wall (facing -Z)
    shophouse(104, 72, 34, 32, 18, 'D4E2D8', 'E9CEAD', blue, '-Z', 'BLOK M PRINT')

    # MRT Viaduct Portal Arches at West & East border crossings (Z=-38, open above Y=14 for MRT!)
    group('12 Surrounding Buildings/MRT Portals')
    for sx in (-1, 1):
        px = sx * 138
        for sz in (-46.5, -29.5):
            box('Portal tower', px, 20, sz, 11, 40, 6.5, cream, solid=True, mat='Plaster')
            box('Portal trim', px, 39.5, sz, 11.8, 1.4, 7.2, clay)
        box('Portal lintel', px, 35.5, -38, 11.4, 7.2, 23.5, cream, solid=True, mat='Plaster')
        box('Portal stripe', px - sx * 5.8, 35.5, -38, .3, 1.2, 21.5, mint)
        sign('MRT BLOK M', px - sx * 5.9, 36.2, -38, 13.5, 1.5, white, blue, yaw=90 if sx < 0 else -90)

    # South District Buildings (across Jalan Blok M behind South Boulevard, Halte & Zine Kiosk, facing -Z)
    group('12 Surrounding Buildings/South District')
    south_specs = [
        (-114, 98, 28, 36, 20, 'EFE0CE', clay, red, 'MELAWAI ARCADE'),
        (-76,  98, 30, 44, 20, 'D5E0D8', cream, blue, 'BLOK M PLAZA'),
        (-38,  98, 28, 30, 20, 'F4DFC8', 'D8B696', yellow, 'KEDAI BUKU'),
        (0,    98, 32, 48, 22, 'DCD8E6', clay, blue, 'MELAWAI HOUSE'),
        (38,   98, 28, 34, 20, 'F0D9C4', cream, red, 'KOPI SELATAN'),
        (76,   98, 30, 42, 20, 'CEE0DA', 'C98B6B', yellow, 'M BLOC MARKET'),
        (114,  98, 28, 36, 20, 'EFE2CE', clay, blue, 'MELAWAI ART'),
    ]
    for cx, cz, w, h, d, bc, pc, ac, ttl in south_specs:
        shophouse(cx, cz, w, h, d, bc, pc, ac, '-Z', ttl)

    # 4. 360-Degree Distant Pastel Jakarta / SCBD Skyline Ring (West, East, South & North corners)
    group('12 Surrounding Buildings/Outer Skyline')
    sky_pal = ['C3C9D8', 'D6CDCA', 'A2C3CD', 'E5BFAD', 'D4D1DC']
    def sky_tower(tx, tz, w, h, d, col, face_axis):
        rounded('Sky tower', tx, h / 2, tz, w, h, d, 1.6, col)
        for y in range(10, h - 2, 7):
            if face_axis == 'X':
                box('Sky window', tx + (w / 2 + .08 if tx < 0 else -w / 2 - .08), y, tz, .18, 3.0, d * .78, '86A5B4')
            else:
                box('Sky window', tx, y, tz + (d / 2 + .08 if tz < 0 else -d / 2 - .08), w * .78, 3.0, .18, '86A5B4')

    for i, tz in enumerate(range(-68, 96, 26)):
        sky_tower(-182, tz, 22, 50 + (i * 13) % 34, 20, sky_pal[i % 5], 'X')
        sky_tower(182, tz, 22, 54 + (i * 17) % 32, 20, sky_pal[(i + 2) % 5], 'X')
    for i, tx in enumerate(range(-155, 160, 31)):
        sky_tower(tx, 128, 24, 48 + (i * 11) % 38, 22, sky_pal[(i + 1) % 5], 'Z')
    for sx in (-1, 1):
        sky_tower(sx * 187, -86, 22, 64, 24, sky_pal[0 if sx < 0 else 3], 'Z')

shell()
cafe()
studio()
lounge()
frontage()
district()
boundaries()
literacy_park()
world_border_and_city()

if __name__ == '__main__':
    (OUT/'vidly.json').write_text(json.dumps(parts,separators=(',',':')),encoding='utf8')
    print(len(parts),'parts')
