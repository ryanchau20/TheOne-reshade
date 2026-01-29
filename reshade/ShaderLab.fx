// ShaderLab for ReShade. See README.md for install and usage.

#include "ReShade.fxh"

#define ASCII_GLYPHS 10.0

float SL_Luma(float3 color)
{
    return dot(color, float3(0.2126, 0.7152, 0.0722));
}

float SL_Hash(float2 p)
{
    p = frac(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return frac(p.x * p.y);
}

float SL_Bayer2(float2 a)
{
    a = floor(a);
    return frac(a.x / 2.0 + a.y * a.y * 0.75);
}

float SL_Bayer4(float2 a)
{
    return SL_Bayer2(a * 0.5) * 0.25 + SL_Bayer2(a);
}

float SL_Bayer8(float2 a)
{
    return SL_Bayer4(a * 0.5) * 0.25 + SL_Bayer2(a);
}

float3 SL_Sample(float2 uv)
{
    return tex2D(ReShade::BackBuffer, saturate(uv)).rgb;
}

float SL_LineMask(float2 p, float angle, float spacing, float thickness)
{
    float a = radians(angle);
    float2 q = float2(cos(a) * p.x - sin(a) * p.y, sin(a) * p.x + cos(a) * p.y);
    float distanceToLine = abs(frac(q.y / spacing) - 0.5) * spacing;
    float halfWidth = max(thickness * spacing * 0.5, 0.5);
    return 1.0 - smoothstep(halfWidth - 0.5, halfWidth + 0.5, distanceToLine);
}

float SL_SobelEdge(float2 uv, float radius)
{
    float2 texel = float2(BUFFER_RCP_WIDTH, BUFFER_RCP_HEIGHT) * max(radius, 1.0);

    float topLeft = SL_Luma(SL_Sample(uv + float2(-texel.x, -texel.y)));
    float topMid = SL_Luma(SL_Sample(uv + float2(0.0, -texel.y)));
    float topRight = SL_Luma(SL_Sample(uv + float2(texel.x, -texel.y)));
    float midLeft = SL_Luma(SL_Sample(uv + float2(-texel.x, 0.0)));
    float midRight = SL_Luma(SL_Sample(uv + float2(texel.x, 0.0)));
    float botLeft = SL_Luma(SL_Sample(uv + float2(-texel.x, texel.y)));
    float botMid = SL_Luma(SL_Sample(uv + float2(0.0, texel.y)));
    float botRight = SL_Luma(SL_Sample(uv + float2(texel.x, texel.y)));

    float gx = (topLeft + 2.0 * midLeft + botLeft) - (topRight + 2.0 * midRight + botRight);
    float gy = (topLeft + 2.0 * topMid + topRight) - (botLeft + 2.0 * botMid + botRight);
    return sqrt(gx * gx + gy * gy);
}

float SL_DotCoverage(float amount, float2 uv, float pitch, float angle)
{
    float2 p = uv * float2(BUFFER_WIDTH, BUFFER_HEIGHT) / pitch;
    float a = radians(angle);
    float2 q = float2(cos(a) * p.x - sin(a) * p.y, sin(a) * p.x + cos(a) * p.y);
    float2 local = frac(q) - 0.5;

    float radius = 0.564 * sqrt(saturate(amount));
    float antialias = 1.2 / pitch;
    return 1.0 - smoothstep(radius - antialias, radius + antialias, length(local));
}

float3 SL_PaletteColor(int index, int palette)
{
    if (palette == 0)
    {
        if (index <= 0)
        {
            return float3(0.059, 0.220, 0.059);
        }

        if (index == 1)
        {
            return float3(0.188, 0.384, 0.188);
        }

        if (index == 2)
        {
            return float3(0.545, 0.675, 0.059);
        }

        return float3(0.608, 0.737, 0.059);
    }

    if (palette == 1)
    {
        if (index <= 0)
        {
            return float3(0.0, 0.0, 0.0);
        }

        if (index == 1)
        {
            return float3(0.271, 0.271, 0.271);
        }

        if (index == 2)
        {
            return float3(0.561, 0.561, 0.561);
        }

        return float3(0.941, 0.941, 0.941);
    }

    if (palette == 2)
    {
        if (index <= 0)
        {
            return float3(0.0, 0.0, 0.0);
        }

        if (index == 1)
        {
            return float3(0.0, 0.667, 0.667);
        }

        if (index == 2)
        {
            return float3(0.667, 0.0, 0.667);
        }

        return float3(1.0, 1.0, 1.0);
    }

    if (palette == 3)
    {
        if (index <= 0)
        {
            return float3(0.11, 0.07, 0.04);
        }

        if (index == 1)
        {
            return float3(0.35, 0.24, 0.14);
        }

        if (index == 2)
        {
            return float3(0.66, 0.53, 0.36);
        }

        return float3(0.95, 0.87, 0.70);
    }

    float value = float(index) / 3.0;
    return float3(value, value, value);
}

float3 SL_HeatColor(float t)
{
    if (t < 0.25)
    {
        return lerp(float3(0.02, 0.05, 0.25), float3(0.0, 0.60, 0.85), t / 0.25);
    }

    if (t < 0.50)
    {
        return lerp(float3(0.0, 0.60, 0.85), float3(0.55, 0.90, 0.20), (t - 0.25) / 0.25);
    }

    if (t < 0.75)
    {
        return lerp(float3(0.55, 0.90, 0.20), float3(1.0, 0.65, 0.05), (t - 0.50) / 0.25);
    }

    return lerp(float3(1.0, 0.65, 0.05), float3(1.0, 0.98, 0.90), (t - 0.75) / 0.25);
}

texture2D AsciiAtlas <
    source = "ascii_atlas.png";
>
{
    Width = 160;
    Height = 24;
    Format = RGBA8;
};

sampler2D AsciiAtlasSampler
{
    Texture = AsciiAtlas;
    AddressU = CLAMP;
    AddressV = CLAMP;
    MagFilter = LINEAR;
    MinFilter = LINEAR;
    MipFilter = LINEAR;
};

uniform float Adjust_Brightness <
    ui_type = "slider";
    ui_min = -0.5;
    ui_max = 0.5;
    ui_step = 0.01;
    ui_label = "Brightness";
    ui_category = "Adjust";
> = 0.0;

uniform float Adjust_Contrast <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 2.5;
    ui_step = 0.01;
    ui_label = "Contrast";
    ui_category = "Adjust";
> = 1.0;

uniform float Adjust_Saturation <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 2.0;
    ui_step = 0.01;
    ui_label = "Saturation";
    ui_category = "Adjust";
> = 1.0;

uniform float Adjust_Gamma <
    ui_type = "slider";
    ui_min = 0.4;
    ui_max = 2.5;
    ui_step = 0.01;
    ui_label = "Gamma";
    ui_category = "Adjust";
> = 1.0;

uniform bool Adjust_Invert <
    ui_label = "Invert";
    ui_category = "Adjust";
> = false;


uniform float Kaleidoscope_Segments <
    ui_type = "slider";
    ui_min = 2.0;
    ui_max = 16.0;
    ui_step = 1.0;
    ui_label = "Segments";
    ui_category = "Kaleidoscope";
> = 6.0;

uniform float Kaleidoscope_Rotation <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 360.0;
    ui_step = 1.0;
    ui_label = "Rotation";
    ui_category = "Kaleidoscope";
> = 0.0;

uniform float Kaleidoscope_Zoom <
    ui_type = "slider";
    ui_min = 0.2;
    ui_max = 3.0;
    ui_step = 0.01;
    ui_label = "Zoom";
    ui_category = "Kaleidoscope";
> = 1.0;

uniform float Kaleidoscope_Blend <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Blend";
    ui_category = "Kaleidoscope";
> = 1.0;


uniform float Pixelate_Size <
    ui_type = "slider";
    ui_min = 1.0;
    ui_max = 40.0;
    ui_step = 1.0;
    ui_label = "Cell size";
    ui_tooltip = "Pixel block size in screen pixels.";
    ui_category = "Pixelate";
> = 8.0;

uniform float Pixelate_Blend <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Blend";
    ui_category = "Pixelate";
> = 1.0;


uniform float Posterize_Levels <
    ui_type = "slider";
    ui_min = 2.0;
    ui_max = 16.0;
    ui_step = 1.0;
    ui_label = "Levels";
    ui_category = "Posterize";
> = 6.0;

uniform float Posterize_Blend <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Blend";
    ui_category = "Posterize";
> = 1.0;


uniform int Dither_Pattern <
    ui_type = "combo";
    ui_items = "Bayer 2x2\0Bayer 4x4\0Bayer 8x8\0Noise\0";
    ui_label = "Pattern";
    ui_category = "Dither";
> = 2;

uniform float Dither_Levels <
    ui_type = "slider";
    ui_min = 2.0;
    ui_max = 8.0;
    ui_step = 1.0;
    ui_label = "Levels";
    ui_tooltip = "Number of output tones. 2 = pure black and white.";
    ui_category = "Dither";
> = 4.0;

uniform float Dither_CellSize <
    ui_type = "slider";
    ui_min = 1.0;
    ui_max = 24.0;
    ui_step = 1.0;
    ui_label = "Cell size";
    ui_category = "Dither";
> = 2.0;

uniform bool Dither_Mono <
    ui_label = "Monochrome";
    ui_category = "Dither";
> = true;

uniform float Dither_Bias <
    ui_type = "slider";
    ui_min = -0.4;
    ui_max = 0.4;
    ui_step = 0.01;
    ui_label = "Bias";
    ui_category = "Dither";
> = 0.0;

uniform float Dither_Amount <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Amount";
    ui_category = "Dither";
> = 1.0;


uniform int PaletteDither_Palette <
    ui_type = "combo";
    ui_items = "Game Boy\0C64 grey\0CGA\0Sepia\0Mono\0";
    ui_label = "Palette";
    ui_category = "Palette Dither";
> = 0;

uniform int PaletteDither_Pattern <
    ui_type = "combo";
    ui_items = "Bayer 4x4\0Bayer 8x8\0Noise\0";
    ui_label = "Pattern";
    ui_category = "Palette Dither";
> = 0;

uniform float PaletteDither_CellSize <
    ui_type = "slider";
    ui_min = 1.0;
    ui_max = 8.0;
    ui_step = 1.0;
    ui_label = "Cell size";
    ui_category = "Palette Dither";
> = 2.0;

uniform float PaletteDither_Amount <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Amount";
    ui_category = "Palette Dither";
> = 1.0;


uniform float ASCII_CellSize <
    ui_type = "slider";
    ui_min = 4.0;
    ui_max = 32.0;
    ui_step = 1.0;
    ui_label = "Cell height";
    ui_tooltip = "Character height in screen pixels.";
    ui_category = "ASCII";
> = 12.0;

uniform float ASCII_Contrast <
    ui_type = "slider";
    ui_min = 0.4;
    ui_max = 2.4;
    ui_step = 0.01;
    ui_label = "Contrast";
    ui_category = "ASCII";
> = 1.25;

uniform float ASCII_Gain <
    ui_type = "slider";
    ui_min = 0.4;
    ui_max = 2.5;
    ui_step = 0.01;
    ui_label = "Glyph gain";
    ui_category = "ASCII";
> = 1.2;

uniform bool ASCII_Invert <
    ui_label = "Invert ramp";
    ui_category = "ASCII";
> = false;

uniform bool ASCII_Colorize <
    ui_label = "Source color";
    ui_category = "ASCII";
> = false;

uniform float3 ASCII_Ink <
    ui_type = "color";
    ui_label = "Ink";
    ui_category = "ASCII";
> = float3(0.92, 0.90, 0.86);

uniform float3 ASCII_Paper <
    ui_type = "color";
    ui_label = "Paper";
    ui_category = "ASCII";
> = float3(0.043, 0.043, 0.055);


uniform float Halftone_Pitch <
    ui_type = "slider";
    ui_min = 2.0;
    ui_max = 40.0;
    ui_step = 1.0;
    ui_label = "Dot pitch";
    ui_category = "Halftone";
> = 8.0;

uniform float Halftone_Angle <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 90.0;
    ui_step = 1.0;
    ui_label = "Angle";
    ui_category = "Halftone";
> = 45.0;

uniform int Halftone_Shape <
    ui_type = "combo";
    ui_items = "Round\0Square\0";
    ui_label = "Dot shape";
    ui_category = "Halftone";
> = 0;

uniform bool Halftone_Invert <
    ui_label = "Invert";
    ui_category = "Halftone";
> = false;

uniform bool Halftone_Colorize <
    ui_label = "Source color";
    ui_category = "Halftone";
> = false;

uniform float3 Halftone_Ink <
    ui_type = "color";
    ui_label = "Ink";
    ui_category = "Halftone";
> = float3(0.078, 0.075, 0.06);

uniform float3 Halftone_Paper <
    ui_type = "color";
    ui_label = "Paper";
    ui_category = "Halftone";
> = float3(0.945, 0.918, 0.85);

uniform float Halftone_Blend <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Blend";
    ui_category = "Halftone";
> = 1.0;


uniform float ColorHalftone_Pitch <
    ui_type = "slider";
    ui_min = 2.0;
    ui_max = 24.0;
    ui_step = 1.0;
    ui_label = "Dot pitch";
    ui_tooltip = "Lower values give a coarser, more visible print screen.";
    ui_category = "Color Halftone";
> = 6.0;

uniform float ColorHalftone_Angle <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 90.0;
    ui_step = 1.0;
    ui_label = "Screen angle";
    ui_tooltip = "Channels are screened 15 and 60 degrees apart from this angle.";
    ui_category = "Color Halftone";
> = 15.0;

uniform float ColorHalftone_Blend <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Blend";
    ui_category = "Color Halftone";
> = 1.0;


uniform float Crosshatch_Spacing <
    ui_type = "slider";
    ui_min = 2.0;
    ui_max = 20.0;
    ui_step = 1.0;
    ui_label = "Line spacing";
    ui_category = "Crosshatch";
> = 6.0;

uniform float Crosshatch_Thickness <
    ui_type = "slider";
    ui_min = 0.05;
    ui_max = 0.60;
    ui_step = 0.01;
    ui_label = "Stroke width";
    ui_category = "Crosshatch";
> = 0.30;

uniform float Crosshatch_Angle <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 90.0;
    ui_step = 1.0;
    ui_label = "Angle";
    ui_category = "Crosshatch";
> = 45.0;

uniform float3 Crosshatch_Ink <
    ui_type = "color";
    ui_label = "Ink";
    ui_category = "Crosshatch";
> = float3(0.09, 0.085, 0.08);

uniform float3 Crosshatch_Paper <
    ui_type = "color";
    ui_label = "Paper";
    ui_category = "Crosshatch";
> = float3(0.95, 0.94, 0.90);

uniform float Crosshatch_Blend <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Blend";
    ui_category = "Crosshatch";
> = 1.0;


uniform float Outline_Radius <
    ui_type = "slider";
    ui_min = 1.0;
    ui_max = 4.0;
    ui_step = 1.0;
    ui_label = "Sample radius";
    ui_tooltip = "Pixels between samples. Higher values catch thicker edges.";
    ui_category = "Outline";
> = 1.0;

uniform float Outline_Strength <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 4.0;
    ui_step = 0.01;
    ui_label = "Strength";
    ui_category = "Outline";
> = 1.5;

uniform float Outline_Threshold <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Threshold";
    ui_category = "Outline";
> = 0.08;

uniform bool Outline_Invert <
    ui_label = "White lines";
    ui_category = "Outline";
> = false;

uniform float3 Outline_Ink <
    ui_type = "color";
    ui_label = "Line color";
    ui_category = "Outline";
> = float3(0.0, 0.0, 0.0);

uniform float Outline_Blend <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Blend";
    ui_category = "Outline";
> = 1.0;


uniform float Comic_Levels <
    ui_type = "slider";
    ui_min = 2.0;
    ui_max = 10.0;
    ui_step = 1.0;
    ui_label = "Color levels";
    ui_category = "Comic";
> = 4.0;

uniform float Comic_EdgeStrength <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 4.0;
    ui_step = 0.01;
    ui_label = "Outline strength";
    ui_category = "Comic";
> = 1.2;

uniform float Comic_EdgeThreshold <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Outline threshold";
    ui_category = "Comic";
> = 0.10;

uniform float3 Comic_Ink <
    ui_type = "color";
    ui_label = "Ink";
    ui_category = "Comic";
> = float3(0.02, 0.02, 0.03);

uniform float Comic_Blend <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Blend";
    ui_category = "Comic";
> = 1.0;


uniform float Thermal_Contrast <
    ui_type = "slider";
    ui_min = 0.3;
    ui_max = 3.0;
    ui_step = 0.01;
    ui_label = "Contrast";
    ui_category = "Thermal";
> = 1.0;

uniform bool Thermal_Invert <
    ui_label = "Invert";
    ui_category = "Thermal";
> = false;

uniform float Thermal_Blend <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Blend";
    ui_category = "Thermal";
> = 1.0;


uniform float3 Duotone_Shadow <
    ui_type = "color";
    ui_label = "Shadow color";
    ui_category = "Duotone";
> = float3(0.10, 0.10, 0.24);

uniform float3 Duotone_Light <
    ui_type = "color";
    ui_label = "Light color";
    ui_category = "Duotone";
> = float3(1.0, 0.81, 0.53);

uniform float Duotone_Gamma <
    ui_type = "slider";
    ui_min = 0.4;
    ui_max = 2.2;
    ui_step = 0.01;
    ui_label = "Gamma";
    ui_category = "Duotone";
> = 1.0;

uniform float Duotone_Blend <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Blend";
    ui_category = "Duotone";
> = 1.0;


uniform float RGBShift_Distance <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 24.0;
    ui_step = 1.0;
    ui_label = "Distance";
    ui_tooltip = "Channel offset in pixels.";
    ui_category = "RGB Shift";
> = 4.0;

uniform float RGBShift_Angle <
    ui_type = "slider";
    ui_min = -180.0;
    ui_max = 180.0;
    ui_step = 1.0;
    ui_label = "Angle";
    ui_category = "RGB Shift";
> = 0.0;


uniform float Sharpen_Radius <
    ui_type = "slider";
    ui_min = 1.0;
    ui_max = 4.0;
    ui_step = 1.0;
    ui_label = "Radius";
    ui_tooltip = "Samples taken this many pixels away, in pixels.";
    ui_category = "Sharpen";
> = 1.0;

uniform float Sharpen_Amount <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 2.0;
    ui_step = 0.01;
    ui_label = "Amount";
    ui_category = "Sharpen";
> = 0.7;


uniform float Blur_Radius <
    ui_type = "slider";
    ui_min = 1.0;
    ui_max = 8.0;
    ui_step = 1.0;
    ui_label = "Radius";
    ui_category = "Blur";
> = 2.0;

uniform float Blur_Blend <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Blend";
    ui_category = "Blur";
> = 1.0;


uniform float Glitch_RowHeight <
    ui_type = "slider";
    ui_min = 4.0;
    ui_max = 120.0;
    ui_step = 1.0;
    ui_label = "Slice height";
    ui_category = "Glitch";
> = 32.0;

uniform float Glitch_Density <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Density";
    ui_tooltip = "Fraction of slices that get displaced each update.";
    ui_category = "Glitch";
> = 0.12;

uniform float Glitch_Amount <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 60.0;
    ui_step = 1.0;
    ui_label = "Displacement";
    ui_tooltip = "Maximum horizontal shift in screen pixels.";
    ui_category = "Glitch";
> = 10.0;

uniform float Glitch_Speed <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 3.0;
    ui_step = 0.01;
    ui_label = "Speed";
    ui_category = "Glitch";
> = 0.50;

uniform float Glitch_ColorSplit <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 24.0;
    ui_step = 1.0;
    ui_label = "Color split";
    ui_category = "Glitch";
> = 3.0;

uniform float Glitch_Blend <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Blend";
    ui_category = "Glitch";
> = 1.0;


uniform float Timer <
    source = "timer";
    hidden = true;
>;

uniform float Film_Vignette <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Vignette";
    ui_category = "Film";
> = 0.35;

uniform float Film_Grain <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 0.30;
    ui_step = 0.005;
    ui_label = "Grain";
    ui_category = "Film";
> = 0.05;

uniform float Film_GrainSize <
    ui_type = "slider";
    ui_min = 1.0;
    ui_max = 6.0;
    ui_step = 1.0;
    ui_label = "Grain size";
    ui_category = "Film";
> = 2.0;

uniform float Film_Contrast <
    ui_type = "slider";
    ui_min = 0.5;
    ui_max = 2.0;
    ui_step = 0.01;
    ui_label = "Contrast";
    ui_category = "Film";
> = 1.05;

uniform float Film_Saturation <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 2.0;
    ui_step = 0.01;
    ui_label = "Saturation";
    ui_category = "Film";
> = 1.0;


uniform float CRT_LinePitch <
    ui_type = "slider";
    ui_min = 2.0;
    ui_max = 12.0;
    ui_step = 1.0;
    ui_label = "Line pitch";
    ui_category = "CRT";
> = 4.0;

uniform float CRT_Scanlines <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 0.8;
    ui_step = 0.01;
    ui_label = "Scanlines";
    ui_category = "CRT";
> = 0.25;

uniform float CRT_Curvature <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Curvature";
    ui_category = "CRT";
> = 0.2;

uniform float CRT_Vignette <
    ui_type = "slider";
    ui_min = 0.0;
    ui_max = 1.0;
    ui_step = 0.01;
    ui_label = "Vignette";
    ui_category = "CRT";
> = 0.25;

float3 PS_ShaderLabAdjust(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float3 color = SL_Sample(uv);

    color = pow(max(color, 0.0), 1.0 / max(Adjust_Gamma, 0.05));
    color = (color - 0.5) * Adjust_Contrast + 0.5 + Adjust_Brightness;

    float luma = SL_Luma(color);
    color = lerp(float3(luma, luma, luma), color, Adjust_Saturation);

    if (Adjust_Invert)
    {
        color = 1.0 - color;
    }

    return saturate(color);
}

float3 PS_ShaderLabKaleidoscope(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float2 centered = (uv - 0.5) * float2(BUFFER_ASPECT_RATIO, 1.0);
    float rotation = radians(Kaleidoscope_Rotation);
    float2 rotated = float2(
        cos(rotation) * centered.x - sin(rotation) * centered.y,
        sin(rotation) * centered.x + cos(rotation) * centered.y
    ) / max(Kaleidoscope_Zoom, 0.05);

    float radius = length(rotated);
    float angle = atan2(rotated.y, rotated.x);
    float segments = max(Kaleidoscope_Segments, 2.0);
    float wedge = 6.2831853 / segments;
    float folded = abs(frac(angle / wedge) - 0.5) * wedge;

    float2 sampled = float2(cos(folded), sin(folded)) * radius;
    sampled /= float2(BUFFER_ASPECT_RATIO, 1.0);
    sampled += 0.5;

    return lerp(SL_Sample(uv), SL_Sample(sampled), saturate(Kaleidoscope_Blend));
}

float3 PS_ShaderLabPixelate(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float2 screen = float2(BUFFER_WIDTH, BUFFER_HEIGHT);
    float size = max(Pixelate_Size, 1.0);
    float2 grid = max(floor(screen / size), 1.0);
    float2 blockUV = (floor(uv * grid) + 0.5) / grid;

    return lerp(SL_Sample(uv), SL_Sample(blockUV), saturate(Pixelate_Blend));
}

float3 PS_ShaderLabPosterize(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float3 source = SL_Sample(uv);
    float steps = max(Posterize_Levels - 1.0, 1.0);
    float3 quantized = saturate(floor(saturate(source) * steps + 0.5) / steps);

    return lerp(source, quantized, saturate(Posterize_Blend));
}

float3 PS_ShaderLabDither(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float2 screen = float2(BUFFER_WIDTH, BUFFER_HEIGHT);
    float size = max(Dither_CellSize, 1.0);
    float2 grid = max(floor(screen / size), 1.0);
    float2 cell = floor(uv * grid);
    float2 blockUV = (cell + 0.5) / grid;

    float3 source = SL_Sample(uv);
    float3 color = SL_Sample(blockUV) + Dither_Bias;

    float threshold;

    if (Dither_Pattern == 0)
    {
        threshold = SL_Bayer2(cell);
    }
    else if (Dither_Pattern == 1)
    {
        threshold = SL_Bayer4(cell);
    }
    else if (Dither_Pattern == 2)
    {
        threshold = SL_Bayer8(cell);
    }
    else
    {
        threshold = SL_Hash(cell + blockUV * 37.0);
    }

    float steps = max(Dither_Levels - 1.0, 1.0);
    float3 quantized;

    if (Dither_Mono)
    {
        float luma = saturate(SL_Luma(color));
        float value = saturate(floor(luma * steps + threshold) / steps);
        quantized = float3(value, value, value);
    }
    else
    {
        quantized = saturate(floor(saturate(color) * steps + threshold) / steps);
    }

    return lerp(source, quantized, saturate(Dither_Amount));
}

float3 PS_ShaderLabPaletteDither(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float2 screen = float2(BUFFER_WIDTH, BUFFER_HEIGHT);
    float size = max(PaletteDither_CellSize, 1.0);
    float2 grid = max(floor(screen / size), 1.0);
    float2 cell = floor(uv * grid);
    float2 blockUV = (cell + 0.5) / grid;

    float3 source = SL_Sample(blockUV);
    float luma = saturate(SL_Luma(source));

    float threshold;

    if (PaletteDither_Pattern == 0)
    {
        threshold = SL_Bayer4(cell);
    }
    else if (PaletteDither_Pattern == 1)
    {
        threshold = SL_Bayer8(cell);
    }
    else
    {
        threshold = SL_Hash(cell + blockUV * 37.0);
    }

    float level = clamp(floor(luma * 3.0 + threshold), 0.0, 3.0);
    float3 color = SL_PaletteColor(int(level), PaletteDither_Palette);

    return lerp(SL_Sample(uv), color, saturate(PaletteDither_Amount));
}

float3 PS_ShaderLabAscii(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float2 screen = float2(BUFFER_WIDTH, BUFFER_HEIGHT);
    float cellHeight = max(ASCII_CellSize, 2.0);
    float2 cellSize = float2(cellHeight * 0.666667, cellHeight);
    float2 grid = max(floor(screen / cellSize), 1.0);

    float2 p = uv * grid;
    float2 cell = floor(p);
    float2 f = frac(p);
    float2 cellUV = (cell + 0.5) / grid;

    float luma = 0.0;
    luma += SL_Luma(SL_Sample((cell + float2(0.25, 0.25)) / grid));
    luma += SL_Luma(SL_Sample((cell + float2(0.75, 0.25)) / grid));
    luma += SL_Luma(SL_Sample((cell + float2(0.25, 0.75)) / grid));
    luma += SL_Luma(SL_Sample((cell + float2(0.75, 0.75)) / grid));
    luma *= 0.25;

    float3 base = SL_Sample(cellUV);
    if (ASCII_Invert)
    {
        luma = 1.0 - luma;
    }

    luma = saturate((luma - 0.5) * ASCII_Contrast + 0.5);

    float index = min(floor(luma * ASCII_GLYPHS), ASCII_GLYPHS - 1.0);
    float glyph = tex2D(AsciiAtlasSampler, float2((index + f.x) / ASCII_GLYPHS, f.y)).r;
    glyph = saturate(glyph * ASCII_Gain);

    float3 ink = ASCII_Colorize ? lerp(base, ASCII_Ink, 0.25) : ASCII_Ink;
    float shade = lerp(0.62, 1.0, sqrt(luma));

    return lerp(ASCII_Paper, ink * shade, glyph);
}

float3 PS_ShaderLabHalftone(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float2 screen = float2(BUFFER_WIDTH, BUFFER_HEIGHT);
    float pitch = max(Halftone_Pitch, 1.0);
    float2 p = uv * screen / pitch;

    float angle = radians(Halftone_Angle);
    float2 rotated = float2(
        cos(angle) * p.x - sin(angle) * p.y,
        sin(angle) * p.x + cos(angle) * p.y
    );
    float2 local = frac(rotated) - 0.5;
    float distanceToCenter = Halftone_Shape == 0 ? length(local) : max(abs(local.x), abs(local.y));

    float3 source = SL_Sample(uv);
    float luma = saturate(SL_Luma(source));
    if (Halftone_Invert)
    {
        luma = 1.0 - luma;
    }

    float radius = (Halftone_Shape == 0 ? 0.564 : 0.5) * sqrt(luma);
    float antialias = 1.2 / pitch;
    float coverage = 1.0 - smoothstep(radius - antialias, radius + antialias, distanceToCenter);

    float3 ink = Halftone_Colorize ? lerp(Halftone_Ink, source, 0.55) : Halftone_Ink;
    float3 print = lerp(Halftone_Paper, ink, coverage);

    return lerp(source, print, saturate(Halftone_Blend));
}

float3 PS_ShaderLabColorHalftone(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float3 source = SL_Sample(uv);
    float3 ink = 1.0 - source;

    float pitch = max(ColorHalftone_Pitch, 1.0);
    float angle = ColorHalftone_Angle;

    float3 coverage;
    coverage.r = SL_DotCoverage(ink.r, uv, pitch, angle + 15.0);
    coverage.g = SL_DotCoverage(ink.g, uv, pitch, angle + 75.0);
    coverage.b = SL_DotCoverage(ink.b, uv, pitch, angle);

    float3 print = 1.0 - coverage;
    return lerp(source, print, saturate(ColorHalftone_Blend));
}

float3 PS_ShaderLabCrosshatch(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float2 screen = float2(BUFFER_WIDTH, BUFFER_HEIGHT);
    float2 p = uv * screen;

    float3 source = SL_Sample(uv);
    float darkness = 1.0 - saturate(SL_Luma(source));

    float weight1 = saturate((darkness - 0.12) / 0.22);
    float weight2 = saturate((darkness - 0.40) / 0.25);
    float weight3 = saturate((darkness - 0.68) / 0.22);

    float spacing = max(Crosshatch_Spacing, 2.0);
    float thickness = Crosshatch_Thickness;

    float lines = 0.0;
    lines = max(lines, SL_LineMask(p, Crosshatch_Angle, spacing, thickness) * weight1);
    lines = max(lines, SL_LineMask(p, -Crosshatch_Angle, spacing, thickness) * weight2);
    lines = max(lines, SL_LineMask(p, Crosshatch_Angle + 90.0, spacing, thickness) * weight3);

    float3 color = lerp(Crosshatch_Paper, Crosshatch_Ink, lines);
    return lerp(source, color, saturate(Crosshatch_Blend));
}

float3 PS_ShaderLabOutline(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float3 source = SL_Sample(uv);
    float edge = SL_SobelEdge(uv, Outline_Radius);
    float mask = saturate((edge - Outline_Threshold) * Outline_Strength);

    float3 lines = Outline_Invert ? float3(1.0, 1.0, 1.0) : Outline_Ink;
    float3 color = lerp(source, lines, mask);

    return lerp(source, color, saturate(Outline_Blend));
}

float3 PS_ShaderLabComic(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float3 source = SL_Sample(uv);
    float steps = max(Comic_Levels - 1.0, 1.0);
    float3 color = saturate(floor(saturate(source) * steps + 0.5) / steps);

    float edge = SL_SobelEdge(uv, 1.0);
    float mask = saturate((edge - Comic_EdgeThreshold) * Comic_EdgeStrength);
    color = lerp(color, Comic_Ink, mask);

    return lerp(source, color, saturate(Comic_Blend));
}

float3 PS_ShaderLabThermal(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float3 source = SL_Sample(uv);
    float value = saturate(SL_Luma(source));
    value = saturate((value - 0.5) * Thermal_Contrast + 0.5);
    if (Thermal_Invert)
    {
        value = 1.0 - value;
    }

    return lerp(source, SL_HeatColor(value), saturate(Thermal_Blend));
}

float3 PS_ShaderLabDuotone(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float3 source = SL_Sample(uv);
    float luma = pow(saturate(SL_Luma(source)), max(Duotone_Gamma, 0.05));
    float3 mapped = lerp(Duotone_Shadow, Duotone_Light, luma);

    return lerp(source, mapped, saturate(Duotone_Blend));
}

float3 PS_ShaderLabRgbShift(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float angle = radians(RGBShift_Angle);
    float2 offset = float2(cos(angle), sin(angle)) * RGBShift_Distance * float2(BUFFER_RCP_WIDTH, BUFFER_RCP_HEIGHT);

    float3 color;
    color.r = SL_Sample(uv + offset).r;
    color.g = SL_Sample(uv).g;
    color.b = SL_Sample(uv - offset).b;

    return color;
}

float3 PS_ShaderLabSharpen(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float2 texel = float2(BUFFER_RCP_WIDTH, BUFFER_RCP_HEIGHT) * max(Sharpen_Radius, 1.0);

    float3 center = SL_Sample(uv);
    float3 blur = (
        SL_Sample(uv + float2(texel.x, 0.0)) +
        SL_Sample(uv - float2(texel.x, 0.0)) +
        SL_Sample(uv + float2(0.0, texel.y)) +
        SL_Sample(uv - float2(0.0, texel.y))
    ) * 0.25;

    return saturate(center + (center - blur) * Sharpen_Amount);
}

float3 PS_ShaderLabBlur(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float2 texel = float2(BUFFER_RCP_WIDTH, BUFFER_RCP_HEIGHT) * max(Blur_Radius, 1.0);

    float3 color = SL_Sample(uv) * 0.25;
    color += (SL_Sample(uv + float2(texel.x, 0.0)) + SL_Sample(uv - float2(texel.x, 0.0)) +
              SL_Sample(uv + float2(0.0, texel.y)) + SL_Sample(uv - float2(0.0, texel.y))) * 0.125;
    color += (SL_Sample(uv + texel) + SL_Sample(uv - texel) +
              SL_Sample(uv + float2(texel.x, -texel.y)) + SL_Sample(uv + float2(-texel.x, texel.y))) * 0.0625;

    return lerp(SL_Sample(uv), color, saturate(Blur_Blend));
}

float3 PS_ShaderLabGlitch(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float2 screen = float2(BUFFER_WIDTH, BUFFER_HEIGHT);
    float rowHeight = max(Glitch_RowHeight, 1.0);
    float row = floor(uv.y * screen.y / rowHeight);
    float tick = floor(Timer * 0.001 * max(Glitch_Speed, 0.0) * 24.0);

    float gate = step(1.0 - saturate(Glitch_Density), SL_Hash(float2(row * 0.731, tick)));
    float offset = (SL_Hash(float2(row + 11.3, tick + 4.7)) - 0.5) * Glitch_Amount * 2.0 * gate;

    float2 shifted = uv + float2(offset * BUFFER_RCP_WIDTH, 0.0);
    float split = Glitch_ColorSplit * gate * BUFFER_RCP_WIDTH;

    float3 color;
    color.r = SL_Sample(shifted + float2(split, 0.0)).r;
    color.g = SL_Sample(shifted).g;
    color.b = SL_Sample(shifted - float2(split, 0.0)).b;

    return lerp(SL_Sample(uv), color, saturate(Glitch_Blend));
}

float3 PS_ShaderLabFilm(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float3 color = SL_Sample(uv);
    color = (color - 0.5) * Film_Contrast + 0.5;

    float luma = SL_Luma(color);
    color = lerp(float3(luma, luma, luma), color, Film_Saturation);

    float2 centered = uv * 2.0 - 1.0;
    centered.x *= BUFFER_ASPECT_RATIO;
    float vignette = 1.0 - Film_Vignette * smoothstep(0.35, 1.6, length(centered)) * 0.85;
    color *= saturate(vignette);

    float2 grainUV = floor(uv * float2(BUFFER_WIDTH, BUFFER_HEIGHT) / max(Film_GrainSize, 1.0));
    float grain = SL_Hash(grainUV + frac(Timer * 0.01) * 91.7) - 0.5;
    color += grain * Film_Grain;

    return saturate(color);
}

float3 PS_ShaderLabCrt(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float2 curved = uv * 2.0 - 1.0;
    curved *= 1.0 + CRT_Curvature * dot(curved, curved) * 0.12;
    float2 warped = curved * 0.5 + 0.5;

    if (warped.x < 0.0 || warped.x > 1.0 || warped.y < 0.0 || warped.y > 1.0)
    {
        return float3(0.0, 0.0, 0.0);
    }

    float3 color = SL_Sample(warped);

    float line = 0.5 + 0.5 * sin(warped.y * BUFFER_HEIGHT * 3.14159265 / max(CRT_LinePitch, 1.0));
    color *= 1.0 - CRT_Scanlines * line;

    float vignette = 1.0 - CRT_Vignette * smoothstep(0.35, 1.5, length(curved)) * 0.9;
    color *= saturate(vignette);
    color *= 1.05;

    return saturate(color);
}

technique ShaderLab_Adjust <
    enabled = false;
    ui_label = "Adjust";
    ui_tooltip = "Brightness, contrast, saturation, gamma and invert.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabAdjust;
    }
}

