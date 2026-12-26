# URPShaders_Unity

A collection of Universal Render Pipeline (URP) full-screen post-processing and stylized shaders implemented in both hand-written HLSL (`Custom Shader`) and `Shader Graph`.

## Environment & Requirements

- **Unity Version**: `2022.3.62f3`
- **Render Pipeline**: Universal Render Pipeline (`com.unity.render-pipelines.universal` `14.0.12`)
- **Input System**: Unity Input System (`com.unity.inputsystem` `1.19.0`) with Legacy Input Manager disabled (`Active Input Handling: Input System Package (New)`)

## Project Structure

```text
Assets/
├── PostProsessingScripts/   # URP ScriptableRendererFeature for full-screen blit
├── Scenes/                  # FullScreen.unity (main showcase), SampleScene.unity
├── ScriptsC#/               # Runtime utilities (FreeFlyCamera, NoiseGenerator, Noise)
├── Settings/                # URP Pipeline & Renderer assets (HighFidelity / Balanced / Performant)
├── ShaderFunctionScripts/   # Shared HLSL utility & Shader Graph Custom Function libraries
└── Shaders/                 # Full-screen & stylized shaders (HLSL + Shader Graph pairs)
```

## Full-Screen Rendering Pipeline

Full-screen effects are injected via [`CustomFullScreenEffect`](Assets/PostProsessingScripts/CustomFullScreenEffect.cs), a URP `ScriptableRendererFeature` attached to [`URP-HighFidelity-Renderer.asset`](Assets/Settings/URP-HighFidelity-Renderer.asset):

- **Injection Point**: Configurable `RenderPassEvent` (default `AfterRenderingOpaques`; configured as `AfterRenderingPostProcessing` / `600` in the HighFidelity renderer).
- **Targets**: Supports `CameraColor`, named `TextureID`, or `RenderTextureObject` for both source and destination, automatically allocating a temporary RT when `source == destination`.
- **Optional Inputs**: Supports passing `_InverseView` (`cameraToWorldMatrix`), requesting depth-normals (`ScriptableRenderPassInput.Normal`), overriding output `GraphicsFormat`, and toggling visibility in Scene View (`canShowInSceneView`).

**How to preview an effect**:
1. Open `Assets/Scenes/FullScreen.unity`.
2. Select `Assets/Settings/URP-HighFidelity-Renderer.asset`.
3. Assign a material from `Assets/Materials/` to `CustomFullScreenEffect` -> `Settings` -> `Blit Material`.

## Shader Catalog

Each effect under `Assets/Shaders/` provides both an HLSL shader and a Shader Graph implementation:

