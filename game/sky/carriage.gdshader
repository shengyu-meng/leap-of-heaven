shader_type spatial;
render_mode unshaded;
#include "res://sky/skylight.gdshaderinc"
uniform float lit;
uniform float open_window = 0.0;
uniform float near_side = 0.0;
uniform float route = 0.0;
varying vec2 face_coord;
varying flat float pane;
varying flat float sash;
void vertex(){
    face_coord=VERTEX.xy/vec2(1.023,-1.273);
    pane=float(INSTANCE_ID/2);
    sash=pane==14.0 && float((INSTANCE_ID%2)*2-1)==near_side ? open_window:0.0;
    VERTEX.y=mix(VERTEX.y,.636,sash*.872);
}
void fragment(){
    float glow=smoothstep(pane/29.,(pane+3.)/29.,lit);
    // A second pane in front of the compartments. The tracks and sky
    // travel over the glass, leaving the actual open sash untouched.
    vec3 surface_normal=normalize(NORMAL);
    vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,surface_normal);
    float angle=clamp(abs(dot(VIEW,surface_normal)),.0,1.);
    vec2 p=face_coord+.009*VIEW.xy/(angle+.36);
    vec3 moving_light=incident(ray,3.,1.23+.41*abs(p.y));
    float pick=fract((pane+5.13+route)*.61803);
    float rim=1.-smoothstep(.426,.506,max(abs(p.x),abs(p.y)));
    float stripe=1.-smoothstep(.0,.027,abs(p.y+.292));
    vec3 sea=mix(vec3(.23,.373,.416),vec3(.025,.068,.095),smoothstep(-.28,.09,p.y));
    float sliver=.17*smoothstep(.38,.51,p.x-.41*p.y);
    float pinch=abs(p.y-.147);
    float fold=abs(p.x)+.315*pinch*pinch;
    float sheet=.62+.266*cos(fold*81.+pick*16.);
    float drape=smoothstep(.344+pick*.086,.369+.086*pick,fold);
    float tie=1.-smoothstep(.015,.026,pinch);
    vec3 gold=mix(vec3(.978,.614,.282),vec3(1.274,.507,.183),p.y+.5);
    gold*=.92+.12*cos(9.3*p.x);
    float lantern=length((p-vec2(.077,-.244))*vec2(1.,1.16));
    gold+=vec3(.71,.406,.188)*(1.-smoothstep(.022,.12,lantern));
    gold*=1.-.21*(1.-smoothstep(.014,.027,abs(p.y+.326)));
    float guest=0.;
    for(int i=0;i<2;i++){
        float h=fract(sin((pane+1.43+route+float(i)*.816)*41.1)*194.663);
        vec2 q=p-vec2((i==0?-.21:.216)+sin(h*16.)*.068,.011+.214*fract(11.12*h));
        // Seated readers, travel hats and loosely tied hair behind
        // the glass. Different heights and lean keep the aisle alive.
        q.x+=.042*h+q.y*(h-.49)*.416;
        float head=length(q*vec2(1.18,.928));
        float bun=length(q+vec2(.083,.05))-.049;
        float brim=length((q+vec2(.0,.05))*vec2(1.,6.5))-.147;
        float shoulders=length((q-vec2(.017,.311))*vec2(1.,.65));
        float neck=length((q-vec2(.0,.146))*vec2(1.4,.51));
        float shape=min(min(head-.112,shoulders-.189),neck-.064);
        if(h>.79)shape=min(shape,brim);
        else if(h>.671)shape=min(bun,shape);
        guest=max(guest,(1.-smoothstep(-.008,.018,shape))*step(.521,h));
    }
    float blind=1.-smoothstep(-.012,.012,p.y+.517-.234*pick*pick);
    gold*=1.-guest*(.514+.198*pick)*(1.-smoothstep(.01,.19,sash));
    vec3 folds=mix(vec3(.984,.326,.126)*sheet,vec3(1.,.658,.231),tie);
    gold=mix(gold,folds,drape*.86);
    gold=mix(gold,vec3(.53,.21,.096)*(.95+.25*cos(p.y*121.)),blind);
    gold*=.675+.415*fract(pick*6.1);
    vec3 view=mix(sea,gold,.10+glow*(.51+.229*pick));
    view+=vec3(sliver+.22*stripe);
    view=mix(view,vec3(.056,.041,.044)+gold*.047,sash);
    float film=.124+.53*pow(1.-angle,3.);
    view=mix(view,moving_light*vec3(.91,1.07,1.16),probe_strength*film*(1.-sash));
    ALBEDO=mix(vec3(.028,.056,.059),view,rim);
}
