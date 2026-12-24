shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform sampler2D scene_depth:hint_depth_texture,repeat_disable,filter_nearest;
uniform sampler3D eddies:repeat_enable,filter_linear;
uniform float weight=1.;
uniform vec2 weather;
uniform vec3 eye;
uniform bool home;
uniform float climbing;
uniform bool dragon;
uniform float shed;
#include "res://sky/cloud_wind.gdshaderinc"
uniform float water_plane = -2000.;
varying vec3 world;
varying flat vec3 center;
varying flat vec3 radii;
varying flat float density;
void vertex(){
    vec4 seed=INSTANCE_CUSTOM;
    float r=length(MODEL_MATRIX[0].xyz);
    float life=fract(seed.x+weather.x*(dragon?.32:.024)*(.65+.67*seed.y));
    float growth=smoothstep(0.,.22,life)*(1.-smoothstep(.68,1.,life));
    center=MODEL_MATRIX[3].xyz;
    if(home && center.z>-320.){
        // Lift the low summer ceiling as the valley warms. Leave the
        // saddle open rather than passing a flat cloud across the lens.
        float lane=1.-smoothstep(14.,114.,abs(center.x));
        center.y+=lane*climbing*(.146*abs(center.z)+39.);
        center.x+=climbing*lane*sign(center.x)*22.;
        growth*=1.-.45*climbing*lane;
    }
    if(!home&&!dragon){
        if(seed.w>.65)center.z+=eye.z*.79;
        else center.z+=720.*round((eye.z-center.z)/720.);
    }
    float phi=seed.z*6.283+life*3.;
    center+=r*vec3((life-.5)*1.22,.48*life+.29*sin(phi),.34*cos(phi));
    if(dragon){
        // Move off the surface, lift, entrain and evaporate. Use the
        // joint's local lateral axis even as it turns away from the lens.
        float peel=life*(.51+.91*life)*(.79+.55*shed);
        center+=(seed.w<.5?-1.:1.)*MODEL_MATRIX[0].xyz*peel*(1.32+.67*seed.z);
        center+=r*peel*vec3(.78*cos(phi),1.16+.93*seed.z,.88*sin(phi));
        r*=.81+.76*life+.22*shed;
        growth*=1.-.44*life;
    }
    radii=vec3(1.25,.66+.4*seed.z,.96)*r*(.56+.44*growth);
    density=(dragon?.4:seed.w)*growth;
    // In unit-sphere space the horizon is a circle on dot(o,p) = 1.
    // The cone limits raster work only. Density remains a 3D integral.
    vec3 o=(CAMERA_POSITION_WORLD-center)/radii;
    float d2=dot(o,o);
    if(d2>1.125){
        vec3 axis=o*inversesqrt(d2);
        vec3 u=normalize(cross(axis,abs(axis.y)<.94?vec3(0.,1.,0.):vec3(1.,0.,0.)));
        vec3 v=cross(axis,u);
        vec3 rim=o/d2+sqrt(1.-1./d2)*(VERTEX.x*u+VERTEX.y*v);
        world=center+rim*radii;
        POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);
    }else{
        // Camera within a cloud. The whole frustum may be immersed.
        vec2 xy=VERTEX.xy*1.42;
        POSITION=vec4(xy,.5,1.);
        world=CAMERA_POSITION_WORLD+mat3(INV_VIEW_MATRIX)*vec3(xy.x/PROJECTION_MATRIX[0][0],xy.y/PROJECTION_MATRIX[1][1],-1.);
    }
    // Test a lower bound on camera-space depth before evaluating any
    // noise. The ray still terminates on the true depth inside the cloud.
    vec3 row_z=vec3(VIEW_MATRIX[0].z,VIEW_MATRIX[1].z,VIEW_MATRIX[2].z);
    float front=dot(row_z,CAMERA_POSITION_WORLD-center)-length(row_z*radii)-.032;
    vec4 clip=PROJECTION_MATRIX*vec4(0.,0.,-max(.001,front),1.);
    POSITION.z=clamp(clip.z/clip.w,0.,1.)*POSITION.w;
    // Suppress whole instances submerged behind the actual waterline.
    bool drowned=water_plane>-1000. && CAMERA_POSITION_WORLD.y>water_plane && center.y+radii.y<water_plane;
    if(weight<=0. || density<.003 || drowned)POSITION=vec4(2.,2.,2.,1.);
}
void fragment(){
    vec3 ray=normalize(world-CAMERA_POSITION_WORLD);
    vec3 o=(CAMERA_POSITION_WORLD-center)/radii;
    vec3 d=ray/radii;
    float dd=dot(d,d);
    float closest=-dot(o,d)/dd;
    vec3 mid=o+d*closest;
    float h=1.-dot(mid,mid);
    if(h<=0.)discard;
    float reach=sqrt(h/dd);
    float z=textureLod(scene_depth,SCREEN_UV,0.).r;
    vec4 v=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
    float stop=length(v.xyz)/max(.00001,v.w);
    if(ray.y<-.0001&&water_plane>-1000.)stop=min(stop,(water_plane-CAMERA_POSITION_WORLD.y)/ray.y);
    float span=min(stop,closest+reach)-max(0.,closest-reach);
    float fade=dragon?smoothstep(.7,3.2,closest):smoothstep(6.,31.,closest);
    if(span<=0. || fade<=0.)discard;
    float optical=weight*fade*density*(1.-exp(-span/radii.z*h*1.42));
    if(dragon)optical*=smoothstep(.01,.59,h);
    if(optical<.00078)discard;
    vec3 n=mid-d*reach;
    vec3 pos=CAMERA_POSITION_WORLD+ray*(closest-.68*reach);
    vec3 flow=dragon?cloud_wind(pos,weather.x):pos*(home?.006:.012)+weather.x*vec3(.012,-.019,.022);
    vec3 cloud_sample=textureLod(eddies,flow,0.).rgb;
    float billow=cloud_sample.r-.49;
    float curl=textureLod(eddies,flow*3.89+billow*.29,0.).r-.49;
    float grain=textureLod(eddies,flow*8.3+curl*.19,0.).r-.49;
    // Erode the soft rim at the scale resolved by the camera.
    float detail=1.-smoothstep(.01,.065,length(fwidth(flow)));
    float mist=(textureLod(eddies,flow*17.2+grain*.22,0.).r-.49)*detail;
    float body=smoothstep(.045,.59,h+1.27*billow+.63*curl+.27*grain+.14*mist-.11);
    float shade=cloud_sample.g-.49;
    float sun=clamp(dot(n,vec3(-.59,.76,-.27)),0.,1.);
    float west=pow(max(0.,dot(ray,normalize(vec3(-.17,.03,-1.)))),5.);
    float light=smoothstep(-.95,1.,n.y-.43*n.x+.49*sun+.57*curl+.32*grain+.11*mist+.88*billow-.51*shade);
    vec3 shadow=home?vec3(.39,.57,.75):vec3(.115,.132,.225);
    vec3 crown=home?vec3(1.26,1.21,1.05):mix(vec3(.66,.54,.61),vec3(1.37,.73,.43),west);
    vec3 col=mix(shadow,crown,light);
    col+=vec3(.58,.41,.25)*pow(1.-h,2.)*(.32+west)*sun;
    col*=mix(vec3(1.),vec3(.15,.28,.63),weather.y);
    if(dragon)col+=stream.w*vec3(.37,.85,1.22)*(.54+.55*light);
    ALBEDO=col;
    ALPHA=optical*body;
}
