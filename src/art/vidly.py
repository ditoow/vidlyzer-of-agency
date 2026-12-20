"""Generate the editable Vidlyzer scene. Coordinates in studs, +Z faces the street."""
from math import cos, sin, radians, sqrt, pi, atan2, degrees, dist
from pathlib import Path
import json
import random

OUT = Path(__file__).resolve().parents[2] / 'target'
OUT.mkdir(exist_ok=True)
rng = random.Random(48)
parts = []
ink, dark, cream, white = '4A352F', '30273C', 'FFEBCB', 'FFF9EC'
oak, wood, teak, clay = 'E7AB69', 'BB7042', '935336', 'DD693F'
red, blue, yellow, mint = 'F54B30', '2352C9', 'FFBB14', '9AD9C4'
violet, lime, pink, glow = '8338EC', 'C4F135', 'F62685', 'FFE4A0'
leaves = ['267557','469865','78B857','ABCC64']
origin = (0, 1.14, -41)
area = ''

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

def pot(x,y,z,s=1,c=cream):
    post('Planter',x,y+.64*s,z,1.28*s,1.62*s,c,solid=s>=1)
    post('Lip',x,y+1.24*s,z,.23*s,1.8*s,c)
    post('Soil',x,y+1.37*s,z,.05*s,1.54*s,ink)
    for i in range(9):
        a=i*2.4
        r=(.95 if i<5 else .53)*s
        u,v=x+cos(a)*r,z+sin(a)*r
        top=y+(2.3+i*.25+rng.random()*.4)*s
        rod('Stem',(x,y+1.3*s,z),(u,top,v),.075*s,leaves[0])
        ball('Leaf',u,top,v,.94*s,1.84*s,.36*s,leaves[i%4],
             angle=(-degrees(a),0,-55 if i<5 else -23))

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
    post('Drop',x,y+1.8,z,3.6,.085,ink)
    post('Socket',x,y+.42,z,.63,.49,ink)
    ball('Bell',x,y,z,2.15,1.22,2.15,c)
    post('Shade',x,y-.26,z,.2,2.38,c)
    post('Diffuser',x,y-.54,z,.07,1.47,glow,mat='Neon',light=(.42,13,'FFD8A1'))

