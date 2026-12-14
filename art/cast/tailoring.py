from sculpt import *

coal='241f24';brass='c39246';fillet='f2c575';rust='853b23';iron='555760';ivory='f4e5bc';hide='583527';black='161722'
H='Head';C='Chest';P='Hips'

def winona(s):
    """Age the head itself. Keep the lip seam, eyelids and jaw weights live."""
    ex,ey,ez=s.eye
    def patch(x,y,u,v,w,h):
        return math.exp(-((x-u)/w)**2-((y-v)/h)**2)
    for index,p in enumerate(s.points):
        x,y,z=p
        if y<4.91 or z<.29:continue
        w=min(1,(z-.29)*5)
        nose=patch(x,y,0,5.221,.074,.082)
        hollow=patch(abs(x),y,.177,5.178,.086,.068)
        socket=patch(abs(x),y,ex,ey,.093,.061)
        ridge=patch(abs(x),y,.177,5.25,.092,.029)
        scar=patch(x,y,-.13,5.18,.11,.13)*sin(69*x+48*y)
        z+=w*(-.107*nose-.054*hollow-.012*socket+.018*ridge+.006*scar)
        s.points[index]=(x-w*.011*hollow,y,z)
    for n,poly in enumerate(s.polys):
        x,y,z=np.mean([s.points[k] for k in poly],axis=0)
        if y<4.91 or z<.28 or y>5.65:continue
        # Baked pigments vary across the cheek, jaw and collapsed bridge.
        if abs(y-5.105)<.027 and abs(x)<.105:continue
        e=patch(abs(x),y,ex,ey,.106,.076)
        b=patch(x,y,-.161,5.139,.12,.129)
        a=patch(x,y,.218,5.296,.088,.124)
        wrinkles=sin(75*x+31*y)+.53*sin(151*x-94*y)
        stain=min(1,.87*e+(.4+.22*wrinkles)*b+(.3-.1*wrinkles)*a)
        shade=['b38764','a16c50','85523d','703e32','50312d','3f2e2c','2e2322'][max(0,round(6*stain))]
        if abs(y-5.214)<.043 and abs(x)<.039 and z>.414:shade='3b2925'
        if shade not in s.pal:s.pal.append(shade)
        s.inks[n]=s.pal.index(shade)
    # Gold drop earrings. The dark stone on the left has lost its mate.
    for d in (-1,1):
        s.loop(H,brass,.342*d,5.166,.15,.054,.01,14)
        s.disc(H,ivory if d==1 else '182425',d*.342,5.092,.16,.029,.065)
        s.tube(H,'643e31',[(d*(ex+u),ey+h,ez+dz) for u,h,dz in [(-.042,-.034,.051),(.002,-.048,.047),(.051,-.046,.04),(.082,-.027,.016)]],[.002,.011,.009,.002],5)

def gambler(s):
    # Double row of gilt buttons, pearl piping and two cards in the breast pocket.
    for d in (-1,1):
        for j in range(3):
            s.disc(C,fillet,d*(.14+j*.022),3.386+j*.194,.607+.034*j,.029,.034)
        s.tube(C,'dac9a6',[(d*.367,4.646,.418),(d*.256,4.493,.628),(d*.131,4.329,.724),(0,4.149,.744)],.018,6)
    for i in range(2):
        x=.365+i*.085
        s.panel(C,ivory,[(x+u+.18*i*v,4.285+v,.677+i*.013) for u,v in ((-.072,0),(.072,0),(.072,.21),(-.072,.21))],.015)
        s.panel(C,'85282a',[(x+dx+.026*i,4.43+dy,.696+i*.013) for dx,dy in ((0,.041),(.024,0),(0,-.041),(-.024,0))],.009)
    s.panel(C,s.coat,[(.223,4.109,.712),(.562,4.142,.623),(.57,4.374,.681),(.246,4.345,.72)],.04)
    s.tube(C,brass,[(.236,4.348,.725),(.554,4.368,.691)],.016,5)
    s.tube(C,ivory,[(-.182,4.74,.451),(0,4.564,.664),(.182,4.74,.451)],.052,9)
    s.disc(C,brass,0,4.577,.712,.078,.03,14)
    s.disc(C,'2e947e',0,4.577,.736,.058,.025,12)

