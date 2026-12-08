// CORTAO Reference Implementation v1.0.3
//
// MIT License
//
// Copyright (c) 2026 Daniel Isheden
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
// 
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.



/*
| =======================================================
| =======================================================
|
| PARAMETERS
|
| =======================================================
| =======================================================
*/
#include "AriaFX/AriaFX_Common.fxh"

#define _FarPlane RESHADE_DEPTH_LINEARIZATION_FAR_PLANE


uniform float _NearPlane < __UNIFORM_SLIDER_FLOAT1
    ui_min = 0.05; ui_max = 10.0;
	ui_label    = "Near Plane";
	ui_tooltip  = "Adjust min depth for depth buffer, increase slightly if dark lines are visible";
    ui_category = "Depth Buffer Settings";
    ui_category_closed = true;
> = 0.1;


uniform float _FOV < __UNIFORM_SLIDER_FLOAT1
	ui_min = 0.0; ui_max = 110.0;
	ui_label    = "FOV";
	ui_tooltip  = "Adjust to match ingame FOV";
	ui_category = "Depth Buffer Settings";
	ui_step = 1;
> = 70.0;


uniform bool _FlipY < 
	ui_label    = "Flip Y";
	ui_tooltip  = "Flip Y";
    ui_category = "Misc";
    ui_category_closed = true;
> = true;

uniform bool _IsPerspective < 
	ui_label    = "Is Perspective?";
	ui_tooltip  = "Using a Perspective Projection? (This must match the define - and likey should be true most of the time)";
    ui_category = "Misc";
    ui_category_closed = true;
> = true;



uniform float _MaxRadius < __UNIFORM_SLIDER_FLOAT1
	ui_min = 0.0; ui_max = 2.0;
	ui_label    = "Max Radius";
	ui_tooltip  = "The maximum world space radius of the SSAO. When maxRadius is set to a very large value, the limiting factor will primarily be the maxScreenspaceRadiusHeightRatio parameter, effectively making CORTAO use a constant screen space radius instead of a constant world space radius. This may be preferable in scenes with large depth ranges, to make sure that CORTAO can add meaningful ambient occlusion to objects of wildly different scales.";
	ui_category = "CORTAO Main Pass";
	ui_category_closed = true;
> = 0.5;



uniform float _MipBias < __UNIFORM_SLIDER_FLOAT1
	ui_min = -5.0; ui_max = 0.0;
	ui_label    = "Mip Bias";
	ui_tooltip  = "A mip level bias used to tweak the performance/quality of the sampling of the packed data buffer in the main pass. This value requires a careful balance to achieve both acceptable quality and good cache coherency, and should be tweaked with care, as an incorrectly set mip bias can cause either a drastic performance penalty, or severe visual artifacts.";
	ui_category = "CORTAO Main Pass";
	ui_category_closed = true;
> = -4.0;


uniform float _BackfaceThreshold < __UNIFORM_SLIDER_FLOAT1
	ui_min = 0.0; ui_max = 1.0;
	ui_label    = "Backface Threshold";
	ui_tooltip  = "CORTAO uses a heuristic to classify occluders as either front-facing or back-facing. This heuristic is necessary to both avoid self occlusion and prevent light bleeding through thin surfaces. It is not usually necessary to tweak this classification process, but this value allows makes it possible to do so if necessary. A good default value is 0.5. The valid range is 0.0 to 1.0.A smaller value reduces light bleeding through thin surfaces, but causes more self occlusion. A higher value reduces self-occlusion, but reduces the occlusion behind thin surfaces.";
	ui_category = "CORTAO Main Pass";
	ui_category_closed = true;
> = 0.5;


uniform float _BackfaceBoost < __UNIFORM_SLIDER_FLOAT1
	ui_min = 0.0; ui_max = 1.0;
	ui_label    = "Backface Boost";
	ui_tooltip  = "As an additional heuristic to prevent light bleeding through thin surfaces, backfaces can be given a more aggressive form of slope compensation. This value controls how much the occluder radii are boosted for such occluders.";
	ui_category = "CORTAO Main Pass";
	ui_category_closed = true;
> = 0.0;


uniform float _MaxSlopeCompensation < __UNIFORM_SLIDER_FLOAT1
	ui_min = 1.0; ui_max = 4.0;
	ui_label    = "Max Slope Compensation";
	ui_tooltip  = "When viewing a surface at an increasing view angle, the screen space area it covers becomes smaller and smaller. This is a limitation of operating only on screen space information that all SSAO techinques face. CORTAO automatically compensates for this effect by enlargening occluders to maintain a consistent result as the camera moves around.";
	ui_category = "CORTAO Main Pass";
	ui_category_closed = true;
> = 4.0;


uniform float _MaxScreenSpaceRadiusHeightRatio < __UNIFORM_SLIDER_FLOAT1
	ui_min = 0.1; ui_max = 0.25;
	ui_label    = "Max Screen Space Radius Height Ratio";
	ui_tooltip  = "The maximum screen space radius that CORTAO is allowed to sample, expressed as a fraction of the screen height.";
	ui_category = "CORTAO Main Pass";
    ui_category_closed = true;
> = 0.2;



uniform float _FilterDepthSensitivity < __UNIFORM_SLIDER_FLOAT1
	ui_min = 0.0; ui_max = 1024.0;
	ui_label    = "Filter Depth Sensitivity";
	ui_tooltip  = "When viewing a surface at an increasing view angle, the screen space area it covers becomes smaller and smaller. This is a limitation of operating only on screen space information that all SSAO techinques face. CORTAO automatically compensates for this effect by enlargening occluders to maintain a consistent result as the camera moves around.";
	ui_category = "Filter Pass";   
    ui_category_closed = true;
> = 512.0;


uniform float _FilterNormalSensitivity < __UNIFORM_SLIDER_FLOAT1
	ui_min = 0.0; ui_max = 512.0;
	ui_label    = "Filter Normal Sensitivity";
	ui_tooltip  = "The maximum screen space radius that CORTAO is allowed to sample, expressed as a fraction of the screen height.";
	ui_category = "Filter Pass";
	ui_category_closed = true;
> = 128.0;


// Denoise
uniform int iDebugView <
    ui_type = "combo";
    ui_label = "Debug View";
    ui_items = "Off\0Denoised AO\0Raw AO\0Split (raw | denoised)\0Normals\0Filter Confidence (pass 1)\0";
    ui_tooltip = "Filter Confidence: green = strict edge-aware filter is working,\n"
                 "red = it rejected most taps and fell back to the relaxed filter (hair, thin geometry).";
> = 0;

uniform float fRadius <
    ui_type = "slider";
    ui_category = "Kernel";
    ui_label = "Pass 1 Radius (pixels)";
    ui_tooltip = "Radius of the wide first pass.";
    ui_min = 1.0; ui_max = 32.0; ui_step = 0.5;
> = 10.0;

uniform float fPass2Scale <
    ui_type = "slider";
    ui_category = "Kernel";
    ui_label = "Pass 2 Radius Scale";
    ui_tooltip = "Second pass radius as a fraction of pass 1. 0 disables pass 2.";
    ui_min = 0.0; ui_max = 1.0; ui_step = 0.05;
> = 0.5;

uniform float fFalloff <
    ui_type = "slider";
    ui_category = "Kernel";
    ui_label = "Spatial Falloff";
    ui_tooltip = "Gaussian falloff towards the edge of the kernel. 0 = flat disk.";
    ui_min = 0.0; ui_max = 8.0; ui_step = 0.1;
> = 2.0;

uniform bool bRotate <
    ui_category = "Kernel";
    ui_label = "Per-pixel Kernel Rotation";
    ui_tooltip = "Rotates the tap pattern with interleaved gradient noise. Trades banding for fine grain.";
> = true;

uniform float fPlaneTol <
    ui_type = "slider";
    ui_category = "Edge Stopping";
    ui_label = "Plane Tolerance";
    ui_tooltip = "Allowed distance from the center pixel's tangent plane, relative to its depth.\n"
                 "Lower = sharper edges, but depth noise can break up flat surfaces.";
    ui_min = 0.001; ui_max = 0.1; ui_step = 0.001;
> = 0.01;

uniform float fNormalPower <
    ui_type = "slider";
    ui_category = "Edge Stopping";
    ui_label = "Normal Sharpness";
    ui_tooltip = "Exponent on the normal dot product. Higher = stricter about surface orientation.";
    ui_min = 1.0; ui_max = 64.0; ui_step = 1.0;
> = 12.0;