| Effect | HLSL Shader | Shader Graph | Technique & Key Parameters |
| :--- | :--- | :--- | :--- |
| **ASCII Art** | `AsciiShader/Ascii_ArtCS.shader` | `Ascii_ArtSG.shadergraph` | Maps luminance (`_GrayR/G/B`) to 5×5 bitmask glyphs via `character()`. Supports compact / full (`A-Z`, `0-9`) character sets (`_use_Full_Character`), `_SecondaryEffect` inversion, `_Scale`, `_Font_Color`, and `_Alpha`. |
| **Black & White Dot** | `BlackWhiteDot/BlackWhiteDotCS.shader` | `BlackWhiteDotSG.shadergraph` | Aspect-corrected rotated sinusoidal halftone dot screen (`Dot_pattern`, `screenRatio`). Configurable `_Angle`, `_Size`, `_Center`, `_Color1`, `_Color2`. |
| **Heart Mosaic** | `HeartMosaic/HeartMosaic.shader` | `HeatMosaicSG.shadergraph` | Grid-quantized sampling masked by an implicit heart curve $(x^2 + y^2 - 1)^3 \le x^2 y^3$ (`HeartMosaic.hlsl`). Controlled by `_MosaicIntensity`. |
| **Hexagon** | `Hexagon/HexagonCS.shader` | `HexagonSG.shadergraph`, `HexagonMosaic.shadergraph` | Aspect-corrected hexagonal grid distance & cell indexing (`Hexagon_noise_float`). Supports `_Segment`, `_Thickness`, `_Invert`, and HDR `_LineColor`. |
| **Illusion Effect** | `illusion/illusionEffectCS.shader` | `illusionEffect.shadergraph`, `FullScreenEffectRGB.shadergraph` | Optional radial fish-eye UV distortion (`_UseFish_Eye_Lens`, `_Scale`, `_LensDistance`) combined with sine-animated RGB channel offset (`_Speed`, `_Distance`); `FullScreenEffectRGB` (ported from [JackMikky/illusionEffect](https://github.com/JackMikky/illusionEffect)) provides an RGB glitch offset variant controlled by `_ErroEffect`. |
| **Mosaic** | `Mosaic/Mosaic.shader` | `Mosaic_ShaderGraph.shadergraph` | Classic UV-quantized pixelation (`floor(uv * _Resolution) / _Resolution`) with `_UseMosaic` toggle. |
| **Mosaic Blur** | `MosaicBlur/MosicBlur.shader` | `MosaicBlur.shadergraph` | Screen-space stochastic UV jitter blur (`Rand_float`) controlled by `_BlurRadius` and `_UseMosaic`. |
| **Mosaic Tile** | `MosaicTile/MosaicTileCS.shader` | `MosaictTileSG.shadergraph` | Square tiled mosaic with procedural top/bottom bevel shading (`_NumTiles`, `_Threshhold`, `_EdgeColor`). |
| **Star Mosaic** | — | `StarMosaic/StarMosaiSG.shadergraph` | Aspect-corrected 5-pointed star mosaic supporting both polar-angle (`StarMosaic.hlsl`) and exact reflection-folded SDF (`StarMosaicSDF.hlsl`) modes via `_UseSDF`. Configurable `_StartSize`, `_InsideRadius`, `_OutsideRadius`, `_density`, `_rotate`, `_AutoRotate`, `_Speed`, `_offset`, and `_StarBrightness`. |
| **TV Color Mosaic** | `TVColorMosaic/TVMosaicEffectCS.shader` | `TVMosaicEffectSG.shadergraph` | Staggered RGB phosphor subpixel mask simulating CRT/TV screens. Configurable `_Resolution`, `_MosaicColorPos`, `_HorizontalSpace`, `_VerticalSpace`, optional sine animation (`_MovablePix_*`), and `_BlendAlpha`. |

## HLSL Function Libraries (`Assets/ShaderFunctionScripts/`)

| File | Key Functions | Purpose |
| :--- | :--- | :--- |
| `ShaderUtility.hlsl` | `remap`, `TilingAndOffset`, `character`, `hexDist`, `nearestHex`, `Dot_pattern`, `screenRatio`, `ProsebilityCalculator_float` | Core math, 5×5 bitmask ASCII rendering, hexagonal distance/lookup, halftone dot pattern, and aspect ratio helpers. |
| `HeartMosaic.hlsl` | `inHeart`, `HeartMosaic`, `CalcHeartCenter_float`, `InHeart_float`, `InHeart_half` | Implicit heart-shape test and grid-centered heart mosaic sampling for HLSL & Shader Graph. |
| `Hex.hlsl` | `Hexagon_noise_float`, `HexDist_float`, `Hexa_float`, `HexGrid_float` | Hexagonal tiling, distance field, local UV, and cell index generation for Shader Graph Custom Function nodes. |
| `MosicBlur.hlsl` | `Rand_float`, `MosaicBlur_float` | Hash-based pseudo-random generator and screen-space UV jitter offset. |
| `StarMosaic.hlsl` | `inStar`, `inStar_float/half`, `starMosaic`, `starMosaic_float/half` | Polar-coordinate 5-pointed star mosaic with `fwidth` adaptive anti-aliasing and mip-0 cell sampling. |
| `StarMosaicSDF.hlsl` | `sdStar5`, `sdStar5_float/half`, `starMosaicSDF`, `starMosaicSDF_float/half` | Exact Euclidean 5-pointed star SDF via pure vector reflection folding (no per-pixel trigonometry). |
| `Character.hlsl`, `Fmod.hlsl`, `Rand.hlsl` | `character_float`, `Fmod_float`, `Rand_float` | Lightweight single-purpose Shader Graph Custom Function nodes. |

## Runtime C# Scripts (`Assets/ScriptsC#/`)

### `FreeFlyCamera.cs`
Camera controller built on `UnityEngine.InputSystem` (`[RequireComponent(typeof(Camera))]`):
- **Toggle Free Camera & Cursor Lock**: `Esc` (locks cursor when enabled, confines when disabled; skips the first mouse delta frame on entry to prevent sudden jumps).
- **Look**: Mouse movement with clamped pitch (`[-89°, 89°]`) and independent `X_RotateSensity` / `Y_RotateSensity`.
- **Move**: `W/A/S/D` or Arrow keys for horizontal/forward movement, `Left Ctrl` (up) / `C` (down).
- **Speed Boost**: Hold `Left Shift` to use `boostSpeed`; scroll mouse wheel to adjust `boostSpeed` (`0.1` to `100`).

### `NoiseGenerator.cs` & `Noise.cs`
Coroutine-driven shader property controller for intermittent noise/glitch triggers:
- `NoiseGenerator` binds a target `Material` and a list of `NoiseProps` (`ShaderPropertyReference`, `minTime`, `maxTime`, `Probability`, `intervalTime`) to `Noise` components on `Start()`.
- Each `Noise` coroutine periodically rolls against `Probability` (`0–100`), toggling the target float shader property between `1` (for a random duration in `[minTime, maxTime]`) and `0` (for `intervalTime`), and resets the property to `0` on `OnDestroy()`.

## Character Model

Download Link is here -> [Charactor Model](https://drive.google.com/drive/folders/13N9MHVC4QH2NaS6MKWR1070YDpJc5lsD?usp=sharing)