def facial(s):
    ex,ey,ez=s.eye
    # Separate upper lid weights and a narrow jaw influence for idle and speech motion.
    s.pivots['Lids']=(H,np.array([0,ey,ez]))
    s.pivots['Jaw']=(H,np.array([0,5.19,.08]))
    for i,(x,y,z) in enumerate(s.points):
        if abs(x)<.26 and y>4.89 and y<5.115 and z>.27:
            a=min(1,(5.115-y)*26,max(0,(z-.27)*5))
            s.joints[i]={'Jaw':a,H:1-a}
        if abs(abs(x)-ex)<.065 and ey<y<ey+.043 and abs(z-ez-.05)<.024:
            a=min(1,max(0,(.043-(y-ey))*38))
            s.joints[i]={'Lids':a,H:1-a}
    for d in (-1,1):
        x=d*ex
        s.loft(H,'ece2ce',[(ey+h,.061*cos(t),.067*cos(t),ez,x) for t in (-1.48,-.93,-.45,0,.45,.93,1.48) for h in [.060*sin(t)]],12)
        s.disc(H,'2e201d',x,ey,ez+.068,.026,.009,12)
        s.disc(H,'659282' if s.female else '80623d',x,ey,ez+.069,.021,.003,12)
        s.disc(H,'d3cdb2' if s.role=='Envoy7' and d==1 else '11171b',x,ey,ez+.071,.021 if s.role=='Envoy7' and d==1 else .012,.003)
        s.disc(H,'ffffef',x-.007,ey+.009,ez+.073,.005,.003,6)
        brow=[(d*(ex+u),ey+h,ez+dz) for u,h,dz in [(-.065,.054,.081),(-.02,.073,.078),(.033,.085,.068),(.089,.061,.034),(.114,.034,.01)]]
        s.tube(H,mix(s.hair,black,.46),brow,[.006,.018,.015,.011,.002],6)
        s.tube('Lids',coal,[(d*(ex+u),ey+h,ez+dz) for u,h,dz in [(-.052,.006,.054),(-.02,.018,.064),(.01,.022,.065),(.043,.017,.052),(.062,.006,.037)]],[.002,.004,.005,.004,.001],4)
    if s.role in ('Envoy5','Envoy3','Envoy7'):return
    # Hairline follows the temples. Staggered locks follow the direction of the part.
    def sweep(p,a,i):
        p[1]-=max(0,(1-cos(a))*.28)*(1-i/5)
        p[1]-=abs(sin(a))**4*.12*(1-i/5)
        p[0]-=.07*(i/5)
        return p
    s.loft(H,s.hair,[(5.54,.334,.382,.156),(5.591,.358,.405,.156),(5.68,.325,.363,.135),(5.757,.266,.29,.109),(5.822,.164,.186,.134),(5.842,.038,.058,.14)],22,sweep,False)
    for i in range(9 if s.role=="Medic" else 0):
        a=(i-4)*.25
        x=.314*sin(a)
        s.tube(H,mix(s.hair,'eba96c',.03*(i%4)),[(x,5.48-.17*abs(sin(a))**2,.171+.385*cos(a)),(x+.054,5.66,.165+.361*cos(a)),(x*.85+.018,5.735,.125+.303*cos(a)),(x*.55-.06,5.779,.14+.175*cos(a))],[.015,.056,.061,.022],6)
    for d in (-1,1):
        s.tube(H,s.hair,[(.29*d,5.56,.192),(.319*d,5.42,.165),(.31*d,5.29,.131),(.297*d,5.199,.115)],[.046,.041,.033,.007],6)
        if not s.female and s.role not in ('Scout','Worker'):
            s.tube(H,s.hair,[(.002*d,5.17,.595),(.067*d,5.161,.574),(.116*d,5.132,.536),(.14*d,5.075,.493)],[.019,.031,.022,.009],7)
        if s.female:
            s.loop(H,brass,d*.34,5.176,.144,.042,.008,10)
    if s.female:
        for i in range(5):
            s.tube(H,mix(s.hair,coal,i*.08),[(.065*(i-2),5.63,-.078),(.091*(i-2),5.41,-.185),(.095*(i-2),5.1,-.16),(.082*(i-2)+.04,4.85,-.199),(.04*(i-2)+.12,4.48,-.306)],[.085,.124,.106,.094,.012],7)

