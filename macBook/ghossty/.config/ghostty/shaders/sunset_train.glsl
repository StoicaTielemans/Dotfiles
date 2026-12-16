// Sunset clouds with a train crossing a bridge, in Catppuccin Mocha colors.
// Adapted from a Shadertoy-style shader: the noise texture is replaced by procedural noise
// (Ghostty's iChannel0 is the terminal, not a noise texture).
// SPEED: 1.0 = original speed. DIM: darkens toward BASE so terminal text stays readable (0..1).
// OCTAVES / FG_SAMPLES: lower = cheaper on the GPU.
#define SPEED 0.25         // clouds
#define CLOUD_SCALE 1.8    // higher = smaller clouds (1.0 = original size)
#define FG_SPEED 0.08      // front clouds drift speed relative to the others (they're the nearest, so fastest)
#define FG_LOWER 0.1       // lowers the front clouds (higher = lower on screen)
#define SMOKE_WOBBLE 0.6   // how much the smoke body sways up/down (0 = straight)
#define TRAIN_SPEED 0.04   // bridge scrolling past + smoke (the train's apparent speed)
#define DIM 0.72
#define OCTAVES 8
#define FG_SAMPLES 1   // foreground motion-blur samples: 1 = no blur
#define BASE vec3(0.118, 0.118, 0.180)                 // 1e1e2e

// Catppuccin Mocha palette
const vec3 CAT_CRUST     = vec3(0.067, 0.067, 0.106);  // 11111b
const vec3 CAT_ROSEWATER = vec3(0.961, 0.878, 0.863);  // f5e0dc
const vec3 CAT_FLAMINGO  = vec3(0.949, 0.804, 0.804);  // f2cdcd
const vec3 CAT_MAUVE     = vec3(0.796, 0.651, 0.969);  // cba6f7
const vec3 CAT_RED       = vec3(0.953, 0.545, 0.659);  // f38ba8
const vec3 CAT_PEACH     = vec3(0.980, 0.702, 0.529);  // fab387
const vec3 CAT_BLUE      = vec3(0.537, 0.706, 0.980);  // 89b4fa
const vec3 CAT_PINK      = vec3(0.961, 0.761, 0.906);  // f5c2e7
const vec3 CAT_MAROON    = vec3(0.922, 0.627, 0.675);  // eba0ac
const vec3 CAT_YELLOW    = vec3(0.976, 0.886, 0.686);  // f9e2af
const vec3 CAT_TEAL      = vec3(0.580, 0.886, 0.835);  // 94e2d5
const vec3 CAT_SKY       = vec3(0.537, 0.863, 0.922);  // 89dceb
const vec3 CAT_GREEN     = vec3(0.651, 0.890, 0.631);  // a6e3a1
const vec3 CAT_SAPPHIRE  = vec3(0.455, 0.780, 0.925);  // 74c7ec
const vec3 CAT_LAVENDER  = vec3(0.706, 0.745, 0.996);  // b4befe
#define SH(c, k) mix(c, CAT_CRUST, k)   // darken a palette color toward crust

// ---- Cloud palette presets (pick one with PALETTE) ----
//   0 = sunset   warm reds / peach / flamingo
//   1 = rainbow  warm at the bottom, cooling through pink, mauve, lavender, blues
//   2 = ocean    blues / sapphire / sky / teal / lavender
//   3 = dusk     mauve / pink / lavender / flamingo
//   4 = aurora   green / teal / sky / yellow
#define PALETTE 1
// B1 is the farthest (top) cloud layer, B12 the nearest background layer; FGA/FGB are the two front layers; SKYC is the sky.
#if PALETTE == 0
  #define B12 CAT_RED
  #define B11 CAT_PEACH
  #define B10 CAT_MAUVE
  #define B9  CAT_PEACH
  #define B8  CAT_RED
  #define B7  CAT_PEACH
  #define B6  CAT_FLAMINGO
  #define B5  CAT_PEACH
  #define B4  CAT_RED
  #define B3  CAT_PEACH
  #define B2  CAT_RED
  #define B1  CAT_ROSEWATER
  #define FGA CAT_MAUVE
  #define FGB CAT_PEACH
  #define SKYC CAT_BLUE
