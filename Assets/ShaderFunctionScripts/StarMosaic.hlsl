#ifndef STARMOSAIC_INCLUDE
#define STARMOSAIC_INCLUDE

#ifndef STAR_PI
#define STAR_PI 3.14159265359
#endif

float inStar(float2 uv, float outSideR, float inSideR, float size, float rotate)
{
    // Guard atan2(0, 0) against NaN at the exact star center on some GPUs.
    float a = (dot(uv, uv) > 1e-12) ? atan2(uv.y, uv.x) : 0.0;
    float r = length(uv);

    const float sector = 2.0 * STAR_PI / 5.0;
    const float invSector = 5.0 / (2.0 * STAR_PI);

    // Use frac instead of fmod so arbitrary positive/negative rotations stay continuous.
    float a_offset = a + STAR_PI * rotate;
    float angle = (frac(a_offset * invSector) - 0.5) * sector;
    angle = abs(angle);

    float s, c;
    sincos(angle, s, c);
    float2 p = float2(c, s) * r;
    float d = p.x * inSideR + p.y * outSideR - size;

    return d;
}

void inStar_float(float2 uv, float outSideR, float inSideR, float size, float rotate, out float result)
{
    result = inStar(uv, outSideR, inSideR, size, rotate);
}

void inStar_half(half2 uv, half outSideR, half inSideR, half size, half rotate, out half result)
{
    result = (half)inStar(uv, outSideR, inSideR, size, rotate);
}

float4 starMosaic(
    float2 uv0,
    float2 iResolution,
    float2 offset,
    TEXTURE2D_PARAM(mainTex, mainTexSampler),
    float outSideR,
    float inSideR,
    float size,
    float density,
    float rotate)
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
    float d = inStar(localUV, outSideR, inSideR, size, rotate);

    float4 background = SAMPLE_TEXTURE2D(mainTex, mainTexSampler, uv0);

    // Screen-space adaptive anti-aliasing based on distance field gradient.
    float aa = max(fwidth(d), 1e-4);
    float mask = smoothstep(aa, -aa, d);

    float3 starCol = colorAtCenter.rgb * 1.25;

    return lerp(background, float4(starCol, colorAtCenter.a), mask);
}

void starMosaic_float(
    float2 UV,
    float2 resolution,
    float2 offset,
    UnityTexture2D mainTexture,
    UnitySamplerState SS,
    float outSideR,
    float inSideR,
    float size,
    float density,
    float rotate,
    out float4 result)
{
    result = starMosaic(
        UV,
        resolution,
        offset,
        mainTexture.tex,
        SS.samplerstate,
        outSideR,
        inSideR,
        size,
        density,
        rotate
    );
}

void starMosaic_half(
    half2 UV,
    half2 resolution,
    half2 offset,
    UnityTexture2D mainTexture,
    UnitySamplerState SS,
    half outSideR,
    half inSideR,
    half size,
    half density,
    half rotate,
    out half4 result)
{
    result = (half4)starMosaic(
        UV,
        resolution,
        offset,
        mainTexture.tex,
        SS.samplerstate,
        outSideR,
        inSideR,
        size,
        density,
        rotate
    );
}

#endif // STARMOSAIC_INCLUDE