def utility(s):
    f=s.female;hero=s.role=='Envoy5'
    belt='70402b'; boot='422b26'
    for sign,side in ((1,'L'),(-1,'R')):
        sh='Shin'+side;th='Thigh'+side;arm='Arm'+side;el='Elbow'+side
        x=s.j['foot_'+side.lower()][0];z=s.j['foot_'+side.lower()][2]
        ox=s.pivots[sh][1][0]
        def sole(p,a,k):
            p[0]+=sign*.046*max(0,cos(a)) if k<5 else 0
            return p
        s.loft(sh,[coal,coal,brass if hero else hide,boot,boot,boot,boot,boot,hide,boot,boot,boot,brass if hero else belt],
            [(0,.201,.454,z+.198,x),(.043,.222,.49,z+.2,x),(.102,.223,.492,z+.203,x),(.127,.224,.493,z+.202,x),
             (.211,.216,.452,z+.19,x),(.258,.203,.385,z+.129,x),(.35,.177,.237,z+.05,x),(.432,.181,.22,z,x),
             (.478,.196,.229,z,x),(.521,.19,.218,z,x),(.6, .187,.212,z,x),(.89,.236,.282,z-.049,.71*x+.29*ox),
             (1.221,.254,.285,z-.016,.42*x+.58*ox),(1.275,.264,.296,z-.011,.42*x+.58*ox)],14,sole)
        for i in range(3):
            cx=lerp(x,ox,.07+i*.185);h=.48+i*.275;w=.2+i*.022
            s.loft(sh,belt,[(h,w,.259+i*.022,z-.026,cx),(h+.062,w+.01,.264+i*.022,z-.023,cx)],12)
            s.disc(sh,brass,cx+.107*sign,h+.03,z+.225+.019*i,.03,.04,7)
        kz=s.pivots[sh][1][2]
        s.panel(sh,iron if not f else hide,[(ox+dx,1.601+dy,kz+dz) for dx,dy,dz in [(-.168,.081,.229),(0,.157,.284),(.168,.081,.229),(.137,-.105,.244),(0,-.203,.265),(-.137,-.105,.244)]],.085)
        # Sleeves, glove cuffs and fastening studs wrap the moving forearm.
        a=s.pivots[el][1];b=s.j['wrist'+side]
        s.tube(el,[hide,brass if hero else s.band,boot,hide,boot,brass],
          [lerp(a,b,u) for u in (.16,.24,.28,.71,.76,.97,1.02)],[.191,.202,.202,.154,.172,.158,.157],12)
        for t in (.33,.52,.71):
            q=lerp(a,b,t)+[.041*sign,0,.201-.06*t]
            s.disc(el,brass,*q,.025,.041,7)
        shoulder=s.pivots[arm][1]
        if s.role not in ('Envoy5','Envoy7','Medic'):
            s.tube(arm,[s.coat,s.coat,s.band,coal],[lerp(shoulder,a,k) for k in (-.08,.126,.359,.423,.45)],[.188,.239,.214,.216,.211],12)
        # Offset thigh straps and a hanging utility pocket.
        if sign==1 or hero:
            p=lerp(s.pivots[th][1],s.pivots[sh][1],.391)
            x=p[0]
            s.loft(th,hide,[(2.32,.316,.401,.143,x),(2.397,.319,.408,.143,x)],14)
            s.panel(th,belt,[(x+sign*u,y,z) for u,y,z in [(-.091,2.651,.526),(.161,2.651,.48),(.184,2.303,.494),(.024,2.253,.56),(-.1,2.311,.584)]],.132)
            s.panel(th,hide,[(x+sign*u,y,z) for u,y,z in [(-.105,2.65,.553),(.169,2.645,.517),(.155,2.562,.55),(.01,2.503,.59),(-.103,2.56,.575)]],.031)
            s.disc(th,fillet,x,2.557,.594,.024,.025,7)
    s.loft(P,[coal,hide,belt,hide,coal],[(2.988,.669,.447,.065),(3.014,.672,.463,.07),(3.045,.674,.467,.071),(3.173,.64,.435,.112),(3.191,.636,.438,.114),(3.22,.619,.421,.118)],22)
    for i in range(-5,6):
        a=i*.26
        s.disc(P,brass,.67*sin(a),3.097,.104+.46*cos(a),.022,.03,6)
    s.panel(P,brass,[(-.144,3.201,.582),(.144,3.201,.582),(.15,3.032,.576),(-.15,3.032,.576)],.049)
    s.panel(P,hide,[(-.115,3.17,.589),(.115,3.17,.589),(.115,3.062,.589),(-.115,3.062,.589)],.018)
    star(s,P,0,3.117,.6,.061,fillet)
def star(s,b,x,y,z,r,c):
    s.panel(b,c,[(x+sin(k*pi/5)*r*(.45 if k%2 else 1),y+cos(k*pi/5)*r*(.45 if k%2 else 1),z) for k in range(10)],.012)

