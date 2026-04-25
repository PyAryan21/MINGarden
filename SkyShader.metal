// MindGarden — SkyShader.metal
// Procedural animated sky shader driven by mood and weather uniforms

#include <metal_stdlib>
using namespace metal;

// MARK: - Uniforms passed from SkyRenderer

struct Uniforms {
    float time;
    float rainIntensity;
    float cloudCoverage;
    float sunIntensity;
    float fogDensity;
    float moodR;
    float moodG;
    float moodB;
};

// MARK: - Vertex Shader (Full-screen quad)

struct VertexOut {
    float4 position [[position]];
    float2 uv;
};

vertex VertexOut skyVertex(uint vid [[vertex_id]]) {
    // Full-screen triangle strip
    float2 positions[4] = { {-1,-1}, {1,-1}, {-1,1}, {1,1} };
    float2 uvs[4] = { {0,1}, {1,1}, {0,0}, {1,0} };

    VertexOut out;
    out.position = float4(positions[vid], 0.0, 1.0);
    out.uv = uvs[vid];
    return out;
}

// MARK: - Hash / Noise Functions

float hash(float2 p) {
    return fract(sin(dot(p, float2(127.1, 311.7))) * 43758.5453);
}

float noise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    float2 u = f * f * (3.0 - 2.0 * f); // smoothstep
    float a = hash(i);
    float b = hash(i + float2(1, 0));
    float c = hash(i + float2(0, 1));
    float d = hash(i + float2(1, 1));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(float2 p) {
    float value = 0.0;
    float amplitude = 0.5;
    float2 shift = float2(100.0);
    for (int i = 0; i < 5; i++) {
        value += amplitude * noise(p);
        p = p * 2.0 + shift;
        amplitude *= 0.5;
    }
    return value;
}

// MARK: - Fragment Shader

fragment float4 skyFragment(VertexOut in [[stage_in]],
                             constant Uniforms& u [[buffer(0)]]) {
    float2 uv = in.uv;

    // --- Base sky gradient (mood-tinted) ---
    float3 moodColor = float3(u.moodR, u.moodG, u.moodB);
    float3 zenith = float3(0.1, 0.15, 0.4);          // deep blue at top
    float3 horizon = moodColor * 0.7 + float3(0.3, 0.35, 0.4);

    // Darken for storm
    zenith *= (1.0 - u.rainIntensity * 0.7);
    horizon *= (1.0 - u.rainIntensity * 0.5);

    float3 skyColor = mix(horizon, zenith, uv.y);

    // --- Sun ---
    float2 sunPos = float2(0.75, 0.85); // top-right
    float sunDist = length(uv - sunPos);
    float sun = smoothstep(0.06, 0.04, sunDist) * u.sunIntensity;
    float glow = smoothstep(0.3, 0.0, sunDist) * 0.15 * u.sunIntensity;
    skyColor += float3(1.0, 0.95, 0.8) * (sun + glow);

    // --- Atmospheric scattering near horizon ---
    float scatter = pow(1.0 - uv.y, 3.0) * 0.3 * u.sunIntensity;
    skyColor += float3(1.0, 0.7, 0.3) * scatter;

    // --- Cloud layer ---
    if (u.cloudCoverage > 0.01) {
        float2 cloudUV = uv * float2(3.0, 2.0) + float2(u.time * 0.008, 0.0);
        float cloudNoise = fbm(cloudUV);
        float cloudMask = smoothstep(0.5 - u.cloudCoverage * 0.4, 0.7, cloudNoise);
        // Cloud shading: lighter top, darker base
        float3 cloudColor = mix(float3(0.55, 0.58, 0.65), float3(0.88, 0.9, 0.95), uv.y);
        // Storm clouds are darker
        cloudColor *= (1.0 - u.rainIntensity * 0.5);
        skyColor = mix(skyColor, cloudColor, cloudMask * u.cloudCoverage);
    }

    // --- Rain streaks ---
    if (u.rainIntensity > 0.05) {
        float2 rainUV = float2(uv.x * 40.0 + u.time * 0.3, fract(uv.y * 20.0 + u.time * 0.8));
        float rainLine = smoothstep(0.48, 0.52, fract(rainUV.x)) *
                         smoothstep(0.0, 0.15, fract(rainUV.y)) *
                         smoothstep(0.3, 0.1, fract(rainUV.y));
        skyColor += float3(0.7, 0.8, 0.9) * rainLine * u.rainIntensity * 0.25;
    }

    // --- Fog / Mist layer ---
    if (u.fogDensity > 0.05) {
        float2 fogUV = uv * float2(2.0, 3.0) + float2(u.time * 0.002, 0.0);
        float fogNoise = fbm(fogUV) * (1.0 - uv.y);  // fog settles low
        skyColor = mix(skyColor, float3(0.85, 0.87, 0.9), fogNoise * u.fogDensity * 0.6);
    }

    // --- Stars (night/storm) ---
    float nightFactor = 1.0 - u.sunIntensity;
    if (nightFactor > 0.3) {
        float2 starUV = uv * float2(80.0, 60.0);
        float starHash = hash(floor(starUV));
        float starBright = step(0.97, starHash) * (0.5 + 0.5 * sin(starHash * 100.0 + u.time * 2.0));
        skyColor += float3(0.9, 0.95, 1.0) * starBright * nightFactor;
    }

    return float4(saturate(skyColor), 1.0);
}
