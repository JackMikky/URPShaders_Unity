#ifndef STARMOSAIC_SDF_INCLUDE
#define STARMOSAIC_SDF_INCLUDE

#ifndef STAR_SDF_PI
#define STAR_SDF_PI 3.14159265359
#endif

// Exact 5-pointed star SDF without per-pixel atan2/cos/sin (reflection folding).
// r: outer radius (center to tip)
// rf: inner-to-outer radius ratio (e.g. ~0.382 for a regular pentagram, 0.3..0.6 typical)
// rotate: rotation in units of PI (same convention as StarMosaic.hlsl)
float sdStar5(float2 p, float r, float rf, float rotate)
{
    // Rotate input space (uniform rotate is hoisted by the GPU scalar unit).
    float s, c;
    sincos(rotate * STAR_SDF_PI, s, c);
    p = float2(c * p.x - s * p.y, s * p.x + c * p.y);

    // Precomputed cos(pi/5), -sin(pi/5)
    const float2 k1 = float2(0.809016994375, -0.587785252292);
    const float2 k2 = float2(-k1.x, k1.y);

    // Fold into the 1/10th fundamental sector using pure vector reflections.
    p.x = abs(p.x);
    p -= 2.0 * max(dot(k1, p), 0.0) * k1;
    p -= 2.0 * max(dot(k2, p), 0.0) * k2;
    p.x = abs(p.x);
    p.y -= r;

    float safeRf = clamp(rf, 0.05, 0.99);
    float2 ba = safeRf * float2(-k1.y, k1.x) - float2(0.0, 1.0);
    float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, max(r, 0.0));

    return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

void sdStar5_float(float2 uv, float radius, float innerRatio, float rotate, out float result)
{
    result = sdStar5(uv, radius, innerRatio, rotate);
}

void sdStar5_half(half2 uv, half radius, half innerRatio, half rotate, out half result)
{
    result = (half)sdStar5(uv, radius, innerRatio, rotate);
}

float4 starMosaicSDF(
    float2 uv0,
    float2 iResolution,
    float2 offset,
    TEXTURE2D_PARAM(mainTex, mainTexSampler),
    float radius,
    float innerRatio,
    float density,
    float rotate,
    float brightness)
{
    float safeDensity = max(density, 1e-4);
    float2 aspect = float2(iResolution.x / max(iResolution.y, 1.0), 1.0);
    float2 grid = safeDensity * aspect;
    float2 invGrid = rcp(grid);

    float2 cellUV = uv0 * grid;
    float2 mosaicUV = (floor(cellUV) + 0.5) * invGrid;

    // Sample mip 0 explicitly to avoid mipmap derivative seams across mosaic cell edges.
    float4 colorAtCenter = SAMPLE_TEXTURE2D_LOD(mainTex, mainTexSampler, mosaicUV, 0);

    float2 localUV = frac(cellUV) - 0.5 + offset;
    float d = sdStar5(localUV, radius, innerRatio, rotate);

    float4 background = SAMPLE_TEXTURE2D(mainTex, mainTexSampler, uv0);

    // Exact Euclidean SDF -> fwidth(d) gives crisp ~1px anti-aliasing at any scale.
    float aa = max(fwidth(d), 1e-4);
    float mask = smoothstep(aa, -aa, d);

    float3 starCol = colorAtCenter.rgb * brightness;

    return lerp(background, float4(starCol, colorAtCenter.a), mask);
}

void starMosaicSDF_float(
    float2 UV,
    float2 resolution,
    float2 offset,
    UnityTexture2D mainTexture,
    UnitySamplerState SS,
    float radius,
    float innerRatio,
    float density,
    float rotate,
    float brightness,
    out float4 result)
{
    result = starMosaicSDF(
        UV,
        resolution,
        offset,
        mainTexture.tex,
        SS.samplerstate,
        radius,
        innerRatio,
        density,
        rotate,
        brightness
    );
}

void starMosaicSDF_half(
    half2 UV,
    half2 resolution,
    half2 offset,
    UnityTexture2D mainTexture,
    UnitySamplerState SS,
    half radius,
    half innerRatio,
    half density,
    half rotate,
    half brightness,
    out half4 result)
{
    result = (half4)starMosaicSDF(
        UV,
        resolution,
        offset,
        mainTexture.tex,
        SS.samplerstate,
        radius,
        innerRatio,
        density,
        rotate,
        brightness
    );
}

#endif // STARMOSAIC_SDF_INCLUDE