def uniform(s):
    # Cape collar and an overlapped front. The change of section from the waist to
    # the chest gives the coat ease over the shirt without losing the waistline.
    f=s.female;c=s.coat;trim=s.band
    dark=mix(c,coal,.36)
    if f:
        rows=[(3.151,.64,.448,.116),(3.36,.579,.408,.149),(3.65,.478,.343,.221),
              (3.84,.508,.37,.211),(4.08,.563,.459,.199),(4.26,.573,.423,.168),
              (4.5,.608,.381,.104),(4.683,.551,.302,.055),(4.83,.292,.227,.044)]
    else:
        rows=[(3.154,.638,.481,.086),(3.36,.615,.442,.101),(3.61,.597,.435,.104),
              (3.85,.632,.46,.086),(4.106,.709,.493,.069),(4.32,.725,.477,.068),
              (4.56,.718,.417,.045),(4.748,.616,.334,.022),(4.9,.313,.239,.038)]
    def folds(p,a,k):
        p[2]+=.013*sin(a*12+.8*k)*min(1,(7-k)*.5)
        if f:p[2]-=.051*math.exp(-10*abs(sin(a)))*max(0,cos(a))*max(0,1-abs(4-k)*.59)
        return p
    s.loft(C,[c,c,c,c,c,c,c,dark],rows,24,folds)
    s.loft(C,[dark,trim,dark],[(4.719,.327,.332,.047),(4.819,.305,.312,.05),(4.844,.314,.311,.051),(4.929,.288,.292,.071)],16)
    spine=[(0,y,d+z+.017) for y,w,d,z in rows[:7]]
    s.tube(C,dark,spine,.023,5)
    for sign in (-1,1):
        lapel=[(sign*.235,4.846,.31),(sign*.51,4.638,.345),(sign*.347,4.516,.492),(sign*.486,4.489,.42),(sign*.04,4.021,.671 if f else .594),(sign*.128,4.429,.556)]
        if s.role in ('Envoy2','Officer','Trader','Envoy7','Medic','Weaver','Surveyor'):
            s.panel(C,dark,lapel,.052)
            s.tube(C,trim,lapel[:5],.013,5)
        elif s.role in ('Worker','Engineer','Mason','Joiner'):
            path=[(sign*x,y,z) for x,y,z in [(.372,4.732,.31),(.328,4.414,.482),(.266,4.142,.643 if f else .557),(.269,3.805,.528),(.332,3.35,.433)]]
            s.tube(C,hide,path,.06,6)
            s.tube(C,brass,[path[2],lerp(path[2],path[3],.27)],.074,7)
        x=.361*sign
        z=.585 if f else .541
        if not f and s.role not in ('Mercenary','Worker'):
            s.panel(C,dark,[(x+dx,y,z+dz) for dx,y,dz in [(-.12,4.119,0),(.12,4.119,0),(.12,4.019,0),(0,3.977,.023),(-.12,4.019,0)]],.093)
            s.disc(C,brass,x,4.043,z+.033,.023)
        if f and s.role not in ('Envoy1','Envoy3'):
            fold=[(sign*x,y,z) for x,y,z in [(.382,3.19,.441),(.308,3.378,.459),(.314,3.636,.5),(.424,3.874,.458),(.499,4.146,.434)]]
            s.tube(C,dark,fold,.017,5)
        if s.role in ('Envoy2','Officer','Mercenary'):
            s.panel('Arm'+('L' if sign==1 else 'R'),trim,[(sign*.308,4.819,.157),(sign*.831,4.746,.163),(sign*.872,4.677,.197),(sign*.356,4.742,.198)],.285)
            for k in range(3):
                s.disc(C,('ca7536','a8372b','daaf5a')[k],sign*(.265+.067*k),4.216,.555,.039,.042,6)
    for pos in spine[:4]:
        s.disc(C,brass,.034,pos[1]+.019,pos[2]+.02,.026,.032,8)
    if s.role in ('Envoy2','Officer'):
        s.panel(C,'b9ad8d',[(-.218,4.784,.375),(0,4.612,.487),(.218,4.784,.375),(.083,4.281,.587),(-.083,4.281,.587)],.097)
        s.panel(C,'6b2726',[(0,4.682,.493),(.069,4.602,.535),(.044,4.539,.554),(.079,4.261,.591),(0,4.15,.614),(-.079,4.261,.591),(-.044,4.539,.554),(-.069,4.602,.535)],.085)
        s.tube(C,brass,[(-.056,4.378,.594),(.056,4.378,.594)],.014,5)
        for sign in (-1,1):
            for k in range(3):
                p=(-.628*sign,4.608-k*.063,.333)
                s.tube('Arm'+('L' if sign<0 else 'R'),brass,[(p[0]+.049,p[1]-.025,p[2]),p,(p[0]-.049,p[1]-.025,p[2])],.014)
    if s.role in ('Medic','Envoy3'):
        for w,h in ((.021,.076),(.077,.019)):
            s.panel(C,trim,[(.36+dx,4.19+dy,.597) for dx,dy in [(-w,h),(w,h),(w,-h),(-w,-h)]])
    if s.role in ('Envoy6','Driver','Scout','Courier','Saddler'):
        s.tube(C,hide,[(-.504,4.733,.248),(-.392,4.522,.448),(-.241,4.269,.604),(-.05,4.023,.659),(.236,3.625,.525),(.45,3.215,.367)],.062,6)
    if s.role in ('Envoy2','Scout','Trader','Envoy6','Envoy7','Officer','Driver','Saddler'):
        wide=s.role not in ('Officer','Driver')
        def brim(p,a,i):
            p[1]+=(.129 if wide else .03)*sin(a)**4-.046*cos(a)
            return p
        w=.644 if wide else .446
        hat,shade=(ivory,'c3ab80') if s.role=='Envoy7' else (c,dark)
        s.loft(H,[shade,hide],[(5.536,w,w+.039,.132),(5.56,w+.02,w+.044,.132),(5.598,.35,.425,.132)],30,brim)
        s.loft(H,[shade,trim,shade,hat,hat,shade],[(5.543,.372,.43,.141),(5.59,.396,.445,.145),
             (5.619,.39,.439,.145),(5.68,.379,.431,.143),(5.85,.347,.406,.122),(5.91,.312,.365,.111),(5.878,.233,.255,.11)],22,
             lambda p,a,k:p+[0,(.076*sin(a)**2-.05*cos(a)**2)*max(0,k-3)/3,0])
        s.disc(H,brass,0,5.706,.596,.104,.048,12)
        s.disc(H,coal,0,5.706,.605,.086,.014,12)
        if s.role=='Envoy7':
            s.panel(H,'b72629',[(u,5.706+v,.625) for u,v in ((0,.081),(.051,0),(0,-.081),(-.051,0))],.014)
        else:star(s,H,0,5.706,.618,.086,fillet)
    if s.role in ('Engineer','Worker','Mercenary','Envoy1'):
        metal=trim if s.role in ('Worker','Engineer') else c
        s.loft(H,[dark,metal,metal,metal,trim],[(5.482,.424,.49,.133),(5.531,.461,.539,.141),(5.587,.399,.448,.136),(5.71,.364,.397,.126),(5.845,.254,.294,.126),(5.894,.101,.134,.137)],22)
        for d in (-1,1):
            s.disc(H,hide,d*.162,5.605,.624,.112,.107)
            s.disc(H,'486568',d*.162,5.605,.634,.093)
            s.loop(H,brass,d*.162,5.605,.641,.102,.014,14)
    if s.role=='Envoy3':
        drape(s,'242431','f7e9d4',False)
        s.tube(C,brass,[(-.256,4.861,.299),(0,4.274,.652),(.256,4.861,.299)],.019)
        for w,h in ((.026,.124),(.081,.023)):
            s.panel(C,fillet,[(dx,4.184+dy,.709) for dx,dy in [(-w,h),(w,h),(w,-h),(-w,-h)]])
    if s.role in ('Envoy1','Mercenary'):
        for sign,si in ((1,'L'),(-1,'R')):
            b='Arm'+si;x=.741*sign
            s.loft(b,[coal,trim,c,c,iron],[(4.247,.332,.374,.058,x),(4.306,.372,.424,.058,x),(4.372,.371,.438,.058,x),(4.674,.35,.38,.021,x),(4.818,.27,.316,.01,x),(4.88,.198,.22,.022,x)],12)
            s.disc(b,brass,x,4.552,.474,.103,.106)
            star(s,b,x,4.552,.487,.091,ivory)
        for k in range(3):
            h=3.297+k*.211
            s.loft(C,[coal,iron],[(h,.623,.478,.151),(h+.045,.637,.489,.152),(h+.235,.596,.484,.151)],14)
        s.loft(C,[iron,trim,c,c,c,iron,trim,coal],[(3.861,.688,.548,.152),(3.954,.727,.582,.147),(4.002,.738,.588,.144),
            (4.236,.76,.592,.14),(4.418,.741,.544,.114),(4.629,.689,.478,.089),(4.711,.561,.418,.054),(4.781,.402,.361,.052),(4.846,.303,.357,.044)],14)
        for sign in (-1,1):
            s.tube(C,iron,[(sign*.241,3.993,.711),(sign*.441,4.312,.593),(sign*.448,4.639,.474),(sign*.219,4.794,.367)],.049)
        s.disc(C,brass,0,4.307,.759,.186,.077,12)
        s.disc(C,coal,0,4.307,.783,.153,.037,12)
        star(s,C,0,4.307,.797,.146,ivory)
    if s.role in ('Driver','Scout','Envoy6','Surveyor','Grower','Saddler'):
        # Bandannas, rolled at the collar with an asymmetrical fold.
        def scarf(p,a,k):
            p[1]-=.285*max(0,cos(a-.29))**7*(1-k/4)
            return p
        s.loft(C,[trim,mix(trim,coal,.31),trim,mix(trim,ivory,.19)],[(4.651,.453,.598,.052),(4.726,.434,.493,.062),
            (4.782,.448,.431,.063),(4.861,.373,.372,.077),(4.901,.336,.347,.08)],21,scarf)
    if s.role in ('Medic','Trader','Envoy3','Weaver'):
        # Double split coat skirts, clearance over the moving thigh.
        for sign,side in ((1,'L'),(-1,'R')):
            ink=c if s.role!='Medic' else 'e1d7b9'
            h=1.855 if s.role=='Envoy3' else 2.222 if s.role=='Medic' else 2.435
            b='Thigh'+side
            path=[(.055,2.998,.524),(.401,3.027,.451),(.71,2.958,.149),(.751,h+.16,.164),(.433,h,.523),(.124,h+.035,.621)]
            for u,v in [(0,1),(1,2)]:
                s.panel(b,ink,[(sign*path[k][0],path[k][1],path[k][2]) for k in (u,v,5-v,5-u)],.063)
            s.tube(b,trim,[(sign*x,y,z) for x,y,z in path[3:]],.021,5)
    if s.role=='Medic':
        s.loft(H,[ivory,'e2dec8'],[(5.609,.364,.445,.16),(5.679,.384,.458,.16),(5.865,.306,.349,.145)],18)
        for w,h in ((.023,.082),(.079,.024)):
            s.panel(H,trim,[(x,5.725+y,.627) for x,y in [(-w,h),(w,h),(w,-h),(-w,-h)]],.037)
    if s.role=='Envoy3':
        s.loft(H,ivory,[(5.431,.355,.414,.155),(5.571,.346,.397,.15),(5.731,.236,.259,.14)],19)
        s.disc(H,brass,0,5.518,.595,.057,.056,9)

