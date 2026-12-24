// The optical guide, the wake and the peeling particles share the same
// transport. The field rides part of the way with the cloud. Its remaining
// relative velocity carries each tuft from the brow down the spine.
uniform vec4 stream;
vec3 cloud_wind(vec3 point, float seconds){
    return (point-stream.xyz)*vec3(.084,.093,.076)+seconds*vec3(.018,-.038,.069);
}