#elif PALETTE == 1
  #define B12 CAT_RED
  #define B11 CAT_YELLOW
  #define B10 CAT_MAUVE
  #define B9  CAT_PEACH
  #define B8  CAT_PINK
  #define B7  CAT_MAUVE
  #define B6  CAT_LAVENDER
  #define B5  CAT_SAPPHIRE
  #define B4  CAT_TEAL
  #define B3  CAT_SKY
  #define B2  CAT_BLUE
  #define B1  CAT_ROSEWATER
  #define FGA CAT_MAUVE
  #define FGB CAT_PEACH
  #define SKYC CAT_BLUE
#elif PALETTE == 2
  #define B12 CAT_BLUE
  #define B11 CAT_SKY
  #define B10 CAT_LAVENDER
  #define B9  CAT_SAPPHIRE
  #define B8  CAT_BLUE
  #define B7  CAT_TEAL
  #define B6  CAT_SKY
  #define B5  CAT_SAPPHIRE
  #define B4  CAT_BLUE
  #define B3  CAT_LAVENDER
  #define B2  CAT_MAUVE
  #define B1  CAT_ROSEWATER
  #define FGA CAT_BLUE
  #define FGB CAT_SKY
  #define SKYC CAT_LAVENDER
#elif PALETTE == 3
  #define B12 CAT_MAUVE
  #define B11 CAT_PINK
  #define B10 CAT_LAVENDER
  #define B9  CAT_FLAMINGO
  #define B8  CAT_MAUVE
  #define B7  CAT_PINK
  #define B6  CAT_LAVENDER
  #define B5  CAT_MAUVE
  #define B4  CAT_PINK
  #define B3  CAT_FLAMINGO
  #define B2  CAT_LAVENDER
  #define B1  CAT_ROSEWATER
  #define FGA CAT_MAUVE
  #define FGB CAT_PINK
  #define SKYC CAT_MAUVE
#else
  #define B12 CAT_GREEN
  #define B11 CAT_TEAL
  #define B10 CAT_SAPPHIRE
  #define B9  CAT_GREEN
  #define B8  CAT_TEAL
  #define B7  CAT_SKY
  #define B6  CAT_YELLOW
  #define B5  CAT_GREEN
  #define B4  CAT_TEAL
  #define B3  CAT_SAPPHIRE
  #define B2  CAT_LAVENDER
  #define B1  CAT_ROSEWATER
  #define FGA CAT_SAPPHIRE
  #define FGB CAT_GREEN
  #define SKYC CAT_BLUE
#endif

// Derived shades
const vec3 DARK1 = mix(CAT_MAUVE, CAT_CRUST, 0.70);
const vec3 DARK2 = mix(CAT_MAUVE, CAT_CRUST, 0.55);
const vec3 DARK3 = mix(CAT_MAUVE, CAT_CRUST, 0.40);
const vec3 DARK4 = mix(CAT_MAUVE, CAT_CRUST, 0.25);
const vec3 R65 = mix(CAT_RED, CAT_CRUST, 0.65);
const vec3 R55 = mix(CAT_RED, CAT_CRUST, 0.55);
const vec3 R45 = mix(CAT_RED, CAT_CRUST, 0.45);
const vec3 R30 = mix(CAT_RED, CAT_CRUST, 0.30);
const vec3 R20 = mix(CAT_RED, CAT_CRUST, 0.20);
const vec3 R15 = mix(CAT_RED, CAT_CRUST, 0.15);
const vec3 PEACHRED  = mix(CAT_PEACH, CAT_RED, 0.35);
const vec3 PEACHRED2 = mix(CAT_PEACH, CAT_RED, 0.60);
const vec3 PEACHFL   = mix(CAT_PEACH, CAT_FLAMINGO, 0.50);
const vec3 PEACHMAU  = mix(CAT_PEACH, CAT_MAUVE, 0.30);

// Procedural replacement for the Shadertoy noise texture.
// The original samples a 256px noise texture at lattice/1024, i.e. 4 lattice steps per texel with
// bilinear filtering, so neighbouring lattice values are smooth and correlated. Reproduce that here.
float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float noiseTex(vec2 q) {
    vec2 g = q * 0.25;
    vec2 i = floor(g);
    vec2 f = fract(g);
    return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x),
               mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

float noise(vec2 x){
    vec2 f = fract(x);
    vec2 u = f*f*f*(f*(f*6.0-15.0)+10.0);

    vec2 p = floor(x);
    float a = noiseTex(p + vec2(0.0, 0.0));
    float b = noiseTex(p + vec2(1.0, 0.0));
    float c = noiseTex(p + vec2(0.0, 1.0));
    float d = noiseTex(p + vec2(1.0, 1.0));

    return a+(b-a)*u.x+(c-a)*u.y+(a-b-c+d)*u.x*u.y;
}

