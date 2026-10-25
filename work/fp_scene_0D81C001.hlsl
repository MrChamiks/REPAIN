/* fp_addr=0x02E66001, 17 instrs */struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
Texture2D    rsx_tex[16] : register(t0);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex[0].Sample(rsx_samp[0], ((input.tc0).xyzw).xy)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((r[0]).xyzw).xyz, ((float4(0,0,0,1)).xyzw).xyz)); r[2].x = _v.x; }
    { float4 _v = (float4)(rsx_tex[1].Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)((-((r[1]).xxxx)) * ((float4(1799.5,1800,0,0)).xxxx) + ((float4(1799.5,1800,0,0)).yyyy)); r[0].w = _v.w; }
    { float4 _v = (float4)(((float4(900,0,0,0)).xxxx) / ((r[0]).wwww).x); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((float4(150,2500,0.7,1)).wwww)); r[2].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xyzw) + (-((float4(150,2500,0.7,1)).xxxx))); r[2].w = _v.w; }
    { float4 _v = (float4)((-((r[0]).xyzw)) + ((r[2]).xxxx)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0,0,0,-0.5)).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)((-((r[0]).xyzw)) + ((float4(0,0,0,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) / ((float4(150,2500,0.7,1)).yyyy).x); _v = saturate(_v); r[0].w = _v.w; }
    { float4 _v = (float4)((r[2]).xyzw); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((r[2]).xyzw) + ((r[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((r[1]).xyzw) + ((r[0]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + (-((r[2]).xyzw))); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((float4(150,2500,0.7,1)).zzzz) + ((r[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(1,0,0,0)).xxxx); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}