uniform float fRangeSigma <
    ui_type = "slider";
    ui_category = "Edge Stopping";
    ui_label = "AO Range Sigma (base)";
    ui_tooltip = "How different an AO value may be from the local average before its weight drops.\n"
                 "Lower keeps contact shadow detail but leaves more noise. 0 = range weight off.";
    ui_min = 0.0; ui_max = 1.0; ui_step = 0.01;
> = 0.20;

uniform float fNoiseAdapt <
    ui_type = "slider";
    ui_category = "Noise Adaptation";
    ui_label = "Range Sigma Noise Adaptation";
    ui_tooltip = "Widens the AO range sigma by this multiple of the local noise standard deviation,\n"
                 "so very noisy areas are averaged instead of rejected. 0 = fixed sigma.";
    ui_min = 0.0; ui_max = 4.0; ui_step = 0.1;
> = 1.5;

uniform float fNoiseRadius <
    ui_type = "slider";
    ui_category = "Noise Adaptation";
    ui_label = "Noise Radius Boost";
    ui_tooltip = "Grows the kernel radius in noisy areas (up to 1 + this value times the base radius).\n"
                 "0 = fixed radius.";
    ui_min = 0.0; ui_max = 3.0; ui_step = 0.1;
> = 1.0;

uniform float fFallback <
    ui_type = "slider";
    ui_category = "Thin Geometry Fallback";
    ui_label = "Fallback Threshold";
    ui_tooltip = "Pixels where less than this fraction of the kernel passes the strict plane/normal\n"
                 "tests blend towards the relaxed filter. 0 = never fall back (v1 behaviour).";
    ui_min = 0.0; ui_max = 1.0; ui_step = 0.01;
> = 0.30;

uniform float fRelaxTol <
    ui_type = "slider";
    ui_category = "Thin Geometry Fallback";
    ui_label = "Relaxed Depth Tolerance";
    ui_tooltip = "Relative depth difference allowed by the relaxed filter (no normals, no plane test).\n"
                 "Raise it if hair is still noisy, lower it if AO bleeds onto a distant background.";
    ui_min = 0.005; ui_max = 0.3; ui_step = 0.005;
> = 0.05;


#ifndef AO_INPUT_CHANNEL
    #define AO_INPUT_CHANNEL r
#endif
#ifndef AO_DENOISE_TAPS
    #define AO_DENOISE_TAPS 16
#endif

#define SKY_DEPTH 0.999



static const uint CORTAO_SEED = 0x9E3779B9u; 




#define ASPECT float(BUFFER_WIDTH *  BUFFER_RCP_HEIGHT)
#define PROJA  float(1.0 / ((ASPECT) * tan(radians(_FOV) * 0.5)))
#define PROJC  float(1.0 / tan(radians(_FOV) * 0.5))
#define PROJE  float(_FarPlane / (_NearPlane - _FarPlane))
#define PROJF  float((_FarPlane * _NearPlane) / (_NearPlane - _FarPlane))
#define PROJIA float((ASPECT) * tan(radians(_FOV) * 0.5))
#define PROJIC float(tan(radians(_FOV) * 0.5))
#define PROJIE float((_NearPlane - _FarPlane) / (_NearPlane * _FarPlane))
#define PROJIF float(1.0 / _NearPlane)


#define PROJECTION_MATRIX float4x4( \
    PROJA, 0.0,   0.0,   0.0, \
    0.0,   PROJC, 0.0,   0.0, \
    0.0,   0.0,   PROJE, PROJF,\
    0.0,   0.0,  -1.0,   0.0)

#define INVERSE_PROJECTION_MATRIX float4x4( \
    PROJIA, 0.0,    0.0,    0.0, \
    0.0,    PROJIC, 0.0,    0.0, \
    0.0,    0.0,    0.0,   -1.0, \
    0.0,    0.0,    PROJIE, PROJIF)


#define projX       float(PROJECTION_MATRIX._m00)
#define projY       float(PROJECTION_MATRIX._m11)
#define projOffsetX float(PROJECTION_MATRIX._m20)
#define projOffsetY float(PROJECTION_MATRIX._m21)

#define invX        float(INVERSE_PROJECTION_MATRIX._m00)
#define invY        float(INVERSE_PROJECTION_MATRIX._m11)
#define invOffsetX  float(INVERSE_PROJECTION_MATRIX._m30)
#define invOffsetY  float(INVERSE_PROJECTION_MATRIX._m31)

#define normalBias  float(invX / BUFFER_WIDTH * sqrt(2.0))

#define unprojectParams  float4(+2.0 * invX,  (_FlipY ? -2.0 : +2.0) * invY,  -invX + invOffsetX,       (_FlipY ? +invY : -invY) + invOffsetY)
#define projectionParams float4(+0.5 * projX, (_FlipY ? -0.5 : +0.5) * projY, -0.5 + 0.5 * projOffsetX, _FlipY ? -0.5 - 0.5 * projOffsetY : -0.5 + 0.5 * projOffsetY)


#define maxApparentCircleRadius            float(invY * _MaxScreenSpaceRadiusHeightRatio * 2.0)
#define maxApparentCircleRadiusCoefficient float(maxApparentCircleRadius / sqrt(maxApparentCircleRadius * maxApparentCircleRadius + 1.0))
#define inverseMaxSlopeCompensation        float(1.0 / _MaxSlopeCompensation)


#define depthScale  float(_IsPerspective ? (_NearPlane - _FarPlane) / (_NearPlane * _FarPlane) : _FarPlane - _NearPlane)
#define depthOffset (_IsPerspective ? 1.0 / _NearPlane : _NearPlane)


#define mipBias float(log2(projY * BUFFER_HEIGHT * 0.5) + _MipBias)


#define CEIL_DIV(a, b) (((a) + (b) - 1) / (b))

#define CORTAO_PERSPECTIVE_PROJECTION 1
#define CORTAO_SAMPLE_COUNT 16
#define CORTAO_RAY_COUNT 16
#define CORTAO_OCCLUDER_LOOKUP_TABLE 0
#define CORTAO_BENT_NORMAL_LOOKUP_TABLE 0

#define CORTAO_LARGE_FILTER 1
#define CORTAO_FILTER_SYMMETRY 1


#include "AriaFX/AriaFX_CORTAO_Common.fxh"



static const uint MIP_COUNT  = 8;
static const uint PACKED_RES = uint(BUFFER_WIDTH) | (uint(BUFFER_HEIGHT) << 16u);


texture DepthInputTex : DEPTH;
sampler DepthInputSampler { Texture = DepthInputTex; };

texture NormalTex        { Width = BUFFER_WIDTH; Height = BUFFER_HEIGHT; Format = RGBA16F; };
sampler NormalTexSampler { Texture = NormalTex; };

texture PackedDataBufferMipmapsTex   { Width = BUFFER_WIDTH; Height = BUFFER_HEIGHT; Format = R32F; MipLevels = 8; };
storage stPackedDataBufferMipmaps0   { Texture = PackedDataBufferMipmapsTex; MipLevel = 0; };
storage stPackedDataBufferMipmaps1   { Texture = PackedDataBufferMipmapsTex; MipLevel = 1; };
storage stPackedDataBufferMipmaps2   { Texture = PackedDataBufferMipmapsTex; MipLevel = 2; };
storage stPackedDataBufferMipmaps3   { Texture = PackedDataBufferMipmapsTex; MipLevel = 3; };
storage stPackedDataBufferMipmaps4   { Texture = PackedDataBufferMipmapsTex; MipLevel = 4; };
storage stPackedDataBufferMipmaps5   { Texture = PackedDataBufferMipmapsTex; MipLevel = 5; };
storage stPackedDataBufferMipmaps6   { Texture = PackedDataBufferMipmapsTex; MipLevel = 6; };
storage stPackedDataBufferMipmaps7   { Texture = PackedDataBufferMipmapsTex; MipLevel = 7; };

sampler NearestBorderSampler { Texture = PackedDataBufferMipmapsTex; MagFilter = POINT; MinFilter = POINT; MipFilter = POINT; AddressU = BORDER; AddressV = BORDER; };
sampler NearestClampSampler  { Texture = PackedDataBufferMipmapsTex; MagFilter = POINT; MinFilter = POINT; MipFilter = POINT; AddressU = CLAMP; AddressV = CLAMP; AddressW = CLAMP; };


texture PackedBentNormalsOutputTex { Width = BUFFER_WIDTH; Height = BUFFER_HEIGHT; Format = R32F; };
texture OcclusionOutputTex         { Width = BUFFER_WIDTH; Height = BUFFER_HEIGHT; Format = R8; };
texture BentNormalsOutputTex       { Width = BUFFER_WIDTH; Height = BUFFER_HEIGHT; Format = RGBA8; };
storage stPackedBentNormalsOutput  { Texture = PackedBentNormalsOutputTex; };
storage stOcclusionOutput          { Texture = OcclusionOutputTex; };
storage stBentNormalsOutput        { Texture = BentNormalsOutputTex; };
sampler OcclusionOutputSampler     { Texture = OcclusionOutputTex; };