float fbm(vec2 x, int detail){
    float a = 0.0;
    float b = 1.0;
    float t = 0.0;
    for(int i = 0; i < detail; i++){
        float n = noise(x);
        a += b*n;
        t += b;
        b *= 0.7;
        x *= 2.0;
    }
    return a/t;
}

float fbm2(vec2 x, int detail){
    float a = 0.0;
    float b = 1.0;
    float t = 0.0;
    for(int i = 0; i < detail; i++){
        float n = noise(x);
        a += b*n;
        t += b;
        b *= 0.9;
        x *= 2.0;
    }
    return a/t;
}

float box(vec2 uv, float x1, float x2, float y1, float y2){
    return (uv.x > x1 && uv.x < x2 && uv.y > y1 && uv.y < y2)?1.0:0.0;
}

#define dot2(v) dot(v, v)
#define layer(dh, v)  if (uv.y < h + midlevel - (dh) ) return vec4(v, 1.);

vec4 foreground(vec2 uv, float t){
    float midlevel;
    float h;
    float disp;
    float dist;
    vec2 uv2;

    uv.y -= 0.2;

    // c14
    midlevel = -0.1 - FG_LOWER;
    disp = 1.7;
    dist = 1.0;
    uv2 = uv + vec2(t*FG_SPEED/dist + 40.0, 0.0);
    h = (fbm(uv2 * CLOUD_SCALE, OCTAVES) - 0.5)*disp;
    layer(0.12, SH(FGA, 0.7));
    layer(0.08, SH(FGA, 0.55));
    layer(0.04, SH(FGA, 0.4));
    layer(0., SH(FGA, 0.25));

    // c13
    midlevel = 0.05 - FG_LOWER;
    disp = 1.7;
    dist = 2.0;
    uv2 = uv + vec2(t*FG_SPEED/dist + 38.0, 0.0);
    h = (fbm(uv2 * CLOUD_SCALE, OCTAVES) - 0.5)*disp;
    layer(0.1, SH(FGB, 0.2));
    layer(0.04, FGB);
    layer(0., mix(FGB, CAT_ROSEWATER, 0.4));

    return vec4(FGB, 0.);
}