def shell():
    group('01 Structure/Ground')
    box('Cafe 40x32',0,-.42,0,40,.84,32,'DEC3A4',solid=True)
    box('Back wall',0,7.55,-15.78,40,15.1,.44,cream,solid=True)
    box('West wall',-19.78,7.55,0,.44,15.1,32,cream,solid=True)
    for x in (-19.45,19.45):
        for z in (-15.45,0,15.45):
            box('Pier',x,7.6,z,1.1,15.2,1.1,white,solid=True)
            box('Plinth',x,1.17,z,1.15,2.34,1.15,clay)
    for x in (-16,-12,-8,-4,0,4,8,12,16):
        box('Grout',x,.007,0,.03,.014,32,'B2947D')
    for z in range(-12,16,4):
        box('Grout',0,.008,z,40,.016,.03,'B2947D')
    for z in range(-4,16,2):
        box('Queue pavers',-10,.025,z+1,5.9,.04,1.96,cream)
        for x in (-12.84,-7.16):
            box('Inlay',x,.052,z+1,.13,.02,1.96,clay)
    for z in (0,6,12):
        for a in (-1,1):
            box('Chevron',-10+a*.37,.062,z,.97,.02,.22,clay,angle=(-a*36,))
    group('01 Structure/Mezzanine')
    # True stair opening. Landing at the back and a walkable strip along the east wall.
    for x,z,w,d in [(-5,0,30,32),(19,0,2,32),(14,-13.5,8,5),(14,10.5,8,11)]:
        box('Studio slab',x,15.54,z,w,.92,d,oak,solid=True,mat='Wood')
    for z in range(-15,16,2):
        box('Parquet joint',-5 if -11<=z<=5 else 0,16.006,z,30 if -11<=z<=5 else 40,.012,.032,wood)
    box('Gallery',0,23.6,-15.78,40,15.2,.44,'FFF0D7',solid=True)
    for x in (-19.7,19.7):
        box('Spandrel',x,17,0,.6,2,32,mint,solid=True)
        glass(x,24.5,0,.14,13,32)
        for z in range(-16,17,4):
            box('Side mullion',x,24.5,z,.4,13,.24,ink)
        for y in (18,27.8,30.9):
            box('Transom',x,y,0,.43,.26,32,ink)
    box('Apron',0,17,15.7,40,2,.6,cream,solid=True)
    glass(0,24.5,15.7,40,13,.12,alpha=.86)
    for x in range(-20,21,4):
        box('Window grille',x,24.5,15.72,.23,13,.32,ink)
    for y in (18,27.8,30.9):
        box('Transom',0,y,15.72,40,.27,.38,ink)
    for x in (-19.44,19.44):
        for z in (-15.55,15.55):
            box('Corner pier',x,24,z,1.16,16,1.16,white,solid=True)
    box('Roof',0,31.57,0,42,1,34,cream,solid=True)
    box('Shadow line',0,32.12,0,42.4,.18,34.4,ink)
    box('Fascia',0,32.65,0,42.5,.9,34.5,white)
    box('Roof cap',0,33.16,0,42.8,.18,34.8,wood)
    for y in (14.95,30.93):
        group('01 Structure/Exposed ceiling')
        for z in (-12,-4,4,12):
            box('Joist',-5 if y<16 and -11<z<6 else 0,y-.23,z,
                30 if y<16 and -11<z<6 else 39,.46,.38,ink)
        for x,c in ((-15,red),(-14.35,ink),(6,red)):
            rod('Conduit',(x,y-.85,-15.5),(x,y-.85,15.5),.32,c)
            for z in (-12,-4,4,12):
                box('Clamp',x,y-.53,z,.44,.86,.14,ink)
        for x in (-8,2):
            for z in (-8,7):
                box('Linear light',x,y-.57,z,6,.16,.42,glow,mat='Neon',light=(.34,16,'FFE3BE'))
    group('01 Structure/Sunflower stairs')
    for i in range(24):
        z=9-(i+.5)*20/24
        h=(i+1)*16/24
        box('Tread %02d'%(i+1),14,h-.38,z,7,.76,.854,yellow,solid=True)
        box('Oak nose',14,h-.056,z+.42,7.06,.112,.09,'FFDC6D')
    for x in (10.56,17.44):
        rod('Stringer',(x,-.26,9),(x,15.74,-11),.48,'E99014',True)
        for i in range(0,25,3):
            box('Baluster',x,1.82+i*2/3,9-i*20/24,.17,3.56,.17,yellow,solid=True)
        for h in (1.88,3.66):
            rod('Rail',(x,h,9),(x,16+h,-11),.23,ink if h>3 else yellow,solid=True)
    for a,b in [((10,-11),(10,5)),((10,5),(18,5)),((18,5),(18,-11))]:
        x,z=(a[0]+b[0])/2,(a[1]+b[1])/2
        glass(x,17.7,z,abs(b[0]-a[0]) or .12,3.4,abs(b[1]-a[1]) or .12)
        rod('Guard rail',(a[0],19.45,a[1]),(b[0],19.45,b[1]),.23,ink,solid=True)
        box('Post',a[0],17.72,a[1],.2,3.44,.2,ink)
    art(13.8,21.85,-15.35,1.02)
    sign('02   /   STUDIO',14,14,-15.39,8,1.24,ink,yellow)

def chair(x,y,z,yaw,c,office=False):
    a=radians(yaw)
    box('Seat',x,y+1.52,z,2.04,.38,1.92,c,angle=(yaw,),solid=True,cls='Seat')
    box('Backrest',x+.92*sin(a),y+2.35,z+.92*cos(a),2.08,1.71,.31,c,angle=(yaw,-8))
    if office:
        post('Swivel',x,y+.78,z,1.35,.34,ink)
        for angle in (0,60,120):
            box('Caster base',x,y+.17,z,2.15,.23,.22,ink,angle=(angle,))
    else:
        for i in (-1,1):
            for j in (-1,1):
                u,v=.7*(i*cos(a)+j*sin(a)),.7*(j*cos(a)-i*sin(a))
                rod('Leg',(x+u,y+1.4,z+v),(x+1.17*u,y+.07,z+1.17*v),.18,ink)

def cup(x,y,z,c):
    post('Mug',x,y+.29,z,.58,.53,c)
    post('Coffee',x,y+.585,z,.025,.43,ink)
    ball('Handle',x+.29,y+.32,z,.25,.31,.14,c)

def cafe_table(i,x,z,outside=False):
    group(('03 Terrace' if outside else '02 Cafe')+'/Bistro %02d'%i)
    y=.12 if outside else .02
    post('Pedestal',x,y+1.3,z,2.6,.43,ink)
    post('Foot',x,y+.1,z,.2,1.92,ink)
    post('Edge',x,y+2.55,z,.34,4.26,ink,solid=True)
    post('Oak top',x,y+2.72,z,.17,4.3,oak if i%2 else cream)
    for j in (-1,1):
        chair(x+j*2.76,y,z,90*j,[red,blue,yellow,mint][(i+j)%4])
    cup(x-.62,y+2.81,z+.25,red)
    pot(x+.54,y+2.81,z-.19,.27,white)