sampler NearestBorderSSAOSampler { Texture = OcclusionOutputTex; MagFilter = POINT; MinFilter = POINT; MipFilter = POINT; AddressU = BORDER; AddressV = BORDER; };


texture FilterPassOutputTex     { Width = BUFFER_WIDTH; Height = BUFFER_HEIGHT; Format = R8; };
storage stFilterPassOutput		{ Texture = FilterPassOutputTex; };
sampler FilterPassOutputSampler { Texture = FilterPassOutputTex; };


// Bilat Denoise
texture texAOGuide { Width = BUFFER_WIDTH; Height = BUFFER_HEIGHT; Format = RGBA16F; };
sampler sAOGuide   { Texture = texAOGuide; MagFilter = POINT; MinFilter = POINT; MipFilter = POINT; };

texture texAOTemp  { Width = BUFFER_WIDTH; Height = BUFFER_HEIGHT; Format = RG16F; };
sampler sAOTemp    { Texture = texAOTemp; MagFilter = POINT; MinFilter = POINT; MipFilter = POINT; };

texture texAODenoised { Width = BUFFER_WIDTH; Height = BUFFER_HEIGHT; Format = R16F; };
sampler sAODenoised   { Texture = texAODenoised; MagFilter = POINT; MinFilter = POINT; MipFilter = POINT; };




texture AOCleanTex { Width = BUFFER_WIDTH; Height = BUFFER_HEIGHT; Format = R8; };
sampler AOCleanSampler { Texture = AOCleanTex; };


texture BentNormalsLUT8  < source = "BentNormalsLUT8.png"; >  { Width = 256; Height = 1;   Format = RG8; };
texture BentNormalsLUT16 < source = "BentNormalsLUT16.png"; > { Width = 256; Height = 256; Format = RG8; };
sampler BentNormalsLUT8Sampler  { Texture = BentNormalsLUT8; MagFilter = POINT; MinFilter = POINT; MipFilter = POINT; AddressU = CLAMP; AddressV = CLAMP; };
sampler BentNormalsLUT16Sampler { Texture = BentNormalsLUT16; MagFilter = POINT; MinFilter = POINT; MipFilter = POINT; AddressU = CLAMP; AddressV = CLAMP; };


texture OcclusionLUT8  < source = "Occ8.png"; >  { Width = 24; Height = 24; Format = R8; };
texture OcclusionLUT16 < source = "Occ16.png"; > { Width = 24; Height = 24; Format = R8; };
sampler OcclusionLUT8Sampler  { Texture = OcclusionLUT8; MagFilter = POINT; MinFilter = POINT; MipFilter = POINT; AddressU = CLAMP; AddressV = CLAMP; };
sampler OcclusionLUT16Sampler { Texture = OcclusionLUT16; MagFilter = POINT; MinFilter = POINT; MipFilter = POINT; AddressU = CLAMP; AddressV = CLAMP; };




/*
| ===================================================================================
| ===================================================================================
|
|  GENERATE NORMAL BUFFER
|	
|		Outputs normal buffer in [0, 1] in view pos
|
| ===================================================================================
| ===================================================================================
*/
float4 NormalBuffer(float4 vpos : SV_Position, float2 texcoord : TexCoord) : SV_Target {
    float2 uvd = float2(BUFFER_RCP_WIDTH, BUFFER_RCP_HEIGHT);
    float  vc  = ReShade::GetLinearizedDepth(texcoord);
    
    float dL1 = ReShade::GetLinearizedDepth(texcoord + float2(-1, 0) * uvd);
    float dL2 = ReShade::GetLinearizedDepth(texcoord + float2(-2, 0) * uvd);
    float dR1 = ReShade::GetLinearizedDepth(texcoord + float2( 1, 0) * uvd);
    float dR2 = ReShade::GetLinearizedDepth(texcoord + float2( 2, 0) * uvd);
    
    float dD1 = ReShade::GetLinearizedDepth(texcoord + float2(0,  1) * uvd);
    float dD2 = ReShade::GetLinearizedDepth(texcoord + float2(0,  2) * uvd);
    float dU1 = ReShade::GetLinearizedDepth(texcoord + float2(0, -1) * uvd);
    float dU2 = ReShade::GetLinearizedDepth(texcoord + float2(0, -2) * uvd);
    
    float errL = abs((2.0 * dL1 - dL2) - vc);
    float errR = abs((2.0 * dR1 - dR2) - vc);
    float errD = abs((2.0 * dD1 - dD2) - vc);
    float errU = abs((2.0 * dU1 - dU2) - vc);
    
    float aspect     = float(BUFFER_WIDTH * BUFFER_RCP_HEIGHT);
    float tanHalfFov = tan(radians(_FOV) * 0.5);
    
    float3 posC  = float3((texcoord.x * 2.0 - 1.0) * aspect * tanHalfFov * vc, -(texcoord.y * 2.0 - 1.0) * tanHalfFov * vc, vc);              
    float3 posL1 = float3(((texcoord.x - uvd.x) * 2.0 - 1.0) * aspect * tanHalfFov * dL1, -((texcoord.y) * 2.0 - 1.0) * tanHalfFov * dL1, dL1);             
    float3 posR1 = float3(((texcoord.x + uvd.x) * 2.0 - 1.0) * aspect * tanHalfFov * dR1, -((texcoord.y) * 2.0 - 1.0) * tanHalfFov * dR1, dR1);
    float3 posD1 = float3((texcoord.x * 2.0 - 1.0) * aspect * tanHalfFov * dD1, -((texcoord.y + uvd.y) * 2.0 - 1.0) * tanHalfFov * dD1, dD1);     
    float3 posU1 = float3((texcoord.x * 2.0 - 1.0) * aspect * tanHalfFov * dU1, -((texcoord.y - uvd.y) * 2.0 - 1.0) * tanHalfFov * dU1, dU1);
    
    float3 tanX = (errL < errR) ? (posC - posL1) : (posR1 - posC);
    float3 tanY = (errD < errU) ? (posD1 - posC) : (posC - posU1);
    

    float3 normal = normalize(cross(tanY, tanX));
           normal.xy = -normal.xy;

    return float4(0.5 + 0.5 * normal, 1.0);
}




/*
| ==============================================================
| ==============================================================
|
|  COMMON PASS FUNCTIONS 
|
|		Functions used by both prepass and main pass
|
| ==============================================================
| ==============================================================
*/

// Must be -1 to 1 and in view space
float3 LoadNormal(int2 pixelCoords) {
	float3 normal = tex2Dfetch(NormalTexSampler, pixelCoords).rgb;
	return normal * 2.0 - 1.0;                                  // [0, 1] to [-1, 1]
}




/*
| =======================================================
| =======================================================
|
|  CORTAO PREPASS 
|
| =======================================================
| =======================================================
*/

float LoadLinearizedDepthAtPixCoords(int2 pixelCoords) {
	float2 uv = (pixelCoords + 0.5) * BUFFER_PIXEL_SIZE;
    float linearDepth = ReShade::GetLinearizedDepth(uv);
	return linearDepth;
}

float LoadRawDepthAtPixelCoords(int2 pixelCoords) {
	float2 uv = (pixelCoords + 0.5) * BUFFER_PIXEL_SIZE;
#if RESHADE_DEPTH_INPUT_IS_UPSIDE_DOWN
	uv.y = 1.0 - uv.y;
#endif
	float d = tex2Dlod(ReShade::DepthBuffer, float4(uv, 0.0, 0.0)).x;
#if RESHADE_DEPTH_INPUT_IS_LOGARITHMIC
	const float C = 0.01;
	d = (exp(d * log(C + 1.0)) - 1.0) / C;
#endif
#if RESHADE_DEPTH_INPUT_IS_REVERSED
	d = 1.0 - d;
#endif
	return d;
}