def drape(s,c,trim,veiled=True):
    # Asymmetric arched hood, cut open beneath the eye line and weighted to the collar.
    rows=[(5.832,.074,.095,.185,.03),(5.798,.252,.337,.189,.067),(5.64,.377,.445,.167,.17),
          (5.44,.423,.474,.16,.34 if veiled else .771),(5.198,.426,.501,.138,.46 if veiled else .868),
          (4.909,.486,.539,.083,.576),(4.63,.706,.552,.061,.704),
          (4.34,.798,.655,.046,.869),(4.009,.787,.609,.02,1.487),
          (3.602,.701,.53,.009,1.727),(3.248,.736,.572,.002,1.636),
          (2.811,.81,.644,-.074,1.562),(2.306,.9,.676,-.116,1.66),(1.823,1.015,.702,-.16,1.789)]
    left=[];right=[]
    n=32
    for k,(y,w,d,z,cut) in enumerate(rows):
        ring=[]
        weight=H if k<5 else ({H:.48,C:.52} if k==5 else C if k<=9 else P)
        for i in range(n+1):
            a=cut+(tau-cut*2)*i/n
            fold=(.04*sin(12*a+k*.23)+.018*cos(19*a+k*.25))*min(1,k/5)
            h=y+(.19*cos(7*a)+.147*sin(a))*(max(0,k-11)/2)
            pos=np.array([(w+fold)*sin(a)-.047*(k/13)**3,h,(d+fold)*cos(a)+z])
            if i==0:right.append(pos)
            if i==n:left.append(pos)
            ring.append(s.vertex(pos,weight))
        if k:
            for i in range(n):
                col=trim if i in (0,n-1) or k==13 else mix(c,'4a111b',.07*(i%4))
                s.face([prev[i],prev[i+1],ring[i+1],ring[i]],col)
        prev=ring
    for path in (left,right):
        for start,end,bone in ((0,6,H),(5,10,C),(9,14,P)):
            s.tube(bone,trim,path[start:end],.014,5)
        if veiled:
            for i in range(2):
                x=math.copysign(.318+i*.063,path[5][0])
                s.tube(C,mix(c,'f79446',.05+i*.12),[(math.copysign(.285,x),5.256,.542),(x,4.884,.468),(x*1.36,4.641,.475),(x*1.59,4.356,.435),(x*1.51,4.156,.421),(x*1.49,3.934-.14*i,.312)],[.026,.082,.091,.084,.063,.004],6)
    if veiled:
        # A band of red fabric hides the eyes but leaves the chin and mouth visible.
        for i in range(15):
            a=(i-7)/7
            x=a*.338
            s.tube(H,mix(c,'f58737',.13*(i%3)),[(x*.83,5.61,.628-.122*a*a),(x*.97,5.474,.637-.094*a*a),(x,5.326,.643-.105*a*a),(x*1.02,5.231-.098*abs(a)+.011*sin(7*i),.636-.108*a*a)],[.04,.038,.038,.029],5)

