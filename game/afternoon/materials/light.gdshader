shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform float passage_light = 0.;
uniform sampler2D plaster : filter_linear_mipmap,repeat_enable;
uniform sampler2D wallpaper : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D canopy : source_color,filter_linear_mipmap,repeat_disable;
// Two local light probes per place, one by the swing and one out along the
// route. Fold the world-space ray, then filter at the material's roughness.
uniform sampler2DArray skylight : filter_linear_mipmap, repeat_disable;
uniform float probe_strength = 1.;
vec3 incident(vec3 ray,float layer,float blur){
    vec2 q=ray.xz/max(.0001,dot(abs(ray),vec3(1.)));
    if(ray.y<0.)q=(1.-abs(q.yx))*mix(vec2(-1.),vec2(1.),step(vec2(0.),q));
    vec3 rgb=textureLod(skylight,vec3(.5+.5*q,layer),blur).rgb;
    return rgb*rgb*(.86+.76*rgb);
}

uniform sampler2D insideLight : filter_nearest,repeat_disable;
uniform sampler2D outsideLight : filter_nearest,repeat_disable;

uniform float clock_s;
uniform int layer_id;
uniform float dissolve;
uniform vec3 glider_p;
varying vec3 site;
varying vec3 normal_w;
varying vec3 paint;
varying vec2 paper;


float grain(vec2 co){
  vec3 h=fract(vec3(co.xyx)*vec3(.1031,.1030,.0973));
  h+=dot(h,h.yzx+33.33);
  return fract((h.x+h.y)*h.z);
}
float cloud(vec2 p){
  vec2 a=floor(p),f=fract(p);
  f=f*f*(3.0-2.0*f);
  return mix(mix(grain(a),grain(a+vec2(1,0)),f.x),
    mix(grain(a+vec2(0,1)),grain(a+vec2(1)),f.x),f.y);
}

vec3 coat(vec2 st, vec2 quadrant) {
  vec2 q=1.-abs(mod(st,vec2(2.))-1.);
  vec2 uv=quadrant*.5+.011+.478*q;
  vec2 dx=clamp(dFdx(st)*.478,vec2(-.014),vec2(.014));
  vec2 dy=clamp(dFdy(st)*.478,vec2(-.014),vec2(.014));
  return textureGrad(wallpaper,uv,dx,dy).rgb;
}
vec2 surfaceUV(vec3 p,vec3 n) {
  if(abs(n.y)>.73)return p.xz;
  if(abs(n.z)>abs(n.x))return vec2(p.x,-p.y);
  return vec2(p.z,-p.y);
}
float fb(vec2 uv){
  float f=cloud(uv)*.52;
  vec2 a=vec2(.837*uv.x-.548*uv.y,.837*uv.y+.548*uv.x)*2.62;
  f+=cloud(a)*.26+cloud(a*2.23)*.15+cloud(uv*17.41)*.07;
  return f;
}
float edge1(vec2 uv){
  vec2 d=min(uv,vec2(1.)-uv);
  return min(d.x,d.y);
}
float mossField(vec2 st){
  return .54*cloud(st*.95)+.25*cloud(st*3.4)+.14*cloud(st*13.)+.07*cloud(st*51.);
}
vec3 greenAge(vec3 c,vec2 st,float water,float shade) {
  float m=mossField(st);
  float t=m+water+shade*.046;
  vec3 leaf=mix(vec3(.039,.056,.021),vec3(.26,.30,.085),smoothstep(.19,.81,cloud(st*14.)));
  leaf*=.74+.59*cloud(st*38.);
  c*=1.-.39*smoothstep(.54,.89,t);
  c=mix(c,vec3(.183,.213,.094),.44*smoothstep(.65,.91,t));
  return mix(c,leaf,smoothstep(.825,.98,t)*.88);
}