void WritePackedData(int2 pixelCoords, int mipLevel, uint data) {
    float val = asfloat(data);
    if (mipLevel == 0) tex2Dstore(stPackedDataBufferMipmaps0, pixelCoords, val);
    else if (mipLevel == 1) tex2Dstore(stPackedDataBufferMipmaps1, pixelCoords, val);
    else if (mipLevel == 2) tex2Dstore(stPackedDataBufferMipmaps2, pixelCoords, val);
    else if (mipLevel == 3) tex2Dstore(stPackedDataBufferMipmaps3, pixelCoords, val);
    else if (mipLevel == 4) tex2Dstore(stPackedDataBufferMipmaps4, pixelCoords, val);
    else if (mipLevel == 5) tex2Dstore(stPackedDataBufferMipmaps5, pixelCoords, val);
    else if (mipLevel == 6) tex2Dstore(stPackedDataBufferMipmaps6, pixelCoords, val);
    else if (mipLevel == 7) tex2Dstore(stPackedDataBufferMipmaps7, pixelCoords, val);
}


float DecodeSnorm8(float u) {
    int b = int(u * 255.0 + 0.5);
    b = (b >= 128) ? b - 256 : b;
    return max(float(b) / 127.0, -1.0);
}
float FetchSnorm(sampler s, int index, int width) {
    int texel = index >> 1;
    float2 rg = tex2Dfetch(s, int2(texel % width, texel / width)).rg;
    return DecodeSnorm8((index & 1) ? rg.g : rg.r);
}
float2 FetchSnorm8x2(sampler s, int index, int width) {
    float2 u = tex2Dfetch(s, int2(index % width, index / width)).rg;
    int2 b = int2(u * 255.0 + 0.5);
    b = (b >= 128) ? b - 256 : b;
    return max(float2(b) / 127.0, -1.0);
}



void CORTAOPrepassCS(uint2 pixelCoords : SV_DispatchThreadID) {
	// -- Check if our pixel is out-of-bounds and early out in that case --@/
	uint2 resolution = GetResolution(PACKED_RES);
	if (pixelCoords.x >= resolution.x || pixelCoords.y >= resolution.y) {
		return;
	}
	//----
	
	float linearDepth = LoadLinearizedDepthAtPixCoords(int2(pixelCoords));
	float rawDepth    = LoadRawDepthAtPixelCoords(int2(pixelCoords));

	uint packedData = 0u;
	
	if (linearDepth != 1.0) {
		// Calculate the linear depth
		#if CORTAO_PERSPECTIVE_PROJECTION
			float cortaoLinearDepth = 1.0 / FMA(rawDepth, depthScale, depthOffset);
		#else
			float cortaoLinearDepth = cortao_fma(rawDepth, depthScale, depthOffset);
		#endif

		float3 normal = LoadNormal(int2(pixelCoords)); 
		
		// Pack a spheremap encoded normal
		uint   seed         = Hash(Seed(pixelCoords) + CORTAO_SEED);
		float2 dither       = float2(Unpack16(seed)) * (1.0 / float(0xFFFFu));
		uint   mask         = (1 << CORTAO_PACKED_NORMAL_BITS) - 1;
		uint   packedNormal = EncodeNormal(normal, dither);
		
		packedData = (asuint(cortaoLinearDepth) & ~mask) | (packedNormal & mask); // Merge the linear depth and the packed normal
	}

	WritePackedData(int2(pixelCoords), 0, packedData);

	[loop]
	for (int mipLevel = 1; mipLevel < 8; mipLevel++) {
		uint2 nextCoords = pixelCoords >> 1u;

		uint2 dither = uint2(CORTAO_SEED, CORTAO_SEED) >> uint2(mipLevel * 2, mipLevel * 2 + 1); 
		
		bool wrongPixel = bool(((pixelCoords.x ^ nextCoords.y ^ dither.x) | (pixelCoords.y ^ nextCoords.x ^ dither.y)) & 0x1u);

		pixelCoords = nextCoords;
		resolution  = max(resolution >> 1u, 1u);

		if (any(bool4(mipLevel >= MIP_COUNT, wrongPixel, pixelCoords.x >= resolution.x, pixelCoords.y >= resolution.y)))
			return;

		WritePackedData(int2(pixelCoords), mipLevel, packedData);
	}
}




/*
| =====================================================================
| =====================================================================
|
| CORTAO MAIN PASS 
|
| =====================================================================
| =====================================================================
*/

// Reorders the threads inside the workgroup to be more cache coherent
uint2 Deinterleave(uint index) {
	uint2 p = uint2(index, index) >> uint2(0, 1);

	p &= 0x5555u;
	p = (p ^ (p >> 1u)) & 0x3333u;
	p = (p ^ (p >> 2u)) & 0x0f0fu;
	p = (p ^ (p >> 4u)) & 0x00ffu;

	return p;
}



uint SamplePackedData(float2 texCoords, float mipmap) {
	float dataSample = tex2Dlod(NearestBorderSampler, float4(texCoords, 0.0, mipmap));
	return asuint(dataSample);
}



float3 UnprojectWithOffset(float4 unprojectParameters, float2 texCoords, float linearDepth, float3 offset) {
	// Lerp between the frustum corner directions.
	// Optimized by precomputing the difference between the corners, to turn it into FMA.
	float2 direction = FMA(texCoords, unprojectParameters.xy, unprojectParameters.zw);
	
	#if CORTAO_PERSPECTIVE_PROJECTION
		// Calculate the view space direction as direction * depth. 
		// Also add an optional offset here, as it's free to do with FMA.
		return FMA(float3(direction, -1.0), float3(linearDepth, linearDepth, linearDepth), offset);
	#else
		// For orthographic projections, the "direction" is really the starting XY coordinates, and only Z is affected by depth.
		return float3(direction, -linearDepth) + offset;
	#endif
}



float3 Unproject(float4 unprojectParameters, float2 texCoords, float linearDepth) {
	return UnprojectWithOffset(unprojectParameters, texCoords, linearDepth, float3(0, 0, 0));
}



void ConstructSamplingBasis(float3 normal, out float3 tangent, out float3 bitangent) {
	// Frisvad's arbitrary orthonormal tangent basis construction.
	float a   = float(1.0) / (float(1.0) + normal.z);
	float b   = normal.x * normal.y * a;
	tangent   = float3(FMA(normal.x * normal.x,  a, float(-1.0)), b, normal.x);
	bitangent = float3(b, FMA(normal.y * normal.y, a, float(-1.0)), normal.y);
}



void ConstructTangentBasis(float3 normal, out float3 tangent, out float3 bitangent) {
	// Also, frisvad's arbitrary orthonormal tangent basis construction, but copy-pasted and slightly tweaked.
	float a   = float(1.0) / (float(1.0) + normal.z);
	float b   = normal.x * normal.y * a;
	tangent   = float3(FMA(normal.x * normal.x,  a, float(-1.0)), b, normal.x);
	bitangent = float3(b, FMA(normal.y * normal.y, a, float(-1.0)), normal.y);
}



float3 RayDirection(uint rayIndex) {
	float angle  = float(rayIndex) * CORTAO_GOLDEN_ANGLE;
	float radius = sqrt((float(rayIndex) + 0.5) / float(CORTAO_RAY_COUNT));
	float3 rayDirection = float3(cos(angle) * radius, sin(angle) * radius, sqrt(float(1.0) - radius * radius));
	return rayDirection;
}


float SampleOccluderLookupTable(float3 texCoords) {
	//return occluderLookupTable.SampleLevel(nearestClampSampler, texCoords, 0.0); //requires SM6.7 for integer sampling
	// need a texcoord way to sample
	float olookup = tex2Dlod(OcclusionLUT16Sampler, float4(texCoords, 0.0));
	return olookup;
}