technique ShaderLab_Kaleidoscope <
    enabled = false;
    ui_label = "Kaleidoscope";
    ui_tooltip = "Mirror the frame into 2 to 16 symmetric segments.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabKaleidoscope;
    }
}

technique ShaderLab_Pixelate <
    enabled = false;
    ui_label = "Pixelate";
    ui_tooltip = "Snap the image to square blocks.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabPixelate;
    }
}

technique ShaderLab_Posterize <
    enabled = false;
    ui_label = "Posterize";
    ui_tooltip = "Reduce the image to a handful of tone levels.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabPosterize;
    }
}

technique ShaderLab_Dither <
    enabled = false;
    ui_label = "Dither";
    ui_tooltip = "Ordered (Bayer) or noise dithering with 2 to 8 output levels.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabDither;
    }
}

technique ShaderLab_PaletteDither <
    enabled = false;
    ui_label = "Palette Dither";
    ui_tooltip = "Dither into a retro palette: Game Boy, C64, CGA, sepia or mono.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabPaletteDither;
    }
}

technique ShaderLab_Ascii <
    enabled = false;
    ui_label = "ASCII";
    ui_tooltip = "Re-draw the frame as character art. Uses ascii_atlas.png next to this file.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabAscii;
    }
}

technique ShaderLab_Halftone <
    enabled = false;
    ui_label = "Halftone";
    ui_tooltip = "Print-style dots with adjustable pitch and screen angle.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabHalftone;
    }
}

