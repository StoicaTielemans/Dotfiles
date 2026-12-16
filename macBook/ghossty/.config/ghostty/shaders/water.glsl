// Water / voronoi caustics. Adapted from a Shadertoy-style shader.
// SPEED: 1.0 = original speed; lower is slower.
#define SPEED 0.25
// DIM: how much the water is darkened toward BASE so terminal text stays readable (0 = none, 1 = solid base).
#define DIM 0.3
#define BASE vec3(0.118, 0.118, 0.180)

// Catppuccin Mocha palette
const vec3 CAT_MANTLE   = vec3(0.094, 0.094, 0.145); // 181825
const vec3 CAT_SURFACE0 = vec3(0.192, 0.196, 0.267); // 313244
const vec3 CAT_BLUE     = vec3(0.537, 0.706, 0.980); // 89b4fa
const vec3 CAT_SAPPHIRE = vec3(0.455, 0.780, 0.925); // 74c7ec
const vec3 CAT_SKY      = vec3(0.537, 0.863, 0.922); // 89dceb
const vec3 CAT_LAVENDER = vec3(0.706, 0.745, 0.996); // b4befe
const vec3 CAT_MAUVE    = vec3(0.796, 0.651, 0.969); // cba6f7
const vec3 CAT_TEAL     = vec3(0.580, 0.886, 0.835); // 94e2d5
const vec3 CAT_TEXT     = vec3(0.804, 0.839, 0.957); // cdd6f4

vec3 firstColorlo = CAT_MAUVE;
vec3 middleColorlo = CAT_BLUE;
vec3 endColorlo = CAT_TEAL;

// Darker second layer gives the water depth/contrast against the bright caustics
vec3 firstColorlt = mix(CAT_MAUVE, CAT_MANTLE, 0.55);
vec3 middleColorlt = mix(CAT_BLUE, CAT_MANTLE, 0.5);
vec3 endColorlt = mix(CAT_TEAL, CAT_MANTLE, 0.5);

float densityLayer1 = 10.0;
float densityLayer2 = 6.0;

int pixellateX = 5;
int pixellateY = 4;

vec2 pseudoRand(vec2 p) {
    return fract(sin(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3))))*43758.5453);
}

float hash( vec2 f )
{   uvec2 x = uvec2( floatBitsToUint(f.x), floatBitsToUint(f.y) ),
          q = 1103515245U * ( x>>1U ^ x.yx    );
    return float( 1103515245U * (q.x ^ q.y>>3U) ) / float(0xffffffffU);
}

float worley(vec2 uv, float t)
{
    vec2 index = floor(uv);
    uv = fract(uv);

    float minDist = 2.0;
    for (float y = -1.0; y<=1.0; y++)
    {
        for (float x=-1.0; x<=1.0; x++)
        {
            float cellHash = hash(index + vec2(x,y));
            float cellTime = t * (cellHash * 2.0 + 0.1);
            vec2 offset = vec2(cos(cellTime + cellHash*100.0), sin(cellTime + cellHash))*0.5;
            float dist = distance(vec2(0.5)+vec2(x,y)+offset, uv);

            minDist = min(minDist, dist);
        }
    }
    return minDist;
}

vec3 vorobord( in vec2 x, float t ) {
    vec2 idx = floor(x);
    vec2 pad = fract(x);

    vec2 selfcell, closecell;

    float mindist = 4.0;
    for( float x = -1.0; x <= 1.0; ++x) {
        for(float y = -1.0; y <= 1.0; ++y) {
            vec2 offset = vec2(x, y);
            vec2 self = pseudoRand( idx + offset );
            self = 0.5 + 0.5*sin( t * self * .5 );
            vec2 neighbor = offset + self - pad;
            float dist = length(neighbor);

            if (dist < mindist) {
                mindist = dist;
                closecell = neighbor;
                selfcell = offset;
            }
        }
    }

    mindist = 4.0;
    for(float x = -2.0; x <= 2.0; ++x) {
        for(float y = -2.0; y <= 2.0; ++y) {
            vec2 offsetcell = selfcell + vec2(x, y);
            vec2 self = pseudoRand(idx + offsetcell);
            self = 0.5 + 0.5*sin(t * self  * 0.5);
            vec2 neighbor = offsetcell + self - pad;

            if(length(closecell - neighbor) > 0.00001){
                mindist = sin(min(mindist, dot(0.5 * (closecell + neighbor), normalize(neighbor - closecell))));
            }
        }
    }

    return vec3(mindist, closecell);
}


void mainImage( out vec4 fragColor, in vec2 fragCoord ) {
    float t = iTime * SPEED;
    vec2 screenUV = fragCoord / iResolution.xy;   // un-pixellated, for sampling terminal text

    // Pixellate
    fragCoord.x -= (float(int(fragCoord.x * 1.0) % pixellateX) / 1.0);
    fragCoord.y -= (float(int(fragCoord.y * 1.0) % pixellateY) / 1.0);

    vec2 uv = fragCoord / iResolution.xy;

    // Add noise
    float worleyNoise = worley(uv * 20.0, t) * worley(uv * 22.0, t);
    worleyNoise = smoothstep(0.01, 1.0, worleyNoise);

    // Animate the texture for a water ripple
    float offset = smoothstep(.0, 1., sin(t * .25));

    vec3 displ = worleyNoise + vec3(0.4, 0.23, .25) * sin(t + uv.y);
    displ.x -= (offset * 5.5);
    displ.y += (offset * 0.25);

    // Create a voronoi pattern
    vec3 layerone = vorobord(densityLayer1 * mix(uv, displ.rg, 0.12), t);
    vec3 layertwo = vorobord(densityLayer2 * mix((uv + .5), displ.rg, 0.1), t);

    vec3 upperColor1 = CAT_SKY;
    upperColor1 = mix(upperColor1, vec3(1.0), uv.y);

    vec3 upperColor2 = CAT_SAPPHIRE;
    upperColor2 = mix(upperColor2, vec3(1.0), uv.y);

    // Gradient a base water color
    vec2 xy = fragCoord.xy / iResolution.xy;
    float h = 0.5;
    vec3 waterColorlo = mix(mix(firstColorlo, middleColorlo, xy.y/h), mix(middleColorlo, endColorlo, (xy.y - h)/(1.0 - h)), step(h, xy.y));
    vec3 waterColorlt = mix(mix(firstColorlt, middleColorlt, xy.y/h), mix(middleColorlt, endColorlt, (xy.y - h)/(1.0 - h)), step(h, xy.y));

    vec3 locol = mix(upperColor1, waterColorlo, smoothstep(0.09, 0.1, layerone.x * 2.2));
    locol = mix(upperColor2, locol, smoothstep(0.09, 0.1, layerone.x * 4.0));

    vec3 ltcol = mix(vec3(0.94, 0.96, 1.0), vec3(1.0),  smoothstep(0.04, 0.04, layertwo.x * 0.3));
    ltcol = mix(waterColorlt, ltcol, smoothstep(0.09, 0.1, layertwo.x * 2.0));

    vec3 bg = mix(locol, ltcol, 0.3);
    // Dim the water, but let the bright white accents stay bright
    float lum = dot(bg, vec3(0.299, 0.587, 0.114));
    bg = mix(bg, BASE, DIM * (1.0 - smoothstep(0.75, 0.95, lum)));

    // Keep terminal content: replace only pixels that differ from the base color
    vec4 term = texture(iChannel0, screenUV);
    float isText = smoothstep(0.02, 0.12, distance(term.rgb, BASE));
    fragColor = vec4(mix(bg, term.rgb, isText), 1.0);
}