uint ComputeRayOcclusion(float offsetDither, float3x3 offsetTransform, float3x3 tangentSpaceTransform, float mipBiasInput, 
						 float3 viewPosition, float3 normal, float3 viewDirection, float maxRadius) {
	
	uint rayBits = 0u;
	
	// Hack to preload the occluder lookup table descriptor, which is marginally faster at higher sample counts.
	#if CORTAO_OCCLUDER_LOOKUP_TABLE && CORTAO_SAMPLE_COUNT > 4
		rayBits = uint(SampleOccluderLookupTable(float3(0, 0, 0)));
	#endif
	

	//Don't unroll if we have too many samples, to prevent driver compilers from croaking.
	#if CORTAO_SAMPLE_COUNT <= 64
	[unroll]
	#endif
	for(uint i = 0u; i < CORTAO_SAMPLE_COUNT; i++) {
		// these are constant for an unrolled loop, so free
		// Calculate the golden angle spiral direction
		float  a      = float(i) * CORTAO_GOLDEN_ANGLE;
		float2 spiral = float2(cos(a), sin(a));

		float inverseSampleCount = 1.0 / float(CORTAO_SAMPLE_COUNT);
	
		float skew = 3.5;  // The skew is how much we suck the sample distribution into the center
		
		// Calculate an inner and outer radius for this sample. Dithering is used to choose a radius between these two values.
		float innerRadius = pow((float(i) + 0.0) * inverseSampleCount, skew * 0.5);
		float outerRadius = pow((float(i) + 1.0) * inverseSampleCount, skew * 0.5);
		
		// Precompute the inner and outer spiral positions. The dithered position will lie somewhere on a lerp between the two.
		float2 innerSpiral = float2(spiral * innerRadius);
		float2 outerSpiral = float2(spiral * outerRadius);

		// Calculate the area of the sampling circle that the sample is randomly moved over,
		// based on both a random rotation and a random radius dither to form a circular strip.
		// The weight is sqaure-rooted to account for the fact that the weight is applied to a radius, rather than an area. 
		float sampleArea   = outerRadius * outerRadius - innerRadius * innerRadius;
		float sampleWeight = sqrt(sampleArea); //The square root of the percentage of the area of the circle that the sample can be placed in

		float sampleMipmap = log2(outerRadius);  // The mip level depends on how far away we are from the center
		
		// dynamic stuff from here on
		float2 sampleOffset = FMA(outerSpiral - innerSpiral, float2(offsetDither, offsetDither), innerSpiral); // Optimized lerp between the inner and outer sample positions based on a random dither value

		// Apply the sample transformation matrix and do a perspective division.
		float3 projectedCoords = CORTAO_MUL(offsetTransform, float3(sampleOffset, 1.0));
		float2 sampleCoords    = projectedCoords.xy;

		#if CORTAO_PERSPECTIVE_PROJECTION
			sampleCoords /= projectedCoords.z;
		#endif

		float mipmap = mipBiasInput + sampleMipmap; // Add the precomputed mip bias and the per-sample mip level together to get our mip level, based on logarithmic identities
		
		// Sample the center pixel, and unpack depth only for now.
		uint  packedData  = SamplePackedData(sampleCoords, mipmap);
		float sampleDepth = UnpackDepth(packedData);
		
		float3 dPos = UnprojectWithOffset(unprojectParams, sampleCoords, sampleDepth, -viewPosition);  // Calculate this sample's view space position relative to the center pixel
		
		// Do an early out if the sample ends up outside the hemisphere (radius and normal check).
		// Skybox samples and samples outside the screen have a linear depth of 0.0, which is always outside the hemisphere.
		float lengthSqrd = dot(dPos, dPos);
		if (lengthSqrd < maxRadius * maxRadius && dot(dPos, float3(normal)) > 0.0) {
			// Calculate the occluder direction.
			float  inverseLength = rsqrt(lengthSqrd);
			float3 direction     = float3(dPos * inverseLength);

			float3 sampleNormal = DecodeNormal(packedData);  // Unpack the sample normal from the packed data we already read
			
			// Calculate the slope compensation weight and use it to calculate the normalized visual occluder radius.
			float slopeCompensation = rsqrt(max(dot(sampleNormal, viewDirection), float(inverseMaxSlopeCompensation)));			
			float occluderRadius    = (maxRadius * sampleWeight) * (slopeCompensation * inverseLength);

			// Heuristically check for backface occluders.
			float sampleDot = dot(sampleNormal, direction);
			if (sampleDot < float(_BackfaceThreshold)) {
				// Not a backface occluder. Apply a normal offset to prevent self-occlusion.
				// This moves the occluder circle by 1 radius into the occluder object. As this is done after occluder normalization, 
				// Re-normalize the direction after we apply the offset to get the new direction, but keep the occluder radius the same.
				float adjustedOffset = float(-occluderRadius) / float(max(1.0 - occluderRadius * occluderRadius * 0.5, 0.000001));

				direction = normalize(FMA(sampleNormal, float3(adjustedOffset, adjustedOffset, adjustedOffset), direction));
			} 
			else {
				// This is a backface occluder. Don't do the normal offset, and optionally boost the slope compensation to avoid light leaking
				occluderRadius *= lerp(float(1.0), slopeCompensation, float(_BackfaceBoost));
			}

			// Transform the occluder direction into the ray tracing tangent space.
			float3 hemisphereDirection = CORTAO_MUL(direction, tangentSpaceTransform);
			
			uint occluderRayBits;

			#if CORTAO_OCCLUDER_LOOKUP_TABLE
				// Encode the normal as a spheremap projection, which is used as the lookup coordinates together with the occluder radius.
				float mul = rsqrt(FMA(hemisphereDirection.z, float(8.0), float(8.0)));
				float2 sphereMapCoordinates = FMA(hemisphereDirection.xy, float2(mul, mul), float2(0.5, 0.5));
				float3 lookupCoords = float3(sphereMapCoordinates, occluderRadius * sqrt(0.5));
				
				// Sphere map projection fails if the tangent space direction is (0, 0, -1), so ignore the invalid sample we do in that case.
				occluderRayBits = SampleOccluderLookupTable(lookupCoords) & (hemisphereDirection.z > float(-0.99) ? uint(4294967296.0) : 0u);
			#else
			{
				// Calculate the angular size of the occluder. This wraps the occluder around the hemisphere,
				// matching the occluded area of the hemisphere with the area of the circle linearly, to improve the scalability of CORTAO.
				float occluderCosAngle = float(max(0.0, 1.0 - occluderRadius * occluderRadius * 0.5));
				
				//Manually check each ray against hte occluder's angular size.
				occluderRayBits = 0u;
				for (uint j = 0u; j < CORTAO_RAY_COUNT; j++) {
					float3 rayDirection = RayDirection(j);
					if (dot(rayDirection, hemisphereDirection) > occluderCosAngle) {
						occluderRayBits |= 1u << j; 
					}
				}
			}
			#endif
			
			rayBits |= occluderRayBits;
			
			#if CORTAO_DEBUG_HOOKS
				cortao_debugPassedOccluder(i, viewPosition + dPos, direction, occluderRadius, occluderRayBits);
			#endif
		} 
		else {
			#if CORTAO_DEBUG_HOOKS
				cortao_debugCulledOccluder(i, viewPosition + dPos);
			#endif
		}
	}

	return rayBits;
}



float ResolveOcclusion(uint rayBits) {
	// Calculate occlusion as 1.0 - occluded rays / total rays
	uint numBits = countbits(rayBits);
	return FMA(float(numBits), float(-1.0) / float(CORTAO_RAY_COUNT), float(1.0));
}


// edit so in case of 8 rays
float LoadBentNormalLookupTable(uint rayBits) {
	//float2 bentNormal = bentNormalLookupTable.Load(int(rayBits));
	float2 bentNormal = FetchSnorm8x2(BentNormalsLUT16Sampler, int(rayBits), 256);
	return float3(bentNormal, sqrt(float(1.0) - dot(bentNormal, bentNormal))); //reconstruct z
}



float3 ResolveBentNormal(uint rayBits) {
	#if CORTAO_BENT_NORMAL_LOOKUP_TABLE
		return LoadBentNormalLookupTable(rayBits);
		
	#else
		// Calculate the bent normal as the sum of all unoccluded rays.
		float3 bentNormal = float3(0, 0, 0);
		[unroll] 
		for (uint i = 0; i < CORTAO_RAY_COUNT; i++) {
			float3 rayDirection = RayDirection(i);
			
			bentNormal += rayDirection * ((rayBits & (1u << i)) == 0u ? float(1.0) : float(0.0));
		}
		return normalize(bentNormal); //Normalize the bent normal in the end.
	#endif
}



void WriteResult(int2 pixelCoords, float occlusion, float3 bentNormal, float3x3 tangentSpaceTransform, uint rayBits) {
	tex2Dstore(stOcclusionOutput, pixelCoords, occlusion);                            
}



