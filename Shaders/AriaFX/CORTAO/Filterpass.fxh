
#ifndef CORTAO_FILTER_BENT_NORMAL
	#define CORTAO_FILTER_BENT_NORMAL 0
#endif

#ifndef CORTAO_LARGE_FILTER
	#define CORTAO_LARGE_FILTER 0
#endif

#ifndef CORTAO_FILTER_SYMMETRY
	#define CORTAO_FILTER_SYMMETRY 0
#endif





uint4 GatherPackedData(float2 texCoords, int2 offset) {
	return packedDataBuffer.Gather(nearestBorderSampler, texCoords, offset); //requires SM6.7 for integer sampling
}


float4 GatherSSAO(float2 texCoords, int2 offset) {
	return ssaoBuffer.Gather(nearestBorderSampler, texCoords, offset);
}

//Output callback implementation
void WriteFilterOutput(int2 pixelCoords, float ssao) {
	outputBuffer[pixelCoords] = ssao;
}


// #if CORTAO_FILTER_BENT_NORMAL
// 	float4x4 GatherSSAO(float2 texCoords, int2 offset);
// 	void WriteFilterOutput(int2 pixelCoords, float4 ssao);
// #else
// 	float4 GatherSSAO(float2 texCoords, int2 offset);
// 	void WriteFilterOutput(int2 pixelCoords, float ssao);
// #endif





float depthSensitivity; // default 512 0-1024
float normalSensitivity; // default 128 0-512





float4 CalculateWeight(float4 depthMul, float4 deltaX, float4 deltaY, int4 centerNormalX, int4 centerNormalY, float normalErrorMul, uint4 packedData, int2 offset) {
	float4 sampleDepth = float4(FMA(UnpackDepth(packedData), depthMul, (-_FilterDepthSensitivity).xxxx));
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

void CORTAOFilterPass(uint2 threadCoords, CORTAOFilterPassParameters parameters) {
	uint2 resolution = GetResolution(parameters.packedResolution);
	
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

	float4 centerDepth = UnpackDepth(centerPackedData);
	float4 inverseCenterDepth = 1.0 / centerDepth;
	
	float4 deltaXInit = float4((centerDepth.xxww - centerDepth.yyzz) * inverseCenterDepth);
	float4 deltaYInit = float4((centerDepth.wzzw - centerDepth.xyyx) * inverseCenterDepth);
	
	CORTAOWeightParams weightParams;
	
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
    for(uint i = 0u; i < 4u; i++) {
		ssaoSum[i] *= inverseWeight[i];
	}
	
	uint4 coords = uint4(pixelCoords - 1u, pixelCoords);	
	uint2 outputCoordArray[4];
	outputCoordArray[0] = coords.xw;
	outputCoordArray[1] = coords.zw;
	outputCoordArray[2] = coords.zy;
	outputCoordArray[3] = coords.xy;

	[unroll] 
    for(uint i = 0u; i < 4u; i++) {
		uint2 outputCoords = outputCoordArray[i];
		
		if(centerPackedData[i] != 0u && outputCoords.x < resolution.x && outputCoords.y < resolution.y) {
			WriteFilterOutput(int2(outputCoords), ssaoSum[i]);
		}
	}
}