# ShaderLab for ReShade

![ReShade 4.0+](https://img.shields.io/badge/ReShade-4.0%2B-9bbcf2?style=flat-square)
![20 techniques](https://img.shields.io/badge/techniques-20-c9f24f?style=flat-square)
![ReShade FX](https://img.shields.io/badge/language-ReShade%20FX-ffb26b?style=flat-square)
![License: MIT](https://img.shields.io/badge/license-MIT-8fd3ff?style=flat-square)

ShaderLab is a post-processing shader pack for [ReShade](https://reshade.me/) that turns the game (or any application ReShade runs in) into a print, retro or sketch renderer. It bundles 20 techniques with every filter exposed as its own toggle and settings category in the ReShade overlay: dithering, ASCII art, halftone print, crosshatch, comic shading, CRT, glitch and more.

Nothing is enabled on install, so adding the effect never changes the image until you switch a filter on.

## What's included

| Group | Techniques |
| --- | --- |
| Print & draw | Dither, Palette Dither, Halftone, Color Halftone, ASCII, Crosshatch, Comic, Outline |
| Retro & screen | Pixelate, Posterize, Duotone, RGB Shift, Glitch, CRT, Film |
| Geometric | Kaleidoscope |
| Tone & utility | Adjust, Thermal, Sharpen, Blur |

## Install

1. Install [ReShade](https://reshade.me/) for the game, selecting the standard shader pack so `ReShade.fxh` is available.
2. Copy the shader files into a folder under your ReShade `Shaders` directory:

   ```text
   reshade-shaders/
   └─ Shaders/
      └─ ShaderLab/
         ├─ ShaderLab.fx
         └─ ascii_atlas.png
   ```

3. Launch the game and press **Home** to open the overlay.
4. Open **Effects**, tick the `ShaderLab` techniques you want, then tune them in the effect's settings panel.

Keep `ShaderLab.fx` and `ascii_atlas.png` together — the atlas is resolved relative to the shader file. `ascii_atlas.png` is only required by the ASCII filter, but the effect will not load without it.

## Use

- **Techniques** are independent filters. Enable one for a single look, or several to stack them.
- **Order matters.** ReShade runs enabled techniques in the order they are declared in `ShaderLab.fx`, which is the order listed in [Techniques](#techniques): tone and geometry first, print/retro stylisers next, `Glitch`, `Film` and `CRT` last.
- **Settings** are grouped by category in the effect panel. Every filter has a `Blend` or `Amount` control where blending makes sense, so effects can be dialled back instead of fully replacing the frame.
- **Presets**: save your combination as a ReShade preset (the preset stores the enabled techniques and all settings).
- **Screenshots**: ReShade's default screenshot key is **Print Screen**; the filtered frame is saved to your configured screenshot folder.
- **Live editing**: after editing `ShaderLab.fx`, enable *Reload shaders on save* in the overlay settings to recompile without restarting the game.

## Techniques

| Technique | What it does | Main settings |
| --- | --- | --- |
| `Adjust` | Tone and colour correction | Brightness, contrast, saturation, gamma, invert |
| `Kaleidoscope` | Mirror the frame into symmetric segments | Segments, rotation, zoom, blend |
| `Pixelate` | Snap the image to square blocks | Cell size, blend |
| `Posterize` | Quantise tone levels | Levels, blend |
| `Dither` | Ordered (Bayer 2/4/8) or noise dithering | Pattern, levels, cell size, monochrome, bias, amount |
| `Palette Dither` | Dither into a retro palette | Game Boy / C64 grey / CGA / sepia / mono, pattern, cell size, amount |
| `ASCII` | Redraw the frame as character art | Cell height, contrast, glyph gain, invert ramp, source colour, ink/paper |
| `Halftone` | Single-screen print dots | Pitch, angle, round/square, invert, ink/paper, blend |
| `Color Halftone` | Separate cyan/magenta/yellow dot screens | Pitch, screen angle, blend |
| `Crosshatch` | Pencil hatching, denser in shadows | Spacing, stroke width, angle, ink/paper, blend |
| `Outline` | Sobel edge lines | Sample radius, strength, threshold, white lines, line colour, blend |
| `Comic` | Posterised colours plus ink outlines | Colour levels, outline strength/threshold, ink, blend |
| `Thermal` | False-colour heat map | Contrast, invert, blend |
| `Duotone` | Map luminance between two colours | Shadow/light colour, gamma, blend |
| `RGB Shift` | Chromatic aberration style separation | Distance, angle |
| `Sharpen` | Unsharp mask | Radius, amount |
| `Blur` | Nine-tap blur | Radius, blend |
| `Glitch` | Animated slice displacement and channel tearing | Slice height, density, displacement, speed, colour split, blend |
| `Film` | Vignette and animated grain | Vignette, grain, grain size, contrast, saturation |
| `CRT` | Curved screen, scanlines, vignette | Line pitch, scanlines, curvature, vignette |

## Stack recipes

| Look | Stack |
| --- | --- |
| 8-bit console | `Pixelate` → `Dither` |
| Handheld LCD | `Palette Dither` (Game Boy) → `CRT` |
| Comic book print | `Comic` → `Color Halftone` |
| Newsprint | `Adjust` (desaturate) → `Halftone` |
| Pencil sketch | `Crosshatch` → `Film` |
| Terminal | `ASCII` → `CRT` |
| Comic sketch | `Outline` → `Duotone` |
| VHS | `RGB Shift` → `CRT` → `Film` |
| Broken transmission | `Glitch` → `RGB Shift` → `CRT` |
| Kaleidoscope print | `Kaleidoscope` → `Halftone` |
| Noisy source | `Blur` → `Dither` (or `Blur` → `ASCII`) |

Put `Sharpen` or `Blur` before the stylisers, and `Glitch`, `Film` and `CRT` last.

## ASCII atlas

The `ASCII` filter draws a 5×7 pixel-font ramp, `" .:-=+*#%@"`, sampled from `ascii_atlas.png`. `ASCII_Invert` flips it for light-on-dark or dark-on-light art.

To change the glyphs, edit the `GLYPHS` table in `tools/make-ascii-atlas.js` and regenerate:

```shell
bun tools/make-ascii-atlas.js
```

The script needs no dependencies; it writes `reshade/ascii_atlas.png` with a built-in PNG encoder. Keep the `Width`/`Height` in the shader's `texture2D AsciiAtlas` declaration in sync with the generated image (currently 160×24), and keep the glyph count in step with `ASCII_GLYPHS`.

## Repository layout

```text
.
├─ README.md                  Project documentation
├─ reshade/
│  ├─ ShaderLab.fx            All techniques and settings
│  ├─ ascii_atlas.png         5×7 glyph ramp for the ASCII filter
│  └─ README.md               Folder quick-start for distributing the pack
└─ tools/
   └─ make-ascii-atlas.js     Dependency-free atlas generator
```

## Compatibility

- **ReShade 4.0+**, including the standard `ReShade.fxh`.
- **Direct3D 9/10/11/12, OpenGL and Vulkan** — ReShade compiles the same FX source for each API.
- Shader is verified to compile to HLSL and to DXBC for shader model 3.0 (Direct3D 9) and shader model 5.0 (Direct3D 11/12). `Outline`, `Comic`, `Blur`, `Sharpen`, `Film` and `Glitch` are the heaviest due to multi-tap sampling; all are single-pass.
- Not every technique suits every scene: ASCII and halftone look best on stable, detailed frames; glitch and film grain work best on motion.

## Adding a filter

Everything lives in `reshade/ShaderLab.fx`: add a uniform block, a pixel shader, and a technique.

```hlsl
uniform float Tint_Amount <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Amount";
    ui_category = "Tint";
> = 0.5;

float3 PS_ShaderLabTint(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float3 source = SL_Sample(uv);
    return lerp(source, source * float3(1.0, 0.6, 0.4), Tint_Amount);
}

technique ShaderLab_Tint <
    enabled = false;
    ui_label = "Tint";
    ui_tooltip = "Warm tint example.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabTint;
    }
}
```

`SL_Sample`, `SL_Luma`, `SL_Hash`, the Bayer helpers, `SL_SobelEdge` and `SL_DotCoverage` are available for reuse. Compile with ReShade's own compiler if you want to check before launching a game (ReShade FX is not standard HLSL). The `reshadefx_cli_fixed` command-line build is available from the [ReShade Testing Initiative](https://github.com/CeeJayDK/ReShade-Testing-Initiative):

```shell
reshadefx_cli_fixed.exe -I path/to/reshade-shaders/Shaders -Fo out.hlsl reshade/ShaderLab.fx
```

## Credits

- [ReShade](https://github.com/crosire/reshade) and the ReShade FX language by Patrick Mours and contributors.
- Glyph atlas and generator originally written for this project.

## License

MIT © 2026 theoneathome — see [LICENSE](LICENSE). The shader pack, glyph
atlas and generator are all covered by this license.