#define WORKGROUP_SIZE 16
void CORTAOMainOcclusionPassCS(uint2 workgroupID : SV_GroupID, uint localIndex : SV_GroupIndex) {
	uint2 pixelCoords = workgroupID * uint2(WORKGROUP_SIZE, WORKGROUP_SIZE) + Deinterleave(localIndex);

	// -- check if our pixel is out-of-bounds and early out in that case --@/
	uint2 resolution = GetResolution(PACKED_RES);
	if (pixelCoords.x >= resolution.x || pixelCoords.y >= resolution.y) {
		return;
	}
	//----
	
	float2 texCoords  = (float2(pixelCoords) + 0.5) / float2(resolution);
	float linearDepth = UnpackDepth(SamplePackedData(texCoords, 0.0)); 

	if (linearDepth == 0.0) {  // This is a skybox pixel, ignore it
	    tex2Dstore(stOcclusionOutput, int2(pixelCoords), 1.0);
		return;
	}
	
	
	float3 normal = LoadNormal(int2(pixelCoords));

	float3 viewPosition = Unproject(unprojectParams, texCoords, linearDepth);

	uint2 random = Hash2(Seed(pixelCoords) + Unpack16(CORTAO_SEED));  // Setup a set of random variables used during the setup code
	
	// float  randomSampleRotation  = float(random.x) * (float(CORTAO_PI2) / float(0xFFFFFFFFu));
	// float  offsetDither          = float(random.y) * (1.0 / float(0xFFFFFFFFu));
	// float  randomTangentRotation = float(float(random.x ^ random.y ^ CORTAO_SEED) * (float(CORTAO_PI2) / float(0xFFFFFFFFu)));
	float  randomSampleRotation  = float(random.x) * (float(CORTAO_PI2) / float(4294967296.0));
	float  offsetDither          = float(random.y) * (1.0 / float(4294967296.0));
	float  randomTangentRotation = float(float(random.x ^ random.y ^ CORTAO_SEED) * (float(CORTAO_PI2) / float(4294967296.0)));
	
	// Fixed  - seems 0xFFFFFFFFu was causing a blowup?
	// float randomSampleRotation  = float(random.x >> 8u) * (float(CORTAO_PI2) / 16777215.0);
	// float offsetDither          = float(random.y >> 8u) * (1.0 / 16777215.0);
	// float randomTangentRotation = float((random.x ^ random.y ^ CORTAO_SEED) >> 8u) * (float(CORTAO_PI2) / 16777215.0);

	float2 sampleRotation        = float2(sin(randomSampleRotation), cos(randomSampleRotation));

	
	#if CORTAO_PERSPECTIVE_PROJECTION
		
		// To enforce a maximum screenspace radius, we precompute the maximum radius as a linear function of depth.
		float clampedRadius = min(_MaxRadius, linearDepth * maxApparentCircleRadiusCoefficient);
		
		// As we get closer to the sampling sphere, it starts to appear as a larger and larger surface due to the horizon.
		// This code calculates the required expanded circle radius to sample the entire sphere.
		float inverseCircleDistance = rsqrt(linearDepth * linearDepth - clampedRadius * clampedRadius);
		float apparentCircleRadius  = clampedRadius * inverseCircleDistance;
		float circleRadius          = apparentCircleRadius * linearDepth;

		float3 viewDirection = -normalize(viewPosition);

		// Precompute the constant portion of the mip bias. 
		// Due to our sample projection, the sample pattern becomes stretched closer to the edge of the screen. Increase the mip bias to compensate.
		float stretchMultiplier = rsqrt(viewDirection.z);
		float baseMipBias       = log2(apparentCircleRadius * stretchMultiplier) + mipBias;

		// Push the center pixel's position out slightly in the direction of the normal to avoid self-shadowing.
		float pixelSize = normalBias * linearDepth;
		viewPosition    = FMA(float3(normal), float3(pixelSize, pixelSize, pixelSize), viewPosition);
		
		// Build a 2D samnple rotation matrix.
		// Instead of scaling the circle tangents later, we bake the radius scaling in here, as it's cheaper to precompute.
		float2 scaledRotation = sampleRotation * circleRadius;

		float3x3 rotationScaleMatrix = float3x3(
			scaledRotation.x, -scaledRotation.y, 0.0,
			scaledRotation.y,  scaledRotation.x, 0.0,
			0.0,               0.0,              1.0
		);
		
		// Construct the 3D sampling circle's tangents.
		float3 right;
		float3 up;
		ConstructSamplingBasis(viewDirection, right, up);

		// Randomly flip the right vector.
		// This randomly switches between a clockwise and counter-clockwise sample pattern spiral, which cancels out some errors.
		if ((random.x & 1u) == 0u) 
			right = -right;
		
		
		//Construct a 3x3 matrix that takes 2D sample positions and transforms them onto the 3D circle.
		float3x3 circleMatrix = float3x3(
			right, 
			up, 
			viewPosition
		);
		
		// A simplified, truncated projection matrix.
		// Only supports FOV and off-center projection; nothing else:
		// The NDC --> texture space transformation is baked into these constants on the CPU side.
		float4 projParams = projectionParams;
		float3x3 projectionMatrix2 = float3x3(
			projParams.x, 0.0,          0.0,
			0.0,          projParams.y, 0.0,
			projParams.zw,             -1.0
		);

		// Multiply the 3 matrices together
		float3x3 offsetTransform = CORTAO_MUL(projectionMatrix2, CORTAO_MUL(circleMatrix, rotationScaleMatrix));
		
	#else

		//In ortho projections, many parameters end up as constants.
		float clampedRadius = _MaxRadius;
		float3 viewDirection = float3(0, 0, 1);
		float baseMipBias = mipBias;
	
		//Push the center pixel's position out slightly in the direction of the normal to avoid self-shadowing.
		float pixelSize = normalBias;
		viewPosition = FMA(float3(normal), float3(pixelSize, pixelSize, pixelSize), viewPosition);
		
		//Build the simplified orthographic sample transformation.
		//This is really just a 3x2 matrix, but use a 3x3 matrix to match the perspective codepath.
		//Assume that the compiler can optimize away the division by 1.0 in the sample loop.
		float3x3 rotationScaleMatrix = float3x3(
			sampleRotation.x, -sampleRotation.y, 0.0,
			sampleRotation.y,  sampleRotation.x, 0.0,
			0.0, 0.0, 1.0
		);
		
		float3x3 projectionMatrix = float3x3(
				clampedRadius * projectionParams.x, 0.0, 0.0,
				0.0, clampedRadius * projectionParams.y, 0.0,
				texCoords, 1.0
		);
		
		float3x3 offsetTransform = CORTAO_MUL(projectionMatrix, rotationScaleMatrix);
	#endif


	// Generate a tangent basis for the ray directions
	float3 t;
	float3 bt;
	ConstructTangentBasis(normal, t, bt);

#if 1
	// Randomly rotate the tangent and bitangent around the normal
	float s = sin(randomTangentRotation);
	float c = cos(randomTangentRotation);
	float3 tangent   = c * t  + s * bt;
	float3 bitangent = c * bt - s * t;
#else
	// It's cheaper to not do the rotation, but this is only acceptable with many rays and few samples, so disabled for now.
	float3 tangent = t;
	float3 bitangent = bt;
#endif

	float3x3 tangentSpaceTransform = float3x3(tangent, bitangent, normal);
	

	#if CORTAO_DEBUG_HOOKS
		cortao_debugCenterPixel(viewPosition, normal, clampedRadius);
	#endif
	
	
	uint rayBits = ComputeRayOcclusion(offsetDither, offsetTransform, tangentSpaceTransform, baseMipBias, viewPosition, normal, float3(viewDirection), clampedRadius);

	
	float occlusion   = ResolveOcclusion(rayBits);
	float3 bentNormal = CORTAO_MUL(tangentSpaceTransform, ResolveBentNormal(rayBits)); // Transform tangent space bent normal back to view space.
	
	WriteResult(int2(pixelCoords), occlusion, bentNormal, tangentSpaceTransform, rayBits);
}




/*
| =====================================================================
| =====================================================================
|
| CORTAO FILTER PASS 
|
| =====================================================================
| =====================================================================
*/

// Probably Have to move to a RGBA8 non packed
uint4 GatherPackedData(float2 texCoords, int2 offset) {
	return asuint(tex2DgatherR(NearestBorderSampler, texCoords, offset)); 
}


float4 GatherSSAO(float2 texCoords, int2 offset) {
	return tex2DgatherR(NearestBorderSSAOSampler, texCoords, offset);
}

//Output callback implementation
void WriteFilterOutput(int2 pixelCoords, float ssao) {
	tex2Dstore(stFilterPassOutput, pixelCoords, ssao);
}


// #if CORTAO_FILTER_BENT_NORMAL
// 	float4x4 GatherSSAO(float2 texCoords, int2 offset);
// 	void WriteFilterOutput(int2 pixelCoords, float4 ssao);
// #else
// 	float4 GatherSSAO(float2 texCoords, int2 offset);
// 	void WriteFilterOutput(int2 pixelCoords, float ssao);
// #endif


float4 CalculateWeight(float4 depthMul, float4 deltaX, float4 deltaY, int4 centerNormalX, int4 centerNormalY, float normalErrorMul, uint4 packedData, int2 offset) {
	float4 sampleDepth = float4(FMA(UnpackDepth4(packedData), depthMul, (-_FilterDepthSensitivity).xxxx));
	float4 error = abs(FMA(deltaX, float4(offset.xxxx), FMA(deltaY, float4(offset.yyyy), sampleDepth)));

	int4 normalX = UnpackNormalX(packedData) - centerNormalX;
	int4 normalY = UnpackNormalY(packedData) - centerNormalY;
	float4 normalError = float4(normalX*normalX + normalY*normalY); //can't use FMA here...
	error = FMA(normalError, normalErrorMul.xxxx, error);
	
	return exp2(-error);
}



