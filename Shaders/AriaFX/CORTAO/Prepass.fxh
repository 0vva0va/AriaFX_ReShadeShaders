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


#include "CORTAOBase.h"

#ifndef CORTAO_PERSPECTIVE_PROJECTION
	#define CORTAO_PERSPECTIVE_PROJECTION 0
#endif

#ifndef CORTAO_ORTHOGRAPHIC_PROJECTION
	#define CORTAO_ORTHOGRAPHIC_PROJECTION 0
#endif

#if CORTAO_PERSPECTIVE_PROJECTION && CORTAO_ORTHOGRAPHIC_PROJECTION
	#error "Please define exactly one of CORTAO_PERSPECTIVE_PROJECTION and CORTAO_ORTHOGRAPHIC_PROJECTION to 1"
#endif

#if !CORTAO_PERSPECTIVE_PROJECTION && !CORTAO_ORTHOGRAPHIC_PROJECTION
	#error "Please define exactly one of CORTAO_PERSPECTIVE_PROJECTION and CORTAO_ORTHOGRAPHIC_PROJECTION to 1"
#endif



float cortao_loadDepth(int2 pixelCoords);
float3 cortao_loadNormal(int2 pixelCoords);

void cortao_writePackedData(int2 pixelCoords, int mipLevel, uint data);


struct CORTAOPrepassParameters {
	uint packedResolution;
	float depthScale;
	float depthOffset;
	uint randomSeed;
	
	uint mipCount;
	uint _padding0;
	uint _padding1;
	uint _padding2;
};


void cortao_prepass(uint2 pixelCoords, CORTAOPrepassParameters params) {
	
	//check if our pixel is out-of-bounds and early out in that case
	uint2 resolution = cortao_getResolution(params.packedResolution);
	if(pixelCoords.x >= resolution.x || pixelCoords.y >= resolution.y) {
		return;
	}
	
	float depth = cortao_loadDepth(int2(pixelCoords));
	
	uint packedData = 0;
	
	float skyBoxDepth = float(params.depthScale < 0.0); //Handles both standard and inverted depth
	if(depth != skyBoxDepth) {
		
		//Calculate the linear depth
		#if CORTAO_PERSPECTIVE_PROJECTION
			float linearDepth = 1.0 / cortao_fma(depth, params.depthScale, params.depthOffset);
		#else
			float linearDepth = cortao_fma(depth, params.depthScale, params.depthOffset);
		#endif
		
		float3 normal = cortao_loadNormal(int2(pixelCoords)); 
		
		//Pack a spheremap encoded normal
		uint seed = cortao_hash(cortao_seed(pixelCoords) + params.randomSeed);
		float2 dither = float2(cortao_unpack16(seed)) * (1.0 / float(0xFFFFu));
		uint mask = (1 << CORTAO_PACKED_NORMAL_BITS) - 1;
		uint packedNormal = cortao_encodeNormal(normal, dither);
		
		//Merge the linear depth and the packed normal
		packedData = (float_to_uint(linearDepth) & ~mask) | (packedNormal & mask);
	}
	
	cortao_writePackedData(int2(pixelCoords), 0, packedData);

	for(int mipLevel = 1; mipLevel < 8; mipLevel++) {

		uint2 nextCoords = pixelCoords >> 1u;
		
		uint2 dither = uint2(params.randomSeed, params.randomSeed) >> uint2(mipLevel*2, mipLevel*2 + 1); 
		
		cortao_bool wrongPixel = cortao_bool(((pixelCoords.x ^ nextCoords.y ^ dither.x) | (pixelCoords.y ^ nextCoords.x ^ dither.y)) & 0x1u);

		pixelCoords = nextCoords;
		resolution = max(resolution >> 1u, 1u);

		if(any(cortao_bool4(mipLevel >= params.mipCount, wrongPixel, pixelCoords.x >= resolution.x, pixelCoords.y >= resolution.y))) {
			return;
		}
		
		cortao_writePackedData(int2(pixelCoords), mipLevel, packedData);
	}
}