// Dithered pixel-art planet with drifting clouds, in Catppuccin Mocha colors.
// Adapted from a Shadertoy-style shader. SPEED: 1.0 = original speed.
#define SPEED 1.0
#define BASE vec3(0.118, 0.118, 0.180)            // 1e1e2e

// Catppuccin Mocha palette
const vec3 CAT_BLUE   = vec3(0.537, 0.706, 0.980); // 89b4fa  (ocean)
const vec3 CAT_YELLOW = vec3(0.976, 0.886, 0.686); // f9e2af  (sand)
const vec3 CAT_GREEN  = vec3(0.651, 0.890, 0.631); // a6e3a1  (land)
const vec3 CAT_TEXT   = vec3(0.804, 0.839, 0.957); // cdd6f4  (clouds)

uint hash(uvec3 key, uint seed) {
    uvec3 k = key;
    k *= 0x27d4eb2fu;
    k ^= k >> 16;
    k *= 0x85ebca77u;
    uint h = seed;
    h ^= k.x;
    h ^= h >> 16;
    h *= 0x9e3779b1u;
    h ^= k.y;
    h ^= h >> 16;
    h *= 0x9e3779b1u;
    h ^= k.z;
    h ^= h >> 16;
    h *= 0x9e3779b1u;
    h ^= h >> 16;
    h *= 0xed5ad4bbu;
    h ^= h >> 16;
    return h;
}

uint hash(uint key, uint seed) {
    uint k = key;
    k *= 0x27d4eb2fu;
    k ^= k >> 16;
    k *= 0x85ebca77u;
    uint h = seed;
    h ^= k;
    h ^= h >> 16;
    h *= 0x9e3779b1u;
    return h;
}

vec3 gradient(uint h) {
    const vec3 gradients[12] = vec3[12](
        vec3(1, 1, 0), vec3(-1, 1, 0), vec3(1, -1, 0), vec3(-1, -1, 0),
        vec3(1, 0, 1), vec3(-1, 0, 1), vec3(1, 0, -1), vec3(-1, 0, -1),
        vec3(0, 1, 1), vec3(0, -1, 1), vec3(0, 1, -1), vec3(0, -1, -1)
    );
    return gradients[int(h % 12u)];
}

float interpolate(float value1, float value2, float value3, float value4, float value5, float value6, float value7, float value8, vec3 t) {
    return mix(
        mix(mix(value1, value2, t.x), mix(value3, value4, t.x), t.y),
        mix(mix(value5, value6, t.x), mix(value7, value8, t.x), t.y),
        t.z
    );
}

vec3 fade(vec3 t) {
    return t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
}

float perlinNoise(vec3 position, uint seed) {
    vec3 floorPosition = floor(position);
    vec3 fractPosition = position - floorPosition;
    uvec3 cellCoordinates = uvec3(ivec3(floorPosition));
    float value1 = dot(gradient(hash(cellCoordinates, seed)), fractPosition);
    float value2 = dot(gradient(hash(cellCoordinates + uvec3(1, 0, 0), seed)), fractPosition - vec3(1, 0, 0));
    float value3 = dot(gradient(hash(cellCoordinates + uvec3(0, 1, 0), seed)), fractPosition - vec3(0, 1, 0));
    float value4 = dot(gradient(hash(cellCoordinates + uvec3(1, 1, 0), seed)), fractPosition - vec3(1, 1, 0));
    float value5 = dot(gradient(hash(cellCoordinates + uvec3(0, 0, 1), seed)), fractPosition - vec3(0, 0, 1));
    float value6 = dot(gradient(hash(cellCoordinates + uvec3(1, 0, 1), seed)), fractPosition - vec3(1, 0, 1));
    float value7 = dot(gradient(hash(cellCoordinates + uvec3(0, 1, 1), seed)), fractPosition - vec3(0, 1, 1));
    float value8 = dot(gradient(hash(cellCoordinates + uvec3(1, 1, 1), seed)), fractPosition - vec3(1, 1, 1));
    return interpolate(value1, value2, value3, value4, value5, value6, value7, value8, fade(fractPosition));
}

