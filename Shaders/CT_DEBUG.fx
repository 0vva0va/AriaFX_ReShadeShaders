// CORTAO Reference Implementation v1.0.3  --  DEBUG / INSTRUMENTED BUILD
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

// ============================================================================
//  DEBUG BUILD NOTES
//  ---------------------------------------------------------------------------
//  * All debug uniforms default to the ORIGINAL behaviour. With _DebugView = 0
//    and all bypasses off, this file produces exactly the same result as the
//    non-instrumented version.
//  * Extra VRAM: 3 x RGBA32F full-res + 1 x R32F (8 mips) ~= 110 MB @ 1080p.
//  * Use the technique "AriaFX: CORTAO (Debug)" - it adds a clear pass so that
//    "never written" pixels are GREY, not undefined garbage.
// ============================================================================

#include "AriaFX/AriaFX_Common.fxh"

/*
*
*  ORIGINAL PARAMETERS (unchanged)
*
*/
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

uniform float _MaxRadius < __UNIFORM_SLIDER_FLOAT1
	ui_min = 0.0; ui_max = 2.0;
	ui_label    = "Max Radius";
	ui_tooltip  = "The maximum world space radius of the SSAO.";
	ui_category = "CORTAO Main Pass";
> = 0.5;

uniform bool _IsPerspective <
	ui_label    = "Is Perspective?";
	ui_tooltip  = "Using a Perspective Projection?";
	ui_category = "Misc";
	ui_category_closed = true;
> = true;

uint _MipCount = 8;

uniform float _MipBias < __UNIFORM_SLIDER_FLOAT1
	ui_min = -5.0; ui_max = 0.0;
	ui_label    = "Mip Bias";
	ui_tooltip  = "A mip level bias used to tweak the performance/quality of the sampling of the packed data buffer.";
	ui_category = "CORTAO Main Pass";
> = -4.0;

uniform float _BackfaceThreshold < __UNIFORM_SLIDER_FLOAT1
	ui_min = 0.0; ui_max = 1.0;
	ui_label    = "Backface Threshold";
	ui_tooltip  = "Front/back facing classification heuristic. Default 0.5.";
	ui_category = "CORTAO Main Pass";
> = 0.5;

uniform float _BackfaceBoost < __UNIFORM_SLIDER_FLOAT1
	ui_min = 0.0; ui_max = 1.0;
	ui_label    = "Backface Boost";
	ui_tooltip  = "Extra slope compensation for backfaces.";
	ui_category = "CORTAO Main Pass";
> = 0.0;

uniform float _MaxSlopeCompensation < __UNIFORM_SLIDER_FLOAT1
	ui_min = 1.0; ui_max = 4.0;
	ui_label    = "Max Slope Compensation";
	ui_tooltip  = "Compensates for grazing view angles.";
	ui_category = "CORTAO Main Pass";
> = 4.0;

uniform float _MaxScreenSpaceRadiusHeightRatio < __UNIFORM_SLIDER_FLOAT1
	ui_min = 0.1; ui_max = 0.25;
	ui_label    = "Max Screen Space Radius Height Ratio";
	ui_tooltip  = "Max screen space sampling radius as a fraction of screen height.";
	ui_category = "CORTAO Main Pass";
> = 0.2;

/*
*
*  =====================  DEBUG UNIFORMS  ====================================
*
*/
uniform int _DebugView <
	ui_type = "combo";
	ui_label = "View Mode";
	ui_tooltip = "What the final pass outputs. 'Off' = original AO application.";
	ui_category = "DEBUG - Output";
	ui_items =
		"Off (Apply AO)\0"                  // 0
		"AO Raw\0"                          // 1
		"AO Strength (1-AO)\0"              // 2
		"AO Corrected (reference)\0"        // 3
		"Signals RGB (raw)\0"               // 4
		"Ch0 Gray (ranged)\0"               // 5
		"Ch1 Gray (ranged)\0"               // 6
		"Ch2 Gray (ranged)\0"               // 7
		"Ch3 Gray (ranged)\0"               // 8
		"Ch0 Heat\0"                        // 9
		"Ch1 Heat\0"                        // 10
		"Ch2 Heat\0"                        // 11
		"Ch3 Heat\0"                        // 12
		"Stage Map\0"                       // 13
		"Cull Map R=radius G=normal B=both\0"// 14
		"Both Pass Heat\0"                  // 15
		"RayBits Heat\0"                    // 16
		"NaN / Inf Map\0"                   // 17
		"Sky Mask\0"                        // 18
		"Center Depth (packed mip0)\0"      // 19
		"Center Normal (packed mip0)\0"     // 20
		"Mip Viewer Depth\0"                // 21
		"Mip Viewer Normal\0"               // 22
		"Mip Validity Heat\0"               // 23
		"Normal Buffer Raw\0"               // 24
		"Normal Length Error\0"             // 25
		"Raw Depth Buffer\0"                // 26
		"Linearized Depth Buffer\0"         // 27
		"Depth Formula Compare\0"           // 28
		"RoundTrip Test\0"                  // 29
		"Probe Overlay (sample disk)\0"     // 30
		"HUD Only\0"                        // 31
		"HUD + Scene\0"                     // 32
		"HUD + AO\0"                        // 33
		"Split AO | Ch0 Heat\0";            // 34
> = 0;

uniform bool _DebugInstrumentation <
	ui_label = "Enable Instrumentation";
	ui_tooltip = "Writes the debug textures from the main pass. Turn off for a pure perf comparison.";
	ui_category = "DEBUG - Output";
> = true;

uniform int _DebugCh0 <
	ui_type = "combo"; ui_label = "Channel 0 (R)"; ui_category = "DEBUG - Signals";
	ui_items =
		"Zero\0One\0Center Depth\0Center Depth / Far\0Raw Depth\0Linearized Depth\0"
		"Prepass Depth (as written)\0Depth From Raw (ref)\0Linearized * Far (ref)\0"
		"Normal X\0Normal Y\0Normal Z\0Normal Length\0ViewPos X\0ViewPos Y\0ViewPos Z\0ViewDir Z\0"
		"Clamped Radius\0Circle Radius\0Apparent Circle Radius\0Base Mip Bias\0"
		"Sample U\0Sample V\0Sample Mip\0Sample Depth\0Sample dPos X\0Sample dPos Y\0Sample dPos Z\0"
		"Sample LengthSq\0Max Radius Sq\0LengthSq / MaxRadiusSq\0dot(dPos, Normal)\0"
		"Sample Normal X\0Sample Normal Y\0Sample Normal Z\0Sample Weight\0Slope Compensation\0"
		"Occluder Radius\0dot(sNormal, ViewDir)\0dot(sNormal, Dir)\0Hemi Dir X\0Hemi Dir Y\0Hemi Dir Z\0"
		"Occluder Cos Angle\0Sample RayBits Count\0Total RayBits Count\0Radius Pass Count\0"
		"Normal Pass Count\0Both Pass Count\0Sky Sample Count\0Offscreen Sample Count\0"
		"Backface Count\0Frontface Count\0NaN Count\0Stage\0Center Raw Sample Float\0Sample Raw Sample Float\0"
		"Center Packed Normal Bits\0Sample Packed Normal Bits\0Mip Valid Mask\0RoundTrip Match\0"
		"RoundTrip Src X\0RoundTrip Src Y\0RoundTrip Mip\0RoundTrip Raw Float\0Resolution X\0Resolution Y\0"
		"TexCoord U\0TexCoord V\0AO Written\0AO Corrected (ref)\0Sample Index\0Center Is Sky\0"
		"Sample Offscreen\0Sample Pass Radius\0Sample Pass Normal\0Sample Passed Both\0Sample ProjZ\0"
		"Normal Bias Offset\0Sample UV Dist (px)\0Center Packed Exponent\0Sample Packed Exponent\0"
		"Sample Packed Is NaN\0Center Packed Is NaN\0depthScale\0depthOffset\0invX\0invY\0projX\0projY\0";
> = 2;

uniform int _DebugCh1 <
	ui_type = "combo"; ui_label = "Channel 1 (G)"; ui_category = "DEBUG - Signals";
	ui_items =
		"Zero\0One\0Center Depth\0Center Depth / Far\0Raw Depth\0Linearized Depth\0"
		"Prepass Depth (as written)\0Depth From Raw (ref)\0Linearized * Far (ref)\0"
		"Normal X\0Normal Y\0Normal Z\0Normal Length\0ViewPos X\0ViewPos Y\0ViewPos Z\0ViewDir Z\0"
		"Clamped Radius\0Circle Radius\0Apparent Circle Radius\0Base Mip Bias\0"
		"Sample U\0Sample V\0Sample Mip\0Sample Depth\0Sample dPos X\0Sample dPos Y\0Sample dPos Z\0"
		"Sample LengthSq\0Max Radius Sq\0LengthSq / MaxRadiusSq\0dot(dPos, Normal)\0"
		"Sample Normal X\0Sample Normal Y\0Sample Normal Z\0Sample Weight\0Slope Compensation\0"
		"Occluder Radius\0dot(sNormal, ViewDir)\0dot(sNormal, Dir)\0Hemi Dir X\0Hemi Dir Y\0Hemi Dir Z\0"
		"Occluder Cos Angle\0Sample RayBits Count\0Total RayBits Count\0Radius Pass Count\0"
		"Normal Pass Count\0Both Pass Count\0Sky Sample Count\0Offscreen Sample Count\0"
		"Backface Count\0Frontface Count\0NaN Count\0Stage\0Center Raw Sample Float\0Sample Raw Sample Float\0"
		"Center Packed Normal Bits\0Sample Packed Normal Bits\0Mip Valid Mask\0RoundTrip Match\0"
		"RoundTrip Src X\0RoundTrip Src Y\0RoundTrip Mip\0RoundTrip Raw Float\0Resolution X\0Resolution Y\0"
		"TexCoord U\0TexCoord V\0AO Written\0AO Corrected (ref)\0Sample Index\0Center Is Sky\0"
		"Sample Offscreen\0Sample Pass Radius\0Sample Pass Normal\0Sample Passed Both\0Sample ProjZ\0"
		"Normal Bias Offset\0Sample UV Dist (px)\0Center Packed Exponent\0Sample Packed Exponent\0"
		"Sample Packed Is NaN\0Center Packed Is NaN\0depthScale\0depthOffset\0invX\0invY\0projX\0projY\0";
> = 24;

