shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// ISOLATED QA ONLY — R3 alpha cap experiment; not production or shipped shader.
// Original R2 foliage RGB, ORM, normal, AO, wind/reveal/threshold unchanged.
// Original wind weights retained, source canopy bound includes .16m local pad.
const bool foliage = true;
uniform sampler2D surface_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface_ao : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D alpha_tail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool trial_alpha_enabled = false;
uniform float trial_cap : hint_range(7.,7.5) = 7.;
uniform float normal_strength = 0.75;
uniform float wind_strength : hint_range(0.,0.16) = 0.085;
void vertex() {
    if (foliage) {
        // Static wooden geometry. Crown displacement is smoothly height-weighted and
        // bound to stable world-space instance roots. No movement/collision changes.
        vec3 root = MODEL_MATRIX[3].xyz;
        float h = smoothstep(2.4, 6.2, VERTEX.y);
        float sway = sin(TIME * 1.35 + root.x * 0.072 + root.z * 0.094);
        float flutter = sin(TIME * 4.2 + VERTEX.x * 3.1 + VERTEX.z * 2.7 + root.x * 0.21);
        VERTEX.x += h * wind_strength * (0.72 * sway + 0.28 * flutter);
        VERTEX.z += h * wind_strength * (0.44 * sway + 0.16 * flutter);
        // Preserve the old anti-obstruction intent at close camera distance,
        // without moving the trunk. Instance-local crown center, not world origin.
        vec3 center = (MODELVIEW_MATRIX * vec4(0.3, 4.6, 0.0, 1.0)).xyz;
        float reveal = max(smoothstep(2.9,4.1,length(center.xy)),smoothstep(8.0,10.5,-center.z));
        VERTEX = vec3(0.3,4.6,0.0) + (VERTEX - vec3(0.3,4.6,0.0)) * reveal;
    }
}
void fragment() {
    vec4 texel = texture(surface_albedo, UV);
    vec3 base = texel.rgb;
    // No alternate RGB sample. Sample ordinary tail alpha unconditionally
    // before varying LOD selection; derivatives must remain defined. The
    // separate authored tail is only used in isolated Far mesh QA.
    vec2 dx = dFdx(UV);
    vec2 dy = dFdy(UV);
    vec2 tex_size = vec2(textureSize(alpha_tail,0));
    float footprint = max(length(dx * tex_size),length(dy * tex_size));
    float estimated_lod = log2(max(footprint,0.000001));
    float ordinary_alpha = texture(alpha_tail,UV).a;
    float capped_alpha = textureLod(alpha_tail,UV,trial_cap).a;
    float candidate = estimated_lod > trial_cap ? capped_alpha : ordinary_alpha;
    ALPHA = trial_alpha_enabled ? candidate : texel.a;
    ALPHA_SCISSOR_THRESHOLD = 0.45;
    vec3 orm = texture(surface_orm, UV).rgb;
    // Leaf vertex tint multiplied by the original regional color, softened
    // by the per-instance palette authored in the placement adapter.
    ALBEDO = foliage ? base * COLOR.rgb : base;
    ROUGHNESS = orm.g;
    METALLIC = 0.;
    AO = texture(surface_ao,UV).r;
    AO_LIGHT_AFFECT = .25;
    NORMAL_MAP = texture(surface_normal, UV).rgb;
    NORMAL_MAP_DEPTH = normal_strength;
    if (foliage) BACKLIGHT = ALBEDO * .13;
}
