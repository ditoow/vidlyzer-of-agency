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

def cup(x,y,z,c):
    mesh('mug',x,y,z,.94,.53,.77,180)

def chair(x,y,z,yaw,c,office=False):
    box('Seat',x,y+1.52,z,2,.36,1.89,c,angle=(yaw,),solid=True,cls='Seat',alpha=1)
    if not office:
        mesh('chair',x,y,z,2.1,3.5,2.35,yaw)
        return
    a=radians(yaw)
    ball('Swivel seat',x,y+1.53,z,2.56,.67,2.52,c,mat='Fabric')
    ball('Backrest',x+sin(a),y+2.63,z+cos(a),2.55,2.64,.72,c,angle=(yaw,-9),mat='Fabric')
    post('Swivel',x,y+.72,z,1.35,.34,ink)
    for angle in (0,60,120):
        box('Caster base',x,y+.17,z,2.15,.23,.22,ink,angle=(angle,))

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
    post('Diffuser',x,y-.625,z,.07,1.47,glow,mat='Neon',light=(.62,15,'FFD8A1'))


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
                box('Strip',x,y-.84,z,8,.15,.48,glow,mat='Neon',light=(.55,20,'FFEAD2'))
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

def sharing(path,x,y,z):
    group(path)
    rounded('Community table',x,y+2.72,z,22,.48,5.8,.78,oak,True)
    for j in (-1,1):
        box('Trestle',x+j*8,y+1.27,z,.52,2.54,4.46,wood,solid=True)
        mesh('lamp',x+j*6,y+2.96,z,1.46,1.84,1.46)
    for i in range(-2,3):
        u=x+i*4.2
        for s in (-1,1):
            chair(u,y,z+s*4,0 if s==1 else 180,red)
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
    for i,(x,z) in enumerate([(-7,-4),(6,-4),(14,-15),(-26,31),(-9,31),(10,34),(25,35)]):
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
    post('Lamp',x-2.22,20.89,z-.61,.1,.81,glow,mat='Neon')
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
    sharing('04 Studio/Team for 10',-2,19,-12)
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
    box('Underlight',20.6,19.19,6.42,19.32,.13,.09,glow,mat='Neon')
    box('Underlight',10.31,19.19,13.7,.09,.13,13.4,glow,mat='Neon')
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
        post('Spot lens',x,35.36,11,.08,.74,glow,mat='Neon',light=(2,19,'FFDFAB'))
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
    box('Screen',-2,24.76,4.77,10.13,6,.13,'5843B8',mat='Neon',light=(.38,11,'DDAAFF'))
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
    mesh('lamp',4,21.43,4.5,1.56,2,1.56)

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
            ball('Festoon',b[0],b[1]-.36,b[2],.56,.6,.56,glow,mat='Neon')
    for x,z in [(-29,43),(-13,41),(15,42),(29,43),(2,24),(17,24),(-28,24)]:
        pot(x,.15,z,1.28)
    for i in (-1,1):
        box('A-frame',-6,2.64,42+i*.69,3.89,5.24,.28,wood,angle=(0,-i*16))
    sign('OPEN',-6,3.05,43.12,3.63,1.51,white,red)
    sign('08  -  22',-6,1.65,43.5,3.63,1.28,white,red)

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
        ball('Glow',x,11.84,52,.38,.38,.38,glow,alpha=1,light=(1.3,17,'FFCC94'))
    rounded('Pond',-41,.14,19,13,.43,13,2,cream,True)
    rounded('Water',-41,.39,19,12,.11,12,2,'75CBCD')
    for i in range(9):
        post('Lily',rng.uniform(-45,-37),.49,rng.uniform(15,23),.07,1.35,leaves[i%4])
    for x in (-57,57):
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

shell()
cafe()
studio()
lounge()
frontage()
district()

if __name__ == '__main__':
    (OUT/'vidly.json').write_text(json.dumps(parts,separators=(',',':')),encoding='utf8')
    print(len(parts),'parts')