def cafe():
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
    box('Machine',-6.18,4.53,-7.63,4.7,2.1,2,red,solid=True)
    box('Chrome fascia',-6.18,4.46,-6.6,4.46,1.34,.15,ink)
    box('Tray',-6.18,3.66,-6.39,4.54,.17,.72,white)
    box('Cap',-6.18,5.62,-7.63,4.9,.19,2.19,cream)
    for x in (-7.44,-6.18,-4.92):
        ball('Dial',x,4.84,-6.5,.4,.4,.17,cream)
        post('Group head',x,4.44,-6.21,.24,.58,white)
        rod('Handle',(x,4.41,-6.2),(x+.49,4.33,-5.84),.14,ink)
        cup(x,5.72,-7.75,white)
    for x in (-14.8,-13.38):
        post('Grinder',x,4.17,-7.65,1.35,1.12,blue)
        post('Beans',x,5.24,-7.65,.85,.96,ink)
        post('Lid',x,5.7,-7.65,.09,1.08,yellow)
    box('Register',-10,4.27,-7.08,2.01,1.5,.36,ink,angle=(0,-12))
    sign('ORDER',-10,4.29,-6.83,1.86,.59,lime,dark)
    for x in (-15,-10,-5):
        pendant(x,10.19,-6.3,yellow)
    pot(-2.64,3.49,-7.67,.62,blue)
    group('02 Cafe/Wall')
    art(4,7.82,-15.34,1.15)
    box('Banquette',-18.1,.77,4,2.81,1.54,19,clay,solid=True)
    box('Cushion',-18.05,1.71,4,2.85,.36,19,oak)
    box('Upholstery',-19.21,2.82,4,.52,2.42,19,clay)
    for z in (-2,4,10):
        post('Cafe pedestal',-15.22,1.34,z,2.67,.36,ink)
        post('Bistro',-15.22,2.7,z,.27,3.45,cream,solid=True)
        cup(-15.22,2.84,z,blue)
        pendant(-16.8,10.53,z,red)
    for x,z in [(-2,12),(6,-11),(-18,14)]:
        pot(x,0,z,1.14,clay)
    for i,(x,z) in enumerate([(1,-.8),(3,8),(-16,23),(-2,25),(11,23),(11,32)]):
        cafe_table(i+1,x,z,i>=2)

def desk(i,x,z,window=False):
    group('04 Studio/'+('Window bar ' if window else 'Desk ')+str(i))
    s=-1 if window else 1
    c=[blue,red,yellow,blue,red,mint][i-1]
    box('Lip',x,18.57,z,6.53,.29,2.94,ink)
    box('Oak desktop',x,18.76,z,6.6,.32,3,oak,solid=True,mat='Wood')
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
    box('Focus rug',-7,16.026,7,23,.05,15.35,'8BC8B7')
    for i,(x,z) in enumerate([(-14,2),(-6,2),(-14,9),(-6,9),(3,13.45),(11,13.45)]):
        desk(i+1,x,z,i>=4)
    group('04 Studio/Plants')
    for x,z in ((-18,13.4),(17.5,13.4),(7.64,-12),(6.5,3)):
        pot(x,16.06,z,1.07,clay)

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