vec3 stonework(vec3 c,vec3 n,float lit,float r,vec3 ray){
  vec2 st=surfaceUV(site,n);
  float mat=floor(paper.y+.001);
  vec2 tile=vec2(paper.x,(paper.y-mat)/.99);
  float height=tile.y;
  float patina=fb(st*.73);
  vec2 crooked=st+vec2(.026,.023)*(patina-.49);
  vec3 lime=coat(crooked*.247+vec2(.35,.05),vec2(0));
  vec3 cement=coat(crooked*.367,vec2(1.,0.));
  vec3 surface=clamp(.31+lime*vec3(.97,1.07,1.34),vec3(.3),vec3(1.18));
  float lum=dot(cement,vec3(.24,.64,.12));
  float relief=(.79+patina*.38);
  float total=clamp(.33+lum*1.53,.26,1.17);
  float ends=1.-smoothstep(.0,.145,min(tile.x,1.-tile.x));
  float high=smoothstep(.52,1.,height);
  float base=1.-smoothstep(.005,.26,height);
  if(mat==2.||mat==3.||mat==8.||mat==10.){
    // Rain collects underneath copings then makes narrow streaks. In the
    // southern climate most moss occupies the masonry below the drip line.
    float vertical=fb(vec2(st.x*5.5,st.y*.24));
    float leak=smoothstep(.37,.77,vertical+.06*(patina-.5))*smoothstep(.48,1.08,height+.28*ends);
    float crust=clamp(total*1.24,.24,1.21);
    c*=surface*relief;
    float damp=.18*base+.128*ends+.13*high+.72*leak;
    if(mat==8.||mat==10.)damp+=.16*base+.18*high+.10*ends;
    c*=mix(vec3(1.),vec3(.41,.427,.393)*crust,min(1.,damp));
    float spot=fb(st*1.4+vec2(58.,-13.))+.074*cloud(st*18.);
    float peel=(spot+.084*leak+.047*ends);
    float chips=smoothstep(.667,.713,peel);
    c=mix(c,c*.65+cement*.19,chips*.84);
    if(mat==3.||mat==2.){
      vec3 brick=coat(vec2(st.x*.83,st.y*1.08),vec2(1.,1.));
      float exposed=mat==3.?1.:smoothstep(.754,.795,peel);
      c=mix(c,brick*(.75+.39*patina)*vec3(.89,1.07,1.03),exposed);
    }
    c=greenAge(c,st*1.46,.258*damp+.197*base+.064*high,.91-lit);
    if(mat==8.||mat==10.)c*=.73+.27*smoothstep(.0,.25,height);
    if(mat==10.)c*=mix(.71,1.,smoothstep(.0,.057,edge1(tile)));
  }else if(mat==4.){
    vec2 rows=vec2(st.x*4.88,st.y*3.98);
    float ridge=cos(rows.x*6.283);
    vec2 i=floor(rows);
    float t=grain(i*.763);
    float lip=fract(rows.y+.019*t);
    float wave=.86+.12*ridge+.115*sin(6.283*rows.x);
    c*=wave*(.72+.48*t)*(.79+.25*smoothstep(.0,.21,lip));
    c*=mix(vec3(total),vec3(1.),.48);
    c=greenAge(c,st*1.55,.16*(1.-lip)+.18*(1.-smoothstep(.0,.35,tile.y)),1.-lit);
  }else if(mat==6.){
    vec2 slabs=fract(st*.704);
    float margin=1.-smoothstep(.0025,.013+fwidth(st.x)*.23,edge1(slabs));
    vec2 dis=min(tile,1.-tile)*vec2(7.66,7.24);
    float lip=min(dis.x,dis.y);
    float wet=1.-smoothstep(.09,.85,lip+.33*(patina-.5));
    float gutter=exp(-.09*dis.x-.24*dis.y);
    float lichen=.419*wet+.18*gutter+.096*margin-.015;
    c*=mix(vec3(.71+.59*lum),cement*vec3(1.47,1.56,1.58)+.27,.59)*relief;
    c*=1.-.29*margin;
    c*=mix(.41,1.,smoothstep(.1,.52,lip));
    c=greenAge(c,st*1.451,lichen,1.-lit);
  }else if(mat==7.){
    // Brick parapet.
    vec3 brick=coat(vec2(st.x*.81,st.y*1.14),vec2(1.,1.));
    c=greenAge(brick*1.02,st,base*.34+.08*high+.164*ends,1.-lit);
  }else if(mat==9.){
    c*=surface*relief;
    float rib=.67+.33*smoothstep(.0,.028,edge1(tile));
    c*=rib*(.76+.24*smoothstep(.0,.26,1.-height));

    vec3 reflected=reflect(ray,n);
    float fres=.078+.535*pow(1.-clamp(abs(dot(ray,n)),0.,1.),4.);
    float film=clamp(.69*patina+.29*base+.19*ends,0.,1.);
    vec3 skyLight=incident(reflected,11.,.82+2.21*film+.018*r);
    c=mix(c,skyLight*vec3(.78,.936,1.06),probe_strength*(fres+.109)*(1.-.68*film));
  }else if(mat==11.){
    vec3 pat=coat(st*1.11,vec2(0.,1.));
    c=mix(c,c*pat*vec3(5.1,3.42,3.75),.68);
    c+=smoothstep(.053,.18,pat.r-pat.g)*vec3(.173,.045,.014);
    c*=.57+.43*smoothstep(0.,.103,edge1(tile));
  }else if(mat==15.){
    vec2 paving=fract(st*vec2(.814,1.477));
    c=mix(c*.54,cement*.84,.45)*(.53+.62*patina);
    c*=.78+.22*smoothstep(.0,.017+fwidth(st.x)*.22,edge1(paving));
    c=greenAge(c,st*.72,.17+.28*cloud(st*vec2(1.44,.24)),1.-lit);
  }else if(mat==12.){
    float rib=cos(6.283*st.x*7.4);
    float drip=fb(st*vec2(7.,.32));
    c*=.87+.17*rib+.11*sin(6.283*st.x*7.4);
    c=mix(c,vec3(.25,.089,.044),.87*smoothstep(.613,.765,drip+high*.053));
    c*=.68+lum;
  }else{
    c*=mix(vec3(.753)+cement*.59,surface,.49)*relief;
    c*=.8+.26*smoothstep(.0,.173,edge1(tile));
    if(c.r>.28&&length(paper)>.01)c=greenAge(c,st*2.,.11*ends+.114*(1.-height),1.-lit);
  }
  return max(c,vec3(.005));
}
vec3 bedroom(vec3 c,vec3 n,vec3 ray,float lit) {
  vec2 st=surfaceUV(site,n);
  float mat=floor(paper.y+.001);
  vec2 v=vec2(paper.x,(paper.y-mat)/.99);
  float edge=1.-smoothstep(.004,.069,edge1(v));
  vec3 old=coat(st*1.86+vec2(.23,.82),vec2(0.,1.));
  vec3 wear=coat(st*.79+vec2(.2,.26),vec2(1.,0.));
  vec3 lime=coat(st*1.48,vec2(0.,0.));
  float oc=fb(st*14.);
  float wet=fb(st*4.4);
  float front=clamp(dot(n,-ray),0.,1.);
  float grainy=cloud(st*vec2(28.,117.));
  float rim=pow(1.-front,3.);
  float glint=pow(max(0.,dot(reflect(ray,n),normalize(vec3(-.87,1.,-.55)))),39.);
  if(mat==1.||mat==2.||mat==3.){
    float oxide=smoothstep(.025,.15,old.r-old.g+.101*edge);
    vec3 copper=mix(vec3(.2,.073,.021),vec3(.71,.381,.141),wet);
    c*=clamp(vec3(.52)+old*vec3(3.1,2.4,2.6),vec3(.54),vec3(1.65));
    c=mix(c,copper*.79,oxide*.98);
    float chip=smoothstep(.71,.835,oc+.26*edge+.067*wet);
    c=mix(c,mix(vec3(.29,.16,.074),vec3(.81,.694,.457),oc),.88*chip);
    c+=vec3(.028,.052,.065)*rim+.014*edge;
    if(mat==3.)c=mix(c,vec3(.412,.239,.093)*(.58+oc),.44);
    
    vec3 skyLight=incident(reflect(ray,n),10.,1.68+2.31*oxide);
    c+=glint*.29+rim*.018+skyLight*(.047+.12*rim)*(1.-oxide*.72)*probe_strength;
  }else if(mat==4.){
    // Warm limewashed masonry and the pale stone sill. Plaster is chipped
    // at the leading edge; saucer and mug leave different ring stains.
    float bright=clamp(.65+.51*dot(lime,vec3(.32,.58,.1)),.58,1.15);
    c*=bright*(.774+.367*oc)*(.74+wear*.66);
    c*=mix(vec3(1.),vec3(.73,.672,.57),smoothstep(.634,.75,wet+edge*.175));
    vec2 p=site.xz;
    float stain=abs(length(p-vec2(-.964,.23))-.167);
    float mark=abs(length(p-vec2(.608,.231))-.068);
    if(n.y>.63){
      c*=1.-.31*(1.-smoothstep(.001,.011,stain))*(.39+wet);
      c*=1.-.25*(1.-smoothstep(.001,.005,mark))*smoothstep(.23,.53,wet);
      c*=1.-.22*max(0.,1.-abs(site.z-.367)*28.);
    }
    float hole=smoothstep(.737,.783,oc+.133*edge);
    c=mix(c,wear*vec3(.91,.82,.72),hole);
  }else if(mat==5.){
    c*=mix(vec3(.82)+wear*.72,lime*vec3(1.24,1.42,1.51),.54);
    c*=.78+.39*grainy;
  }else if(mat==6.){
    c*=.835+.27*oc+.032*cos(site.y*1932.);
    c*=mix(vec3(.682,.57,.473),vec3(.997),smoothstep(.0,.12,edge1(v)));
  }else if(mat==7.){
    c*=.94+.09*oc;
    
    vec3 glaze=incident(reflect(ray,n),10.,1.01+1.46*oc);
    c+=vec3(.132,.17,.21)*rim+glint*.92+glaze*(.127+.19*rim)*probe_strength;
    c=mix(c,vec3(.12,.085,.052),.7*smoothstep(.702,.781,fb(st*66.)+.101*edge));
  }else if(mat==8.){
    float limeLine=fb(st*12.)+.175*cloud(st*vec2(91.,8.));
    c*=.61+wear*.58+.27*oc+sin(site.y*697.)*.035;
    c=mix(c,vec3(.562,.395,.261),smoothstep(.737,.84,limeLine)*.61);
  }else if(mat==9.){
    c*=.71+.45*oc;
    c+=vec3(.092,.177,.023)*max(0.,dot(ray,n))*lit;
    c+=vec3(.073,.121,.05)*rim;
  }else if(mat==10.){
    c*=.58+.34*grainy+.22*oc;
    c+=vec3(.15,.101,.071)*glint;
  }else c*=.74+.32*oc+.15*wet;
  return c;
}