float perlinNoise(vec3 position, int octaveCount, float persistence, float lacunarity, uint seed) {
    float value = 0.0;
    float amplitude = 1.0;
    for (int i = 0; i < octaveCount; i++) {
        uint s = hash(uint(i), seed);
        value += perlinNoise(position, s) * amplitude;
        amplitude *= persistence;
        position *= lacunarity;
    }
    return value;
}

vec3 color(float n)
{
    float a = step(n, 0.5);
    float b = step(0.5, n) * step(n, 0.53);
    float c = step(0.53, n);

    return a * CAT_BLUE + b * CAT_YELLOW + c * CAT_GREEN;
}

vec3 rotateY(vec3 p, float a) {
    float s = sin(a);
    float c = cos(a);
    return vec3(
        c * p.x + s * p.z,
        p.y,
       -s * p.x + c * p.z
    );
}

float bayer4(vec2 pixelCoord)
{
    vec2 cell = mod(pixelCoord, vec2(4.0));
    int x = int(cell.x);
    int y = int(cell.y);

    const int matrix[16] = int[16](
         0,  8,  2, 10,
        12,  4, 14,  6,
         3, 11,  1,  9,
        15,  7, 13,  5
    );

    return (float(matrix[y * 4 + x]) + 0.5) / 16.0;
}

float ditherLighting(float I, float threshold)
{
    const float minLight = 0.2;
    const float maxLight = 1.4;
    const float numLevels = 4.0;
    const float intervals = numLevels - 1.0;

    float normalizedLight = (I - minLight) / (maxLight - minLight);
    float scaled = normalizedLight * intervals;

    float lowerLevel = floor(scaled);
    float fraction = fract(scaled);

    float level = min(lowerLevel + step(threshold, fraction), intervals);

    return mix(minLight, maxLight, level / intervals);
}


void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    float t = iTime * SPEED;
    vec2 screenUV = fragCoord / iResolution.xy;   // for sampling terminal text

    vec2 lowRes = vec2(80.); // pixel-art resolution

    vec2 uv = (2.0 * fragCoord - iResolution.xy) / iResolution.y;
    vec2 pixelCoord = floor(uv * lowRes);
    vec2 p = floor(uv * lowRes) / lowRes;

    uint seed1 = 42u;
    uint seed2 = 67u;
    float cond = p.x * p.x + p.y * p.y;
    vec3 light = normalize(vec3(sin(t), 0.4, 1.0));
    vec3 camera = vec3(0.5, 0.5, 3.0);
    vec3 P = vec3(p, sqrt(max(0.0, 1.0 - cond)));
    vec3 N = normalize(P);
    vec3 V = normalize(camera - N);
    vec3 H = normalize(light + V);

    float diffuse = max(0.0, dot(N, light));
    float specular = pow(max(0.0, dot(N, H)), 8.0);
    float I = 0.2 + 0.8 * specular + 0.8 * diffuse;

    float threshold = bayer4(pixelCoord);
    float ditherI = ditherLighting(I, threshold);

    vec3 col = vec3(0.0);
    float drawn = 0.0;   // 1 where the planet or a cloud is painted; elsewhere we show the base color

    if (cond < 0.7) {
        float value = perlinNoise(rotateY(P * 2.0, 0.2 * t), 6, 0.5, 2.0, seed1);
        value = (value + 1.0) * 0.5;
        col = color(value) * ditherI;
        drawn = 1.0;
    }
    if (cond < 0.9) {
        vec3 wind = vec3(0.8, 0.0, 0.0);
        vec3 cloudP = rotateY(P + wind, t * 0.2);

        float value = perlinNoise(cloudP * 3.0, 3, 0.5, 2.0, seed2);
        value = (value + 1.0) * 0.5;
        if (value > 0.55) {
            col += CAT_TEXT * ditherI;
            col *= 0.8;
            drawn = 1.0;
        }
    }

    vec3 bg = mix(BASE, clamp(col, 0.0, 1.0), drawn);

    // Keep terminal content: replace only pixels that differ from the base color
    vec4 term = texture(iChannel0, screenUV);
    float isText = smoothstep(0.02, 0.12, distance(term.rgb, BASE));
    fragColor = vec4(mix(bg, term.rgb, isText), 1.0);
}
