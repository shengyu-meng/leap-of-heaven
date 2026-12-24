// Return a continuous width and elevation about the bending centreline.
// Every cross-section includes the rounded ends of its neighbours.
// Keep indices constant in the inner ray loop. The compiler can then
// share each edge and its projection across all samples of this ray.
vec3 segment(vec3 pos,vec3 best,vec4 a,vec4 b,float index_at){
    vec3 ab=b.xyz-a.xyz;
    float u=clamp(dot(pos-a.xyz,ab)/max(.00001,dot(ab,ab)),0.,1.);
    vec3 p=(pos-a.xyz-ab*u)/mix(a.w,b.w,u);
    float d=dot(p,p);
    float blend=smoothstep(-.18,.18,best.x-d);
    return mix(best,vec3(d,p.y,index_at+u),blend);
}
vec3 section(vec3 pos){
    vec3 best=segment(pos,vec3(100.,0.,0.),joints[0],joints[1],0.);
    best=segment(pos,best,joints[1],joints[2],1.);
    best=segment(pos,best,joints[2],joints[3],2.);
    best=segment(pos,best,joints[3],joints[4],3.);
    return segment(pos,best,joints[4],joints[5],4.);
}

vec2 brow(vec3 q,vec3 turbulence){
    vec3 p=q+turbulence;
    float pet=air.w*smoothstep(.21,.56,q.z);
    p.y+=pet*1.63*min(p.y+.078,0.);
    vec2 form_sample=textureLod(form,.5+.5*p,0.).rg;
    float fade=1.-smoothstep(.83,1.,max(max(abs(p.x),abs(p.y)),abs(p.z)));
    vec3 muzzle=(q+turbulence*.41-vec3(0.,-.105,.534))*vec3(1.,1.19,.43);
    return vec2(max(form_sample.r*fade,air.w*.81*(1.-smoothstep(.111,.169,length(muzzle)))),form_sample.g);
}