vec3 hazeColor(vec3 ray){
  return mix(vec3(.41,.654,.823),vec3(.986,.842,.597),smoothstep(-.2,.65,-ray.x)*.71);
}
vec3 sky(vec3 ray){
  return mix(hazeColor(ray),vec3(.032,.227,.51),smoothstep(-.02,.55,ray.y));
}
float sunDepth(sampler2D atlas,vec2 coord,float y,float stepSize,float bias){
  float total=0.;
  for(int i=-1;i<=1;i++){
    for(int j=-1;j<=1;j++){
      vec2 offset=vec2(float(i),float(j))*stepSize;
      float h=dot(textureLod(atlas,coord+offset,0.).rg,vec2(63.75,.2490234375))-8.;
      total+=smoothstep(-bias,bias,h-y-bias*1.58);
    }
  }
  return 1.-total/9.;
}
float sun(vec3 p){
  vec2 proj=p.xz+vec2(.87,.55)*(p.y-17.);
  vec2 local=(proj-vec2(0.,-.3))/6.+.5;
  if(all(greaterThan(local,vec2(.002)))&&all(lessThan(local,vec2(.998)))){
    return sunDepth(insideLight,local,p.y,1./1024.,.0076);
  }
  vec2 street=(proj-vec2(0.,-77.))/192.+.5;
  if(any(lessThan(street,vec2(.001)))||any(greaterThan(street,vec2(.999))))return 1.;
  return sunDepth(outsideLight,street,p.y,1./3072.,.067);
}
float ambientContact(sampler2D field,vec2 uv,float size){
  vec2 t=uv*size-.5,q=(floor(t)+.5)/size;
  vec2 a=fract(t);
  float d=1./size;
  return mix(mix(textureLod(field,q,0.).b,textureLod(field,q+vec2(d,0.),0.).b,a.x),
      mix(textureLod(field,q+vec2(0.,d),0.).b,textureLod(field,q+vec2(d,d),0.).b,a.x),a.y);
}
vec3 pigment(vec3 eye,vec2 fragco){
  vec3 ray=normalize(site-eye);
  float r=length(site-eye);
    vec3 n=normalize(normal_w);
  vec3 powder=vec3(0.);
  float pitting=0.;
  bool room=layer_id==8||layer_id==9;
  if((room||layer_id==0||layer_id==14||layer_id==15||layer_id==16||layer_id==17||layer_id==19)&&r<56.){
    float face=smoothstep(.48,.88,abs(n.y));
    vec2 wall=mix(vec2(site.x+.814*site.z,site.y),site.xz,face);
    vec4 grit=texture(plaster,wall*(room?2.482:.819));
    float wear=smoothstep(.018,.254,1.-dot(normal_w,normal_w));
    float nearWall=1.-smoothstep(21.,56.,r);
    vec2 slope=(grit.ba-.5)*nearWall;
    vec3 bump=vec3(slope.x,slope.y*(1.-face),mix(.814*slope.x,slope.y,face));
    n=normalize(n+(bump-dot(bump,n)*n)*(room?.049:.132));
    pitting=smoothstep(.58,.74,grit.g+.12*grit.r)*nearWall;
    powder=vec3(.125,.094,.063)*wear*nearWall*smoothstep(.233,.681,grit.r);
  }

  vec3 lightDir=normalize(vec3(-.87,1.,-.55));
  float facing=dot(n,lightDir);
  float halo=pow(max(0.,dot(ray,normalize(vec3(-.53,.55,-1.)))),4.7);
  vec3 c=paint*(1.-.071*pitting)+powder;
  if(layer_id==1){
    c=sky(ray);
  }else if(layer_id==2){
    float fold=.54+.42*sin(paper.x*23.248+cos(paper.y*4.)*.77)+.072*cos(paper.x*46.5+clock_s*.51);
    float hem=sin(paper.x*111.+.74);
    float border=smoothstep(.972,.975,paper.x)-smoothstep(.987,.992,paper.x);
    border+=smoothstep(.909,.911,paper.x)-smoothstep(.914,.916,paper.x);
    float weave=.019*cos(paper.x*294.)*.99+.028*cos(paper.y*307.);
    c=paint*mix(vec3(.32,.381,.526),vec3(1.23,1.12,.85),fold*.84+.21*paper.x);
    float selvedge=smoothstep(.818,.83,paper.x)-smoothstep(.877,.891,paper.x);
    float curl=sin(.33+paper.y*143.+.56*sin(82.*paper.y));
    float thread=1.-smoothstep(.0012,.006,abs(paper.x-.848-.017*curl));
    float crossStitch=smoothstep(.861,.905,cos(paper.y*283.));
    c*=mix(vec3(1.),vec3(.37,.638,.60),.57*border+.24*selvedge+.12*thread+.19*crossStitch*selvedge);
    c*=1.-.18*border+weave+.028*hem;
    c*=.88+.18*cloud(paper*vec2(71.,62.));
    c+=vec3(.075,.075,.068)*smoothstep(.51,.93,paper.x)*(1.-selvedge);
    c+=vec3(.128,.106,.065)*paper.x*paper.x;
    float thin=smoothstep(.17,.94,paper.x);
    c*=mix(vec3(.088,.139,.22),vec3(.814,.894,.981),thin);
    c*=.86+.13*sin(clock_s*1.31+paper.y*3.);
    c+=.015*vec3(1.,.66,.38)*grain(floor(vec2(paper.x*600.,paper.y*1521.)));
  }else if(layer_id==18){
    c=paint*(.82+.53*cos(clock_s*2.3+paper.x*7.1));
  }else if(layer_id==4){
    c=vec3(1.43,1.04,.61);
  }else{
    float lit=sun(site);
    float skyBounce=clamp(.358+n.y*.352-n.x*.19,.06,1.);
    vec3 amb=mix(vec3(.057,.089,.159),vec3(.409,.543,.721),skyBounce);
    vec3 warm=vec3(1.19,.876,.538);
    float stain=cloud(site.xz*.065+site.y*.041+vec2(clock_s*.017,0.));
    float beam=.48+.52*smoothstep(.27,.72,stain);
    float fill=clamp((site.y-2.)*.117,.38,1.);
    if(layer_id==0||layer_id==14||layer_id==15||layer_id==16||layer_id==17||layer_id==19) {
      if(r<123.)c=stonework(c,n,lit,r,ray);
      else c*=.83+.17*cloud(site.xz*.46);
    }
    if(layer_id==8||layer_id==9)c=bedroom(c,n,ray,lit);
    if(layer_id==5){
      lit=mix(.27,1.,lit);
      facing=clamp(facing*.49+.46,0.,1.);
      float motes=cloud(site.xz*.86+site.y*.74);
      c*=(.38+.61*motes)*(.55+.58*cloud(site.xz*4.3+site.y*.48));
      amb+=vec3(.018,.047,.095);
    }
    if(layer_id==8||layer_id==9){
      amb*=vec3(.749,.784,.84);
      amb+=vec3(.051,.042,.021);
      float fres=1.-max(0.,dot(n,-ray));
      if(layer_id==8&&paper.y>=7.&&paper.y<8.)amb+=vec3(.10,.124,.15)*fres;
      if(layer_id==8)facing=max(facing,-.44*facing);
    }
    if(layer_id==3){
      lit=.56+.44*lit;
      facing=abs(facing);
      amb+=vec3(.27,.211,.104);
      float rule=abs(fract(paper.y*21.)-.5);
      float line=(1.-smoothstep(.001,.023+fwidth(paper.y)*3.,rule))*(1.-smoothstep(.007,.038,fwidth(paper.y)));
      c*=1.-vec3(.17,.089,.06)*line;
      c*=.974+.046*cloud(paper*vec2(69.,73.));
    }
    float sunlight=max(0.,facing)*lit*beam;
    float contact=0.;
    if(layer_id==0&&n.y>.56&&abs(site.x)<59. &&site.z > -116.){
      vec2 uv=(site.xz-vec2(0.,-57.))/122.+.5;
      contact=ambientContact(outsideLight,uv*(2160./3072.),3072.);
    }
    if((layer_id==8||layer_id==9)&&n.y>.6&&site.y<17.32){
      contact=ambientContact(insideLight,(site.xz-vec2(0.,.21))/3.6+.5,1024.);
    }
    if(layer_id==8&&paper.y>9.&&paper.y<10.){
      amb+=vec3(.036,.063,.018)*smoothstep(16.9,17.53,site.y);
    }
    c*=amb*fill+warm*sunlight*1.21;
    c*=max(.29,1.-1.29*contact);
    if(layer_id==7)c=paint*vec3(.51,.79,1.)*(.74+.43*fb(site.xy*.061));
    if(layer_id==11)c*=.63+.37*fb(site.xy*vec2(6.,.41));
    if(layer_id==10)c=vec3(.031,.042,.067);

    float fog=1.-exp(-.00391*max(0.,r-3.)*mix(.25,1.4,smoothstep(3.,115.,r))*(1.+.42*(1.-smoothstep(2.,9.,site.y))));
    if(layer_id==7)fog=.44+.151*clamp((-site.z-199.)/49.,0.,3.);
    vec3 mist=mix(vec3(.31,.505,.684),hazeColor(ray),smoothstep(19.,115.,r));
    c=mix(c,mist,min(.987,fog));
    c+=vec3(.044,.033,.016)*halo*smoothstep(0.,29.,r);
  }
  if(layer_id!=2)c+=vec3(.107,.058,.024)*halo*smoothstep(0.,85.,r);
  if(layer_id==8||layer_id==9){
    float wood=cloud(27.*vec2(site.x*.15,site.z+site.y*.65))*.04+grain(floor(431.*(site.xy+site.z)))*.05;
    c*=.905+wood;
    if(layer_id==9&&site.y<16.84&&n.y>.91){
      vec3 rel=site-glider_p;
      vec2 shadowP=rel.xz-vec2(.87,.55)*max(0.,-rel.y);
      vec2 wing=mat2(vec2(.99,.14),vec2(-.14,.99))*shadowP;
      float w=clamp((wing.y+.21)*.58,0.,.21);
      float shadowEdge=max(abs(wing.x)-w,max(wing.y-.13,-.21-wing.y));
      c*=1.-.71*(1.-smoothstep(-.011,.024,shadowEdge))*(1.-smoothstep(.041,.25,-rel.y));
      vec2 p=site.xz;
      vec2 l=vec2(.225,.128);
      c*=1.-.68*exp(-24.*max(0.,length(p-vec2(-.967,.234))-.152));
      c*=1.-.7*exp(-67.*length(max(abs(p-vec2(.834,.258))-l*.82,vec2(.0))));
      c*=.55+.45*smoothstep(.0,.23,p.y);
      float sunspill=cloud(site.xz*vec2(6.3,16.16)+vec2(.26*sin(clock_s*.682),0.));
      c+=vec3(.048,.033,.016)*sunspill*smoothstep(.33,.82,sunspill);
      vec2 dirP=p+vec2(.04*cos(.64*clock_s),.066*sin(.54*clock_s));
      vec2 addr=clamp((dirP-vec2(-.31,.31))/vec2(.817,-.631)+.5,0.,1.);
      float leafShadow=textureLod(canopy,vec2(.5,.5)*addr+vec2(.0,.5),3.61).a;
      float occ=1.-smoothstep(.42,.51,length(addr-.5));
      c*=1.-.214*occ*leafShadow;
    }
    c*=1.-.43*smoothstep(.72,1.42,abs(site.x));
  }
  c=vec3(.003,.005,.009)+c*vec3(.997,1.,.99);
  c+=.014*(grain(fragco)-.5)*sqrt(max(vec3(.001),c));
  c*=vec3(1.018,1.003,.988);
  c+=vec3(.004,.003,.008)*(1.-smoothstep(.02,.19,dot(c,vec3(.241,.637,.122))));
  return mix(c,vec3(.972,.972,.939),dissolve);
}

