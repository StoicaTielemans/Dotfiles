// Subtle animated aurora background for Ghostty.
// Terminal text/UI is kept on top; only background-colored pixels are replaced.

const vec3 BASE = vec3(0.118, 0.118, 0.180); // #1e1e2e (Catppuccin base)
const vec3 C1   = vec3(0.537, 0.706, 0.980); // blue
const vec3 C2   = vec3(0.796, 0.651, 0.969); // mauve
const vec3 C3   = vec3(0.580, 0.886, 0.835); // teal
const float INTENSITY = 0.16;                // raise for a stronger effect
const float SPEED     = 0.12;                // raise for faster motion

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
               mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 4; i++) {
        v += a * noise(p);
        p = p * 2.0 + 7.3;
        a *= 0.5;
    }
    return v;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    float aspect = iResolution.x / iResolution.y;
    vec2 p = vec2(uv.x * aspect, uv.y);
    float t = iTime * SPEED;

    // Domain-warped noise for slow, flowing bands
    vec2 q = vec2(fbm(p * 1.5 + vec2(t, 0.0)),
                  fbm(p * 1.5 + vec2(0.0, -t) + 5.2));
    float n = fbm(p * 1.2 + 2.0 * q + vec2(t * 0.5, t * 0.3));

    // Blend the three accent colors across the flow
    vec3 col = mix(C1, C2, smoothstep(0.2, 0.8, q.x));
    col = mix(col, C3, smoothstep(0.3, 0.9, q.y));

    // Brighter toward the top, fading to plain base at the bottom
    float mask = smoothstep(0.25, 0.85, n) * mix(0.5, 1.0, uv.y);
    vec3 bg = BASE + col * mask * INTENSITY;

    // Keep terminal content: replace only pixels close to the base color
    vec4 term = texture(iChannel0, uv);
    float isText = smoothstep(0.02, 0.12, distance(term.rgb, BASE));
    fragColor = vec4(mix(bg, term.rgb, isText), 1.0);
}
