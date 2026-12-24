// Local frame shared by the continuous stream, its detached sheets and
// the ballistic beads. Path = throw, gain in width, surface, layer.
// 0 free, 1 strikes ridge, 2 follows tiles, 3 leaves the eaves.
instance uniform vec4 path;
float v_start(){return path.z>2.5?3.75:1.85;}
float travel(float down){
    float v=v_start();
    return (sqrt(v*v+19.62*max(down,0.))-v)/9.81;
}
float advance(float f,float t,float time_max){
    return path.z==2.?f:t/time_max;
}
