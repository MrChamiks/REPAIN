/* fp_addr=0x02E42001, 3 instrs */struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
Texture2D   rsx_tex7 : register(t7);
Texture2D   rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float _rsx_shadow_cmp0(float reference, float depth) { return (float)(depth >= reference); }
float4 _rsx_shadow0(float3 coordinate) {
    float reference = floor(saturate(coordinate.z) * 16777215.0) / 16777215.0 - 0.001;
    uint width, height; rsx_tex0.GetDimensions(width, height);
    float2 size = float2(width, height);
    float2 uv = coordinate.xy;
    float2 position = uv * size - 0.5;
    float2 base = floor(position); float2 fraction = position - base;
    float d0 = rsx_tex0.SampleLevel(rsx_samp[0], (base + float2(0.5, 0.5)) / size, 0.0).r;
    float c0 = _rsx_shadow_cmp0(reference, d0);
    float d1 = rsx_tex0.SampleLevel(rsx_samp[0], (base + float2(1.5, 0.5)) / size, 0.0).r;
    float c1 = _rsx_shadow_cmp0(reference, d1);
    float d2 = rsx_tex0.SampleLevel(rsx_samp[0], (base + float2(0.5, 1.5)) / size, 0.0).r;
    float c2 = _rsx_shadow_cmp0(reference, d2);
    float d3 = rsx_tex0.SampleLevel(rsx_samp[0], (base + float2(1.5, 1.5)) / size, 0.0).r;
    float c3 = _rsx_shadow_cmp0(reference, d3);
    return (float4)lerp(lerp(c0, c1, fraction.x), lerp(c2, c3, fraction.x), fraction.y);
}
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(_rsx_shadow0(((input.tc1).xyzw).xyz / ((input.tc1).xyzw).w)); r[0].x = _v.x; }
    { float4 _v = (float4)((r[0]).xxxx); _v = saturate(_v); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(1,0,0,0)).xxxx); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}
