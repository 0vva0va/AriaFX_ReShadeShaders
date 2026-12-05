
#define FloatToUINT(f) asuint(f)
#define UINTToFloat(i) asfloat(i)
#define FMA(a, b, c) ((a) * (b) + (c))
#define CORTAO_MUL(a, b) mul(b, a) 
#define Unpack16(x) uint2(x & 0xFFFFu, x >> 16u)



#ifndef CORTAO_PERSPECTIVE_PROJECTION
	#define CORTAO_PERSPECTIVE_PROJECTION 0
#endif

#ifndef CORTAO_ORTHOGRAPHIC_PROJECTION
	#define CORTAO_ORTHOGRAPHIC_PROJECTION 0
#endif


#ifndef CORTAO_PACKED_NORMAL_BITS
	#define CORTAO_PACKED_NORMAL_BITS 10
#endif


static const float CORTAO_PI           = float(3.1415926535897932384626433832795);
static const float CORTAO_PI2          = float(6.283185307179586476925286766559);  //PI * 2.0
static const float CORTAO_GOLDEN_ANGLE = float(2.3999632297286533222315555066336); //PI * (3.0 - sqrt(5.0))



float UnpackDepth(uint packedData) {
	return asfloat(packedData);
}

float4 UnpackDepth4(uint4 packedData) {
	return asfloat(packedData);
}

uint2 GetResolution(uint packedResolution) {
	return Unpack16(packedResolution);
}





uint Seed(uint2 coords) {
	uint2 q = coords * uint2(1719413u*929u, 140473u*2467u*11u);
	return q.x ^ q.y;
}

uint Hash(uint n) {
    return n * (n ^ (n >> 15u));
}

uint2 Hash2(uint2 n) {
    return n * (n ^ (n >> 15u));
}



uint EncodeNormal(float3 normal, float2 dither) {
	uint bitsPerComponent = uint(CORTAO_PACKED_NORMAL_BITS / 2);
	
	uint componentMask = (1u << bitsPerComponent) - 1u;
	uint componentMax  = componentMask >> 1u;

	float2 encodedNormal = normal.xy * rsqrt(FMA(normal.z, 2.0, 2.0));
	 
	int2 values = int2(floor(FMA(encodedNormal, float2(componentMax, componentMax), dither)));

	return (uint(values.x) & componentMask) | ((uint(values.y) & componentMask) << bitsPerComponent);
}


float3 DecodeNormal(uint packedData) {
	uint bitsPerComponent = uint(CORTAO_PACKED_NORMAL_BITS / 2);
	
	uint componentMask = (1u << bitsPerComponent) - 1u;
	uint componentMax = componentMask >> 1u;

	uint bits = uint(32);
	
	int2 leftShift  = int2(bits - uint2(bitsPerComponent, bitsPerComponent * 2));
	int2 rightShift = int2(bits - bitsPerComponent, bits - bitsPerComponent);
	int2 values     = int2((int2(packedData, packedData) << leftShift) >> rightShift);

	float2 e = float2(values) * float(1.0 / float(componentMax));
	
	float z = FMA(-e.x, e.x, FMA(-e.y, e.y, 1.0));
	return float3(e * (2.0 * sqrt(z)), FMA(z, 2.0, -1.0));
}


/*
|
| FILTER PASS FUNCTIONS 
|
*/
#ifndef CORTAO_FILTER_BENT_NORMAL
	#define CORTAO_FILTER_BENT_NORMAL 0
#endif

#ifndef CORTAO_LARGE_FILTER
	#define CORTAO_LARGE_FILTER 0
#endif

#ifndef CORTAO_FILTER_SYMMETRY
	#define CORTAO_FILTER_SYMMETRY 0
#endif


int4 UnpackNormalX(uint4 packedData) {
	uint bits = uint(32);

	int normalBits = int(CORTAO_PACKED_NORMAL_BITS/2);
	
	return (int4(packedData) << (bits - normalBits)) >> (bits - normalBits);
}

int4 UnpackNormalY(uint4 packedData) {
	uint bits = uint(32);

	int normalBits = int(CORTAO_PACKED_NORMAL_BITS/2);
	
	return (int4(packedData) << (bits - normalBits*2)) >> (bits - normalBits);
}