vec4 scatter(vec3 eye_position,vec3 direction,float stop,vec2 pixel,float resolution,bool neck_cloud){
    vec3 origin=(local_from_world*vec4(eye_position,1.)).xyz;
    vec3 ray=mat3(local_from_world)*direction;
    vec3 entry=min((-1.-origin)/ray,(1.-origin)/ray);
    float start=max(0.,max(entry.x,max(entry.y,entry.z)));
    vec3 leave=max((-1.-origin)/ray,(1.-origin)/ray);
    stop=min(stop,min(leave.x,min(leave.y,leave.z)));
    if(direction.y<-.0001&&water_plane>-1000.)stop=min(stop,(water_plane-eye_position.y)/direction.y);
    if(stop<=start)return vec4(0.);
    vec3 face=(cranium*vec4(eye_position,1.)).xyz;
    vec3 forward=mat3(cranium)*direction;
    float metre=length(forward);
    // Reject empty rays before reading any density textures. Enclosing
    // balls also tighten the interval when looking along the creature.
    // Only march the spline where a sphere enclosing the neck is in
    // range. The head extends far beyond it, especially at the swing.
    vec2 neck=vec2(stop,start);
    if(neck_cloud){
        float first=stop;
        float last=start;
        for(int i=0;i<6;i++){
            vec3 c;
            float r;
            if(i==5){
                neck=vec2(first,last);
                c=face/metre;
                r=1.12/metre;
            }else{
                vec4 a=joints[i];
                vec4 b=joints[i+1];
                c=eye_position-.5*(a.xyz+b.xyz);
                r=1.22*max(a.w,b.w)+.5*distance(a.xyz,b.xyz);
            }
            vec3 axis=i==5?forward/metre:direction;
            float middle=-dot(c,axis);
            float h=r*r-dot(c+middle*axis,c+middle*axis);
            if(h>0.){
                first=min(first,middle-sqrt(h));
                last=max(last,middle+sqrt(h));
            }
        }
        start=max(start,first);
        stop=min(stop,last);
    }else{
        float closest=-dot(origin,ray)/dot(ray,ray);
        vec3 centre=origin+closest*ray;
        float width=(1.-dot(centre,centre))/dot(ray,ray);
        if(width<=0.)return vec4(0.);
        start=max(start,closest-sqrt(width));
        stop=min(stop,closest+sqrt(width));
    }
    if(stop<=start)return vec4(0.);
    float quality=clamp(resolution/1080.,1.,1.55);
    // Preserve the number of samples across the brow as the dragon
    // changes scale. A close encounter keeps the finest spacing.
    float stride=mix(max(1.38,metre*20.5),max(3.2,metre*23.),air.w);
    float lod=mix(55.,97.,air.w);
    int count=neck_cloud ? int(clamp((stop-start)*stride*quality,mix(20.,28.,air.w),lod*quality))
                    : int(clamp((stop-start)*1.42,7.,11.)*quality);
    float ds=(stop-start)/float(count);
    vec3 seed=fract(pixel.xyx*.1031);
    seed+=dot(seed,seed.yzx+33.33);
    // Keep the dither footprint bounded in metres. Otherwise the same
    // screen-space offset turns into coarse grain in thick clouds.
    float jitter=.5+min(.64,.215/max(.001,ds))*(fract((seed.x+seed.y)*seed.z)-.5);
    float trans=1.;
    // The first cloud flies against almost the same peach light as the
    // sky. A cooler shadow under the ridge lets the body read at a turn.
    float city=(1.-voyage.y)*(1.-air.w)*(1.-.902*air.y)*(neck_cloud?.92:.825);
    float glint=0.;
    vec3 watch=-forward/max(.000001,metre);
    float front=smoothstep(.71,.985,watch.z);
    float facing=smoothstep(-.82,-.37,watch.z);
    vec3 sum=vec3(0.);
    for(int i=0;i<count;i++){
        float distance_in_air=start+(float(i)+jitter)*ds;
        vec3 pos=eye_position+direction*distance_in_air;
        vec3 q=face+forward*distance_in_air;
        vec3 p=origin+ray*distance_in_air;
        vec3 tube=vec3(dot(p,p),p.y,0.);
        if(neck_cloud){
            tube=vec3(4.,(q.y+.084)*2.25,0.);
            if(distance_in_air>=neck.x && distance_in_air<=neck.y)tube=section(pos);
        }
        bool head=neck_cloud&&dot(q,q)<1.25;
        if(tube.x>1.42&&!head)continue;
        vec3 flow=cloud_wind(pos,air.x);
        vec4 cloud_sample=textureLod(field,flow,0.);
        float billow=cloud_sample.r-.49;
        float curl=cloud_sample.a-.49;
        vec3 spindle=vec3(curl,-billow,billow-curl);
        float detail=textureLod(field,flow*3.15+spindle*.28,0.).r-.49;
        // The visitor shrinks from the size of the valley to a hand span.
        // Keep the same drifting field but let smaller rolls gather on
        // its cheek. Fade in value space so a change of scale never
        // sweeps the field past the child's fingers.
        if(neck_cloud && air.w>.54){
            float near_hand=smoothstep(.54,.987,air.w);
            vec3 breath=q*vec3(.92,1.13,.82)+air.x*vec3(.031,-.07,.095);
            vec4 fold=textureLod(field,breath+.139*spindle,0.);
            float tuft=textureLod(field,breath*3.37+.21*fold.arg,0.).r-.49;
            billow=mix(billow,fold.r-.49,.85*near_hand);
            curl=mix(curl,fold.a-.49,.83*near_hand);
            detail=mix(detail,tuft*1.34,.92*near_hand);
        }
        float tide=.5+.5*sin(air.x*1.13+pos.z*.307+pos.y*.116+billow*3.);
        float erosion=(shed*.17+tide*.24)*(1.-.78*air.w);
        float grain=billow*1.39+detail*.57+curl*.72;
        // The galactic wind shears the denser parts into rolls. Lighting
        // and dissolution travel in the same field as the daytime cloud.
        float flutter=starlight*(.52*tide+.29*shed+.19*(curl+.5));
        erosion+=starlight*(.056+.16*tide-.31*curl);
        float density=0.;
        float above=tube.y;
        float lift=0.;
        float base=neck_cloud?.31:.67;
        float star_crest=0.;
        float sunward=0.;
        float underlight=0.;
        if(neck_cloud){
            // Combine guides first. Light, erosion and extinction are
            // evaluated once for the combined cloud, including at the nape.
            // Carry the density outwards with the eddies. A broad, thin
            // skirt goes to zero before the acceleration volume ends.
            float peel=(.58+.42*tide)*(.54+.46*shed)*(1.-.72*air.w);
            float veil=tube.x-(.57+.54*peel)*billow-(.34+.47*peel)*curl-.22*detail;
            float core=(1.-smoothstep(-.035,1.24,veil))*(1.-smoothstep(.62,1.41,tube.x));
            float mass=core;
            if(head){
                vec3 twist=vec3(billow+.45*curl,detail*.61+curl*.58,billow*.57+.34*detail);
                vec3 wisps=twist*(.061+.126*erosion+.104*peel-.018*air.w);
                wisps.y-=peel*(.066+.21*curl);
                wisps.xz-=q.xz*peel*(.084+.245*billow);
                vec2 guide=brow(q,wisps);
                // The culling sphere is only a work bound. Dissolve in
                // undeformed space too, even as gusts push material past it.
                float strand=1.-smoothstep(.59,1.246,dot(q,q));
                float plume=guide.r*strand;
                // Let the outlines disperse with the curl but keep deep shadow
                // where two masses of cloud overlap above the mouth.
                float height=smoothstep(-.32,.47,q.y+.19*curl);
                float browLight=height*(1.-guide.g);
                // Light reflected from the cloud deck gathers on the low
                // curls of vapour. Wind can open a gap above them.
                float low=1.-smoothstep(-.354,-.089,q.y+.082*billow);
                underlight=low*plume*smoothstep(.07,.49,q.z)*(1.-air.w);
                // Self-shadow travels with the same billow as the density.
                // The clearings catch the last light over the muzzle, even
                // when the cloud is seen against an equally bright sky.
                sunward=plume*(1.-.86*core)*(.364-.969*guide.g+.53*browLight)*(1.-.78*air.w);
                star_crest=starlight*plume*(.49+.38*tide+.36*curl);
                mass=core+plume*(1.-.91*core)*(1.14-.14*air.w);
                above=mix(above,(q.y+.084)*2.25,max(strand*smoothstep(1.05,1.42,tube.x),smoothstep(.0,.85,plume)*(1.-core)));
                // A break in the shadow under the crest. It opens as the
                // head rolls into the light, then sheds with the next eddy.
                vec3 socket=vec3(abs(q.x),q.y,q.z)+wisps*.21-vec3(.244,-.041,.328);
                socket.y+=.34*socket.z;
                socket*=vec3(.86,2.31,.95);
                float side=smoothstep(-.18,.18,sign(q.x)*watch.x);
                float lamp=exp(-383.*dot(socket,socket))*smoothstep(-.41,.197,grain+.14);
                glint=max(glint,lamp*mix(side,1.,front*front));
            }
            density=mass*(.083+.917*smoothstep(-.25,.87,mass+grain-erosion-.096));
            density*=1.-voyage.x*.47*smoothstep(3.78,5.,tube.z);
            base=mix(.316,metre*9.,air.w)*(1.-.38*flutter);
            density*=1.-flutter*(.48-.41*smoothstep(-.27,.19,grain));
            // Starlight illuminates existing mist. Giving the sculpt its
            // own minimum opacity here used to trace a rigid muzzle.
            density+=star_crest*.21*smoothstep(-.41,.68,grain+.21);
            base+=star_crest*.148;
        }else{
            float edge=.71-tube.x+grain-erosion*.6;
            float body=smoothstep(-.13,.72,edge)*(1.-smoothstep(.43,.995,tube.x));
            density=max(body,.26*(1.-smoothstep(.03,.65,tube.x))*(1.+detail));
            vec3 local=pos-rider;
            lift=draft.x*(1.-smoothstep(1.,4.6,length(local.xz)));
            float roll=abs(local.x)-1.22-.24*sin(pos.z*1.8+air.x*3.);
            float froth=exp(-2.6*roll*roll-1.6*(local.y+.62)*(local.y+.62));
            density+=lift*froth*(1.35+detail)*(1.-smoothstep(.65,.98,tube.x));
            float beneath=1.-smoothstep(-1.45,-.3+.76*abs(local.x),local.y);
            float clear=smoothstep(1.2,5.6,length(local.xz*vec2(1.5,1.)));
            density*=mix(beneath,1.,clear)*smoothstep(.9,4.,distance_in_air);
        }
        if(density<.004)continue;
        float shade=cloud_sample.b-.5-2.49*sunward;
        float light=smoothstep(-.69,.77,.73*above+.77*detail+.91*billow+.39*curl-.99*shade-.30*density);
        vec3 c=mix(vec3(.066,.121,.234),vec3(1.34,.978,.752),light);
        c+=vec3(.246,.198,.123)*clamp(.25+detail*1.83+.38*lift,0.,1.)*(.38+.62*light);
        c+=lift*vec3(.51,.52,.29)*(.4+draft.y);
        c*=mix(vec3(1.),vec3(.246,.413,.765),air.y);
        // Moonlight from within. Feathery edges glow blue, the moving
        // ridge catches warm starlight. Nothing is drawn outside the fog.
        float silver=.49+.26*light+.11*tide+.23*(1.-density);
        silver*=1.+starlight*(.18-.49*density+.32*curl);
        c+=flutter*vec3(.23,.138,.30)*smoothstep(-.39,.22,grain);
        c+=stream.w*silver*mix(vec3(.291,.906,1.19),vec3(1.03,.97,.705),smoothstep(.51,1.07,light+.19*curl));
        if(neck_cloud && starlight>.001){
            float sun=.5+.5*sin(air.x*.89-q.z*4.31+q.y*5.37+curl*3.);
            float dorsal=smoothstep(-.18,.68,above+.66*billow+.71*detail+.35*curl+.13*sun);
            c*=1.-starlight*(.54-.52*dorsal);
            c+=vec3(1.04,.69,.36)*(.13+.34*sun)*dorsal*(.43+.51*star_crest+.36*curl)*starlight;
            c+=vec3(.87,.64,.44)*star_crest*(.078+.154*sun);
        }
        if(city>.001){
            float crest=smoothstep(-.043,.674,above+.48*curl+.68*billow-.55*shade-.28*density+.29*detail);
            float silt=.43+.27*tide+.34*curl;
            vec3 veil=mix(vec3(.011,.052,.151),vec3(.775,.837,.886),crest);
            veil+=vec3(.013,.104,.171)*(.92+.375*silt)+.127*c+vec3(.512,.268,.112)*crest*crest*silt;
            c=mix(c,veil,city);
        }
        c*=max(.115,1.-.265*air.w+1.59*min(sunward,0.));
        c+=vec3(1.38,.912,.631)*max(0.,sunward)*(.93+.62*tide);
        c+=vec3(.81,.457,.29)*underlight*(.56+tide*.89);
        float a=1.-exp(-density*ds*base);
        sum+=trans*a*c;
        trans*=1.-a;
        if(trans<.022)break;
    }
    vec3 colour=sum/max(.001,1.-trans)+glint*facing*(1.-.86*shed)*(1.-air.w)*vec3(1.67,.893,.32);
    float caress=0.;
    if(neck_cloud&&air.w>.001){
        origin=face;
        ray=forward;
        vec3 v=normalize(ray);
        vec3 brow=vec3(sign(origin.x)*.26,-.013,.321)-origin;
        vec3 eye_offset=dot(v,brow)*v-brow;
        float bend=eye_offset.y-mix(1.7,4.9,greeting.x)*eye_offset.z*eye_offset.z;
        float lid=length(vec2(bend*mix(2.3,8.5,greeting.x),eye_offset.z*.66));
        float warm=.37+.095*sin(1.69*air.x);
        float proximity=dot(eye_offset,eye_offset);
        float gleam=2.9*exp(-1050.*lid*lid-97.*proximity)+warm*exp(-123.*proximity);
        vec3 bloom=vec3(1.28,.66,.21)*gleam;
        colour+=air.w*(bloom+vec3(.106,.128,.187)+.156*smoothstep(.36,.97,trans)*vec3(1.,.62,.19));

        // Soft light where the muzzle meets the fingertip. Mask it by the
        // actual distance to the hand, so it cannot bleed across the rider.
        vec3 tip=fingertip-origin;
        float along=dot(tip,v);
        vec3 delta=tip-along*v;
        float radius=dot(delta,delta);
        float soft=1.-smoothstep(.04,.23,along-stop*length(ray));
        caress=soft*greeting.y*(.77+.2*sin(air.x*3.4))*
            (.34*exp(-radius*47.)+.59*exp(-radius*700.));
        colour=mix(colour,vec3(2.12,.93,.34),caress);
    }
    float opacity=max((1.-trans)*air.z*(1.-.06*air.w),caress);
    return vec4(colour,opacity);
}
