# ShaderLab (ReShade pack)

Post-processing filters for ReShade: dither, ASCII art, halftone print, sketch,
comic shading, CRT, glitch and more. Full documentation lives in the
[project README](../README.md).

## Install

1. Install [ReShade](https://reshade.me/) with the standard shader pack so
   `ReShade.fxh` is available.
2. Copy `ShaderLab.fx` **and** `ascii_atlas.png` into a folder under your
   ReShade `Shaders` directory, for example
   `...\reshade-shaders\Shaders\ShaderLab\`.
3. In game, press **Home** → **Effects**, enable the `ShaderLab` techniques you
   want, and tune them in the settings panel.

All techniques are disabled by default. Enable several to stack them; ReShade
runs them in the order they are declared in the file.

## Techniques

| Technique | One-liner |
| --- | --- |
| `Adjust` | Brightness, contrast, saturation, gamma, invert |
| `Kaleidoscope` | Mirror into 2–16 symmetric segments |
| `Pixelate` | Square blocks |
| `Posterize` | Quantised tone levels |
| `Dither` | Bayer 2/4/8 or noise dithering |
| `Palette Dither` | Game Boy / C64 / CGA / sepia / mono palettes |
| `ASCII` | Character-art rendering |
| `Halftone` | Single-screen print dots |
| `Color Halftone` | C/M/Y dot screens at print angles |
| `Crosshatch` | Pencil hatching |
| `Outline` | Sobel ink lines |
| `Comic` | Posterised colour + ink outlines |
| `Thermal` | False-colour heat map |
| `Duotone` | Two-colour luminance mapping |
| `RGB Shift` | Channel separation |
| `Sharpen` | Unsharp mask |
| `Blur` | Nine-tap blur |
| `Glitch` | Animated slice tearing |
| `Film` | Vignette and grain |
| `CRT` | Curvature, scanlines, vignette |

Good starting stacks:

- `Pixelate → Dither`
- `Comic → Color Halftone`
- `ASCII → CRT`
- `Palette Dither → CRT`
- `Crosshatch → Film`

## ASCII atlas

The ASCII filter samples `ascii_atlas.png`, a 5×7 pixel-font ramp
(`" .:-=+*#%@"`). Keep it beside `ShaderLab.fx`. To use different glyphs, edit
the `GLYPHS` table in `../tools/make-ascii-atlas.js` and run:

```shell
bun tools/make-ascii-atlas.js
```

Keep the image size and the shader's `Width`/`Height` (160×24) in sync.

## Notes

- ReShade has no per-stage pipeline editor; order is the technique declaration
  order in `ShaderLab.fx`.
- Verified with ReShade's own compiler (reshadefx 6.8.0): HLSL output plus DXBC
  for shader model 3.0 and 5.0, all 20 pixel entry points. Not yet run
  in-game here.