uniform int _DebugCh2 <
	ui_type = "combo"; ui_label = "Channel 2 (B)"; ui_category = "DEBUG - Signals";
	ui_items =
		"Zero\0One\0Center Depth\0Center Depth / Far\0Raw Depth\0Linearized Depth\0"
		"Prepass Depth (as written)\0Depth From Raw (ref)\0Linearized * Far (ref)\0"
		"Normal X\0Normal Y\0Normal Z\0Normal Length\0ViewPos X\0ViewPos Y\0ViewPos Z\0ViewDir Z\0"
		"Clamped Radius\0Circle Radius\0Apparent Circle Radius\0Base Mip Bias\0"
		"Sample U\0Sample V\0Sample Mip\0Sample Depth\0Sample dPos X\0Sample dPos Y\0Sample dPos Z\0"
		"Sample LengthSq\0Max Radius Sq\0LengthSq / MaxRadiusSq\0dot(dPos, Normal)\0"
		"Sample Normal X\0Sample Normal Y\0Sample Normal Z\0Sample Weight\0Slope Compensation\0"
		"Occluder Radius\0dot(sNormal, ViewDir)\0dot(sNormal, Dir)\0Hemi Dir X\0Hemi Dir Y\0Hemi Dir Z\0"
		"Occluder Cos Angle\0Sample RayBits Count\0Total RayBits Count\0Radius Pass Count\0"
		"Normal Pass Count\0Both Pass Count\0Sky Sample Count\0Offscreen Sample Count\0"
		"Backface Count\0Frontface Count\0NaN Count\0Stage\0Center Raw Sample Float\0Sample Raw Sample Float\0"
		"Center Packed Normal Bits\0Sample Packed Normal Bits\0Mip Valid Mask\0RoundTrip Match\0"
		"RoundTrip Src X\0RoundTrip Src Y\0RoundTrip Mip\0RoundTrip Raw Float\0Resolution X\0Resolution Y\0"
		"TexCoord U\0TexCoord V\0AO Written\0AO Corrected (ref)\0Sample Index\0Center Is Sky\0"
		"Sample Offscreen\0Sample Pass Radius\0Sample Pass Normal\0Sample Passed Both\0Sample ProjZ\0"
		"Normal Bias Offset\0Sample UV Dist (px)\0Center Packed Exponent\0Sample Packed Exponent\0"
		"Sample Packed Is NaN\0Center Packed Is NaN\0depthScale\0depthOffset\0invX\0invY\0projX\0projY\0";
> = 30;

uniform int _DebugCh3 <
	ui_type = "combo"; ui_label = "Channel 3 (A)"; ui_category = "DEBUG - Signals";
	ui_items =
		"Zero\0One\0Center Depth\0Center Depth / Far\0Raw Depth\0Linearized Depth\0"
		"Prepass Depth (as written)\0Depth From Raw (ref)\0Linearized * Far (ref)\0"
		"Normal X\0Normal Y\0Normal Z\0Normal Length\0ViewPos X\0ViewPos Y\0ViewPos Z\0ViewDir Z\0"
		"Clamped Radius\0Circle Radius\0Apparent Circle Radius\0Base Mip Bias\0"
		"Sample U\0Sample V\0Sample Mip\0Sample Depth\0Sample dPos X\0Sample dPos Y\0Sample dPos Z\0"
		"Sample LengthSq\0Max Radius Sq\0LengthSq / MaxRadiusSq\0dot(dPos, Normal)\0"
		"Sample Normal X\0Sample Normal Y\0Sample Normal Z\0Sample Weight\0Slope Compensation\0"
		"Occluder Radius\0dot(sNormal, ViewDir)\0dot(sNormal, Dir)\0Hemi Dir X\0Hemi Dir Y\0Hemi Dir Z\0"
		"Occluder Cos Angle\0Sample RayBits Count\0Total RayBits Count\0Radius Pass Count\0"
		"Normal Pass Count\0Both Pass Count\0Sky Sample Count\0Offscreen Sample Count\0"
		"Backface Count\0Frontface Count\0NaN Count\0Stage\0Center Raw Sample Float\0Sample Raw Sample Float\0"
		"Center Packed Normal Bits\0Sample Packed Normal Bits\0Mip Valid Mask\0RoundTrip Match\0"
		"RoundTrip Src X\0RoundTrip Src Y\0RoundTrip Mip\0RoundTrip Raw Float\0Resolution X\0Resolution Y\0"
		"TexCoord U\0TexCoord V\0AO Written\0AO Corrected (ref)\0Sample Index\0Center Is Sky\0"
		"Sample Offscreen\0Sample Pass Radius\0Sample Pass Normal\0Sample Passed Both\0Sample ProjZ\0"
		"Normal Bias Offset\0Sample UV Dist (px)\0Center Packed Exponent\0Sample Packed Exponent\0"
		"Sample Packed Is NaN\0Center Packed Is NaN\0depthScale\0depthOffset\0invX\0invY\0projX\0projY\0";
> = 31;

uniform int _DebugSampleIndex < __UNIFORM_SLIDER_INT1
	ui_min = 0; ui_max = 15; ui_label = "Inspect Sample Index";
	ui_tooltip = "Which of the 16 samples in ComputeRayOcclusion the 'Sample *' signals refer to.";
	ui_category = "DEBUG - Signals";
> = 0;

uniform bool _DebugSigned <
	ui_label = "Signed Ranging (-1..1 -> 0..1)"; ui_category = "DEBUG - Ranging";
> = false;
uniform float _DebugRangeMin < __UNIFORM_DRAG_FLOAT1
	ui_min = -100000.0; ui_max = 100000.0; ui_step = 0.01;
	ui_label = "Range Min"; ui_category = "DEBUG - Ranging";
> = 0.0;
uniform float _DebugRangeMax < __UNIFORM_DRAG_FLOAT1
	ui_min = -100000.0; ui_max = 100000.0; ui_step = 0.01;
	ui_label = "Range Max"; ui_category = "DEBUG - Ranging";
> = 1.0;

uniform float _DebugProbeU < __UNIFORM_SLIDER_FLOAT1
	ui_min = 0.0; ui_max = 1.0; ui_label = "Probe Pixel U"; ui_category = "DEBUG - Probe";
> = 0.5;
uniform float _DebugProbeV < __UNIFORM_SLIDER_FLOAT1
	ui_min = 0.0; ui_max = 1.0; ui_label = "Probe Pixel V"; ui_category = "DEBUG - Probe";
> = 0.5;
uniform int _DebugHudScale < __UNIFORM_SLIDER_INT1
	ui_min = 1; ui_max = 5; ui_label = "HUD Scale"; ui_category = "DEBUG - Probe";
> = 2;
uniform int _DebugShowMip < __UNIFORM_SLIDER_INT1
	ui_min = 0; ui_max = 7; ui_label = "Mip Viewer Level"; ui_category = "DEBUG - Probe";
> = 0;
uniform int _DebugRoundTripMip < __UNIFORM_SLIDER_INT1
	ui_min = 0; ui_max = 7; ui_label = "RoundTrip Mip"; ui_category = "DEBUG - Probe";
> = 0;

// ---------------- DEBUG BYPASSES (all default = original behaviour) ----------
uniform int _DebugSampleSource <
	ui_type = "combo"; ui_label = "BYPASS: Sample Source";
	ui_tooltip = "0 = original packed sampler. Others replace the packed-data fetch to isolate the failing stage.";
	ui_category = "DEBUG - Bypasses";
	ui_items = "Packed sampler (ORIGINAL)\0tex2Dfetch mip0\0Rebuild from RAW depth\0Rebuild from Linearized*Far\0Packed sampler forced mip0\0";
> = 0;

uniform int _DebugDepthSource <
	ui_type = "combo"; ui_label = "BYPASS: Prepass Depth Input";
	ui_tooltip = "0 = ORIGINAL (feeds GetLinearizedDepth into the raw-depth FMA). 1 = raw depth. 2 = linearized*FarPlane.";
	ui_category = "DEBUG - Bypasses";
	ui_items = "Linearized (ORIGINAL)\0Raw depth\0Linearized * FarPlane\0";
> = 0;

uniform int _DebugResolutionSource <
	ui_type = "combo"; ui_label = "BYPASS: Resolution Source";
	ui_tooltip = "Tests whether GetResolution(packedResolution) unpacks width/height in the expected order.";
	ui_category = "DEBUG - Bypasses";
	ui_items = "GetResolution (ORIGINAL)\0BUFFER_WIDTH/HEIGHT\0Swapped (test)\0";
> = 0;

uniform bool _DebugForceMip <
	ui_label = "BYPASS: Force Sample Mip"; ui_category = "DEBUG - Bypasses";
> = false;
uniform float _DebugMipLevel < __UNIFORM_SLIDER_FLOAT1
	ui_min = 0.0; ui_max = 7.0; ui_step = 1.0;
	ui_label = "Forced Mip Level"; ui_category = "DEBUG - Bypasses";
> = 0.0;

uniform bool _DebugIgnoreRadiusTest <
	ui_label = "BYPASS: Ignore Radius Test"; ui_category = "DEBUG - Bypasses";
> = false;
uniform bool _DebugIgnoreNormalTest <
	ui_label = "BYPASS: Ignore Hemisphere Test"; ui_category = "DEBUG - Bypasses";
> = false;
uniform bool _DebugForceOccluderBits <
	ui_label = "BYPASS: Force Occluder Bits (passing samples)"; ui_category = "DEBUG - Bypasses";
> = false;
uniform bool _DebugForceAllRayBits <
	ui_label = "BYPASS: Force ALL RayBits (tests write path)"; ui_category = "DEBUG - Bypasses";
> = false;
uniform bool _DebugFreezeDither <
	ui_label = "BYPASS: Freeze Dither / Rotation"; ui_category = "DEBUG - Bypasses";
> = false;
uniform bool _DebugDisableNormalBias <
	ui_label = "BYPASS: Disable Normal Bias Offset"; ui_category = "DEBUG - Bypasses";
> = false;

/*
*
*  ORIGINAL DEFINES (unchanged)
*
*/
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

#include "AriaFX/AriaFX_CORTAO_Common.fxh"

uint packedResolution = uint(BUFFER_WIDTH) | (uint(BUFFER_HEIGHT) << 16u);

/*
*
*  ORIGINAL RESOURCES
*
*/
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

texture BentNormalsLUT8  < source = "BentNormalsLUT8.png"; >  { Width = 256; Height = 1;   Format = RG8; };
texture BentNormalsLUT16 < source = "BentNormalsLUT16.png"; > { Width = 256; Height = 256; Format = RG8; };
sampler BentNormalsLUT8Sampler  { Texture = BentNormalsLUT8;  MagFilter = POINT; MinFilter = POINT; MipFilter = POINT; AddressU = CLAMP; AddressV = CLAMP; };
sampler BentNormalsLUT16Sampler { Texture = BentNormalsLUT16; MagFilter = POINT; MinFilter = POINT; MipFilter = POINT; AddressU = CLAMP; AddressV = CLAMP; };

texture OcclusionLUT8  < source = "Occ8.png"; >  { Width = 24; Height = 24; Format = R8; };
texture OcclusionLUT16 < source = "Occ16.png"; > { Width = 24; Height = 24; Format = R8; };
sampler OcclusionLUT8Sampler  { Texture = OcclusionLUT8;  MagFilter = POINT; MinFilter = POINT; MipFilter = POINT; AddressU = CLAMP; AddressV = CLAMP; };
sampler OcclusionLUT16Sampler { Texture = OcclusionLUT16; MagFilter = POINT; MinFilter = POINT; MipFilter = POINT; AddressU = CLAMP; AddressV = CLAMP; };

/*
*
*  DEBUG RESOURCES
*
*/
// 4 user-selected analog signals
texture DebugSignalTex { Width = BUFFER_WIDTH; Height = BUFFER_HEIGHT; Format = RGBA32F; };
storage stDebugSignal  { Texture = DebugSignalTex; };
sampler DebugSignalSampler { Texture = DebugSignalTex; MagFilter = POINT; MinFilter = POINT; MipFilter = POINT; AddressU = CLAMP; AddressV = CLAMP; };

// x = stage, y = radiusPassCount, z = normalPassCount, w = branch(both)PassCount
texture DebugStateTex  { Width = BUFFER_WIDTH; Height = BUFFER_HEIGHT; Format = RGBA32F; };
storage stDebugState   { Texture = DebugStateTex; };
sampler DebugStateSampler { Texture = DebugStateTex; MagFilter = POINT; MinFilter = POINT; MipFilter = POINT; AddressU = CLAMP; AddressV = CLAMP; };