def frontage():
    group('05 Facade/Marquee')
    box('Belt',0,15.51,16.36,41.7,1.42,1.36,cream)
    box('Belt reveal',0,14.81,16.39,41.86,.16,1.53,ink)
    box('Belt east',20.21,15.52,0,1.22,1.43,32,cream)
    box('Lintel',-2,32.21,17.44,28,2.66,.42,ink)
    sign('AGENCY OF VIDLY',-2,32.24,17.7,26,2.22,white,None)
    for x in (-17.3,13.35):
        for a in range(0,180,45):
            box('Spark',x,32.25,17.77,2.24,.48,.21,lime,angle=(0,0,a))
    for x in (13.2,18.4):
        box('Mount',x,17.88,17,.28,4.8,2,ink)
    box('Lightbox',15.84,17.94,18.4,8.26,7.12,1.26,dark,solid=True)
    box('Magenta rim',15.84,17.94,19.05,8.11,6.94,.24,pink,mat='Neon')
    box('Purple enamel',15.84,17.94,19.22,7.77,6.64,.17,violet)
    logo(15.84,17.94,19.76,2.13)
    group('05 Facade/Window garden')
    for x in (-15,-5,5):
        box('Trough',x,16.95,16.72,9.85,1.13,1.35,teak)
        box('Rim',x,17.51,16.72,9.9,.16,1.44,oak)
        for j in range(12):
            u=x-4.5+j*.82
            ball('Hedge',u,17.8,16.85,1.53,1.11+.36*sin(j),1.24,leaves[(j+1)%4])
            if j%3==0:
                for k in range(3+j%2):
                    ball('Ivy',u+.16*cos(k*3),17.65-k*.38,17.55,.51,.67,.32,leaves[(k+j)%4])
        for j in range(4):
            ball('Bloom',x-3.7+j*2.4,18.21,17.18,.4,.36,.36,[red,cream,yellow,cream][j])
    for z in (2,10):
        sign('V I D L Y',20.94,15.51,z,6.74,1.02,ink,None,90)
    group('05 Facade/Canvas')
    for i,(x,w,c,t) in enumerate([(-10.1,19.6,blue,'VIDLY COFFEE'),(5.58,11.5,yellow,'STUDIO   02')]):
        box('Canvas',x,13.34,18.16,w,.28,5.12,c,angle=(0,26))
        box('Valance',x,11.69,20.43,w,1.19,.23,c)
        sign(t,x,11.73,20.576,w*.78,.92,white if not i else ink,None)
        for k in (-1,1):
            u=x+k*(w/2-.21)
            rod('Seam',(u,14.6,15.91),(u,12.38,20.51),.09,cream)
            rod('Brace',(u,11,15.7),(u,12.12,20.45),.14,ink)
    for x in (-18.41,-17.52,9.47,10.36):
        glass(x,5.73,14.31,.09,11.4,3.44)
        for z in (12.59,16.03):
            box('Folded door',x,5.73,z,.13,11.46,.17,ink)
        for y in (.13,11.36):
            box('Door rail',x,y,14.31,.14,.18,3.52,ink)
    for x in (-.24,10.87):
        box('Column',x,7.46,15.52,.65,14.92,.72,white,solid=True)
    glass(5.35,5.71,15.52,9.95,11.42,.13)
    sign('V I D L Y',5.42,6.47,15.64,8.21,1.94,white,None)
    sign('BREW CLUB',5.42,5.14,15.64,6,.77,white,None)
    for i,c in enumerate((red,yellow,blue)):
        x=2.45+2.84*i
        box('Bench',x,1.72,17.26,2.75,.38,2.36,c,solid=True)
        box('Back',x,2.5,16.29,2.75,1.71,.44,c,angle=(0,-9))
        for z in (16.53,18):
            box('Foot',x,.89,z,.23,1.58,.23,ink)
    group('03 Terrace/Paving')
    box('Deck 40x20',0,-.14,26,40,.48,20,wood,solid=True,mat='Wood')
    for z in range(16,36):
        for x,w in ((-16.5,7),(6.5,27)):
            box('Board',x,.1,z+.5,w,.08,.965,oak if z%3 else 'D1945F',mat='Wood')
    for z in range(16,36,2):
        for x in (-12,-10,-8):
            box('Entry',x,.115,z+1,1.965,.08,1.964,cream)
    group('03 Terrace/Open sign')
    for i in (-1,1):
        box('A frame',-5.05,2.25,31+i*.69,3.48,4.35,.25,ink,angle=(0,-i*16))
    sign('OPEN',-5.05,2.77,32.08,3.17,1.34,white,red)
    sign('08  -  22',-5.05,1.59,32.37,3.17,.99,white,red)
    group('03 Terrace/Lights')
    for x in (-19.63,19.63):
        post('Post',x,5.1,35.2,10.2,.27,ink,solid=True)
        def cable(t):
            return (x,13.47-3.37*t-1.48*sin(pi*t),16+19.2*t)
        for i in range(9):
            a,b=cable(i/9),cable((i+1)/9)
            rod('Cable',a,b,.078,ink)
            post('Socket',*b,.32,.18,ink)
            ball('Festoon',b[0],b[1]-.28,b[2],.44,.48,.44,glow,mat='Neon')
    for x,z in ((-18.2,33),(18.15,33),(-18.27,18.44),(17.88,18.73),(1.64,33.85)):
        pot(x,.15,z,1.32,clay)