void vertex(){
  vec3 local=VERTEX;
  vec2 coord=UV;
  
  vec3 p=local;
  paper=coord;
  if(layer_id==2){
    float wind=clock_s*1.08+sin(clock_s*.51);
    float phase=wind+2.61*local.x+paper.y*3.8;
    float breath=.5+.5*sin(wind*.911+.672);
    float endgate=smoothstep(0.0,.96,paper.y);
    p.z+=endgate*(.125*sin(phase)+.27*breath+.046*sin(phase*2.37+paper.x*5.8));
    p.x+=endgate*(.17*breath+.089*sin(2.19*paper.y-wind)+.028*paper.x*sin(phase));
    p.y+=endgate*(.077*breath+.032*sin(phase));
  }
  if(layer_id==10){
    float k=coord.y;
    float a=clock_s*.137+2.91-k*.031;
    float wave=sin(k*5.31-clock_s*11.37);
    p.y+=coord.x*coord.x*(.034+.167*wave)*smoothstep(.15,.68,sin(clock_s*1.91-k*.66));
    p.x+=33.*cos(a)+k*1.41+2.*sin(4.1*k);
    p.y+=21.14+2.76*sin(a*2.)+1.511*sin(k*2.51);
    p.z+=-56.+13.*sin(a*3.41)+2.68*k;
  }
  if(layer_id==18){
    float tt=clock_s*.67+coord.x*9.37;
    float k=fract(tt*.093);
    float swing=sin(tt*1.77);
    p.x+=k*.83+.176*swing;
    p.y-=k*4.714-.023*cos(tt*3.77);
    p.z-=.534*sin(tt*.641+k)+.143*cos(tt*2.11);
  }
  if(layer_id==4){
    p.x+=.186*sin(clock_s*.57+p.y*.84+p.z*1.4);
    p.y+=.117*cos(clock_s*.73+p.x*2.1+p.y*1.92);
  }
  if(layer_id==5){
    p.x+=.081*sin(clock_s*2.11+p.z*.6+p.y*.46)+.025*sin(p.z*5.4+clock_s*2.3);
    p.z+=.056*cos(clock_s*1.66+p.x*.73-p.y*.8);
  }
  if(layer_id==12||layer_id==21){
    float rush=sin(.69*clock_s-.137*p.x+.114*p.z);
    float swirl=.49+.34*rush;
    float pass=1.-smoothstep(1.,7.3,length(glider_p-p));
    float k=(layer_id==21?.19:1.)*(1.37+.64*rush+.47*pass);
    float vv=.58+.42*clamp((p.y-7.)*.32,0.,1.);
    float phase=1.03*clock_s+.483*p.z+p.x*.19;
    p.x+=k*vv*(.052*sin(phase)+swirl*.041*sin(p.y+.77*clock_s)*cos(p.z*1.14));
    p.y+=k*.044*sin(.87*p.y+phase+.39*p.x);
    p.z+=k*(.042*cos(.71*phase+p.x*.333)+.073*pass);
    float tip=clamp(paper.y,0.,1.)*k;
    p.x+=tip*.038*sin(3.72*clock_s+2.03*p.z+2.62*p.y);
    p.y+=tip*(.021*cos(3.72*clock_s+1.41*p.x)-.059*pass);
  }
  if(layer_id==6||layer_id==20){
    p.z+=.117*paper.x*sin(2.13*clock_s+2.71*p.x+.7*p.y);
    p.y+=.025*paper.x*cos(2.7*clock_s+2.8*p.x-1.24*p.z);
  }

  VERTEX=p;
  paint=COLOR.rgb;
  site=(MODEL_MATRIX*vec4(p,1.)).xyz;
  normal_w=mat3(MODEL_MATRIX)*NORMAL;
}
void fragment(){
  ALBEDO=pigment(CAMERA_POSITION_WORLD,FRAGCOORD.xy);
  if(layer_id==3 && passage_light>.0001){
    // Through the two seams, the paper catches the same view-space
    // light on both sides, until it is back in the light of the room.
    vec3 crease=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    float glow=abs(dot(crease,normalize(vec3(-.48,.819,-.31))));
    ALBEDO=mix(ALBEDO,paint*vec3(1.36,1.23,1.04)*(.7+.68*glow),passage_light);
  }
}