// x = center packed bits, y = sample packed bits, z = roundtrip bits, w = rayBits | (mipMask<<16)
texture DebugBitsTex   { Width = BUFFER_WIDTH; Height = BUFFER_HEIGHT; Format = RGBA32F; };
storage stDebugBits    { Texture = DebugBitsTex; };
sampler DebugBitsSampler { Texture = DebugBitsTex; MagFilter = POINT; MinFilter = POINT; MipFilter = POINT; AddressU = CLAMP; AddressV = CLAMP; };

// Storage / mip / bit-fidelity round trip target (mirrors the packed buffer exactly)
texture RoundTripTex   { Width = BUFFER_WIDTH; Height = BUFFER_HEIGHT; Format = R32F; MipLevels = 8; };
storage stRoundTrip0   { Texture = RoundTripTex; MipLevel = 0; };
storage stRoundTrip1   { Texture = RoundTripTex; MipLevel = 1; };
storage stRoundTrip2   { Texture = RoundTripTex; MipLevel = 2; };
storage stRoundTrip3   { Texture = RoundTripTex; MipLevel = 3; };
storage stRoundTrip4   { Texture = RoundTripTex; MipLevel = 4; };
storage stRoundTrip5   { Texture = RoundTripTex; MipLevel = 5; };
storage stRoundTrip6   { Texture = RoundTripTex; MipLevel = 6; };
storage stRoundTrip7   { Texture = RoundTripTex; MipLevel = 7; };
sampler RoundTripSampler { Texture = RoundTripTex; MagFilter = POINT; MinFilter = POINT; MipFilter = POINT; AddressU = BORDER; AddressV = BORDER; };

/*
*
*  COMMON PASS FUNCTIONS (original)
*
*/
// Must be -1 to 1 and in view space
float3 LoadNormal(int2 pixelCoords) {
	float3 normal = tex2Dfetch(NormalTexSampler, pixelCoords).rgb;
	return normal * 2.0 - 1.0;                                        // [0, 1] to [-1, 1]
}

float LoadDepth(int2 pixelCoords) {
	float2 uv = (pixelCoords + 0.5) * BUFFER_PIXEL_SIZE;
	float linearDepth = ReShade::GetLinearizedDepth(uv);
	return linearDepth;
}
// Compute-safe raw depth read (explicit LOD, no implicit gradients).
float DbgRawDepth(float2 uv) {
	return tex2Dlod(ReShade::DepthBuffer, float4(uv, 0.0, 0.0)).x;
}
float LoadDepthRaw(int2 pixelCoords) {
	float2 uv = (pixelCoords + 0.5) * BUFFER_PIXEL_SIZE;
	float depth = DbgRawDepth(uv);        // was: tex2D(ReShade::DepthBuffer, uv).x
	return depth;
}

void WritePackedData(int2 pixelCoords, int mipLevel, uint data) {
	float val = asfloat(data);
	if      (mipLevel == 0) tex2Dstore(stPackedDataBufferMipmaps0, pixelCoords, val);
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
	float2 direction = FMA(texCoords, unprojectParameters.xy, unprojectParameters.zw);
#if CORTAO_PERSPECTIVE_PROJECTION
	return FMA(float3(direction, -1.0), float3(linearDepth, linearDepth, linearDepth), offset);
#else
	return float3(direction, -linearDepth) + offset;
#endif
}

float3 Unproject(float4 unprojectParameters, float2 texCoords, float linearDepth) {
	return UnprojectWithOffset(unprojectParameters, texCoords, linearDepth, float3(0, 0, 0));
}

void ConstructSamplingBasis(float3 normal, out float3 tangent, out float3 bitangent) {
	float a   = float(1.0) / (float(1.0) + normal.z);
	float b   = normal.x * normal.y * a;
	tangent   = float3(FMA(normal.x * normal.x,  a, float(-1.0)), b, normal.x);
	bitangent = float3(b, FMA(normal.y * normal.y, a, float(-1.0)), normal.y);
}

