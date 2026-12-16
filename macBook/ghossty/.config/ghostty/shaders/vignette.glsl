// Soft vignette over the terminal, fading edges toward Catppuccin Mocha crust instead of black.
// STRENGTH: 0 = off, 1 = original strength.
#define STRENGTH 1.0
const vec3 CAT_CRUST = vec3(0.067, 0.067, 0.106); // 11111b

void mainImage( out vec4 fragColor, in vec2 fragCoord )
{
    vec2 uv = fragCoord/iResolution.xy;
    vec3 col = texture(iChannel0, uv).rgb;
    float v = 0.5 + 0.5*pow( 16.0*uv.x*uv.y*(1.0-uv.x)*(1.0-uv.y), 0.2 );
    col = mix(CAT_CRUST, col, mix(1.0, v, STRENGTH));
    fragColor = vec4(col, 1.0);
}