vec4 background(vec2 uv, float t){
    float midlevel;
    float h;
    float disp;
    float dist;
    vec2 uv2;

    // c12
    midlevel = 0.3;
    disp = 0.9;
    dist = 10.0;
    uv2 = uv + vec2(t/dist + 32.5, 0.0);
    h = (fbm(uv2 * CLOUD_SCALE, OCTAVES) - 0.5)*disp;
    layer(0.14, SH(B12, 0.65));
    layer(0.1, SH(B12, 0.45));
    layer(0.07, SH(B12, 0.2));
    layer(0., B12);

    // c11
    midlevel = 0.35;
    disp = 1.0;
    dist = 15.0;
    uv2 = uv + vec2(t/dist + 30.0, 0.0);
    h = (fbm(uv2 * CLOUD_SCALE, OCTAVES) - 0.5)*disp;
    layer(0.04, SH(B11, 0.2));
    layer(0., B11);

    // c10
    midlevel = 0.35;
    disp = 3.5;
    dist = 20.0;
    uv2 = uv + vec2(t/dist + 27.5, 0.0);
    h = (fbm(uv2 * CLOUD_SCALE, OCTAVES) - 0.5)*disp;
    layer(0.12, SH(B10, 0.7));
    layer(0.08, SH(B10, 0.55));
    layer(0.04, SH(B10, 0.4));
    layer(0., SH(B10, 0.25));

    // c9
    midlevel = 0.45;
    disp = 2.0;
    dist = 25.0;
    uv2 = uv + vec2(t/dist + 23.0, 0.0);
    h = (fbm(uv2 * CLOUD_SCALE, OCTAVES) - 0.5)*disp;
    layer(0.04, SH(B9, 0.2));
    layer(0., B9);

    // c8
    midlevel = 0.5;
    disp = 2.3;
    dist = 30.0;
    uv2 = uv + vec2(t/dist + 20.5, 0.0);
    h = (fbm(uv2 * CLOUD_SCALE, OCTAVES) - 0.5)*disp;
    layer(0.12, SH(B8, 0.6));
    layer(0.08, SH(B8, 0.45));
    layer(0.04, SH(B8, 0.2));
    layer(0., B8);

    // c7
    midlevel = 0.5;
    disp = 2.5;
    dist = 35.0;
    uv2 = uv + vec2(t/dist + 18.0, 0.0);
    h = (fbm(uv2 * CLOUD_SCALE, OCTAVES) - 0.5)*disp;
    layer(0.1, SH(B7, 0.5));
    layer(0.05, SH(B7, 0.25));
    layer(0., B7);

    // c6
    midlevel = 0.6;
    disp = 2.0;
    dist = 40.0;
    uv2 = uv + vec2(t/dist + 18.0, 0.0);
    h = (fbm(uv2 * CLOUD_SCALE, OCTAVES) - 0.5)*disp;
    layer(0.1, SH(B6, 0.25));
    layer(0., B6);

    // c5
    midlevel = 0.75;
    disp = 3.5;
    dist = 45.0;
    uv2 = uv + vec2(t/dist + 15.5, 0.0);
    h = (fbm(uv2 * CLOUD_SCALE, OCTAVES) - 0.5)*disp;
    layer(0.2, SH(B5, 0.55));
    layer(0.15, SH(B5, 0.4));
    layer(0.1, SH(B5, 0.2));
    layer(0., B5);

    // c4
    midlevel = 0.7;
    disp = 2.7;
    dist = 50.0;
    uv2 = uv + vec2(t/dist + 12.0, 0.0);
    h = (fbm(uv2 * CLOUD_SCALE, OCTAVES) - 0.5)*disp;
    layer(0.04, SH(B4, 0.4));
    layer(0., SH(B4, 0.15));

    // c3
    midlevel = 0.8;
    disp = 2.7;
    dist = 60.0;
    uv2 = uv + vec2(t/dist + 9.5, 0.0);
    h = (fbm(uv2 * CLOUD_SCALE, OCTAVES) - 0.5)*disp;
    layer(0.1, SH(B3, 0.3));
    layer(0., B3);

    // c2
    midlevel = 0.9;
    disp = 3.0;
    dist = 70.0;
    uv2 = uv + vec2(t/dist + 7.0, 0.0);
    h = (fbm(uv2 * CLOUD_SCALE, OCTAVES) - 0.5)*disp;
    layer(0.1, SH(B2, 0.55));
    layer(0.05, SH(B2, 0.4));
    layer(0., SH(B2, 0.25));

    // c1
    midlevel = 1.0;
    disp = 5.0;
    dist = 100.0;
    uv2 = uv + vec2(t/dist + 3.5, 0.0);
    h = (fbm(uv2 * CLOUD_SCALE, OCTAVES) - 0.5)*disp;
    layer(0.1, SH(B1, 0.1));
    layer(0., B1);

    return vec4(SKYC, 1.);   // sky
}