#if CORTAO_FILTER_BENT_NORMAL
	float4x4 FilterAccumulate(float4x4 ssaoSum, float2 texCoords, int2 offset, float4 weight) {
		float4x4 data = GatherSSAO(texCoords, offset);
		[unroll] 
        for(uint i = 0u; i < 4u; i++) {
			ssaoSum[i] = FMA(data[i], weight[i].xxxx, ssaoSum[i]);
		}
		return ssaoSum;
	}
#else
	float4 FilterAccumulate(float4 ssaoSum, float2 texCoords, int2 offset, float4 weight) {
		return FMA(GatherSSAO(texCoords, offset), weight, ssaoSum);
	}
#endif


void CORTAOFilterPassCS(uint2 threadID : SV_DispatchThreadID) {
	uint2 threadCoords = threadID;

	uint2 resolution = GetResolution(PACKED_RES);
	
	uint2 pixelCoords = (threadCoords << uint2(1, 1)) | uint2(1, 1);
	
	//">" is correct here, as we write to pixelCoords.x-1 as well.
	if(pixelCoords.x > resolution.x || pixelCoords.y > resolution.y) {
		return;
	}
	
	float2 texCoords = float2(pixelCoords) / float2(resolution);
		
	uint4 centerPackedData = GatherPackedData(texCoords, int2(0, 0));

	if(centerPackedData.x == 0u && centerPackedData.y == 0u && centerPackedData.z == 0u && centerPackedData.w == 0u) {
		return;
	}

	float4 centerDepth = UnpackDepth4(centerPackedData);
	float4 inverseCenterDepth = 1.0 / centerDepth;
	
	float4 deltaXInit = float4((centerDepth.xxww - centerDepth.yyzz) * inverseCenterDepth);
	float4 deltaYInit = float4((centerDepth.wzzw - centerDepth.xyyx) * inverseCenterDepth);
	
	float4 depthMul = _FilterDepthSensitivity * inverseCenterDepth;
	float4 deltaX   = deltaXInit * float(_FilterDepthSensitivity);
	float4 deltaY   = deltaYInit * float(_FilterDepthSensitivity);
	
	int4 centerNormalX = UnpackNormalX(centerPackedData);
	int4 centerNormalY = UnpackNormalY(centerPackedData);
	
	uint  normalBits     = uint(CORTAO_PACKED_NORMAL_BITS/2);
	float normalErrorMul = float(_FilterNormalSensitivity * (1.0 / float(1u << normalBits)));
	
	
	#if CORTAO_FILTER_BENT_NORMAL
		float4x4 ssaoSum = float4x4(
			0, 0, 0, 0,
			0, 0, 0, 0,
			0, 0, 0, 0,
			0, 0, 0, 0
		);
	#else
		float4 ssaoSum = float4(0, 0, 0, 0);
	#endif
	
	
	ssaoSum = FilterAccumulate(ssaoSum, texCoords, int2(0, 0), float4(1, 1, 1, 1));
	float4 weightSum = float4(1, 1, 1, 1);
	
	
	#if CORTAO_LARGE_FILTER
		uint sampleCount = 6;
		int2 offsets[6];
		offsets[0] = int2(3, 0);
		offsets[1] = int2(6, 0);
		offsets[2] = int2(3, 3);
		offsets[3] = int2(0, 3);
		offsets[4] = int2(0, 6);
		offsets[5] = int2(3, -3);
		
	#else
		uint sampleCount = 2;
		int2 offsets[2];
		offsets[0] = int2(3, 0);
		offsets[1] = int2(0, 3);
	#endif
	
	 [unroll] 
     for(uint i = 0u; i < sampleCount; i++) {
	 	
		int2 offset = offsets[i];
		
		float4 weightA = CalculateWeight(depthMul, deltaX, deltaY, centerNormalX, centerNormalY, normalErrorMul, GatherPackedData(texCoords, -offset), -offset);
		float4 weightB = CalculateWeight(depthMul, deltaX, deltaY, centerNormalX, centerNormalY, normalErrorMul, GatherPackedData(texCoords, +offset), +offset);
		
		#if CORTAO_FILTER_SYMMETRY
			float4 minWeight = min(weightA, weightB);
			weightA = minWeight;
			weightB = minWeight;
			weightSum = FMA(minWeight, float(2.0).xxxx, weightSum);
		#else
			weightSum += weightA + weightB;
		#endif
		
		
		ssaoSum = FilterAccumulate(ssaoSum, texCoords, -offset, weightA);
		ssaoSum = FilterAccumulate(ssaoSum, texCoords, +offset, weightB);
	}
	
	float4 inverseWeight = float(1.0) / float4(weightSum);
	[unroll] 
    for(uint z = 0u; z < 4u; z++) {
		ssaoSum[z] *= inverseWeight[z];
	}
	
	uint4 coords = uint4(pixelCoords - 1u, pixelCoords);	
	uint2 outputCoordArray[4];
	outputCoordArray[0] = coords.xw;
	outputCoordArray[1] = coords.zw;
	outputCoordArray[2] = coords.zy;
	outputCoordArray[3] = coords.xy;

	[unroll] 
    for(uint zz = 0u; zz < 4u; zz++) {
		uint2 outputCoords = outputCoordArray[zz];
		
		if(centerPackedData[zz] != 0u && outputCoords.x < resolution.x && outputCoords.y < resolution.y) {
			WriteFilterOutput(int2(outputCoords), ssaoSum[zz]);
		}
	}
}




/*
| =======================================================================================
| =======================================================================================
|
| DENOISE PASS
|
| =======================================================================================
| =======================================================================================
*/

int2 ClampPx(int2 p)
{
    return clamp(p, int2(0, 0), int2(BUFFER_WIDTH - 1, BUFFER_HEIGHT - 1));
}

float2 ViewScale()
{
    float t = tan(radians(_FOV * 0.5));
    return float2(t * (float)BUFFER_WIDTH / (float)BUFFER_HEIGHT, t);
}

// View space: +x right, +y up, +z into the screen. z is the linear 0..1 depth;
// the absolute unit does not matter because every tolerance is relative to depth.
float3 ViewPos(int2 p, float z, float2 vs)
{
    p = ClampPx(p);
    float2 uv  = (float2(p) + 0.5) * BUFFER_PIXEL_SIZE;
    float2 ndc = float2(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0);
    return float3(ndc * vs * z, z);
}

float FetchDepth(int2 p)
{
    p = ClampPx(p);
    return ReShade::GetLinearizedDepth((float2(p) + 0.5) * BUFFER_PIXEL_SIZE);
}

float FetchAO(int2 p, bool second)
{
    p = ClampPx(p);
    return second ? tex2Dfetch(sAOTemp, p).x
                  : tex2Dfetch(FilterPassOutputSampler, p).AO_INPUT_CHANNEL;
}

float InterleavedGradientNoise(float2 p)
{
    return frac(52.9829189 * frac(dot(p, float2(0.06711056, 0.00583715))));
}

//------------------------------------------------------------------------------
// Pass 1: guide buffer (view-space normal.xyz + linear depth.w)
//------------------------------------------------------------------------------
float4 PS_Guide(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    int2   p  = int2(vpos.xy);
    float2 vs = ViewScale();

    float zc = FetchDepth(p);
    float zl = FetchDepth(p + int2(-1,  0));
    float zr = FetchDepth(p + int2( 1,  0));
    float zu = FetchDepth(p + int2( 0, -1));
    float zd = FetchDepth(p + int2( 0,  1));

    float3 pc = ViewPos(p, zc, vs);
    float3 pl = ViewPos(p + int2(-1,  0), zl, vs);
    float3 pr = ViewPos(p + int2( 1,  0), zr, vs);
    float3 pu = ViewPos(p + int2( 0, -1), zu, vs);
    float3 pd = ViewPos(p + int2( 0,  1), zd, vs);

    // Use the side with the smaller depth jump so normals stay clean at silhouettes.
    // Both vectors point right / down on screen, so cross(dx, dy) faces the camera.
    float3 dx = abs(zl - zc) < abs(zr - zc) ? (pc - pl) : (pr - pc);
    float3 dy = abs(zu - zc) < abs(zd - zc) ? (pc - pu) : (pd - pc);

    float3 n = cross(dx, dy);
    n *= rsqrt(max(dot(n, n), 1e-20));

    return float4(n, zc);
}