def keeper(s):
    red='cf331a';redgold='fb852c'; shell='eee1c5';bronze='774129'; lens='ffdd58'
    # Pleated shell over the undercoat. The fitted profile follows the chest and
    # folds back into a dark corset, finished with grommeted leather stays.
    def fold(p,a,k):
        p[2]+=.012*sin(15*a+k*.3)
        p[2]-=.108*math.exp(-8*abs(sin(a)))*max(0,cos(a))*min(1,max(0,3-abs(k-4))*.55)
        return p
    s.loft(C,[hide,brass,shell,shell,shell,shell,shell,shell,bronze,brass],
        [(3.621,.474,.361,.192),(3.706,.491,.389,.189),(3.755,.497,.401,.181),(3.924,.54,.46,.197),
         (4.09,.559,.483,.188),(4.201,.559,.465,.177),(4.384,.562,.411,.13),(4.595,.622,.356,.087),(4.766,.479,.292,.057),
         (4.816,.321,.276,.049),(4.872,.291,.262,.068)],32,fold)
    s.loft(C,[hide,bronze,coal,hide,coal,hide,coal],[(3.184,.623,.426,.13),(3.274,.568,.406,.13),(3.323,.559,.391,.153),
        (3.438,.5,.369,.179),(3.501,.493,.371,.18),(3.584,.479,.368,.189),(3.632,.473,.366,.191),(3.71,.485,.373,.19)],19)
    for sign,side in ((1,'L'),(-1,'R')):
        for offset in (0,.14):
            s.tube(C,brass,[(sign*(offset+.199),3.218,.53-offset*.56),(sign*(.167+offset),3.44,.546-offset*.65),(sign*(.14+offset),3.7,.56-offset*.62)],.016,5)
        for k in range(4):
            y=3.298+.102*k
            s.disc(C,fillet,sign*.092,y,.579,.023,.037,6)
            s.tube(C,bronze,[(sign*.093,y,.592),(-sign*.093,y+.096,.592)],.01,4)
        path=[(sign*x,y,z) for x,y,z in [(.16,3.735,.561),(.281,3.894,.603),(.336,4.115,.586),(.307,4.303,.536),(.198,4.541,.475),(.155,4.704,.359)]]
        s.tube(C,bronze,path,.025,5)
        s.tube(C,fillet,[np.array(p)+[.016*sign,0,.014] for p in path],.01,5)
        # Segmented vambraces, hoses and cast shoulder rings.
        base=s.pivots["Elbow"+side][1]
        end=s.j['wrist'+side]
        for k in range(3):
            t=.08+k*.242
            s.tube('Elbow'+side,[iron,brass,coal],[lerp(base,end,t+dt) for dt in (0,.134,.161,.201)],[.222-.019*k,.221-.019*k,.222-.019*k,.206-.019*k],10)
        s.tube(C,coal,[(sign*.354,3.351,.313),(sign*.737,3.124,.222),(sign*.956,3.256,.078),(sign*.982,3.682,-.137),(sign*.772,4.156,-.351),(sign*.317,4.526,-.356)],.051,7)
        s.tube(C,bronze,[(sign*.361,3.45,.323),(sign*.771,3.241,.256),(sign*.977,3.411,.096),(sign*1.01,3.822,-.134),(sign*.773,4.347,-.394),(sign*.39,4.531,-.373)],.025,6)
        # Tassets with tapered edges and old gold inlay.
        for k in range(3):
            x=sign*(.485+k*.068);y=2.935-k*.146
            s.panel('Thigh'+side,bronze if k%2 else iron,[(x+sign*u,y+v,z) for u,v,z in [(-.206,.111,.49),(.105,.154,.32),(.195,.027,.231),(.129,-.12,.3),(-.129,-.17,.482)]],.109)
            s.disc('Thigh'+side,brass,x-.044*sign,y,.457,.034,.092,7)
    s.loft(C,[coal,brass,coal],[(4.73,.378,.333,.061),(4.805,.332,.304,.057),(4.838,.343,.323,.053),(4.964,.286,.268,.044)],18)
    s.disc(C,bronze,0,4.583,.493,.133,.087,15)
    s.disc(C,brass,0,4.583,.508,.11,.029,15)
    s.disc(C,black,0,4.583,.527,.083,.029)
    star(s,C,0,4.583,.542,.076,fillet)
    drape(s,red,redgold)
    # Mechanical halo suspended behind the hood.
    b='Aureole'
    s.pivots[b]=(C,np.array((0,5.49,-.272)))
    for r,w,col in ((1.029,.038,bronze),(.954,.014,brass),(.62,.03,coal),(.536,.034,brass)):
        s.loop(b,col,0,5.49,-.312,r,w,40)
    for k in range(20):
        a=k*tau/20
        def spoke(r,z):return (r*sin(a),5.49+r*cos(a),z)
        s.tube(b,bronze,[spoke(.31,-.315),spoke(.57,-.313),spoke(.722,-.313),spoke(1.03,-.314)],[.042,.024,.013,.027],5)
        s.disc(b,fillet,*spoke(1.025,-.266),.041,.061,7)
        if k%2==0:
            s.tube(b,[coal,brass],[spoke(.96,-.306),spoke(1.139,-.319),spoke(1.39 if k%4==0 else 1.227,-.349)],[.071,.041,.004],6)
    # Weathered five-lens mask, tapered castings and bright glass inserts.
    s.loft(H,[coal,bronze,bronze,bronze,brass,bronze],[(5.378,.287,.171,.541),(5.452,.361,.217,.523),(5.631,.376,.229,.49),(5.769,.313,.228,.447),(5.871,.241,.177,.391),(5.902,.192,.151,.351),(5.936,.085,.118,.306)],18)
    for x,y,z,r in [(0,5.449,.802,.091),(-.182,5.607,.765,.111),(.182,5.607,.765,.111),(-.128,5.785,.647,.065),(.128,5.785,.647,.065)]:
        s.tube(H,[coal,brass,bronze],[(x,y,z-.191),(x,y,z-.072),(x,y,z-.051),(x,y,z)],[r*1.17,r*1.18,r*1.148,r],12)
        s.loop(H,brass,x,y,z+.002,r*.881,.013,14,minor=4)
        s.disc(H,lens,x,y,z+.013,r*.756,.018,14)
        s.disc(H,'fffad7',x-.021,y+.021,z+.019,r*.367,.012,8)
    for k in range(9):
        x=(k-4)*.072
        s.disc(H,brass,x,5.429+.047*(abs(k-4)/4),.75-.117*(x/.31)**2,.017,.079,6)
    for sign in (-1,1):
        s.tube(H,brass,[(.067*sign,5.89,.585),(.223*sign,5.807,.606),(.343*sign,5.665,.565),(.362*sign,5.451,.542)],.016,5)
        s.tube(H,bronze,[(.292*sign,5.546,.57),(.402*sign,5.524,.508),(.473*sign,5.621,.237),(.431*sign,5.826,-.12)],.045,6)
        s.tube(H,brass,[(.298*sign,5.421,.55),(.342*sign,5.207,.512),(.344*sign,5.06,.459),(.354*sign,4.965,.439)],[.018,.008,.008,.025],6)
        s.disc(H,fillet,sign*.353,4.967,.462,.024,.031)
        s.tube(C,bronze,[(.177*sign,4.768,.361),(.307*sign,4.53,.503),(.37*sign,4.297,.559),(.431*sign,4.1,.537)],.043,6)
        for k in range(4):
            s.disc(C,brass,sign*(.297+.029*k),4.546-.08*k,.55+.018*k,.023,.102,6)
    # Servo, suspended lamp and hose harness.
    s.pivots['Servo']=(C,np.array([-.95,5.519,-.11]))
    for sign in (-1,1):
        chain=[(.175*sign,3.732,-.33),(.751*sign,4.085,-.51),(1.236*sign,4.571,-.48),(1.437*sign,5.217,-.217),(1.42*sign,5.577,.012)]
        s.tube(C,coal,chain,[.132,.156,.14,.106,.104],9)
        for p in chain[1:]:
            s.disc(C,iron,*p,.164,.132,9)
            s.disc(C,brass,*(np.array(p)+[0,0,.037]),.091,.05,9)
        b='Servo' if sign<0 else C
        x=1.42*sign
        s.loft(b,[brass,coal,iron,bronze,coal,iron,brass,bronze],[(5.414,.161,.184,.145,x),(5.446,.206,.211,.145,x),(5.534,.197,.225,.137,x),(5.719,.247,.238,.113,x),(5.765,.252,.235,.104,x),(5.835,.209,.223,.098,x),(5.962,.188,.196,.091,x),(6.01,.166,.177,.081,x),(6.041,.102,.128,.067,x)],13)
        for k in range(-2,3):
            s.tube(b,bronze,[(x+.053*k,5.808,.311),(x+.055*k,5.917,.284)],.015,5)
        for k in range(3):
            s.tube(C,brass,[lerp(chain[2],chain[3],.22*k+.23),lerp(chain[2],chain[3],.22*k+.28)],.149,8)
        s.disc(b,brass,x,5.633,.386,.127,.091,11)
        s.disc(b,lens,x,5.633,.402,.091,.031,11)
        s.tube(C,bronze,[(x,5.61,-.25),(x*1.126,5.126,-.374),(x*.988,4.387,-.434),(x*.6,3.928,-.493),(x*.3,4.21,-.449)],.041,7)