technique ShaderLab_ColorHalftone <
    enabled = false;
    ui_label = "Color Halftone";
    ui_tooltip = "Separate cyan, magenta and yellow dot screens, like a comic book print.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabColorHalftone;
    }
}

technique ShaderLab_Crosshatch <
    enabled = false;
    ui_label = "Crosshatch";
    ui_tooltip = "Pencil-sketch hatching. Darker areas get more stroke directions.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabCrosshatch;
    }
}

technique ShaderLab_Outline <
    enabled = false;
    ui_label = "Outline";
    ui_tooltip = "Sobel edge detection drawn as ink or white lines.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabOutline;
    }
}

technique ShaderLab_Comic <
    enabled = false;
    ui_label = "Comic";
    ui_tooltip = "Posterized colors with ink outlines, ready for a halftone pass.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabComic;
    }
}

technique ShaderLab_Thermal <
    enabled = false;
    ui_label = "Thermal";
    ui_tooltip = "False-colour heat map from luminance.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabThermal;
    }
}

technique ShaderLab_Duotone <
    enabled = false;
    ui_label = "Duotone";
    ui_tooltip = "Map luminance between two colors.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabDuotone;
    }
}

technique ShaderLab_RgbShift <
    enabled = false;
    ui_label = "RGB Shift";
    ui_tooltip = "Chromatic aberration style channel separation.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabRgbShift;
    }
}

technique ShaderLab_Sharpen <
    enabled = false;
    ui_label = "Sharpen";
    ui_tooltip = "Unsharp mask for crisper edges.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabSharpen;
    }
}

technique ShaderLab_Blur <
    enabled = false;
    ui_label = "Blur";
    ui_tooltip = "Small nine-tap blur, useful before dithering or ASCII.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabBlur;
    }
}

technique ShaderLab_Glitch <
    enabled = false;
    ui_label = "Glitch";
    ui_tooltip = "Animated horizontal slice displacement with channel tearing.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabGlitch;
    }
}

technique ShaderLab_Film <
    enabled = false;
    ui_label = "Film";
    ui_tooltip = "Vignette and animated grain. Best last in the chain.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabFilm;
    }
}

technique ShaderLab_Crt <
    enabled = false;
    ui_label = "CRT";
    ui_tooltip = "Curved screen, scanlines and vignette. Put this last in the chain.";
>
{
    pass
    {
        VertexShader = PostProcessVS;
        PixelShader = PS_ShaderLabCrt;
    }
}
