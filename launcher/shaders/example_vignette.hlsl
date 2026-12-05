// An example pass: darkens the corners a little. Copy it to start your own shader (see README.txt), then add
// its file name to chain.txt.
float4 main(float4 pos : SV_POSITION, float2 uv : TEXCOORD0) : SV_TARGET {
    float3 c = src.Sample(linearClamp, uv).rgb;
    float2 d = uv - 0.5;
    float v = 1.0 - 0.35 * dot(d, d) * 2.0;
    return float4(c * v, 1);
}