//------------------------------------------------------------------------------
// Bilateral filter (shared by both filter passes)
// returns float2(filtered AO, confidence)
//------------------------------------------------------------------------------
float2 Bilateral(int2 p, bool second)
{
    float4 gc  = tex2Dfetch(sAOGuide, p);
    float  aoC = FetchAO(p, second);
    float  zc  = gc.w;

    float baseRadius = second ? fRadius * fPass2Scale : fRadius;
    if (zc >= SKY_DEPTH || baseRadius < 0.5)
        return float2(aoC, 1.0);

    // ---- Local statistics: 3x3 tent-weighted mean and standard deviation ----
    float m = 0.0, m2 = 0.0;
    [unroll]
    for (int y = -1; y <= 1; y++)
    {
        [unroll]
        for (int x = -1; x <= 1; x++)
        {
            float v  = (x == 0 && y == 0) ? aoC : FetchAO(p + int2(x, y), second);
            float wt = (2 - abs(x)) * (2 - abs(y));
            m  += v * wt;
            m2 += v * v * wt;
        }
    }
    m  *= 0.0625;
    m2 *= 0.0625;
    float stddev = sqrt(max(m2 - m * m, 0.0));

    // Noisy areas get a wider kernel and a more forgiving range sigma.
    float radius  = baseRadius * (1.0 + fNoiseRadius * saturate(stddev * 4.0));
    bool  rangeOn = fRangeSigma > 0.0;
    float sigma   = max(fRangeSigma + fNoiseAdapt * stddev, 1e-4);

    float3 nc = gc.xyz;
    float2 vs = ViewScale();
    float3 pc = ViewPos(p, zc, vs);
    float  invTol   = 1.0 / max(fPlaneTol * zc, 1e-6);
    float  relaxInv = 1.0 / max(fRelaxTol * zc, 1e-6);

    // Decorrelate the two passes, optionally rotate per pixel.
    float rot = second ? 1.2345 : 0.0;
    if (bRotate)
        rot += InterleavedGradientNoise(float2(p) + (second ? 17.0 : 0.0)) * 6.28318530718;

    float sumS = aoC, wsumS = 1.0;   // strict:  plane + normal + range
    float sumR = aoC, wsumR = 1.0;   // relaxed: relative depth + range
    float wGeo = 0.0, wIdeal = 0.0;  // for the confidence estimate

    [unroll]
    for (int i = 0; i < AO_DENOISE_TAPS; i++)
    {
        float  r   = sqrt((i + 0.5) / AO_DENOISE_TAPS);   // 0..1, uniform over the disk
        float  a   = i * 2.39996323 + rot;                // golden angle
        float2 off = float2(cos(a), sin(a)) * (r * radius);

        int2   q   = ClampPx(p + int2(round(off)));
        float4 gq  = tex2Dfetch(sAOGuide, q);
        float  aoQ = FetchAO(q, second);

        float wSp = exp(-fFalloff * r * r);

        float wRange = 1.0;
        if (rangeOn)
        {
            float dr = (aoQ - m) / sigma;
            wRange = exp(-dr * dr);
        }

        // Strict: plane distance from the center's tangent plane + orientation
        float3 pq  = ViewPos(q, gq.w, vs);
        float  d   = dot(nc, pq - pc) * invTol;
        float  geo = exp(-d * d) * pow(saturate(dot(nc, gq.xyz)), fNormalPower);
        float  wS  = wSp * wRange * geo;

        // Relaxed: only a relative depth check
        float  dz  = (gq.w - zc) * relaxInv;
        float  wR  = wSp * wRange * exp(-dz * dz);

        sumS += aoQ * wS;  wsumS += wS;
        sumR += aoQ * wR;  wsumR += wR;

        wGeo   += wSp * geo;
        wIdeal += wSp;
    }

    float strictAO  = sumS / wsumS;
    float relaxedAO = sumR / wsumR;

    // Confidence: fraction of the kernel the strict geometric tests accepted.
    float conf  = wGeo / max(wIdeal, 1e-5);
    float trust = fFallback > 0.0 ? smoothstep(0.0, fFallback, conf) : 1.0;

    return float2(lerp(relaxedAO, strictAO, trust), conf);
}

float4 PS_Filter1(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float2 res = Bilateral(int2(vpos.xy), false);
    return float4(res.x, res.y, 0.0, 1.0);
}

float4 PS_Filter2(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float ao = Bilateral(int2(vpos.xy), true).x;
    return float4(ao, ao, ao, 1.0);
}

//------------------------------------------------------------------------------
// Debug view (leaves the image untouched when set to Off)
//------------------------------------------------------------------------------
float4 PS_Debug(float4 vpos : SV_Position, float2 uv : TEXCOORD) : SV_Target
{
    float3 col = tex2D(ReShade::BackBuffer, uv).rgb;
    int2   p   = int2(vpos.xy);

    float raw = tex2Dfetch(FilterPassOutputSampler, p).AO_INPUT_CHANNEL;
    float den = tex2Dfetch(sAODenoised, p).x;

    if (iDebugView == 1)
        col = float3(den, den, den);
    else if (iDebugView == 2)
        col = float3(raw, raw, raw);
    else if (iDebugView == 3)
    {
        float v = uv.x < 0.5 ? raw : den;
        col = float3(v, v, v);
        if (abs(uv.x - 0.5) < BUFFER_PIXEL_SIZE.x)
            col = float3(1.0, 0.2, 0.2);
    }
    else if (iDebugView == 4)
    {
        float3 n = tex2Dfetch(sAOGuide, p).xyz;
        col = float3(n.x, n.y, -n.z) * 0.5 + 0.5;
    }
    else if (iDebugView == 5)
    {
        float c = saturate(tex2Dfetch(sAOTemp, p).y);
        col = lerp(float3(0.9, 0.1, 0.1), float3(0.1, 0.8, 0.2), c);
    }
	else if (iDebugView == 0)
    {
        col *= den;
    }

    return float4(col, 1.0);
}


/*
| =======================================================================================
| =======================================================================================
|
| FINAL PASS
|
|	Adds occlusion values to screen
|
| =======================================================================================
| =======================================================================================
*/
float4 CORTAOFinalPass(float4 position : SV_POSITION, float2 texcoord : TEXCOORD) : SV_TARGET {
    float3 colour = tex2D(ReShade::BackBuffer, texcoord).rgb;
	float  occ    = tex2D(AOCleanSampler, texcoord).r;

    return saturate(float4(colour * occ, 1.0));
}



/*
| ==========================================================================
| ==========================================================================
|
|  RESHADE TECHNIQUES
|
| ==========================================================================
| ==========================================================================
*/
technique AriaFXCORTAO < ui_label = "AriaFX: CORTAO"; ui_tooltip = "AO"; > {
	pass { // Normal Buffer
		VertexShader = PostProcessVS;
    	PixelShader  = NormalBuffer;
		RenderTarget = NormalTex;
    }

    pass { // Prepass
		ComputeShader = CORTAOPrepassCS<8, 8>;
        DispatchSizeX = CEIL_DIV(BUFFER_WIDTH, 8); 
        DispatchSizeY = CEIL_DIV(BUFFER_HEIGHT, 8);
		GenerateMipMaps = false;
    }

	pass { // Main Occlusion Pass
		ComputeShader = CORTAOMainOcclusionPassCS<WORKGROUP_SIZE, WORKGROUP_SIZE>;
        DispatchSizeX = CEIL_DIV(BUFFER_WIDTH, WORKGROUP_SIZE); 
        DispatchSizeY = CEIL_DIV(BUFFER_HEIGHT, WORKGROUP_SIZE);
    }

	pass { // Filter Pass
		ComputeShader = CORTAOFilterPassCS<8, 8>;
        DispatchSizeX = CEIL_DIV(BUFFER_WIDTH, 8); 
        DispatchSizeY = CEIL_DIV(BUFFER_HEIGHT, 8);
    }

    pass Guide {
        VertexShader = PostProcessVS;
        PixelShader  = PS_Guide;
        RenderTarget = texAOGuide;
    }
    pass Filter1 {
        VertexShader = PostProcessVS;
        PixelShader  = PS_Filter1;
        RenderTarget = texAOTemp;
    }
    pass Filter2 {
        VertexShader = PostProcessVS;
        PixelShader  = PS_Filter2;
        RenderTarget = texAODenoised;
    }
    pass Debug {
        VertexShader = PostProcessVS;
        PixelShader  = PS_Debug;
    }

	// pass { // Final Pass - Add AO
    //     VertexShader = PostProcessVS;
    //     PixelShader  = CORTAOFinalPass;
    // }
}