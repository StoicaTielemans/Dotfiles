// Balatro-style swirling background. Original by localthunk (https://www.playbalatro.com)
// Recolored with Catppuccin Mocha and dimmed so terminal text stays readable.

// Configuration (modify these values to change the effect)
#define SPIN_ROTATION -2.0
#define SPIN_SPEED 7.0
#define OFFSET vec2(0.0)
#define COLOUR_1 vec4(0.796, 0.651, 0.969, 1.0) // mauve  #cba6f7
#define COLOUR_2 vec4(0.537, 0.706, 0.980, 1.0) // blue   #89b4fa
#define COLOUR_3 vec4(0.067, 0.067, 0.106, 1.0) // crust  #11111b
#define CONTRAST 3.5
#define LIGTHING 0.4
#define SPIN_AMOUNT 0.25
#define PIXEL_FILTER 745.0
#define SPIN_EASE 1.0
#define PI 3.14159265359
#define IS_ROTATE false

// Number of swirl iterations (the main GPU cost). 5 = original look; 4 is ~20% cheaper and barely different at this dim level.
#define ITERATIONS 5

// How much of the swirl shows over the base color (0 = none, 1 = full strength)
#define DIM 0.30
const vec3 BASE = vec3(0.118, 0.118, 0.180); // base #1e1e2e

vec4 effect(vec2 screenSize, vec2 screen_coords) {
    float pixel_size = length(screenSize.xy) / PIXEL_FILTER;
    vec2 uv = (floor(screen_coords.xy*(1./pixel_size))*pixel_size - 0.5*screenSize.xy)/length(screenSize.xy) - OFFSET;
    float uv_len = length(uv);
    
    float speed = (SPIN_ROTATION*SPIN_EASE*0.2);
    if(IS_ROTATE){
       speed = iTime * speed;
    }
    speed += 302.2;
    float new_pixel_angle = atan(uv.y, uv.x) + speed - SPIN_EASE*20.*(1.*SPIN_AMOUNT*uv_len + (1. - 1.*SPIN_AMOUNT));
    vec2 mid = (screenSize.xy/length(screenSize.xy))/2.;
    uv = (vec2((uv_len * cos(new_pixel_angle) + mid.x), (uv_len * sin(new_pixel_angle) + mid.y)) - mid);
    
    uv *= 30.;
    speed = iTime*(SPIN_SPEED);
    vec2 uv2 = vec2(uv.x+uv.y);
    
    for(int i=0; i < ITERATIONS; i++) {
        uv2 += sin(max(uv.x, uv.y)) + uv;
        uv  += 0.5*vec2(cos(5.1123314 + 0.353*uv2.y + speed*0.131121),sin(uv2.x - 0.113*speed));
        uv  -= 1.0*cos(uv.x + uv.y) - 1.0*sin(uv.x*0.711 - uv.y);
    }
    
    const float contrast_mod = (0.25*CONTRAST + 0.5*SPIN_AMOUNT + 1.2);
    float paint_res = min(2., max(0.,length(uv)*(0.035)*contrast_mod));
    float c1p = max(0.,1. - contrast_mod*abs(1.-paint_res));
    float c2p = max(0.,1. - contrast_mod*abs(paint_res));
    float c3p = 1. - min(1., c1p + c2p);
    float light = (LIGTHING - 0.2)*max(c1p*5. - 4., 0.) + LIGTHING*max(c2p*5. - 4., 0.);
    return (0.3/CONTRAST)*COLOUR_1 + (1. - 0.3/CONTRAST)*(COLOUR_1*c1p + COLOUR_2*c2p + vec4(c3p*COLOUR_3.rgb, c3p*COLOUR_1.a)) + light;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord/iResolution.xy;

    // Sample the terminal first: fully opaque text/UI pixels skip the expensive swirl entirely.
    vec4 term = texture(iChannel0, uv);
    float isText = smoothstep(0.02, 0.12, distance(term.rgb, BASE));
    if (isText >= 1.0) {
        fragColor = vec4(term.rgb, 1.0);
        return;
    }

    vec3 fx = clamp(effect(iResolution.xy, uv * iResolution.xy).rgb, 0.0, 1.0);
    vec3 bg = mix(BASE, fx, DIM);
    fragColor = vec4(mix(bg, term.rgb, isText), 1.0);
}