void mainImage( out vec4 fragColor, in vec2 fragCoord )
{
    vec2 screenUV = fragCoord / iResolution.xy;   // for sampling terminal text
    vec2 flipped = vec2(fragCoord.x, iResolution.y - fragCoord.y);   // scene is drawn upside down otherwise
    vec2 uv = flipped/iResolution.y;
    float t = iTime * 4.0 * SPEED / CLOUD_SCALE;   // clouds (divided so scale doesn't change their drift speed)
    float tt = iTime * 4.0 * TRAIN_SPEED;      // train / bridge / smoke
    vec4 bg = background(uv, t);

    vec4 fg = vec4(0.);
    int n = FG_SAMPLES;
    if (uv.y < 0.5)
    for (int i = 0; i < n; i++){
        fg += foreground(uv, t+4.*float(i)/float(n)/60.) / (float(n));
    }

    vec3 col = bg.rgb;
    // train /////////////////////////////////////////////////////////////////////
    float k;
    float h;
    float dist;
    vec2 uv2;
    uv.y -= 0.2;
    k = 1.0;
    uv2 = fract(uv*9.0);
    float wagon = 1.0;
    wagon *= 1.0 - step(0.45, uv.x);
    wagon *= 1.0 - step(0.115, uv.y);
    wagon *= step(0.103, uv.y);
    wagon *= step(0.05, 1.0 - abs(uv2.x*2.0 - 1.0));

    float join = 1.0;
    join *= 1.0 - step(0.45, uv.x);
    join *= 1.0 - step(0.11, uv.y);
    join *= step(0.107, uv.y);

    float roof = 1.0;
    roof *= 1.0 - step(0.45, uv.x);
    roof *= 1.0 - step(0.117, uv.y);
    roof *= step(0.11, uv.y);
    roof *= step(0.15, 1.0 - abs(uv2.x*2.0 - 1.0));

    float loco = box(uv, 0.45, 0.5, 0.103, 0.112);
    float chem1 = box(uv, 0.49, 0.495, 0.103, 0.12);
    float chem2 = box(uv, 0.488, 0.496, 0.12, 0.123);
    float locoRoof = box(uv, 0.443, 0.47, 0.11, 0.117);

    float wheel = 1.0 - step(0.00004, dot2(uv - vec2(0.457, 0.106)));
    wheel += 1.0 - step(0.00002, dot2(uv - vec2(0.487, 0.105)));
    wheel += 1.0 - step(0.00002, dot2(uv - vec2(0.497, 0.105)));

    if (uv.x < 0.45 && uv.y > 0.025 && uv.y < 0.2){
        wheel += 1.0 - step(0.002, dot2(uv2 - vec2(0.2, 0.95)));
        wheel += 1.0 - step(0.002, dot2(uv2 - vec2(0.8, 0.95)));
    }
    col = mix(col, CAT_CRUST, join);
    col = mix(col, R65, wagon);
    col = mix(col, CAT_CRUST, roof);

    col = mix(col, mix(CAT_RED, CAT_CRUST, 0.72), loco);
    col = mix(col, mix(CAT_RED, CAT_CRUST, 0.72), chem1);
    col = mix(col, CAT_CRUST, locoRoof);
    col = mix(col, CAT_CRUST, chem2 + wheel);

    // loco smoke
    dist = 5.0;
    uv2 = uv + vec2(tt/dist + 3.5, 0.0);
    uv2.x -= tt/dist*0.2;
    h = fbm2(uv2, OCTAVES) - 0.5;   // centered: the plume sways both up and down

    if(uv.x < 0.49){
        float x = -uv.x + 0.49;
        float anchor = smoothstep(0.0, 0.15, x);   // 0 at the chimney, so the plume starts steady and the body sways
        float y = abs(uv.y + h*SMOKE_WOBBLE*anchor - 0.16*sqrt(x) - 0.12) - 0.8*x*exp(-x*10.0);
        if(y < 0.0) col = CAT_ROSEWATER;
        if(y < - 0.02) col = CAT_FLAMINGO;
    }

    // bridge
    dist = 5.0;
    uv2 = uv + vec2(tt/dist + 32.5, 0.0);
    uv2.x = fract(uv2.x*3.0);
    k = 1.0;
    k *= smoothstep(0.001, 0.003, abs(uv2.y - pow(uv2.x - 0.5, 2.0)*0.15 - 0.12));
    k *= min(step(0.05, 1.0 - abs(uv2.x*2.0 - 1.0))
         +   step(0.17, uv2.y), 1.0);
    k *= min(smoothstep(0.02, 0.05, 1.0 - abs(uv2.x*2.0 - 1.0))
         +   step(0.177, uv2.y), 1.0);

    k *= min(step(0.1, uv2.y)
           + smoothstep(-0.09, -0.085, -uv2.y - 0.001/(1.0 - abs(uv2.x*2.0 - 1.0))), 1.0);

    k *= min(smoothstep(0.05, 0.2, 1.0 - abs(fract(uv2.x*16.0)*2.0 - 1.0))
         +   step(0.12, uv2.y - pow(uv2.x - 0.5, 2.0)*0.15)
         +   step(-0.1, -uv2.y), 1.0);
    col = mix(mix(CAT_RED, CAT_CRUST, 0.8)*smoothstep(-0.08, 0.08, uv.y), col, k);

    col = mix(col, fg.rgb, fg.a);

    // Darken toward the base color so terminal text stays readable
    col = mix(col, BASE, DIM);

    // Keep terminal content: replace only pixels that differ from the base color
    vec4 term = texture(iChannel0, screenUV);
    float isText = smoothstep(0.02, 0.12, distance(term.rgb, BASE));
    fragColor = vec4(mix(col, term.rgb, isText), 1.0);
}