residents={'Grower','Joiner','Weaver','Surveyor','Courier','Mason','Saddler'}
def workwear(s):
    role,c,trim=s.role,s.coat,s.band
    shade=mix(c,coal,.42)
    if role=='Grower':
        # Woven straw edge, low crown and a contrasting ribbon.
        def warp(p,a,k):
            p[1]+=.039*sin(3*a)+.041*cos(a)
            return p
        s.loft(H,['905a35','cf9c5a','e5bd79','d5a761'],[(5.498,.804,.819,.118),
            (5.527,.816,.833,.118),(5.565,.674,.713,.119),(5.617,.56,.612,.121),(5.649,.344,.428,.126)],32,warp)
        s.loft(H,[shade,trim,trim,'cf9c5a','e1b977'],[(5.552,.384,.44,.132),(5.638,.413,.462,.133),
            (5.669,.423,.474,.136),(5.732,.412,.453,.135),(5.921,.322,.341,.116),(5.945,.265,.289,.104)],21)
    if role in ('Weaver','Surveyor'):
        # Two folds wound in opposite directions, with a side knot.
        s.loft(H,[shade,trim,c,shade,c],[(5.42,.376,.443,.113),(5.493,.431,.491,.102),(5.567,.433,.497,.112),
            (5.692,.469,.493,.082),(5.827,.39,.414,.064),(5.927,.232,.272,.052)],24,
            lambda p,a,k:p+[0,.105*sin(a)*sin(k*1.46),0])
        s.tube(H,trim,[(-.32,5.61,-.023),(-.45,5.494,-.106),(-.441,5.209,-.185),(-.396,4.988,-.253)],.079,8)
    if role in ('Joiner','Courier'):
        # Soft field cap with a forward visor and twin welt seams.
        s.loft(H,[shade,trim,c,c],[(5.448,.388,.446,.144),(5.495,.419,.465,.133),(5.548,.414,.482,.125),
            (5.807,.402,.444,.164),(5.943,.264,.328,.146)],21,lambda p,a,k:p+[0,-.015*k*cos(a),0])
        s.loft(H,shade,[(5.455,.339,.258,.522),(5.482,.361,.283,.532),(5.506,.336,.259,.516)],18,
            lambda p,a,k:p+[0,-.041*cos(a),0])
        for d in (-1,1):
            s.tube(H,trim,[(d*.234,5.48,.538),(d*.216,5.745,.533),(d*.169,5.866,.416)],.012,6)
    if role in ('Weaver','Joiner'):
        for d in (-1,1):
            s.loop(H,brass,d*.155,5.31,.573,.112,.015,15)
            s.tube(H,hide,[(d*.267,5.317,.573),(d*.354,5.337,.267),(d*.355,5.32,.125)],.013,6)
        s.tube(H,brass,[(-.049,5.309,.579),(0,5.33,.594),(.049,5.309,.579)],.014,6)
    if role in ('Courier','Surveyor'):
        # Rolled bedding bound into an external frame pack.
        s.loft(C,[hide,c,trim,hide],[(3.295,.388,.204,-.494),(3.432,.471,.229,-.525),(4.1,.482,.253,-.551),
             (4.176,.472,.264,-.54),(4.355,.391,.184,-.505)],12)
        s.tube(C,'bc976a',[(-.682,4.415,-.558),(.682,4.415,-.558)],.231,12)
        for d in (-1,1):
            s.tube(C,hide,[(d*.413,4.415,-.558),(d*.304,4.415,-.558)],.245,12)
            s.tube(C,hide,[(d*.36,4.415,-.535),(d*.464,4.692,.006),(d*.431,4.65,.42),(d*.456,4.335,.494)],.045,6)
    if role in ('Mason','Grower','Saddler'):
        # A lined bib with a bound patch pocket.
        ink=hide if role!='Grower' else '99825a'
        bib=[(4.286,.364,.724),(4.14,.362,.722),(3.92,.394,.675),(3.63,.415,.63),(3.285,.435,.625)]
        # Use one continuous surface. Separate panel solids left a dark grid
        # along the joins when the yard's sun moved behind the resident.
        prev=None
        for y,x,z in bib:
            row=[s.vertex((u*x,y,z-.068*u*u),C) for u in (-1,-.5,0,.5,1)]
            if prev:
                for i in range(4):s.face((prev[i],row[i],row[i+1],prev[i+1]),ink)
            prev=row
        for d in (-1,1):
            s.tube(C,shade,[(d*x,y,z-.068) for y,x,z in bib],.014,6)
        for y,x,z in (bib[0],bib[-1]):
            s.tube(C,shade,[(u*x,y,z-.068*u*u) for u in (-1,-.5,0,.5,1)],.014,6)
        s.panel(C,shade,[(-.264,3.972,.721),(.264,3.972,.721),(.23,3.678,.65),(-.227,3.678,.65)],.052)
        s.tube(C,trim,[(-.27,3.972,.729),(.265,3.972,.729)],.018,6)
        for d in (-1,1):
            s.tube(C,ink,[(d*.285,4.264,.668),(d*.353,4.538,.452),(d*.386,4.734,.297)],.041,7)
            s.disc(C,brass,d*.282,4.209,.692,.029)
