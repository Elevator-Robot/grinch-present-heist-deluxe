shader_type spatial;

// Project the fragment to the actor's depth in perspective. Only cut out
// scenery between the camera and that actor. Residents can follow outside.
uniform vec3 actors[11];
uniform int actor_count;
void fragment() {
    for (int i = 0; i < actor_count; i++) {
        vec3 center = (VIEW_MATRIX * vec4(actors[i], 1.0)).xyz;
        if (VERTEX.z > center.z) {
            vec2 offset = VERTEX.xy * center.z / VERTEX.z - center.xy;
            float radius = i == 0 ? 0.95 : 0.73;
            if (length(offset) < radius) {
                discard;
            }
        }
    }
    ALBEDO = COLOR.rgb;
    ROUGHNESS = 0.9;
}