def tree(x,z,s):
    post('Kerb',x,.29,z,.56,6.5*s,cream,solid=True)
    post('Moss',x,.6,z,.1,5.94*s,leaves[1])
    post('Trunk',x,4.5*s,z,9*s,1.05*s,teak,solid=True)
    for i in range(7):
        a=i*2.4
        r=(3 if i<5 else 1.45)*s
        u,v=x+cos(a)*r,z+sin(a)*r
        h=(8+i*.98)*s
        rod('Branch',(x,4.3*s,z),(u,h,v),.59*s,teak)
        ball('Canopy',u,h,v,7.2*s,6.8*s,6.5*s,leaves[i//2])
    for i in range(8):
        ball('Shrub',x+cos(i*pi/4)*1.93*s,1.13,z+sin(i*pi/4)*1.93*s,2.5*s,2.02,2.52*s,leaves[i%4])

def district():
    group('06 Blok M/Plaza')
    box('Plaza',0,-.6,6,162,1.08,116,'D5C1AB',solid=True)
    for x in range(-80,81,5):
        box('Joint',x,-.052,6,.052,.014,116,'AC9888')
    for z in range(-49,64,5):
        box('Joint',0,-.051,z,162,.014,.052,'AC9888')
    box('Road',0,-.4,55,162,.63,18,'736D76',solid=True)
    for x in range(-78,79,9):
        box('Lane',x,-.066,55,4.2,.025,.23,cream)
    for i in range(8):
        box('Crossing',-10,-.055,47+i*2.18,8,.028,1.17,white)
    for x,z,s in [(-29,30,1.38),(34,28,1.19),(-27,4,1.2),(30,-11,1.46),
                  (-37,-18,1.47),(42,11,1.2),(-48,35,1.56),(55,36,1.44)]:
        tree(x,z,s)
    for x in (-25,24,-51,51):
        post('Lamp post',x,5.68,42,11.42,.31,ink,solid=True)
        post('Foot',x,.65,42,1.3,.74,ink)
        post('Lantern',x,11.42,42,1.53,1.3,glow,mat='Neon',light=(1.2,16,'FFD18C'))
        post('Hat',x,12.24,42,.21,1.79,ink)
        sign('BLOK M',x,8.04,42.26,3.05,.93,white,blue)
    group('06 Blok M/Garden')
    box('Pond rim',-28,.17,15.4,12,.45,12,cream,solid=True)
    box('Water',-28,.42,15.4,11.26,.1,11.26,'69C6CE')
    for i in range(11):
        x,z=rng.uniform(-32,-24),rng.uniform(11,20)
        post('Lily',x,.515,z,.05,rng.uniform(.61,1.6),leaves[i%4])
        if i%3==0:
            ball('Flower',x,.67,z,.6,.42,.6,'FFB5C3')
    group('06 Blok M/Mural')
    for x in (-46,46):
        box('Gallery wall',x,8,-21,39,16,1.5,clay,solid=True)
        for i in (-1,0,1):
            art(x+11.9*i,8,-20.1,1.28)
        sign('B L O K   M',x,14.52,-20.01,15,1.67,white,blue)
    group('07 MRT/Viaduct')
    for x in range(-90,91,30):
        box('Viaduct',x,8.6,-34,3.72,17.2,4.7,'C9BEBA',solid=True)
        box('Capital',x,16.45,-34,7.8,2.44,10,cream)
    box('Guideway',0,18.48,-34,210,2.4,11,cream,solid=True)
    box('Stripe',0,18.81,-28.45,210,.62,.17,'6E9BA8')
    for i in range(-2,3):
        x=i*31
        group('07 MRT/Car '+str(i+3))
        box('Shell',x,24.42,-34,30,8,8.25,white)
        box('Roof',x,28.52,-34,29.56,.54,7.96,mint)
        box('Chassis',x,20.21,-34,28,1.07,7,ink)
        box('Ribbon',x,21.81,-29.8,30,1.35,.22,mint)
        box('Accent',x,22.56,-29.78,30,.19,.24,blue)
        for j in range(-3,4):
            box('Window',x+j*4,25.36,-29.8,3.56,3.82,.17,'3B586F')
    group('08 Skyline')
    for i in range(-8,9):
        x=i*16
        h=rng.randrange(26,78)
        c=rng.choice(['C3C9D8','D6CDCA','A2C3CD','E5BFAD'])
        box('Tower',x,h/2,-82,15.94,h,24,c)
        for y in range(5,h-1,5):
            box('Ribbon window',x,y,-69.95,14,2.88,.17,'86A5B4')
        box('Plant',x,h+1.4,-82,8,2.8,10,c)

shell()
cafe()
studio()
frontage()
district()

if __name__ == '__main__':
    (OUT/'vidly.json').write_text(json.dumps(parts,separators=(',',':')),encoding='utf8')
    print(len(parts),'parts')