void ConstructTangentBasis(float3 normal, out float3 tangent, out float3 bitangent) {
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

/*
*
*  DEBUG HELPERS - resolution / sampling bypasses
*
*/
uint2 DebugGetResolution() {
	uint2 r = GetResolution(packedResolution);
	if (_DebugResolutionSource == 1) r = uint2(BUFFER_WIDTH, BUFFER_HEIGHT);
	else if (_DebugResolutionSource == 2) r = r.yx;
	return r;
}

bool DbgBad(float x)  { return isnan(x) || isinf(x); }
uint DbgBad3(float3 v){ return (DbgBad(v.x) ? 1u : 0u) + (DbgBad(v.y) ? 1u : 0u) + (DbgBad(v.z) ? 1u : 0u); }

// Rebuilds a packed value directly from the depth buffer, bypassing the prepass entirely.
uint DebugRebuildPacked(int2 px, uint mode) {
	uint2 res = DebugGetResolution();
	if (px.x < 0 || px.y < 0 || px.x >= int(res.x) || px.y >= int(res.y)) return 0u;
	float2 uv = (float2(px) + 0.5) * BUFFER_PIXEL_SIZE;
	float ld;
	if (mode == 2u) {
		float raw = DbgRawDepth(uv);          // was: tex2D(ReShade::DepthBuffer, uv).x
		ld = 1.0 / FMA(raw, depthScale, depthOffset);
	} else {
		float lin = ReShade::GetLinearizedDepth(uv);
		if (lin >= 1.0) return 0u;
		ld = lin * _FarPlane;
	}
	uint mask = (1u << CORTAO_PACKED_NORMAL_BITS) - 1u;
	uint pn   = EncodeNormal(LoadNormal(px), float2(0.5, 0.5));
	return (asuint(ld) & ~mask) | (pn & mask);
}

uint SamplePackedDataDbg(float2 texCoords, float mipmap) {
	if (_DebugSampleSource == 0) return SamplePackedData(texCoords, mipmap);            // ORIGINAL
	if (_DebugSampleSource == 4) return SamplePackedData(texCoords, 0.0);
	if (_DebugSampleSource == 1) {
		uint2 res = DebugGetResolution();
		int2 px = int2(texCoords * float2(res));
		if (px.x < 0 || px.y < 0 || px.x >= int(res.x) || px.y >= int(res.y)) return 0u;
		return asuint(tex2Dfetch(NearestClampSampler, px).x);
	}
	uint2 res = DebugGetResolution();
	int2 px = int2(texCoords * float2(res));
	return DebugRebuildPacked(px, uint(_DebugSampleSource));
}

/*
*
*  DEBUG DATA CAPTURE
*
*/
struct DebugData {
	uint   stage;          // 1 = entered, 2 = depth ok, 3 = setup done, 4 = loop done, 5 = written
	uint   radiusPass;
	uint   normalPass;
	uint   bothPass;
	uint   skySamples;
	uint   offscreen;
	uint   backfaces;
	uint   frontfaces;
	uint   nanHits;
	uint   rayBits;

	uint   centerPacked;
	float  centerRaw;
	float  centerDepth;
	float3 centerNormal;
	float3 viewPos;
	float3 viewDir;
	float  clampedRadius;
	float  circleRadius;
	float  apparentRadius;
	float  baseMipBias;
	float  pixelOffset;
	float2 texCoords;
	uint2  resolution;
	float  aoWritten;

	// selected sample
	float2 sUV;
	float  sMip;
	float  sProjZ;
	uint   sPacked;
	float  sRaw;
	float  sDepth;
	float3 sDPos;
	float  sLenSq;
	float  sDotN;
	float3 sNormal;
	float  sWeight;
	float  sSlope;
	float  sOccRadius;
	float  sSampleDot;
	float3 sHemi;
	float  sCosAngle;
	uint   sRayBits;
	float  sPassR;
	float  sPassN;
	float  sSky;
	float  sOff;

	// round trip / mip probe
	uint   rtRead;
	float  rtMatch;
	float  rtX;
	float  rtY;
	float  rtMip;
	uint   mipMask;
};

DebugData DebugInit() {
	DebugData d;
	d.stage = 0u; d.radiusPass = 0u; d.normalPass = 0u; d.bothPass = 0u;
	d.skySamples = 0u; d.offscreen = 0u; d.backfaces = 0u; d.frontfaces = 0u;
	d.nanHits = 0u; d.rayBits = 0u;
	d.centerPacked = 0u; d.centerRaw = 0.0; d.centerDepth = 0.0;
	d.centerNormal = float3(0,0,0); d.viewPos = float3(0,0,0); d.viewDir = float3(0,0,0);
	d.clampedRadius = 0.0; d.circleRadius = 0.0; d.apparentRadius = 0.0;
	d.baseMipBias = 0.0; d.pixelOffset = 0.0; d.texCoords = float2(0,0);
	d.resolution = uint2(0,0); d.aoWritten = 0.0;
	d.sUV = float2(0,0); d.sMip = 0.0; d.sProjZ = 0.0; d.sPacked = 0u; d.sRaw = 0.0;
	d.sDepth = 0.0; d.sDPos = float3(0,0,0); d.sLenSq = 0.0; d.sDotN = 0.0;
	d.sNormal = float3(0,0,0); d.sWeight = 0.0; d.sSlope = 0.0; d.sOccRadius = 0.0;
	d.sSampleDot = 0.0; d.sHemi = float3(0,0,0); d.sCosAngle = 0.0; d.sRayBits = 0u;
	d.sPassR = 0.0; d.sPassN = 0.0; d.sSky = 0.0; d.sOff = 0.0;
	d.rtRead = 0u; d.rtMatch = 0.0; d.rtX = 0.0; d.rtY = 0.0; d.rtMip = 0.0; d.mipMask = 0u;
	return d;
}

// Bit pattern used for the storage/mip round trip test.
// exponent = 127+mip (always a normal float), mantissa = source pixel coords (mod 2048).
uint DebugRoundTripPattern(uint2 srcCoords, uint mip) {
	return (0x3F800000u + (mip << 23u)) | ((srcCoords.x & 0x7FFu) << 11u) | (srcCoords.y & 0x7FFu);
}

// Signal selector. Index order MUST match the _DebugChN ui_items lists.
float DebugSignal(uint id, DebugData d) {
	if (id ==  0u) return 0.0;
	if (id ==  1u) return 1.0;
	if (id ==  2u) return d.centerDepth;
	if (id ==  3u) return d.centerDepth / _FarPlane;
	if (id ==  4u) return DbgRawDepth(d.texCoords);
	if (id ==  5u) return ReShade::GetLinearizedDepth(d.texCoords);
	if (id ==  6u) { float L = ReShade::GetLinearizedDepth(d.texCoords); return 1.0 / FMA(L, depthScale, depthOffset); }
	if (id ==  7u) { float R = DbgRawDepth(d.texCoords); return 1.0 / FMA(R, depthScale, depthOffset); }
	if (id ==  8u) return ReShade::GetLinearizedDepth(d.texCoords) * _FarPlane;
	if (id ==  9u) return d.centerNormal.x;
	if (id == 10u) return d.centerNormal.y;
	if (id == 11u) return d.centerNormal.z;
	if (id == 12u) return length(d.centerNormal);
	if (id == 13u) return d.viewPos.x;
	if (id == 14u) return d.viewPos.y;
	if (id == 15u) return d.viewPos.z;
	if (id == 16u) return d.viewDir.z;
	if (id == 17u) return d.clampedRadius;
	if (id == 18u) return d.circleRadius;
	if (id == 19u) return d.apparentRadius;
	if (id == 20u) return d.baseMipBias;
	if (id == 21u) return d.sUV.x;
	if (id == 22u) return d.sUV.y;
	if (id == 23u) return d.sMip;
	if (id == 24u) return d.sDepth;
	if (id == 25u) return d.sDPos.x;
	if (id == 26u) return d.sDPos.y;
	if (id == 27u) return d.sDPos.z;
	if (id == 28u) return d.sLenSq;
	if (id == 29u) return d.clampedRadius * d.clampedRadius;
	if (id == 30u) return d.sLenSq / max(d.clampedRadius * d.clampedRadius, 1e-12);
	if (id == 31u) return d.sDotN;
	if (id == 32u) return d.sNormal.x;
	if (id == 33u) return d.sNormal.y;
	if (id == 34u) return d.sNormal.z;
	if (id == 35u) return d.sWeight;
	if (id == 36u) return d.sSlope;
	if (id == 37u) return d.sOccRadius;
	if (id == 38u) return dot(d.sNormal, d.viewDir);
	if (id == 39u) return d.sSampleDot;
	if (id == 40u) return d.sHemi.x;
	if (id == 41u) return d.sHemi.y;
	if (id == 42u) return d.sHemi.z;
	if (id == 43u) return d.sCosAngle;
	if (id == 44u) return float(countbits(d.sRayBits));
	if (id == 45u) return float(countbits(d.rayBits));
	if (id == 46u) return float(d.radiusPass);
	if (id == 47u) return float(d.normalPass);
	if (id == 48u) return float(d.bothPass);
	if (id == 49u) return float(d.skySamples);
	if (id == 50u) return float(d.offscreen);
	if (id == 51u) return float(d.backfaces);
	if (id == 52u) return float(d.frontfaces);
	if (id == 53u) return float(d.nanHits);
	if (id == 54u) return float(d.stage);
	if (id == 55u) return d.centerRaw;
	if (id == 56u) return d.sRaw;
	if (id == 57u) return float(d.centerPacked & ((1u << CORTAO_PACKED_NORMAL_BITS) - 1u));
	if (id == 58u) return float(d.sPacked & ((1u << CORTAO_PACKED_NORMAL_BITS) - 1u));
	if (id == 59u) return float(d.mipMask);
	if (id == 60u) return d.rtMatch;
	if (id == 61u) return d.rtX;
	if (id == 62u) return d.rtY;
	if (id == 63u) return d.rtMip;
	if (id == 64u) return asfloat(d.rtRead);
	if (id == 65u) return float(d.resolution.x);
	if (id == 66u) return float(d.resolution.y);
	if (id == 67u) return d.texCoords.x;
	if (id == 68u) return d.texCoords.y;
	if (id == 69u) return d.aoWritten;
	if (id == 70u) return 1.0 - float(countbits(d.rayBits)) / float(CORTAO_RAY_COUNT);
	if (id == 71u) return float(_DebugSampleIndex);
	if (id == 72u) return (d.centerDepth == 0.0) ? 1.0 : 0.0;
	if (id == 73u) return d.sOff;
	if (id == 74u) return d.sPassR;
	if (id == 75u) return d.sPassN;
	if (id == 76u) return (d.sPassR > 0.5 && d.sPassN > 0.5) ? 1.0 : 0.0;
	if (id == 77u) return d.sProjZ;
	if (id == 78u) return d.pixelOffset;
	if (id == 79u) return length((d.sUV - d.texCoords) * float2(d.resolution));
	if (id == 80u) return float((d.centerPacked >> 23u) & 0xFFu);
	if (id == 81u) return float((d.sPacked >> 23u) & 0xFFu);
	if (id == 82u) return isnan(asfloat(d.sPacked)) ? 1.0 : 0.0;
	if (id == 83u) return isnan(asfloat(d.centerPacked)) ? 1.0 : 0.0;
	if (id == 84u) return depthScale;
	if (id == 85u) return depthOffset;
	if (id == 86u) return invX;
	if (id == 87u) return invY;
	if (id == 88u) return projX;
	if (id == 89u) return projY;
	return 0.0;
}

void DebugWrite(int2 pixelCoords, DebugData d) {
	if (!_DebugInstrumentation) return;
	float4 s = float4(
		DebugSignal(uint(_DebugCh0), d),
		DebugSignal(uint(_DebugCh1), d),
		DebugSignal(uint(_DebugCh2), d),
		DebugSignal(uint(_DebugCh3), d));
	tex2Dstore(stDebugSignal, pixelCoords, s);
	tex2Dstore(stDebugState,  pixelCoords, float4(float(d.stage), float(d.radiusPass), float(d.normalPass), float(d.bothPass)));
	tex2Dstore(stDebugBits,   pixelCoords, float4(asfloat(d.centerPacked), asfloat(d.sPacked), asfloat(d.rtRead),
	                                             float(d.rayBits | ((d.mipMask & 0xFFu) << 16u))));
}

/*
*
*  GENERATE NORMAL BUFFER (original, unchanged)
*
*/
float4 NormalBuffer(float4 vpos : SV_Position, float2 texcoord : TexCoord) : SV_Target {
	float2 uvd = float2(BUFFER_WIDTH, BUFFER_HEIGHT);
	float vc =  ReShade::GetLinearizedDepth(texcoord);

	float vx;
	float vxl = vc - ReShade::GetLinearizedDepth(texcoord + float2(-1, 0) / uvd);
	float vxl2 = vc - ReShade::GetLinearizedDepth(texcoord + float2(-2, 0) / uvd);
	float exlC = lerp(vxl2, vxl, 2.0);
	float vxr = vc - ReShade::GetLinearizedDepth(texcoord + float2(1, 0) / uvd);
	float vxr2 = vc - ReShade::GetLinearizedDepth(texcoord + float2(2, 0) / uvd);
	float exrC = lerp(vxr2, vxr, 2.0);
	if(abs(exlC - vc) > abs(exrC - vc)) {vx = -vxl;}
	else {vx = vxr;}

	float vy;
	float vyl = vc - ReShade::GetLinearizedDepth(texcoord + float2(0, -1) / uvd);
	float vyl2 = vc - ReShade::GetLinearizedDepth(texcoord + float2(0, -2) / uvd);
	float eylC = lerp(vyl2, vyl, 2.0);
	float vyr = vc - ReShade::GetLinearizedDepth(texcoord + float2(0, 1) / uvd);
	float vyr2 = vc - ReShade::GetLinearizedDepth(texcoord + float2(0, 2) / uvd);
	float eyrC = lerp(vyr2, vyr, 2.0);
	if(abs(eylC - vc) > abs(eyrC - vc)) {vy = -vyl;}
	else {vy = vyr;}

	return float4(0.5 + 0.5 * normalize(float3(vx, vy, vc / _FarPlane)), 1.0);
}

/*
*
*  CORTAO PREPASS (original + gated depth-source bypass)
*
*/
void CORTAOPrepassCS(uint2 pixelCoords : SV_DispatchThreadID) {
	uint2 resolution = DebugGetResolution();
	if (pixelCoords.x >= resolution.x || pixelCoords.y >= resolution.y) {
		return;
	}

	float depth    = LoadDepth(int2(pixelCoords));
	float rawdepth = LoadDepthRaw(int2(pixelCoords));
	uint packedData = 0u;

	if (depth != 1.0) {
		// DEBUG BYPASS: choose which depth goes into the linearization FMA.
		float depthInput = depth;                       // ORIGINAL
		if (_DebugDepthSource == 1) depthInput = rawdepth;

#if CORTAO_PERSPECTIVE_PROJECTION
		float linearDepth = 1.0 / FMA(depthInput, depthScale, depthOffset);
#else
		float linearDepth = cortao_fma(depthInput, depthScale, depthOffset);
#endif
		if (_DebugDepthSource == 2) linearDepth = depth * _FarPlane;

		float3 normal = LoadNormal(int2(pixelCoords));
		uint   seed         = Hash(Seed(pixelCoords) + CORTAO_SEED);
		float2 dither       = float2(Unpack16(seed)) * (1.0 / float(0xFFFFu));
		uint   mask         = (1 << CORTAO_PACKED_NORMAL_BITS) - 1;
		uint   packedNormal = EncodeNormal(normal, dither);
		packedData = (asuint(linearDepth) & ~mask) | (packedNormal & mask);
	}

	WritePackedData(int2(pixelCoords), 0, packedData);

	[unroll]
	for (int mipLevel = 1; mipLevel < 8; mipLevel++) {
		uint2 nextCoords = pixelCoords >> 1u;
		uint2 dither = uint2(CORTAO_SEED, CORTAO_SEED) >> uint2(mipLevel * 2, mipLevel * 2 + 1);
		bool wrongPixel = bool(((pixelCoords.x ^ nextCoords.y ^ dither.x) | (pixelCoords.y ^ nextCoords.x ^ dither.y)) & 0x1u);
		pixelCoords = nextCoords;
		resolution  = max(resolution >> 1u, 1u);
		if (!any(bool4(mipLevel >= _MipCount, wrongPixel, pixelCoords.x >= resolution.x, pixelCoords.y >= resolution.y)))
			WritePackedData(int2(pixelCoords), mipLevel, packedData);
	}
}

/*
*
*  ROUND TRIP PREPASS  (debug only)
*  Mirrors the packed prepass reduction loop exactly, but writes a KNOWN bit
*  pattern. If the main pass cannot read this back correctly, the problem is
*  the storage / mip / sampler path, not the AO math.
*
*/
void WriteRoundTrip(int2 pixelCoords, int mipLevel, uint data) {
	float val = asfloat(data);
	if      (mipLevel == 0) tex2Dstore(stRoundTrip0, pixelCoords, val);
	else if (mipLevel == 1) tex2Dstore(stRoundTrip1, pixelCoords, val);
	else if (mipLevel == 2) tex2Dstore(stRoundTrip2, pixelCoords, val);
	else if (mipLevel == 3) tex2Dstore(stRoundTrip3, pixelCoords, val);
	else if (mipLevel == 4) tex2Dstore(stRoundTrip4, pixelCoords, val);
	else if (mipLevel == 5) tex2Dstore(stRoundTrip5, pixelCoords, val);
	else if (mipLevel == 6) tex2Dstore(stRoundTrip6, pixelCoords, val);
	else if (mipLevel == 7) tex2Dstore(stRoundTrip7, pixelCoords, val);
}

void CORTAORoundTripCS(uint2 pixelCoords : SV_DispatchThreadID) {
	uint2 resolution = DebugGetResolution();
	if (pixelCoords.x >= resolution.x || pixelCoords.y >= resolution.y) return;

	uint2 srcCoords = pixelCoords;
	WriteRoundTrip(int2(pixelCoords), 0, DebugRoundTripPattern(srcCoords, 0u));

	[unroll]
	for (int mipLevel = 1; mipLevel < 8; mipLevel++) {
		uint2 nextCoords = pixelCoords >> 1u;
		uint2 dither = uint2(CORTAO_SEED, CORTAO_SEED) >> uint2(mipLevel * 2, mipLevel * 2 + 1);
		bool wrongPixel = bool(((pixelCoords.x ^ nextCoords.y ^ dither.x) | (pixelCoords.y ^ nextCoords.x ^ dither.y)) & 0x1u);
		pixelCoords = nextCoords;
		resolution  = max(resolution >> 1u, 1u);
		if (!any(bool4(mipLevel >= _MipCount, wrongPixel, pixelCoords.x >= resolution.x, pixelCoords.y >= resolution.y)))
			WriteRoundTrip(int2(pixelCoords), mipLevel, DebugRoundTripPattern(srcCoords, uint(mipLevel)));
	}
}

/*
*
*  LOOKUP TABLES (original, unchanged - currently compiled out)
*
*/
uint SampleOccluderLookupTable(float3 texCoords) {
	float olookup = tex2Dfetch(OcclusionLUT16Sampler, texCoords);
	return asuint(olookup);
}

float3 LoadBentNormalLookupTable(uint rayBits) {
	float2 bentNormal = FetchSnorm8x2(BentNormalsLUT16Sampler, int(rayBits), 256);
	return float3(bentNormal, sqrt(float(1.0) - dot(bentNormal, bentNormal)));
}

/*
*
*  CORTAO MAIN PASS - ComputeRayOcclusion (original + instrumentation)
*
*/
uint ComputeRayOcclusion(float offsetDither, float3x3 offsetTransform, float3x3 tangentSpaceTransform, float mipBiasInput,
	float3 viewPosition, float3 normal, float3 viewDirection, float maxRadius, inout DebugData dbg) {
	uint rayBits = 0u;

#if CORTAO_OCCLUDER_LOOKUP_TABLE && CORTAO_SAMPLE_COUNT > 4
	rayBits = SampleOccluderLookupTable(float3(0, 0, 0));
#endif

#if CORTAO_SAMPLE_COUNT <= 64
	[unroll]
#endif
	for(uint i = 0u; i < CORTAO_SAMPLE_COUNT; i++) {
		float  a      = float(i) * CORTAO_GOLDEN_ANGLE;
		float2 spiral = float2(cos(a), sin(a));
		float inverseSampleCount = 1.0 / float(CORTAO_SAMPLE_COUNT);
		float skew = 3.5;

		float innerRadius = pow((float(i) + 0.0) * inverseSampleCount, skew * 0.5);
		float outerRadius = pow((float(i) + 1.0) * inverseSampleCount, skew * 0.5);

		float2 innerSpiral = float2(spiral * innerRadius);
		float2 outerSpiral = float2(spiral * outerRadius);

		float sampleArea   = outerRadius * outerRadius - innerRadius * innerRadius;
		float sampleWeight = sqrt(sampleArea);
		float sampleMipmap = log2(outerRadius);

		float2 sampleOffset = FMA(outerSpiral - innerSpiral, float2(offsetDither, offsetDither), innerSpiral);

		float3 projectedCoords = CORTAO_MUL(offsetTransform, float3(sampleOffset, 1.0));
		float2 sampleCoords    = projectedCoords.xy;
#if CORTAO_PERSPECTIVE_PROJECTION
		sampleCoords /= projectedCoords.z;
#endif

		float mipmap = mipBiasInput + sampleMipmap;

		// DEBUG BYPASS: mip override
		float mipmapUsed = mipmap;
		if (_DebugForceMip) mipmapUsed = _DebugMipLevel;

		uint  packedData  = SamplePackedDataDbg(sampleCoords, mipmapUsed);
		float sampleDepth = UnpackDepth(packedData);
		float3 dPos = UnprojectWithOffset(unprojectParams, sampleCoords, sampleDepth, -viewPosition);

		float lengthSqrd = dot(dPos, dPos);

		// Same two tests as the original, just evaluated eagerly so both can be counted.
		bool passR = lengthSqrd < maxRadius * maxRadius;
		bool passN = dot(dPos, float3(normal)) > 0.0;

		// ---------------- instrumentation ----------------
		dbg.radiusPass += passR ? 1u : 0u;
		dbg.normalPass += passN ? 1u : 0u;
		if (sampleDepth == 0.0) dbg.skySamples++;
		bool off = any(sampleCoords < 0.0) || any(sampleCoords > 1.0);
		if (off) dbg.offscreen++;
		if (DbgBad(sampleDepth) || DbgBad3(dPos) || DbgBad(lengthSqrd)) dbg.nanHits++;

		if (i == uint(_DebugSampleIndex)) {
			dbg.sUV      = sampleCoords;
			dbg.sMip     = mipmapUsed;
			dbg.sProjZ   = projectedCoords.z;
			dbg.sPacked  = packedData;
			dbg.sRaw     = asfloat(packedData);
			dbg.sDepth   = sampleDepth;
			dbg.sDPos    = dPos;
			dbg.sLenSq   = lengthSqrd;
			dbg.sDotN    = dot(dPos, float3(normal));
			dbg.sWeight  = sampleWeight;
			dbg.sPassR   = passR ? 1.0 : 0.0;
			dbg.sPassN   = passN ? 1.0 : 0.0;
			dbg.sSky     = (sampleDepth == 0.0) ? 1.0 : 0.0;
			dbg.sOff     = off ? 1.0 : 0.0;
		}
		// --------------------------------------------------

		if ((passR || _DebugIgnoreRadiusTest) && (passN || _DebugIgnoreNormalTest)) {
			dbg.bothPass++;

			float  inverseLength = rsqrt(lengthSqrd);
			float3 direction     = float3(dPos * inverseLength);
			float3 sampleNormal = DecodeNormal(packedData);

			float slopeCompensation = rsqrt(max(dot(sampleNormal, viewDirection), float(inverseMaxSlopeCompensation)));
			float occluderRadius    = (maxRadius * sampleWeight) * (slopeCompensation * inverseLength);

			float sampleDot = dot(sampleNormal, direction);

			if (i == uint(_DebugSampleIndex)) {
				dbg.sNormal    = sampleNormal;
				dbg.sSlope     = slopeCompensation;
				dbg.sSampleDot = sampleDot;
			}

			if (sampleDot < float(_BackfaceThreshold)) {
				dbg.frontfaces++;
				float adjustedOffset = float(-occluderRadius) / float(max(1.0 - occluderRadius * occluderRadius * 0.5, 0.000001));
				direction = normalize(FMA(sampleNormal, float3(adjustedOffset, adjustedOffset, adjustedOffset), direction));
			}
			else {
				dbg.backfaces++;
				occluderRadius *= lerp(float(1.0), slopeCompensation, float(_BackfaceBoost));
			}

			float3 hemisphereDirection = CORTAO_MUL(direction, tangentSpaceTransform);

			uint occluderRayBits;
#if CORTAO_OCCLUDER_LOOKUP_TABLE
			float mul = rsqrt(FMA(hemisphereDirection.z, float(8.0), float(8.0)));
			float2 sphereMapCoordinates = FMA(hemisphereDirection.xy, float2(mul, mul), float2(0.5, 0.5));
			float3 lookupCoords = float3(sphereMapCoordinates, occluderRadius * sqrt(0.5));
			occluderRayBits = SampleOccluderLookupTable(lookupCoords) & (hemisphereDirection.z > float(-0.99) ? 0xFFFFFFFFu : 0u);
#else
			{
				float occluderCosAngle = float(max(0.0, 1.0 - occluderRadius * occluderRadius * 0.5));
				occluderRayBits = 0u;
				for (uint j = 0u; j < CORTAO_RAY_COUNT; j++) {
					float3 rayDirection = RayDirection(j);
					if (dot(rayDirection, hemisphereDirection) > occluderCosAngle) {
						occluderRayBits |= 1u << j;
					}
				}
				if (i == uint(_DebugSampleIndex)) dbg.sCosAngle = occluderCosAngle;
			}
#endif
			if (_DebugForceOccluderBits) occluderRayBits = 0xFFFFFFFFu;   // DEBUG BYPASS

			if (i == uint(_DebugSampleIndex)) {
				dbg.sOccRadius = occluderRadius;
				dbg.sHemi      = hemisphereDirection;
				dbg.sRayBits   = occluderRayBits;
			}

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

	if (_DebugForceAllRayBits) rayBits = 0xFFFFFFFFu;   // DEBUG BYPASS
	return rayBits;
}

float ResolveOcclusion(uint rayBits) {
	// NOTE (unchanged): this returns the RAW occluded-ray count (0..16), not 1 - n/16.
	uint numBits = countbits(rayBits);
	//return (float)numBits;
	return FMA(float(numBits), float(-1.0) / float(CORTAO_RAY_COUNT), float(1.0));
}

float3 ResolveBentNormal(uint rayBits) {
#if CORTAO_BENT_NORMAL_LOOKUP_TABLE
	return LoadBentNormalLookupTable(rayBits);
#else
	float3 bentNormal = float3(0, 0, 0);
	[unroll]
	for (uint i = 0; i < CORTAO_RAY_COUNT; i++) {
		float3 rayDirection = RayDirection(i);
		bentNormal += rayDirection * ((rayBits & (1u << i)) == 0u ? float(1.0) : float(0.0));
	}
	return normalize(bentNormal);
#endif
}

void WriteResult(int2 pixelCoords, float occlusion, float3 bentNormal, float3x3 tangentSpaceTransform, uint rayBits) {
	tex2Dstore(stOcclusionOutput, pixelCoords, occlusion);
}

#define WORKGROUP_SIZE 16
void CORTAOMainOcclusionPassCS(uint2 workgroupID : SV_GroupID, uint localIndex : SV_GroupIndex) {
	uint2 pixelCoords = workgroupID * uint2(WORKGROUP_SIZE, WORKGROUP_SIZE) + Deinterleave(localIndex);
	uint2 resolution = DebugGetResolution();
	if (pixelCoords.x >= resolution.x || pixelCoords.y >= resolution.y) {
		return;
	}

	DebugData dbg = DebugInit();
	dbg.resolution = resolution;
	dbg.stage = 1u;

	float2 texCoords  = (float2(pixelCoords) + 0.5) / float2(resolution);
	dbg.texCoords = texCoords;

	// Raw float straight out of the sampler, before any bit reinterpretation.
	dbg.centerRaw    = tex2Dlod(NearestBorderSampler, float4(texCoords, 0.0, 0.0)).x;
	dbg.centerPacked = asuint(dbg.centerRaw);

	float linearDepth = UnpackDepth(SamplePackedDataDbg(texCoords, 0.0));
	dbg.centerDepth = linearDepth;
	if (DbgBad(linearDepth)) dbg.nanHits++;

	if (linearDepth == 0.0) {          // skybox pixel  -> EARLY OUT #1
		DebugWrite(int2(pixelCoords), dbg);
		return;
	}
	dbg.stage = 2u;

	float3 normal = LoadNormal(int2(pixelCoords));
	float3 viewPosition = Unproject(unprojectParams, texCoords, linearDepth);
	dbg.centerNormal = normal;
	dbg.nanHits += DbgBad3(normal) + DbgBad3(viewPosition);

	uint2 random = Hash2(Seed(pixelCoords) + Unpack16(CORTAO_SEED));
	float  randomSampleRotation  = float(random.x) * (float(CORTAO_PI2) / float(0xFFFFFFFFu));
	float  offsetDither          = float(random.y) * (1.0 / float(0xFFFFFFFFu));
	float  randomTangentRotation = float(float(random.x ^ random.y ^ CORTAO_SEED) * (float(CORTAO_PI2) / float(0xFFFFFFFFu)));
	if (_DebugFreezeDither) {          // DEBUG BYPASS
		randomSampleRotation = 0.0; offsetDither = 0.5; randomTangentRotation = 0.0;
	}
	float2 sampleRotation = float2(sin(randomSampleRotation), cos(randomSampleRotation));

#if CORTAO_PERSPECTIVE_PROJECTION
	float clampedRadius = min(_MaxRadius, linearDepth * maxApparentCircleRadiusCoefficient);
	float inverseCircleDistance = rsqrt(linearDepth * linearDepth - clampedRadius * clampedRadius);
	float apparentCircleRadius  = clampedRadius * inverseCircleDistance;
	float circleRadius          = apparentCircleRadius * linearDepth;
	float3 viewDirection = -normalize(viewPosition);

	float stretchMultiplier = rsqrt(viewDirection.z);
	float baseMipBias       = log2(apparentCircleRadius * stretchMultiplier) + mipBias;

	float pixelSize = normalBias * linearDepth;
	if (_DebugDisableNormalBias) pixelSize = 0.0;   // DEBUG BYPASS
	viewPosition    = FMA(float3(normal), float3(pixelSize, pixelSize, pixelSize), viewPosition);

	dbg.clampedRadius  = clampedRadius;
	dbg.circleRadius   = circleRadius;
	dbg.apparentRadius = apparentCircleRadius;
	dbg.baseMipBias    = baseMipBias;
	dbg.pixelOffset    = pixelSize;
	dbg.viewDir        = viewDirection;
	dbg.viewPos        = viewPosition;

	float2 scaledRotation = sampleRotation * circleRadius;
	float3x3 rotationScaleMatrix = float3x3(
		scaledRotation.x, -scaledRotation.y, 0.0,
		scaledRotation.y,  scaledRotation.x, 0.0,
		0.0,               0.0,              1.0);

	float3 right;
	float3 up;
	ConstructSamplingBasis(viewDirection, right, up);
	if ((random.x & 1u) == 0u)
		right = -right;

	float3x3 circleMatrix = float3x3(
		right,
		up,
		viewPosition);

	float4 projParams = projectionParams;
	float3x3 projectionMatrix2 = float3x3(
		projParams.x, 0.0,          0.0,
		0.0,          projParams.y, 0.0,
		projParams.zw,             -1.0);

	float3x3 offsetTransform = CORTAO_MUL(projectionMatrix2, CORTAO_MUL(circleMatrix, rotationScaleMatrix));
#else
	float clampedRadius = _MaxRadius;
	float3 viewDirection = float3(0, 0, 1);
	float baseMipBias = mipBias;

	float pixelSize = normalBias;
	if (_DebugDisableNormalBias) pixelSize = 0.0;   // DEBUG BYPASS
	viewPosition = FMA(float3(normal), float3(pixelSize, pixelSize, pixelSize), viewPosition);

	dbg.clampedRadius = clampedRadius;
	dbg.circleRadius  = clampedRadius;
	dbg.baseMipBias   = baseMipBias;
	dbg.pixelOffset   = pixelSize;
	dbg.viewDir       = viewDirection;
	dbg.viewPos       = viewPosition;

	float3x3 rotationScaleMatrix = float3x3(
		sampleRotation.x, -sampleRotation.y, 0.0,
		sampleRotation.y,  sampleRotation.x, 0.0,
		0.0, 0.0, 1.0);

	float3x3 projectionMatrix = float3x3(
		clampedRadius * projectionParams.x, 0.0, 0.0,
		0.0, clampedRadius * projectionParams.y, 0.0,
		texCoords, 1.0);

	float3x3 offsetTransform = CORTAO_MUL(projectionMatrix, rotationScaleMatrix);
#endif

	float3 t;
	float3 bt;
	ConstructTangentBasis(normal, t, bt);
#if 1
	float s = sin(randomTangentRotation);
	float c = cos(randomTangentRotation);
	float3 tangent   = c * t  + s * bt;
	float3 bitangent = c * bt - s * t;
#else
	float3 tangent = t;
	float3 bitangent = bt;
#endif
	float3x3 tangentSpaceTransform = float3x3(tangent, bitangent, normal);

	dbg.stage = 3u;
#if CORTAO_DEBUG_HOOKS
	cortao_debugCenterPixel(viewPosition, normal, clampedRadius);
#endif

	uint rayBits = ComputeRayOcclusion(offsetDither, offsetTransform, tangentSpaceTransform, baseMipBias,
	                                   viewPosition, normal, float3(viewDirection), clampedRadius, dbg);
	dbg.stage = 4u;
	dbg.rayBits = rayBits;

	float occlusion   = ResolveOcclusion(rayBits);
	float3 bentNormal = CORTAO_MUL(tangentSpaceTransform, ResolveBentNormal(rayBits));
	dbg.aoWritten = occlusion;

	WriteResult(int2(pixelCoords), occlusion, bentNormal, tangentSpaceTransform, rayBits);
	dbg.stage = 5u;

	// ---- mip validity probe: which mips actually contain non-zero data? ----
	if (_DebugInstrumentation) {
		uint mask = 0u;
		[unroll]
		for (uint m = 0u; m < 8u; m++) {
			if (SamplePackedData(texCoords, float(m)) != 0u) mask |= (1u << m);
		}
		dbg.mipMask = mask;

		// ---- storage / mip / bit fidelity round trip ----
		uint rtMip = uint(_DebugRoundTripMip);
		uint rt    = asuint(tex2Dlod(RoundTripSampler, float4(texCoords, 0.0, float(rtMip))).x);
		dbg.rtRead = rt;
		if (rt != 0u) {
			uint decMip = ((rt >> 23u) & 0xFFu) - 127u;
			uint2 decXY = uint2((rt >> 11u) & 0x7FFu, rt & 0x7FFu);
			uint2 expect = (pixelCoords >> rtMip) & 0x7FFu;
			dbg.rtMip   = float(decMip);
			dbg.rtX     = float(decXY.x);
			dbg.rtY     = float(decXY.y);
			dbg.rtMatch = (decMip == rtMip && all(decXY == expect)) ? 1.0 : 0.0;
		}
	}

	DebugWrite(int2(pixelCoords), dbg);
}

/*
*
*  DEBUG CLEAR PASS - makes "never written" pixels obvious (grey AO, zero state)
*
*/
void CORTAODebugClearCS(uint2 id : SV_DispatchThreadID) {
	if (id.x >= uint(BUFFER_WIDTH) || id.y >= uint(BUFFER_HEIGHT)) return;
	tex2Dstore(stOcclusionOutput, int2(id), 0.5);
	tex2Dstore(stDebugSignal,     int2(id), float4(0,0,0,0));
	tex2Dstore(stDebugState,      int2(id), float4(0,0,0,0));
	tex2Dstore(stDebugBits,       int2(id), float4(0,0,0,0));
}

/*
*
*  DEBUG RENDERING HELPERS (final pass)
*
*/
float3 DebugHeat(float t) {
	t = saturate(t);
	if (t < 0.25)      return lerp(float3(0.0, 0.0, 0.25), float3(0.0, 0.5, 1.0), t / 0.25);
	else if (t < 0.5)  return lerp(float3(0.0, 0.5, 1.0), float3(0.0, 1.0, 0.25), (t - 0.25) / 0.25);
	else if (t < 0.75) return lerp(float3(0.0, 1.0, 0.25), float3(1.0, 1.0, 0.0), (t - 0.5) / 0.25);
	else               return lerp(float3(1.0, 1.0, 0.0), float3(1.0, 0.0, 0.0), (t - 0.75) / 0.25);
}

float DebugRange(float v) {
	if (DbgBad(v)) return 0.0;
	if (_DebugSigned) v = v * 0.5 + 0.5;
	float r = _DebugRangeMax - _DebugRangeMin;
	if (abs(r) < 1e-8) r = 1e-8;
	return (v - _DebugRangeMin) / r;
}

uint DbgGlyph(uint d) {
	if (d == 0u) return 0x7B6Fu;
	if (d == 1u) return 0x749Au;
	if (d == 2u) return 0x73E7u;
	if (d == 3u) return 0x79E7u;
	if (d == 4u) return 0x49EDu;
	if (d == 5u) return 0x79CFu;
	if (d == 6u) return 0x7BCFu;
	if (d == 7u) return 0x24A7u;
	if (d == 8u) return 0x7BEFu;
	if (d == 9u) return 0x79EFu;
	if (d == 10u) return 0x01C0u;  // '-'
	if (d == 11u) return 0x2000u;  // '.'
	if (d == 12u) return 0x0000u;  // ' '
	if (d == 13u) return 0x73CFu;  // 'E'
	return 0u;
}

void DbgDrawGlyph(float2 frag, float2 org, float sc, uint glyph, float3 tint, inout float3 col) {
	float2 l = (frag - org) / sc;
	if (l.x < 0.0 || l.y < 0.0 || l.x >= 3.0 || l.y >= 5.0) return;
	uint b = uint(floor(l.y)) * 3u + uint(floor(l.x));
	if (((glyph >> b) & 1u) != 0u) col = tint;
}

void DbgPrintFloat(float2 frag, float2 org, float sc, float value, float3 tint, inout float3 col) {
	float2 l = (frag - org) / sc;
	if (isnan(value)) {
		if (l.x >= 0.0 && l.x < 12.0 && l.y >= 0.0 && l.y < 5.0) col = float3(1, 0, 1);
		return;
	}
	if (isinf(value)) {
		if (l.x >= 0.0 && l.x < 12.0 && l.y >= 0.0 && l.y < 5.0) col = float3(0, 1, 1);
		return;
	}
	if (l.x < -1.0 || l.x > 52.0 || l.y < -1.0 || l.y > 6.0) return;

	uint g[12];
	uint n = 0u;
	float av = abs(value);
	int ex = 0;
	if (av >= 1000.0 || (av > 0.0 && av < 0.01)) {
		ex = int(floor(log10(max(av, 1e-30))));
		av *= pow(10.0, -float(ex));
		if (av >= 10.0) { av *= 0.1; ex += 1; }
		if (av > 0.0 && av < 1.0) { av *= 10.0; ex -= 1; }
	}
	uint scaled = uint(round(av * 100.0));
	uint ip = scaled / 100u;
	uint fp = scaled % 100u;

	if (value < 0.0) { g[n] = 10u; n++; }
	uint h = ip / 100u; uint t = (ip / 10u) % 10u; uint o = ip % 10u;
	if (h > 0u)      { g[n] = h; n++; g[n] = t; n++; g[n] = o; n++; }
	else if (t > 0u) { g[n] = t; n++; g[n] = o; n++; }
	else             { g[n] = o; n++; }
	g[n] = 11u; n++;
	g[n] = fp / 10u; n++;
	g[n] = fp % 10u; n++;
	if (ex != 0) {
		g[n] = 13u; n++;
		if (ex < 0) { g[n] = 10u; n++; }
		uint ae = uint(abs(ex));
		if (ae >= 10u) { g[n] = ae / 10u; n++; }
		g[n] = ae % 10u; n++;
	}

	if (l.x >= -1.0 && l.x < float(n) * 4.0 && l.y >= -1.0 && l.y < 6.0)
		col = lerp(col, float3(0, 0, 0), 0.7);

	[loop]
	for (uint i = 0u; i < n; i++)
		DbgDrawGlyph(frag, org + float2(float(i) * 4.0 * sc, 0.0), sc, DbgGlyph(g[i]), tint, col);
}

void DbgBar(float2 frag, float2 org, float w, float h, float t, float3 tint, inout float3 col) {
	float2 l = frag - org;
	if (l.x < 0.0 || l.y < 0.0 || l.x >= w || l.y >= h) return;
	col = (l.x < w * saturate(t)) ? tint : float3(0.12, 0.12, 0.12);
}

void DbgBitBoxes(float2 frag, float2 org, float size, uint count, uint value, float3 onCol, inout float3 col) {
	float2 l = frag - org;
	if (l.y < 0.0 || l.y >= size || l.x < 0.0) return;
	float idx = floor(l.x / size);
	if (idx >= float(count)) return;
	if (frac(l.x / size) > 0.82) { col = float3(0, 0, 0); return; }
	bool on = ((value >> uint(idx)) & 1u) != 0u;
	col = on ? onCol : float3(0.16, 0.16, 0.16);
}

void DbgPackedStrip(float2 frag, float2 org, float size, uint bits, inout float3 col) {
	float2 l = frag - org;
	if (l.y < 0.0 || l.y >= size || l.x < 0.0) return;
	float fi = floor(l.x / size);
	if (fi >= 32.0) return;
	if (frac(l.x / size) > 0.8) { col = float3(0, 0, 0); return; }
	uint b = 31u - uint(fi);
	bool on = ((bits >> b) & 1u) != 0u;
	float3 c;
	if (b == 31u)                                    c = float3(1.0, 0.25, 0.25);   // sign
	else if (b >= 23u)                               c = float3(0.25, 1.0, 0.35);   // exponent
	else if (b < uint(CORTAO_PACKED_NORMAL_BITS))    c = float3(1.0, 0.9, 0.2);     // packed normal
	else                                             c = float3(0.35, 0.6, 1.0);    // depth mantissa
	col = on ? c : c * 0.18;
}

/*
*  Probe overlay: mirrors the main pass setup for ONE pixel and draws the
*  actual sample disk / sample positions on screen. Debug-only duplication.
*/
void DebugProbeOverlay(float2 fragPixel, inout float3 col) {
	uint2 res = DebugGetResolution();
	uint2 ppx = min(uint2(float2(_DebugProbeU, _DebugProbeV) * float2(res)), res - 1u);
	float2 uv = (float2(ppx) + 0.5) / float2(res);

	float2 d0 = fragPixel - (float2(ppx) + 0.5);
	if ((abs(d0.x) < 1.0 && abs(d0.y) < 10.0) || (abs(d0.y) < 1.0 && abs(d0.x) < 10.0))
		col = float3(1, 1, 0);

	float ld = UnpackDepth(SamplePackedData(uv, 0.0));
	if (ld == 0.0 || DbgBad(ld)) return;

	float3 normal = LoadNormal(int2(ppx));
	float3 viewPosition = Unproject(unprojectParams, uv, ld);
	uint2 random = Hash2(Seed(ppx) + Unpack16(CORTAO_SEED));
	float  randomSampleRotation = float(random.x) * (float(CORTAO_PI2) / float(0xFFFFFFFFu));
	float  offsetDither         = float(random.y) * (1.0 / float(0xFFFFFFFFu));
	if (_DebugFreezeDither) { randomSampleRotation = 0.0; offsetDither = 0.5; }
	float2 sampleRotation = float2(sin(randomSampleRotation), cos(randomSampleRotation));

	float3x3 offsetTransform;
#if CORTAO_PERSPECTIVE_PROJECTION
	float clampedRadius = min(_MaxRadius, ld * maxApparentCircleRadiusCoefficient);
	float inverseCircleDistance = rsqrt(ld * ld - clampedRadius * clampedRadius);
	float apparentCircleRadius  = clampedRadius * inverseCircleDistance;
	float circleRadius          = apparentCircleRadius * ld;
	float3 viewDirection = -normalize(viewPosition);
	float pixelSize = _DebugDisableNormalBias ? 0.0 : normalBias * ld;
	viewPosition = FMA(float3(normal), float3(pixelSize, pixelSize, pixelSize), viewPosition);

	float2 scaledRotation = sampleRotation * circleRadius;
	float3x3 rotationScaleMatrix = float3x3(
		scaledRotation.x, -scaledRotation.y, 0.0,
		scaledRotation.y,  scaledRotation.x, 0.0,
		0.0, 0.0, 1.0);
	float3 right; float3 up;
	ConstructSamplingBasis(viewDirection, right, up);
	if ((random.x & 1u) == 0u) right = -right;
	float3x3 circleMatrix = float3x3(right, up, viewPosition);
	float4 projParams = projectionParams;
	float3x3 projectionMatrix2 = float3x3(
		projParams.x, 0.0, 0.0,
		0.0, projParams.y, 0.0,
		projParams.zw, -1.0);
	offsetTransform = CORTAO_MUL(projectionMatrix2, CORTAO_MUL(circleMatrix, rotationScaleMatrix));
#else
	float clampedRadius = _MaxRadius;
	float pixelSize = _DebugDisableNormalBias ? 0.0 : normalBias;
	viewPosition = FMA(float3(normal), float3(pixelSize, pixelSize, pixelSize), viewPosition);
	float3x3 rotationScaleMatrix = float3x3(
		sampleRotation.x, -sampleRotation.y, 0.0,
		sampleRotation.y,  sampleRotation.x, 0.0,
		0.0, 0.0, 1.0);
	float3x3 projectionMatrix = float3x3(
		clampedRadius * projectionParams.x, 0.0, 0.0,
		0.0, clampedRadius * projectionParams.y, 0.0,
		uv, 1.0);
	offsetTransform = CORTAO_MUL(projectionMatrix, rotationScaleMatrix);
#endif

	// disk outline (outer radius = 1.0)
	[loop]
	for (uint k = 0u; k < 96u; k++) {
		float ang = float(k) * (6.2831853 / 96.0);
		float3 pc = CORTAO_MUL(offsetTransform, float3(cos(ang), sin(ang), 1.0));
		float2 sc = pc.xy;
#if CORTAO_PERSPECTIVE_PROJECTION
		sc /= pc.z;
#endif
		float2 dd = fragPixel - sc * float2(res);
		if (dot(dd, dd) < 2.25) col = float3(0.15, 0.55, 0.9);
	}

	// the 16 actual sample positions
	[unroll]
	for (uint i = 0u; i < CORTAO_SAMPLE_COUNT; i++) {
		float  a = float(i) * CORTAO_GOLDEN_ANGLE;
		float2 spiral = float2(cos(a), sin(a));
		float inv = 1.0 / float(CORTAO_SAMPLE_COUNT);
		float innerRadius = pow(float(i) * inv, 1.75);
		float outerRadius = pow((float(i) + 1.0) * inv, 1.75);
		float2 sampleOffset = lerp(spiral * innerRadius, spiral * outerRadius, offsetDither);
		float3 pc = CORTAO_MUL(offsetTransform, float3(sampleOffset, 1.0));
		float2 sc = pc.xy;
#if CORTAO_PERSPECTIVE_PROJECTION
		sc /= pc.z;
#endif
		float2 dd = fragPixel - sc * float2(res);
		bool selected = (i == uint(_DebugSampleIndex));
		float r = selected ? 5.0 : 3.0;
		if (dot(dd, dd) < r * r) {
			bool off = any(sc < 0.0) || any(sc > 1.0);
			col = selected ? float3(1, 0.1, 0.1) : (off ? float3(1, 0, 1) : float3(0.1, 1, 0.2));
		}
	}
}

void DebugHUD(float2 fragPixel, inout float3 col) {
	uint2 res = DebugGetResolution();
	uint2 ppx = min(uint2(float2(_DebugProbeU, _DebugProbeV) * float2(res)), res - 1u);
	float4 sig = tex2Dfetch(DebugSignalSampler, int2(ppx));
	float4 st  = tex2Dfetch(DebugStateSampler,  int2(ppx));
	float4 bt  = tex2Dfetch(DebugBitsSampler,   int2(ppx));

	uint centerPacked = asuint(bt.x);
	uint samplePacked = asuint(bt.y);
	uint rtRead       = asuint(bt.z);
	uint wm           = uint(bt.w);
	uint rayBits      = wm & 0xFFFFu;
	uint mipMask      = (wm >> 16u) & 0xFFu;

	float S = float(_DebugHudScale);
	float2 o = float2(8.0, 8.0);
	float rowH = 8.0 * S;
	float col2 = 56.0 * S;
	float r = 0.0;

	// panel background
	if (fragPixel.x < 8.0 + 118.0 * S && fragPixel.y < 8.0 + 15.0 * rowH)
		col = lerp(col, float3(0, 0, 0), 0.55);

	DbgBitBoxes(fragPixel, o + float2(0, r * rowH), 6.0 * S, 16u, rayBits, float3(1, 1, 1), col);
	DbgPrintFloat(fragPixel, o + float2(100.0 * S, r * rowH), S, float(countbits(rayBits)), float3(1, 1, 1), col);
	r += 1.0;

	DbgBitBoxes(fragPixel, o + float2(0, r * rowH), 6.0 * S, 8u, mipMask, float3(0.3, 1, 0.5), col);
	DbgPrintFloat(fragPixel, o + float2(100.0 * S, r * rowH), S, float(mipMask), float3(0.3, 1, 0.5), col);
	r += 1.0;

	DbgPackedStrip(fragPixel, o + float2(0, r * rowH), 3.0 * S, centerPacked, col); r += 1.0;
	DbgPackedStrip(fragPixel, o + float2(0, r * rowH), 3.0 * S, samplePacked, col); r += 1.0;

	DbgBar(fragPixel, o + float2(0, r * rowH), 90.0 * S, 5.0 * S, st.y / 16.0, float3(1.0, 0.4, 0.2), col);
	DbgPrintFloat(fragPixel, o + float2(100.0 * S, r * rowH), S, st.y, float3(1.0, 0.4, 0.2), col); r += 1.0;

	DbgBar(fragPixel, o + float2(0, r * rowH), 90.0 * S, 5.0 * S, st.z / 16.0, float3(0.3, 0.7, 1.0), col);
	DbgPrintFloat(fragPixel, o + float2(100.0 * S, r * rowH), S, st.z, float3(0.3, 0.7, 1.0), col); r += 1.0;

	DbgBar(fragPixel, o + float2(0, r * rowH), 90.0 * S, 5.0 * S, st.w / 16.0, float3(0.3, 1.0, 0.4), col);
	DbgPrintFloat(fragPixel, o + float2(100.0 * S, r * rowH), S, st.w, float3(0.3, 1.0, 0.4), col); r += 1.0;

	DbgPrintFloat(fragPixel, o + float2(0, r * rowH), S, UnpackDepth(centerPacked), float3(1.0, 0.85, 0.3), col);
	DbgPrintFloat(fragPixel, o + float2(col2, r * rowH), S, UnpackDepth(samplePacked), float3(1.0, 0.55, 0.1), col);
	r += 1.0;

	DbgPrintFloat(fragPixel, o + float2(0, r * rowH), S, float(_DebugCh0), float3(0.6, 0.6, 0.6), col);
	DbgPrintFloat(fragPixel, o + float2(col2 * 0.5, r * rowH), S, sig.x, float3(1, 0.5, 0.5), col); r += 1.0;
	DbgPrintFloat(fragPixel, o + float2(0, r * rowH), S, float(_DebugCh1), float3(0.6, 0.6, 0.6), col);
	DbgPrintFloat(fragPixel, o + float2(col2 * 0.5, r * rowH), S, sig.y, float3(0.5, 1, 0.5), col); r += 1.0;
	DbgPrintFloat(fragPixel, o + float2(0, r * rowH), S, float(_DebugCh2), float3(0.6, 0.6, 0.6), col);
	DbgPrintFloat(fragPixel, o + float2(col2 * 0.5, r * rowH), S, sig.z, float3(0.5, 0.7, 1), col); r += 1.0;
	DbgPrintFloat(fragPixel, o + float2(0, r * rowH), S, float(_DebugCh3), float3(0.6, 0.6, 0.6), col);
	DbgPrintFloat(fragPixel, o + float2(col2 * 0.5, r * rowH), S, sig.w, float3(1, 1, 1), col); r += 1.0;

	DbgPrintFloat(fragPixel, o + float2(0, r * rowH), S, float(ppx.x), float3(0.8, 0.8, 0.2), col);
	DbgPrintFloat(fragPixel, o + float2(col2, r * rowH), S, float(ppx.y), float3(0.8, 0.8, 0.2), col);
	r += 1.0;
	DbgPrintFloat(fragPixel, o + float2(0, r * rowH), S, st.x, float3(0.9, 0.6, 1.0), col);
	DbgPrintFloat(fragPixel, o + float2(col2, r * rowH), S, float(_DebugSampleIndex), float3(0.9, 0.6, 1.0), col);
	r += 1.0;

	float rtMipDec = (rtRead != 0u) ? float(((rtRead >> 23u) & 0xFFu) - 127u) : -1.0;
	float rtOk = (rtRead != 0u && rtMipDec == float(_DebugRoundTripMip) &&
	             uint2((rtRead >> 11u) & 0x7FFu, rtRead & 0x7FFu) == ((ppx >> uint(_DebugRoundTripMip)) & 0x7FFu)) ? 1.0 : 0.0;
	DbgPrintFloat(fragPixel, o + float2(0, r * rowH), S, rtOk, rtOk > 0.5 ? float3(0, 1, 0) : float3(1, 0, 0), col);
	DbgPrintFloat(fragPixel, o + float2(col2, r * rowH), S, rtMipDec, float3(0.7, 0.9, 1.0), col);
}

/*
*
*  FINAL PASS
*
*/
float4 CORTAOPass(float4 position : SV_POSITION, float2 texcoord : TEXCOORD) : SV_TARGET {
	float3 colour = tex2D(ReShade::BackBuffer, texcoord).rgb;
	float  occ    = tex2D(OcclusionOutputSampler, texcoord).r;
	float3 applied = saturate(colour * occ);

	if (_DebugView == 0) return float4(applied, 1.0);

	float2 res = float2(DebugGetResolution());
	int2   px  = int2(texcoord * res);
	float2 frag = texcoord * res;

	float4 sig = tex2Dfetch(DebugSignalSampler, px);
	float4 st  = tex2Dfetch(DebugStateSampler,  px);
	float4 bt  = tex2Dfetch(DebugBitsSampler,   px);
	uint centerPacked = asuint(bt.x);
	uint rayBits = uint(bt.w) & 0xFFFFu;
	uint mipMask = (uint(bt.w) >> 16u) & 0xFFu;

	float3 outc = float3(0, 0, 0);

	if      (_DebugView == 1) outc = occ.xxx;
	else if (_DebugView == 2) outc = (1.0 - saturate(occ)).xxx;
	else if (_DebugView == 3) outc = (1.0 - float(countbits(rayBits)) / float(CORTAO_RAY_COUNT)).xxx;
	else if (_DebugView == 4) outc = saturate(sig.rgb);
	else if (_DebugView == 5) outc = saturate(DebugRange(sig.x)).xxx;
	else if (_DebugView == 6) outc = saturate(DebugRange(sig.y)).xxx;
	else if (_DebugView == 7) outc = saturate(DebugRange(sig.z)).xxx;
	else if (_DebugView == 8) outc = saturate(DebugRange(sig.w)).xxx;
	else if (_DebugView == 9) outc = DbgBad(sig.x) ? float3(1,0,1) : DebugHeat(DebugRange(sig.x));
	else if (_DebugView == 10) outc = DbgBad(sig.y) ? float3(1,0,1) : DebugHeat(DebugRange(sig.y));
	else if (_DebugView == 11) outc = DbgBad(sig.z) ? float3(1,0,1) : DebugHeat(DebugRange(sig.z));
	else if (_DebugView == 12) outc = DbgBad(sig.w) ? float3(1,0,1) : DebugHeat(DebugRange(sig.w));
	else if (_DebugView == 13) {
		// black = never ran, red = sky early-out, yellow = setup, cyan = loop done, green = written
		uint s = uint(st.x);
		outc = (s == 0u) ? float3(0,0,0) :
		       (s == 1u) ? float3(1,0,0) :
		       (s == 2u) ? float3(1,0.5,0) :
		       (s == 3u) ? float3(1,1,0) :
		       (s == 4u) ? float3(0,1,1) : float3(0,1,0);
	}
	else if (_DebugView == 14) outc = float3(st.y, st.z, st.w) / 16.0;
	else if (_DebugView == 15) outc = DebugHeat(st.w / 16.0);
	else if (_DebugView == 16) outc = DebugHeat(float(countbits(rayBits)) / 16.0);
	else if (_DebugView == 17) {
		bool bad = DbgBad(sig.x) || DbgBad(sig.y) || DbgBad(sig.z) || DbgBad(sig.w) ||
		           isnan(asfloat(centerPacked)) || isnan(asuint(bt.y) == 0u ? 0.0 : asfloat(asuint(bt.y)));
		outc = bad ? float3(1, 0, 1) : float3(0, 0.15, 0);
	}
	else if (_DebugView == 18) outc = (UnpackDepth(centerPacked) == 0.0) ? float3(1,1,1) : float3(0,0,0);
	else if (_DebugView == 19) outc = DebugHeat(saturate(UnpackDepth(centerPacked) / _FarPlane));
	else if (_DebugView == 20) outc = DecodeNormal(centerPacked) * 0.5 + 0.5;
	else if (_DebugView == 21) outc = DebugHeat(saturate(UnpackDepth(SamplePackedData(texcoord, float(_DebugShowMip))) / _FarPlane));
	else if (_DebugView == 22) outc = DecodeNormal(SamplePackedData(texcoord, float(_DebugShowMip))) * 0.5 + 0.5;
	else if (_DebugView == 23) outc = DebugHeat(float(countbits(mipMask)) / 8.0);
	else if (_DebugView == 24) outc = tex2Dfetch(NormalTexSampler, px).rgb;
	else if (_DebugView == 25) outc = DebugHeat(abs(length(LoadNormal(px)) - 1.0) * 10.0);
	else if (_DebugView == 26) outc = tex2D(ReShade::DepthBuffer, texcoord).xxx;
	else if (_DebugView == 27) outc = ReShade::GetLinearizedDepth(texcoord).xxx;
	else if (_DebugView == 28) {
		float L = ReShade::GetLinearizedDepth(texcoord);
		float R = tex2D(ReShade::DepthBuffer, texcoord).x;
		float asWritten = 1.0 / FMA(L, depthScale, depthOffset);
		float fromRaw   = 1.0 / FMA(R, depthScale, depthOffset);
		outc = float3(saturate(asWritten / _FarPlane), saturate(fromRaw / _FarPlane), saturate(L));
	}
	else if (_DebugView == 29) {
		uint rt = asuint(bt.z);
		if (rt == 0u) outc = float3(0, 0, 0);
		else {
			uint decMip = ((rt >> 23u) & 0xFFu) - 127u;
			uint2 decXY = uint2((rt >> 11u) & 0x7FFu, rt & 0x7FFu);
			uint2 expect = (uint2(px) >> uint(_DebugRoundTripMip)) & 0x7FFu;
			bool ok = (decMip == uint(_DebugRoundTripMip)) && all(decXY == expect);
			outc = ok ? float3(0, 0.6, 0) : float3(0.8, 0, 0);
		}
	}
	else if (_DebugView == 30) { outc = colour; DebugProbeOverlay(frag, outc); }
	else if (_DebugView == 31) { outc = float3(0.05, 0.05, 0.05); DebugHUD(frag, outc); }
	else if (_DebugView == 32) { outc = colour; DebugProbeOverlay(frag, outc); DebugHUD(frag, outc); }
	else if (_DebugView == 33) { outc = applied; DebugProbeOverlay(frag, outc); DebugHUD(frag, outc); }
	else if (_DebugView == 34) {
		outc = (texcoord.x < 0.5) ? applied : DebugHeat(DebugRange(sig.x));
		if (abs(texcoord.x - 0.5) < 0.0008) outc = float3(1, 1, 0);
	}

	return float4(saturate(outc), 1.0);
}

/*
*
*  RESHADE TECHNIQUES
*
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
	pass { // Final Pass
		VertexShader = PostProcessVS;
		PixelShader  = CORTAOPass;
	}
}

technique AriaFXCORTAO_Debug < ui_label = "AriaFX: CORTAO (Debug)"; ui_tooltip = "Adds a clear pass + storage round-trip pass. Use this while debugging."; > {
	pass { // Clear debug/output targets so unwritten pixels are obvious
		ComputeShader = CORTAODebugClearCS<8, 8>;
		DispatchSizeX = CEIL_DIV(BUFFER_WIDTH, 8);
		DispatchSizeY = CEIL_DIV(BUFFER_HEIGHT, 8);
	}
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
	pass { // Storage / mip round-trip pattern
		ComputeShader = CORTAORoundTripCS<8, 8>;
		DispatchSizeX = CEIL_DIV(BUFFER_WIDTH, 8);
		DispatchSizeY = CEIL_DIV(BUFFER_HEIGHT, 8);
		GenerateMipMaps = false;
	}
	pass { // Main Occlusion Pass
		ComputeShader = CORTAOMainOcclusionPassCS<WORKGROUP_SIZE, WORKGROUP_SIZE>;
		DispatchSizeX = CEIL_DIV(BUFFER_WIDTH, WORKGROUP_SIZE);
		DispatchSizeY = CEIL_DIV(BUFFER_HEIGHT, WORKGROUP_SIZE);
	}
	pass { // Final Pass
		VertexShader = PostProcessVS;
		PixelShader  = CORTAOPass;
	}
}

technique AriaFXCORTAO_DebugPrepassOnly < ui_label = "AriaFX: CORTAO (Debug - Prepass Only)"; ui_tooltip = "Runs only the normal + packed prepass. Use with the Mip Viewer / depth views."; > {
	pass {
		VertexShader = PostProcessVS;
		PixelShader  = NormalBuffer;
		RenderTarget = NormalTex;
	}
	pass {
		ComputeShader = CORTAOPrepassCS<8, 8>;
		DispatchSizeX = CEIL_DIV(BUFFER_WIDTH, 8);
		DispatchSizeY = CEIL_DIV(BUFFER_HEIGHT, 8);
		GenerateMipMaps = false;
	}
	pass {
		ComputeShader = CORTAORoundTripCS<8, 8>;
		DispatchSizeX = CEIL_DIV(BUFFER_WIDTH, 8);
		DispatchSizeY = CEIL_DIV(BUFFER_HEIGHT, 8);
		GenerateMipMaps = false;
	}
	pass {
		VertexShader = PostProcessVS;
		PixelShader  = CORTAOPass;
	}
}