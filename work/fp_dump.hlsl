/* fp_addr=0x02E66401 vmoff=0xC2E66400 raw: 9E 00 17 00 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 1E 81 01 40 C8 00 1C 9D C8 00 00 01 C8 00 00 01 */
struct PSInput {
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
    { float4 _v = (float4)(rsx_tex[0].Sample(rsx_samp[0], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)((r[0]).xyzw); h[0].xyzw = _v.xyzw; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x02E66001 vmoff=0xC2E66000 raw: 8E 00 17 00 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 02 04 05 00 C8 00 1C 9D C8 02 00 01 C8 00 00 01 */
struct PSInput {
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

/* fp_addr=0x03777801 vmoff=0xC3777800 raw: BE 02 01 00 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 8A 00 17 00 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 */
struct PSInput {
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
    { float4 _v = (float4)((input.tc1).xyzw); r[1].xyzw = _v.xyzw; }
    { float4 _v = (float4)(rsx_tex[0].Sample(rsx_samp[0], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)((-((r[0]).xxxx)) * ((r[1]).xyzw) + ((r[1]).xyzw)); r[1].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((input.tc2).xyzw) * ((r[0]).xxxx) + ((r[1]).xyzw)); h[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)((h[0]).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[0]).zzzz)); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x03778001 vmoff=0xC3778000 raw: CE 04 01 00 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 07 7E 41 00 C4 08 1C 9D C8 00 00 01 C8 00 00 01 */
struct PSInput {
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
    { float4 _v = (float4)((input.tc2).xyzw); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((r[2]).zxzw);
      cc0.xy = _v.xy;
    }
    { float4 _v = (float4)(floor(abs((r[2]).zxzx))); r[0].zw = _v.zw; }
    { float4 _v = (float4)((r[0]).xyzw); r[1].w = _v.w; }
    { float4 _v = (float4)((r[0]).zzzz); r[0].x = _v.x; }
    { float4 _v = (float4)(-((r[0]).zzzz));
      float4 _p = (float4)((cc0).xxxx < (float4)0.0);
      r[0].x = (_p.x != 0.0) ? _v.x : r[0].x;
    }
    { float4 _v = (float4)(-((r[0]).xyzw));
      float4 _p = (float4)((cc0).yyyy < (float4)0.0);
      r[1].w = (_p.w != 0.0) ? _v.w : r[1].w;
    }
    { float4 _v = (float4)(((r[0]).xyzw) / ((r[1]).wwww).x); r[0].x = _v.x; }
    { float4 _v = (float4)((r[0]).xyzw);
      cc0.x = _v.x;
    }
    { float4 _v = (float4)(floor(abs((r[0]).xxxx))); h[2].w = _v.w; }
    { float4 _v = (float4)((h[2]).wwww); h[3].x = _v.x; }
    { float4 _v = (float4)((1.0 / ((r[2]).xyzw).x)); h[2].x = _v.x; }
    { float4 _v = (float4)(-((h[2]).wwww));
      float4 _p = (float4)((cc0).xxxx < (float4)0.0);
      h[3].x = (_p.x != 0.0) ? _v.x : h[3].x;
    }
    { float4 _v = (float4)(frac((r[0]).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((r[1]).wwww)); r[2].x = _v.x; }
    { float4 _v = (float4)((input.tc0).xxxy); r[2].zw = _v.zw; }
    { float4 _v = (float4)(floor(abs((r[2]).xxxx))); h[2].w = _v.w; }
    { float4 _v = (float4)((h[3]).xxxx); h[3].y = _v.y; }
    { float4 _v = (float4)((input.tc1).xyzw); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)((h[2]).wwww); h[3].x = _v.x; }
    { float4 _v = (float4)((r[2]).xxxx);
      cc0.w = _v.w;
    }
    { float4 _v = (float4)(-((h[2]).wwww));
      float4 _p = (float4)((cc0).wwww < (float4)0.0);
      h[3].x = (_p.x != 0.0) ? _v.x : h[3].x;
    }
    { float4 _v = (float4)((1.0 / ((r[2]).yyyy).x)); h[2].y = _v.y; }
    { float4 _v = (float4)(((h[2]).xxxy) * ((h[3]).xxxy)); h[2].zw = _v.zw; }
    { float4 _v = (float4)(((r[2]).zwzz) * ((h[2]).xyzw) + ((h[2]).zwzz)); r[1].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex[0].Sample(rsx_samp[0], ((r[1]).xyzw).xy)); r[1].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); h[0].xyzw = _v.xyzw; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D702001 vmoff=0xCD702000 raw: 1E 81 01 40 00 02 1C 9C C8 00 00 01 C8 00 00 01 00 00 3F 80 00 00 00 00 00 00 00 00 00 00 00 00 */
struct PSInput {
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
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((float4(1,0,0,0)).xxxx); h[0].xyzw = _v.xyzw; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x02E42001 vmoff=0xC2E42000 raw: A2 00 18 00 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 0E 80 81 40 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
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
float _rsx_shadow_cmp0(float reference, float depth) { return (float)(reference >= depth); }
float4 _rsx_shadow0(float3 coordinate) {
    float reference = saturate(coordinate.z);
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

/* fp_addr=0x03A12401 vmoff=0xC3A12400 raw: 1E 81 01 40 80 02 1C 9C C8 00 00 01 C8 00 00 01 00 00 00 00 00 00 3F 80 00 00 00 00 00 00 00 00 */
struct PSInput {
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
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((float4(0,1,0,0)).xxxy); h[0].xyzw = _v.xyzw; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x038B7801 vmoff=0xC38B7800 raw: 1E 7E 7E 00 C8 00 1C 9D C8 00 00 01 C8 00 00 01 1E 01 01 00 08 02 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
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
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((float4(1,0,0,0)).xyxx); r[0].xyzw = _v.xyzw; }
    float4 _o = r[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x038B7001 vmoff=0xC38B7000 raw: 1E 7E 7E 00 C8 00 1C 9D C8 00 00 01 C8 00 00 01 1E 01 01 00 08 02 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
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
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((float4(1,0,0,0)).xyxx); r[0].xyzw = _v.xyzw; }
    float4 _o = r[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x038B7401 vmoff=0xC38B7400 raw: 1E 7E 7E 00 C8 00 1C 9D C8 00 00 01 C8 00 00 01 1E 01 01 00 08 02 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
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
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((float4(1,0,0,0)).xyxx); r[0].xyzw = _v.xyzw; }
    float4 _o = r[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x02E66C01 vmoff=0xC2E66C00 raw: 1E 7E 7E 00 C8 00 1C 9D C8 00 00 01 C8 00 00 01 1E 01 01 00 80 02 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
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
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((float4(0,1,0,0)).xxxy); r[0].xyzw = _v.xyzw; }
    float4 _o = r[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D896801 vmoff=0xCD896800 raw: 9E 00 17 02 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 06 84 03 40 CE 00 1C 9D 00 02 10 00 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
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
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).wyzw) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[2].xy = _v.xy; }
    { float4 _v = (float4)(((h[2]).yyyy) * (((input.tc5 * _rsx_inv_w(input.position))).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[2]).xxxx)) * ((h[2]).xxxx) + ((float4(1,0,0,0)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)((-((h[2]).yyyy)) * ((h[2]).yyyy) + ((r[0]).xyzw)); r[2].w = _v.w; }
    { float4 _v = (float4)(rsqrt(abs(((r[2]).wwww).x))); r[0].y = _v.y; }
    { float4 _v = (float4)(((h[2]).xxxx) * (((input.tc2 * _rsx_inv_w(input.position))).xyzw) + (-((r[2]).xyzw))); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((((input.tc1 * _rsx_inv_w(input.position))).xyzw) / ((r[0]).yyyy).x); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((r[3]).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[1].zw = _v.zw; }
    { float4 _v = (float4)(-((r[1]).wwww)); r[3].z = _v.z; }
    { float4 _v = (float4)((r[1]).zzzz); r[3].w = _v.w; }
    { float4 _v = (float4)((input.tc6).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[3].xy = _v.xy; }
    { float4 _v = (float4)(float4(normalize(((h[2]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[3]).xyzw).xyz)); h[2].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[3]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[3]).xyzw).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[4]).xyzw).xyz)); _v = saturate(_v); h[4].x = _v.x; }
    { float4 _v = (float4)(((h[2]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[6].w = _v.w; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((h[6]).xyzw))); h[0].w = _v.w; }
    { float4 _v = (float4)((float4(0.0626667,0.0626667,0.103333,1)).xyzw); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[4]).xyzw).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[3]).xyzw).xyz)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex14.Sample(rsx_samp[14], (-((h[2]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(62.812,0,0,1)).xxxx) * ((float4(62.812,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((r[1]).wwww)); r[1].x = _v.x; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((h[0]).zzzz)); h[2].w = _v.w; }
    { float4 _v = (float4)((-((r[3]).xyzw)) + ((float4(0.93,0.84,0.61,1)).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).xyzw).x)); h[3].z = _v.z; }
    { float4 _v = (float4)(((h[2]).wwww) * ((r[3]).xyzw) + ((float4(0.0626667,0.0626667,0.103333,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((h[3]).zzzz)); h[5].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc0).xyzw).xy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[3]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[5]).xyzw) * ((float4(0.6612,0,0,1)).xxxx)); h[1].w = _v.w; }
    { float4 _v = (float4)(((h[1]).wwww) * ((h[0]).wwww) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((r[2]).xyzw); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D896001 vmoff=0xCD896000 raw: 9E 00 17 02 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 18 80 03 40 EE 00 1C 9C 00 02 10 00 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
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
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).wywy) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[0].zw = _v.zw; }
    { float4 _v = (float4)((-((h[0]).zzzz)) * ((h[0]).zzzz) + ((float4(1,0,0,0)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)((input.tc1).xyzw); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[0]).wwww)) * ((h[0]).wwww) + ((r[0]).wwww)); r[2].z = _v.z; }
    { float4 _v = (float4)(rsqrt(abs(((r[2]).zzzz).x))); h[1].z = _v.z; }
    { float4 _v = (float4)(((h[0]).wwww) * ((input.tc5).xyzw)); h[5].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).zzzz) * ((input.tc2).xyzw) + (-((h[5]).xyzw))); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc6).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[4]).xyzw).xyz)); h[2].w = _v.w; }
    { float4 _v = (float4)(((h[4]).xyzw) / ((h[1]).zzzz).x); h[5].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[2]).xyzw) + ((h[5]).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((h[2]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[0].z = _v.z; }
    { float4 _v = (float4)(((h[2]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[2].zw = _v.zw; }
    { float4 _v = (float4)((r[2]).zzzz); r[3].w = _v.w; }
    { float4 _v = (float4)(-((r[2]).wwww)); r[3].z = _v.z; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[3]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(40,0,0,1)).xxxx) * ((float4(40,0,0,1)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[3]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[3].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[3]).xyzw).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[3]).xyzw).xyz)); _v = saturate(_v); h[3].x = _v.x; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((h[0]).xyzw))); h[2].w = _v.w; }
    { float4 _v = (float4)(((h[2]).wwww) * ((r[0]).xyzw)); h[0].x = _v.x; }
    { float4 _v = (float4)(max(((h[0]).zzzz), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[2]).wwww) * ((r[0]).wwww)); r[2].x = _v.x; }
    { float4 _v = (float4)(log2(((h[3]).xyzw).x)); r[0].y = _v.y; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[2]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xxxx) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[2]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).wwww).x)); h[3].z = _v.z; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xxxx) * ((h[3]).zzzz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(0.5292,0,0,1)).xxxx) + ((h[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D895801 vmoff=0xCD895800 raw: 9E 00 17 02 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 18 80 03 40 EE 00 1C 9C 00 02 10 00 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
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
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).wywy) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[0].zw = _v.zw; }
    { float4 _v = (float4)((-((h[0]).zzzz)) * ((h[0]).zzzz) + ((float4(1,0,0,0)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(0.2,0.2,0.2,0.5)).xyzw) * ((float4(0.2,0.2,0.2,0.5)).wwww)) * 2.0; r[3].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[0]).xyzw)) * ((h[0]).xyzw) + ((r[1]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((input.tc5).xyzw)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).zzzz) * ((input.tc2).xyzw) + (-((h[3]).xyzw))); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsqrt(abs(((r[0]).wwww).x))); h[1].z = _v.z; }
    { float4 _v = (float4)(((h[2]).xyzw) / ((h[1]).zzzz).x); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[3]).xyzw) + ((h[4]).xyzw)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc6).xyzw); h[5].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[5]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[2].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((h[3]).xyzw).xyz), 1.0)); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[5]).xyzw).xyz, ((h[4]).xyzw).xyz)); h[4].w = _v.w; }
    { float4 _v = (float4)(((h[2]).xxxx) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[5].w = _v.w; }
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[1].zw = _v.zw; }
    { float4 _v = (float4)((r[1]).zzzz); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[1]).wwww)); r[0].y = _v.y; }
    { float4 _v = (float4)(((input.tc3).xxyz) + ((h[5]).xxyz)); r[1].yzw = _v.yzw; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].yw = _v.yw; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).ywzw).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((r[1]).yzww).xyz), 1.0)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[4]).xyzw).xyz, ((h[3]).xyzw).xyz)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[5]).xyzw))); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[1].z = _v.z; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[1]).zzzz) + (-((r[1]).zzzz))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[4]).xyzw), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[4]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[0]).xxxx)); h[5].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(1,0,0,0)).xxxx)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(log2(((h[0]).zzzz).x)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(1,0.204886,0.187,0.5)).xyzw) * 2.0; r[1].w = _v.w; }
    { float4 _v = (float4)(((r[1]).wwww) * ((float4(1,0.204886,0.187,0.5)).xyzw) + (-((r[1]).xyzw))); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(40,0,0,1)).xxxx) * ((float4(40,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0,0.0626831,0.103333,0)).yyzz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((r[1]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc7).xyzw).xy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[3]).xyzw) + ((r[1]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).wwww).x)); h[7].z = _v.z; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[5]).xyzw) * ((h[7]).zzzz)); h[5].w = _v.w; }
    { float4 _v = (float4)(((h[5]).xyzw) * ((float4(0.7,0,0,1)).xxxx)); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[3]).xyzw)) / 2.0; h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).wwww) * ((r[0]).xxxx) + ((h[2]).xyzw)) * 2.0; h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D860C01 vmoff=0xCD860C00 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 0E 02 02 00 C8 02 1C 9D FE 02 10 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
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
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)(((float4(0.893,0.879398,0.773338,0.5)).xyzw) * ((float4(0.893,0.879398,0.773338,0.5)).wwww)) * 2.0; r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[0]).zzzz) + (-((r[0]).zzzz))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc1).xyzw); h[7].xyz = _v.xyz; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(1,0,0,0)).xxxx)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[7]).xyzw).xyz)); h[3].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[6].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[6]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(max(((h[0]).xyzw), ((float4(0,0,0,0)).xxxx))); r[3].w = _v.w; }
    { float4 _v = (float4)(((r[0]).zwzz) + ((float4(0,0.5,0,0)).yyyy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)((float4(1,0.821305,0.658,0.2562)).xyzw) * 2.0; r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(((h[3]).zzzz) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[5].w = _v.w; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[6]).xyzw).xyz, ((h[4]).xyzw).xyz)); _v = saturate(_v); h[3].z = _v.z; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[6]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[0]).xxxx), ((h[5]).xyzw))); h[3].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(log2(((h[3]).zzzz).x)); r[0].y = _v.y; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[3]).xyzw)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[2]).wwww) * ((float4(0,0.867493,0.777161,0.506531)).yzww) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(12,0,0,1)).xxxx) * ((float4(12,0,0,1)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[2]).xyzw)); r[3].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[0]).xxxx)); h[5].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(1,0.821305,0.658,0.2562)).xyzw) + (-((r[1]).xyzw))); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc7).xyzw).xy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[3]).xyzw) + ((r[1]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[3]).wwww).x)); h[7].z = _v.z; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[5]).xyzw) * ((h[7]).zzzz)); h[5].w = _v.w; }
    { float4 _v = (float4)(((h[5]).xyzw) * ((float4(0.2,0,0,1)).xxxx)); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[3]).xyzw)) / 2.0; h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).wwww) * ((r[0]).xxxx) + ((h[2]).xyzw)) * 2.0; h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D861C01 vmoff=0xCD861C00 raw: 9E 02 17 04 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 2E 80 01 40 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
TextureCube rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
TextureCube rsx_tex3 : register(t3);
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
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc0).xyzw).xy)); r[1].xyzw = _v.xyzw; }
    { float4 _v = (float4)((saturate(input.col0)).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[2].xyz = _v.xyz; }
    { float4 _v = (float4)((-(((input.tc6 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc6 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].zw = _v.zw; }
    { float4 _v = (float4)(((r[1]).wwww) * ((h[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); r[2].w = _v.w; }
    { float4 _v = (float4)((input.tc3).xyzw); _v = saturate(_v); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(-((r[0]).wwww)); r[2].z = _v.z; }
    { float4 _v = (float4)(((h[3]).xyzw) + ((float4(-0.5,0,0,0)).xxxx)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((h[2]).xyzw)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[1].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[1]).xyzw).xy)); r[2].x = _v.x; }
    { float4 _v = (float4)((saturate(input.col1)).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((float4(2,0,0,0)).xxxx).xyz)); _v = saturate(_v); h[2].w = _v.w; }
    { float4 _v = (float4)((input.tc5).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[2]).wwww).x)); r[1].w = _v.w; }
    { float4 _v = (float4)(((h[2]).xyzw) * ((h[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((float4(16,0,0,0)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(dot(((input.tc4).xyzw).xyz, ((h[1]).xyzw).xyz)); h[4].z = _v.z; }
    { float4 _v = (float4)(exp2(((r[1]).wwww).x)); r[2].z = _v.z; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((float4(0.477143,0.245344,0.902,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).zzzz) * ((float4(0.477143,0.245344,0.902,1)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[4]).zzzz) * ((float4(0,0,0,10)).xyzw)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(min(((r[2]).xyzw), ((h[0]).wwww))); h[1].x = _v.x; }
    { float4 _v = (float4)(max(((h[4]).zzzz), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[1]).xxxx) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((h[1]).xxxx) + ((h[0]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], (-((input.tc5).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[0]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc2).xyzw); _v = saturate(_v); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], (((input.tc7 * _rsx_inv_w(input.position))).xyzw).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((h[2]).xyzw) + ((r[3]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(1,0,0,0)).xxxx); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D891001 vmoff=0xCD891000 raw: C6 00 3A 00 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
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
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc2 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc2 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((input.tc3).xyzw).xyz)); h[1].z = _v.z; }
    { float4 _v = (float4)(((h[1]).zzzz) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].x = _v.x; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[0]).xxxx))); h[1].w = _v.w; }
    { float4 _v = (float4)(max(((h[1]).zzzz), ((float4(0,0,0,0)).xxxx))); r[1].x = _v.x; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xxxx) * ((h[1]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[0]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).xyzw); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D85D001 vmoff=0xCD85D000 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 02 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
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
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[1].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[5].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((h[0]).xyzw))); h[5].w = _v.w; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[0]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[5]).zzzz), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[5]).wwww) * ((r[0]).wwww)); r[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[0]).wwww).x)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).zzzz) * ((float4(0,0.867493,0.777161,0.506531)).yzww) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(4,0,0,1)).xxxx) * ((float4(4,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((r[1]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(((h[5]).wwww) * ((r[0]).xxxx)); h[5].z = _v.z; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).wwww).x)); h[5].w = _v.w; }
    { float4 _v = (float4)(((h[5]).zzzz) * ((h[5]).xyzw)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(0.4,0,0,1)).xxxx) + ((h[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D86F401 vmoff=0xCD86F400 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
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
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc3).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[1].xy = _v.xy; }
    { float4 _v = (float4)((input.tc1).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[3]).xyzw).xyz)); h[1].x = _v.x; }
    { float4 _v = (float4)(((h[1]).xxxx) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc2).xyzw) + ((h[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[1]).xxxx), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[1]).xyzw).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[0]).xyzw))); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[2]).xyzw).xyz)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[0]).zzzz).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0,0.0626831,0.103333,0)).yyzz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(2,0,0,1)).xxxx) * ((float4(2,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((r[1]).wwww)); r[3].x = _v.x; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[0]).xxxx)); h[3].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[3]).xyzw).x)); r[1].x = _v.x; }
    { float4 _v = (float4)(((h[3]).wwww) * ((r[1]).xyzw)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((float4(0.8,0,0,1)).xxxx) + ((r[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D87F001 vmoff=0xCD87F000 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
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
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[1].zw = _v.zw; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[1].z = _v.z; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[1]).zwzz).xy)); r[2].x = _v.x; }
    { float4 _v = (float4)(((h[1]).zzzz) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(min(((r[2]).xxxx), ((h[0]).xyzw))); h[1].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(0.4876,0.4876,0.4876,0.38018)).xyzw) * ((float4(0.4876,0.4876,0.4876,0.38018)).wwww)) * 2.0; r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[1].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[4]).xyzw).xyz)); _v = saturate(_v); h[5].z = _v.z; }
    { float4 _v = (float4)(max(((h[1]).zzzz), ((float4(0,0,0,0)).xxxx))); r[1].w = _v.w; }
    { float4 _v = (float4)(((float4(1,1,1,0.5)).xyzw) * ((float4(1,1,1,0.5)).wwww)) * 2.0; r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[1]).xyzw) * ((r[1]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).zzzz) + (-((r[1]).zzzz))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[5]).zzzz).x)); r[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[2]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); h[6].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((h[6]).xyzw)); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(3,0,0,1)).xxxx) * ((float4(3,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((h[4]).xyzw) + ((h[4]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc7).xyzw).xy)); r[2].y = _v.y; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).yyyy) + (-((r[2]).yyyy))); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).wwww).x)); r[0].y = _v.y; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(((h[1]).xyzw) * ((r[0]).xxxx)); h[1].w = _v.w; }
    { float4 _v = (float4)(((h[1]).wwww) * ((r[0]).yyyy)); r[0].x = _v.x; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((float4(0.6612,0,0,1)).xxxx) + ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D87EC01 vmoff=0xCD87EC00 raw: C6 00 3A 00 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
TextureCube rsx_tex3 : register(t3);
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
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc2 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc2 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(0.997071,1,0.815,0.84298)).xyzw) * ((float4(0.997071,1,0.815,0.84298)).wwww)) * 2.0; r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((input.tc3).xyzw).xyz)); h[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc0).xyzw).xy)); r[1].z = _v.z; }
    { float4 _v = (float4)(((h[0]).xxxx) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[2].z = _v.z; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[2]).zzzz))); h[3].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).zzzz) + (-((r[1]).zzzz))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], (-((input.tc1).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[0]).xxxx), ((float4(0,0,0,0)).xxxx))); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0,1,0,0)).yyyy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc4).xyzw).xy)); r[3].y = _v.y; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((h[3]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[1]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0.87604,0.87604,0.87604,0.64464)).xyzw) * 2.0; r[2].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).wwww) * ((float4(0.87604,0.87604,0.87604,0.64464)).xyyz) + (-((r[1]).xyyz))); r[3].xzw = _v.xzw; }
    { float4 _v = (float4)(((r[3]).yyyy) * ((r[3]).xzww) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).xyzw); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D842401 vmoff=0xCD842400 raw: 46 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 02 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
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
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc6 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc6 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[1].z = _v.z; }
    { float4 _v = (float4)((input.tc3).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0.2,0,0,1)).xxxx); r[2].x = _v.x; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[2].zw = _v.zw; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xxxx) + ((float4(1,0,0,0)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[1].z = _v.z; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[1]).xyzw) + ((float4(0.2,0,0,1)).xxxx)); r[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[2]).zwzz).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(min(((r[0]).xyzw), ((h[0]).wwww))); h[4].x = _v.x; }
    { float4 _v = (float4)(((r[0]).zzzz) / ((r[1]).wwww).x); _v = saturate(_v); r[0].x = _v.x; }
    { float4 _v = (float4)((h[1]).xyzw); _v = saturate(_v); r[0].z = _v.z; }
    { float4 _v = (float4)((r[0]).zzzz) * 2.0; r[0].y = _v.y; }
    { float4 _v = (float4)((r[0]).xxxx) * 2.0; r[1].w = _v.w; }
    { float4 _v = (float4)((-((r[0]).yyyy)) + ((float4(3,0,0,0)).xxxx)); r[3].x = _v.x; }
    { float4 _v = (float4)(((h[1]).zzzz) * ((h[1]).zzzz)); r[3].w = _v.w; }
    { float4 _v = (float4)(((r[3]).wwww) * ((r[3]).xyzw)); r[3].x = _v.x; }
    { float4 _v = (float4)((-((r[1]).wwww)) + ((float4(3,0,0,0)).xxxx)); r[0].z = _v.z; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[0]).xyzw)); r[0].x = _v.x; }
    { float4 _v = (float4)(max(((h[1]).zzzz), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[0]).zzzz) + (-((r[3]).xyzw))); r[0].x = _v.x; }
    { float4 _v = (float4)(max(((r[0]).xxxx), ((float4(0,0,0,0)).xyzw))); r[1].w = _v.w; }
    { float4 _v = (float4)((float4(0.411765,0.411765,0.411765,1)).xyzw); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).wwww) * ((float4(1,0.2,0.2,1)).xyzw) + ((r[0]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.901,0.901,0.901,1)).xyzw) + ((r[0]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[4]).xxxx) * ((float4(0.199951,0.799805,0,0)).xxxx) + ((float4(0.199951,0.799805,0,0)).yyyy)); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((h[0]).wwww)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D83FC01 vmoff=0xCD83FC00 raw: 46 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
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
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc6 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc6 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[0].xy = _v.xy; }
    { float4 _v = (float4)((input.tc3).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[3]).xyzw).xyz)); h[0].z = _v.z; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(min(((r[0]).xxxx), ((h[0]).zzzz))); h[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.08,0.54,0,1)).yyyy)); r[0].y = _v.y; }
    { float4 _v = (float4)(((r[0]).yyyy) + ((float4(-0.5,0,0,0)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((input.tc2).xyzw) + ((h[3]).xyzw)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[2]).xyzw) * ((r[2]).wwww)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((input.tc5).xyzw) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((r[2]).xyzw).xyz, ((r[2]).xyzw).xyz)); r[2].w = _v.w; }
    { float4 _v = (float4)(float4(normalize(((h[1]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((r[2]).xyzw).xyz, ((h[1]).xyzw).xyz)); r[0].y = _v.y; }
    { float4 _v = (float4)((abs((r[0]).xyzw) > 0.0 ? ((r[0]).xyzw) / sqrt(abs(((r[2]).wwww).x)) : (float4)0.0)); r[0].y = _v.y; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[3]).xyzw).xyz)); r[1].z = _v.z; }
    { float4 _v = (float4)((-((r[0]).xyzw)) * ((r[0]).xyzw) + ((float4(1,0,0,0)).xxxx)); r[0].y = _v.y; }
    { float4 _v = (float4)((input.tc0).xxxy); r[0].zw = _v.zw; }
    { float4 _v = (float4)(((r[0]).zwzz) * ((float4(10,0,0,0)).xxxx)); r[2].xy = _v.xy; }
    { float4 _v = (float4)(rsqrt(abs(((r[0]).yyyy).x))); r[0].y = _v.y; }
    { float4 _v = (float4)((1.0 / ((r[0]).yyyy).x)); r[0].y = _v.y; }
    { float4 _v = (float4)(log2(((r[0]).yyyy).x)); r[0].y = _v.y; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((float4(200,15,0,1)).yyyy)); r[0].w = _v.w; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x));
      r[0].y = _v.y;
      cc0.y = r[0].y;
    }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((r[2]).xyzw).xy));
      float4 _p = (float4)((cc0).yyyy != (float4)0.0);
      r[0].z = (_p.z != 0.0) ? _v.z : r[0].z;
    }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[0]).zzzz)); r[2].x = _v.x; }
    { float4 _v = (float4)(((r[1]).zzzz) * ((float4(1.75,0.25,0,0)).xxxx) + ((float4(1.75,0.25,0,0)).yyyy)); _v = saturate(_v); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[2]).xyzw) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xxxx) * ((float4(0.43,0.297698,0.18232,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((float4(1,1,1,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((r[1]).zzzz), ((float4(0,0,0,0)).xyzw))); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[0]).wwww)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((h[2]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[2]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0,0,0,1)).xyzw); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((float4(0.12396,0.0801575,0.0552862,1)).xyzw) + ((r[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[0]).xxxx)); r[0].xyz = _v.xyz; }
    PSOutput _out;
    float4 _o0 = r[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = r[2];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D851401 vmoff=0xCD851400 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 02 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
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
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[1].z = _v.z; }
    { float4 _v = (float4)((input.tc3).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(3,0,0,1)).xxxx) * ((float4(3,0,0,1)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[1]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[0].xy = _v.xy; }
    { float4 _v = (float4)((input.tc1).xyzw); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[4]).xyzw).xyz)); h[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(((h[1]).wwww) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(min(((r[0]).xxxx), ((h[0]).zzzz))); h[3].w = _v.w; }
    { float4 _v = (float4)(((input.tc2).xyzw) + ((h[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[1]).xyzw), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc5).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((r[0]).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[4]).xyzw).xyz, ((h[0]).xyzw).xyz)); _v = saturate(_v); h[3].z = _v.z; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[0]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[3]).zzzz).x)); r[1].x = _v.x; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[0]).xxxx)); h[1].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xxxx) * ((r[2]).wwww)); r[0].y = _v.y; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[0]).yyyy).x)); r[0].x = _v.x; }
    { float4 _v = (float4)(((h[1]).wwww) * ((r[0]).xyzw)); r[0].x = _v.x; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((float4(0.5,0,0,1)).xxxx) + ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D844C01 vmoff=0xCD844C00 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 02 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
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
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[1].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[5].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((h[0]).xyzw))); h[5].w = _v.w; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[0]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[5]).zzzz), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[5]).wwww) * ((r[0]).wwww)); r[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[0]).wwww).x)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).zzzz) * ((float4(0,0.867493,0.777161,0.506531)).yzww) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(3,0,0,1)).xxxx) * ((float4(3,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((r[1]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(((h[5]).wwww) * ((r[0]).xxxx)); h[5].z = _v.z; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).wwww).x)); h[5].w = _v.w; }
    { float4 _v = (float4)(((h[5]).zzzz) * ((h[5]).xyzw)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(0.75,0,0,1)).xxxx) + ((h[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D845001 vmoff=0xCD845000 raw: 9E 00 17 02 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 18 80 03 40 EE 00 1C 9C 00 02 10 00 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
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
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).wywy) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[0].zw = _v.zw; }
    { float4 _v = (float4)((-((h[0]).zzzz)) * ((h[0]).zzzz) + ((float4(1,0,0,0)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)((input.tc1).xyzw); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[0]).wwww)) * ((h[0]).wwww) + ((r[0]).wwww)); r[2].z = _v.z; }
    { float4 _v = (float4)(rsqrt(abs(((r[2]).zzzz).x))); h[1].z = _v.z; }
    { float4 _v = (float4)(((h[0]).wwww) * ((input.tc5).xyzw)); h[5].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).zzzz) * ((input.tc2).xyzw) + (-((h[5]).xyzw))); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc6).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[4]).xyzw).xyz)); h[2].w = _v.w; }
    { float4 _v = (float4)(((h[4]).xyzw) / ((h[1]).zzzz).x); h[5].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[2]).xyzw) + ((h[5]).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((h[2]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[0].z = _v.z; }
    { float4 _v = (float4)(((h[2]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[2].zw = _v.zw; }
    { float4 _v = (float4)((r[2]).zzzz); r[3].w = _v.w; }
    { float4 _v = (float4)(-((r[2]).wwww)); r[3].z = _v.z; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[3]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(3,0,0,1)).xxxx) * ((float4(3,0,0,1)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[3]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[3].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[3]).xyzw).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[3]).xyzw).xyz)); _v = saturate(_v); h[3].x = _v.x; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((h[0]).xyzw))); h[2].w = _v.w; }
    { float4 _v = (float4)(((h[2]).wwww) * ((r[0]).xyzw)); h[0].x = _v.x; }
    { float4 _v = (float4)(max(((h[0]).zzzz), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[2]).wwww) * ((r[0]).wwww)); r[2].x = _v.x; }
    { float4 _v = (float4)(log2(((h[3]).xyzw).x)); r[0].y = _v.y; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[2]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xxxx) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[2]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).wwww).x)); h[3].z = _v.z; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xxxx) * ((h[3]).zzzz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(0.75,0,0,1)).xxxx) + ((h[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D83BC01 vmoff=0xCD83BC00 raw: AE 88 01 40 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 10 86 01 40 55 10 1C 9D C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
    float4 t3 : SV_TARGET3;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((input.tc1).xyzw); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)((h[4]).zzzz); h[3].w = _v.w; }
    { float4 _v = (float4)((input.tc0).xyzw); h[3].z = _v.z; }
    { float4 _v = (float4)(((h[3]).zwzz) * ((float4(3,0,0,1)).xxxx)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((h[3]).zwzz).xy)); r[3].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[3]).wywy) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[7].zw = _v.zw; }
    { float4 _v = (float4)((r[3]).xyzw); h[6].x = _v.x; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[4].xyzw = _v.xyzw; }
    { float4 _v = (float4)((saturate(input.col0)).xxxx); h[6].z = _v.z; }
    { float4 _v = (float4)(((r[4]).wywy) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[8].zw = _v.zw; }
    { float4 _v = (float4)(((r[3]).zzzz) * ((h[6]).zzzz)); h[6].y = _v.y; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((r[0]).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[4]).zzzz) * ((r[0]).xyzw)); h[2].w = _v.w; }
    { float4 _v = (float4)(((h[7]).zwzz) * ((h[6]).zzzz) + ((h[8]).zwzz)) / 2.0; h[3].xy = _v.xy; }
    { float4 _v = (float4)((-(((input.tc6 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc6 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[4].zw = _v.zw; }
    { float4 _v = (float4)(((r[0]).xxyz) + (-((float4(0.5,0.5,0.5,1)).xxyz))); r[2].yzw = _v.yzw; }
    { float4 _v = (float4)((-((h[3]).xxxx)) * ((h[3]).xxxx) + ((float4(1,0,0,0)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[3]).yyyy) * (((input.tc4 * _rsx_inv_w(input.position))).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[3]).yyyy)) * ((h[3]).yyyy) + ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(rsqrt(abs(((r[0]).wwww).x))); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[3]).xxxx) * (((input.tc3 * _rsx_inv_w(input.position))).xyzw) + (-((r[0]).xyzw))); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)((1.0 / ((r[0]).wwww).x)); r[0].w = _v.w; }
    { float4 _v = (float4)((r[1]).xyzw); r[1].xy = _v.xy; }
    { float4 _v = (float4)(((h[2]).wwww) * ((r[2]).yzww) + ((float4(0.5,0.5,0.5,1)).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)((float4)(((r[0]).xyzw) >  ((float4(0,0,0,0)).xxxx))); h[4].w = _v.w; }
    { float4 _v = (float4)((float4)(((r[0]).wwww) <  ((float4(0,0,0,0)).xxxx))); h[5].x = _v.x; }
    { float4 _v = (float4)(((h[4]).xyzw) + (-((h[5]).xxxx))); h[4].w = _v.w; }
    { float4 _v = (float4)(((h[4]).wwww) * (((input.tc2 * _rsx_inv_w(input.position))).xxyz) + ((r[0]).xxyz)); r[2].yzw = _v.yzw; }
    { float4 _v = (float4)(-((r[4]).wwww)); r[0].x = _v.x; }
    { float4 _v = (float4)(dot((((input.tc7 * _rsx_inv_w(input.position))).xyzw).xyz, (((input.tc7 * _rsx_inv_w(input.position))).xyzw).xyz)); r[0].w = _v.w; }
    { float4 _v = (float4)((r[4]).zzzz); r[0].y = _v.y; }
    { float4 _v = (float4)((abs(((input.tc7 * _rsx_inv_w(input.position))).xyzw) > 0.0 ? (((input.tc7 * _rsx_inv_w(input.position))).xyzw) / sqrt(abs(((r[0]).wwww).x)) : (float4)0.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[5].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((r[2]).yzww).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[6]).xxxy) + ((float4(-1,-0,0,0)).xxxy)); r[2].zw = _v.zw; }
    { float4 _v = (float4)(((h[6]).zzzz) * ((r[2]).zwzz) + ((float4(1,0,0,0)).xyxx)); h[3].xy = _v.xy; }
    { float4 _v = (float4)((h[4]).xxxy); _v = saturate(_v); h[5].zw = _v.zw; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((h[5]).zwzz).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + (-((h[2]).xyzw))); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[2]).xyzw)) * ((h[3]).xxxx) + ((h[3]).xxxx)); h[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((h[5]).zwzz).xy)); r[3].xz = _v.xz; }
    { float4 _v = (float4)(((r[3]).zzzz) * ((h[4]).xyzw) + ((h[2]).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex6.Sample(rsx_samp[6], ((h[3]).zwzz).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + (-((h[2]).xyzw))); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot((((input.tc5 * _rsx_inv_w(input.position))).xyzw).xyz, (((input.tc5 * _rsx_inv_w(input.position))).xyzw).xyz)); r[1].w = _v.w; }
    { float4 _v = (float4)(((h[3]).yyyy) * ((h[4]).xyzw) + ((h[2]).xyzw)); h[9].xyz = _v.xyz; }
    { float4 _v = (float4)((abs(((input.tc5 * _rsx_inv_w(input.position))).xyzw) > 0.0 ? (((input.tc5 * _rsx_inv_w(input.position))).xyzw) / sqrt(abs(((r[1]).wwww).x)) : (float4)0.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); r[4].y = _v.y; }
    { float4 _v = (float4)(((h[1]).xyzw) + ((h[2]).xyzw)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[2]).xyzw).xyz)) * 2.0; h[3].y = _v.y; }
    { float4 _v = (float4)(rsx_tex7.Sample(rsx_samp[7], (-((h[0]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((r[4]).yyyy), ((float4(0,0,0,0)).xxxx))); r[2].w = _v.w; }
    { float4 _v = (float4)((r[4]).yyyy); h[3].z = _v.z; }
    { float4 _v = (float4)(((r[4]).yyyy) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)((r[1]).xyzw); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[5]).xxxx), ((h[0]).xyzw))); h[0].w = _v.w; }
    { float4 _v = (float4)((-((h[0]).xyzw)) * ((h[3]).yyyy) + ((h[2]).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((h[1]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); h[3].w = _v.w; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[2]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[4]).xxxx) * ((h[2]).wwww)); h[6].z = _v.z; }
    { float4 _v = (float4)(max(((h[3]).xyzw), ((float4(0,0,0,0)).xxxx))); r[0].zw = _v.zw; }
    { float4 _v = (float4)(((r[3]).xyzw) + (-((h[6]).zzzz))); h[6].x = _v.x; }
    { float4 _v = (float4)(log2(((r[0]).wwww).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[9]).xyzw) * ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(18,0,0,1)).xxxx)); r[4].z = _v.z; }
    { float4 _v = (float4)((r[0]).zzzz); r[4].x = _v.x; }
    { float4 _v = (float4)(float4(1.0, ((r[4]).yxzz).y, ((r[4]).yxzz).y > 0.0 ? exp2(((r[4]).yxzz).w) : 0.0, 1.0)); r[4].yz = _v.yz; }
    { float4 _v = (float4)(((r[4]).yyyy) + ((float4(0.1,0,0,1)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[3]).zzzz) * ((h[6]).xyzw) + ((h[6]).zzzz)); h[8].x = _v.x; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[0]).wwww)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex8.Sample(rsx_samp[8], ((h[2]).xyzw).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((float4(0.1,0,0,1)).xxxx)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[4]).zzzz) * ((h[8]).xxxx)); h[1].w = _v.w; }
    { float4 _v = (float4)(((h[1]).xyzw) * ((h[0]).xyzw)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[8]).xxxx) * ((h[0]).xyzw) + ((h[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(0.35,0,0,1)).xxxx) + ((h[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0,1,0,0)).yyyy); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    float4 _o3 = h[8];
    _out.t3 = (_o3 == _o3) ? _o3 : (float4)0;
    return _out;
}

/* fp_addr=0x0D845001 vmoff=0xCD845000 raw: 9E 00 17 02 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 18 80 03 40 EE 00 1C 9C 00 02 10 00 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).wywy) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[0].zw = _v.zw; }
    { float4 _v = (float4)((-((h[0]).zzzz)) * ((h[0]).zzzz) + ((float4(1,0,0,0)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)((input.tc1).xyzw); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[0]).wwww)) * ((h[0]).wwww) + ((r[0]).wwww)); r[2].z = _v.z; }
    { float4 _v = (float4)(rsqrt(abs(((r[2]).zzzz).x))); h[1].z = _v.z; }
    { float4 _v = (float4)(((h[0]).wwww) * ((input.tc5).xyzw)); h[5].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).zzzz) * ((input.tc2).xyzw) + (-((h[5]).xyzw))); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc6).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[4]).xyzw).xyz)); h[2].w = _v.w; }
    { float4 _v = (float4)(((h[4]).xyzw) / ((h[1]).zzzz).x); h[5].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[2]).xyzw) + ((h[5]).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((h[2]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[0].z = _v.z; }
    { float4 _v = (float4)(((h[2]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[2].zw = _v.zw; }
    { float4 _v = (float4)((r[2]).zzzz); r[3].w = _v.w; }
    { float4 _v = (float4)(-((r[2]).wwww)); r[3].z = _v.z; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[3]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(3,0,0,1)).xxxx) * ((float4(3,0,0,1)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[3]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[3].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[3]).xyzw).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[3]).xyzw).xyz)); _v = saturate(_v); h[3].x = _v.x; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((h[0]).xyzw))); h[2].w = _v.w; }
    { float4 _v = (float4)(((h[2]).wwww) * ((r[0]).xyzw)); h[0].x = _v.x; }
    { float4 _v = (float4)(max(((h[0]).zzzz), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[2]).wwww) * ((r[0]).wwww)); r[2].x = _v.x; }
    { float4 _v = (float4)(log2(((h[3]).xyzw).x)); r[0].y = _v.y; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[2]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xxxx) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[2]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).wwww).x)); h[3].z = _v.z; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xxxx) * ((h[3]).zzzz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(0.75,0,0,1)).xxxx) + ((h[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D851001 vmoff=0xCD851000 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc3).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[1].xy = _v.xy; }
    { float4 _v = (float4)((input.tc1).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[3]).xyzw).xyz)); h[1].x = _v.x; }
    { float4 _v = (float4)(((h[1]).xxxx) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc2).xyzw) + ((h[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[1]).xxxx), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[1]).xyzw).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[0]).xyzw))); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[2]).xyzw).xyz)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[0]).zzzz).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0,0.0626831,0.103333,0)).yyzz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(3,0,0,1)).xxxx) * ((float4(3,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((r[1]).wwww)); r[3].x = _v.x; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[0]).xxxx)); h[3].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[3]).xyzw).x)); r[1].x = _v.x; }
    { float4 _v = (float4)(((h[3]).wwww) * ((r[1]).xyzw)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((float4(0.5,0,0,1)).xxxx) + ((r[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D843401 vmoff=0xCD843400 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 02 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[1].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[5].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((h[0]).xyzw))); h[5].w = _v.w; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[0]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[5]).zzzz), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[5]).wwww) * ((r[0]).wwww)); r[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[0]).wwww).x)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).zzzz) * ((float4(0,0.867493,0.777161,0.506531)).yzww) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(3,0,0,1)).xxxx) * ((float4(3,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((r[1]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(((h[5]).wwww) * ((r[0]).xxxx)); h[5].z = _v.z; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).wwww).x)); h[5].w = _v.w; }
    { float4 _v = (float4)(((h[5]).zzzz) * ((h[5]).xyzw)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(0.75,0,0,1)).xxxx) + ((h[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D851801 vmoff=0xCD851800 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 02 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[1].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[5].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((h[0]).xyzw))); h[5].w = _v.w; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[0]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[5]).zzzz), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[5]).wwww) * ((r[0]).wwww)); r[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[0]).wwww).x)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).zzzz) * ((float4(0,0.867493,0.777161,0.506531)).yzww) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(3,0,0,1)).xxxx) * ((float4(3,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((r[1]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(((h[5]).wwww) * ((r[0]).xxxx)); h[5].z = _v.z; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).wwww).x)); h[5].w = _v.w; }
    { float4 _v = (float4)(((h[5]).zzzz) * ((h[5]).xyzw)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(0.5,0,0,1)).xxxx) + ((h[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D851401 vmoff=0xCD851400 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 02 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[1].z = _v.z; }
    { float4 _v = (float4)((input.tc3).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(3,0,0,1)).xxxx) * ((float4(3,0,0,1)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[1]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[0].xy = _v.xy; }
    { float4 _v = (float4)((input.tc1).xyzw); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[4]).xyzw).xyz)); h[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(((h[1]).wwww) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(min(((r[0]).xxxx), ((h[0]).zzzz))); h[3].w = _v.w; }
    { float4 _v = (float4)(((input.tc2).xyzw) + ((h[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[1]).xyzw), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc5).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((r[0]).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[4]).xyzw).xyz, ((h[0]).xyzw).xyz)); _v = saturate(_v); h[3].z = _v.z; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[0]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[3]).zzzz).x)); r[1].x = _v.x; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[0]).xxxx)); h[1].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xxxx) * ((r[2]).wwww)); r[0].y = _v.y; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[0]).yyyy).x)); r[0].x = _v.x; }
    { float4 _v = (float4)(((h[1]).wwww) * ((r[0]).xyzw)); r[0].x = _v.x; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((float4(0.5,0,0,1)).xxxx) + ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D850401 vmoff=0xCD850400 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 02 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[1].z = _v.z; }
    { float4 _v = (float4)((input.tc3).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(9,0,0,1)).xxxx) * ((float4(9,0,0,1)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[1]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[0].xy = _v.xy; }
    { float4 _v = (float4)((input.tc1).xyzw); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[4]).xyzw).xyz)); h[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(((h[1]).wwww) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(min(((r[0]).xxxx), ((h[0]).zzzz))); h[3].w = _v.w; }
    { float4 _v = (float4)(((input.tc2).xyzw) + ((h[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[1]).xyzw), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc5).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((r[0]).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[4]).xyzw).xyz, ((h[0]).xyzw).xyz)); _v = saturate(_v); h[3].z = _v.z; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[0]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[3]).zzzz).x)); r[1].x = _v.x; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[0]).xxxx)); h[1].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xxxx) * ((r[2]).wwww)); r[0].y = _v.y; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[0]).yyyy).x)); r[0].x = _v.x; }
    { float4 _v = (float4)(((h[1]).wwww) * ((r[0]).xyzw)); r[0].x = _v.x; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((float4(7,0,0,1)).xxxx) + ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D892001 vmoff=0xCD892000 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 0E 02 02 00 C8 02 1C 9D FE 02 10 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)(((float4(0.26446,0.26446,0.26446,0.5)).xyzw) * ((float4(0.26446,0.26446,0.26446,0.5)).wwww)) * 2.0; r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[0]).zzzz) + (-((r[0]).zzzz))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc1).xyzw); h[7].xyz = _v.xyz; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(1,0,0,0)).xxxx)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[7]).xyzw).xyz)); h[3].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[6].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[6]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(max(((h[0]).xyzw), ((float4(0,0,0,0)).xxxx))); r[3].w = _v.w; }
    { float4 _v = (float4)(((r[0]).zwzz) + ((float4(0,0.5,0,0)).yyyy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)((float4(0.23966,0.23966,0.23966,0.5)).xyzw) * 2.0; r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(((h[3]).zzzz) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[5].w = _v.w; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[6]).xyzw).xyz, ((h[4]).xyzw).xyz)); _v = saturate(_v); h[3].z = _v.z; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[6]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[0]).xxxx), ((h[5]).xyzw))); h[3].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(log2(((h[3]).zzzz).x)); r[0].y = _v.y; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[3]).xyzw)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[2]).wwww) * ((float4(0,0.867493,0.777161,0.506531)).yzww) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(3,0,0,1)).xxxx) * ((float4(3,0,0,1)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[2]).xyzw)); r[3].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[0]).xxxx)); h[5].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.23966,0.23966,0.23966,0.5)).xyzw) + (-((r[1]).xyzw))); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc7).xyzw).xy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[3]).xyzw) + ((r[1]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[3]).wwww).x)); h[7].z = _v.z; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[5]).xyzw) * ((h[7]).zzzz)); h[5].w = _v.w; }
    { float4 _v = (float4)(((h[5]).xyzw) * ((float4(1,0,0,1)).xxxx)); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[3]).xyzw)) / 2.0; h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).wwww) * ((r[0]).xxxx) + ((h[2]).xyzw)) * 2.0; h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D866401 vmoff=0xCD866400 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc3).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[1].xy = _v.xy; }
    { float4 _v = (float4)((input.tc1).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[3]).xyzw).xyz)); h[1].x = _v.x; }
    { float4 _v = (float4)(((h[1]).xxxx) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc2).xyzw) + ((h[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[1]).xxxx), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[1]).xyzw).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[0]).xyzw))); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[2]).xyzw).xyz)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[0]).zzzz).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0,0.0626831,0.103333,0)).yyzz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(2,0,0,1)).xxxx) * ((float4(2,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((r[1]).wwww)); r[3].x = _v.x; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[0]).xxxx)); h[3].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[3]).xyzw).x)); r[1].x = _v.x; }
    { float4 _v = (float4)(((h[3]).wwww) * ((r[1]).xyzw)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((float4(1,0,0,1)).xxxx) + ((r[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D875801 vmoff=0xCD875800 raw: 9E 00 17 02 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 18 80 03 40 EE 00 1C 9C 00 02 10 00 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).wywy) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[0].zw = _v.zw; }
    { float4 _v = (float4)((-((h[0]).zzzz)) * ((h[0]).zzzz) + ((float4(1,0,0,0)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(1,1,1,0.5)).xyzw) * ((float4(1,1,1,0.5)).wwww)) * 2.0; r[3].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[0]).xyzw)) * ((h[0]).xyzw) + ((r[1]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((input.tc5).xyzw)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).zzzz) * ((input.tc2).xyzw) + (-((h[3]).xyzw))); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsqrt(abs(((r[0]).wwww).x))); h[1].z = _v.z; }
    { float4 _v = (float4)(((h[2]).xyzw) / ((h[1]).zzzz).x); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[3]).xyzw) + ((h[4]).xyzw)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc6).xyzw); h[5].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[5]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[2].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((h[3]).xyzw).xyz), 1.0)); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[5]).xyzw).xyz, ((h[4]).xyzw).xyz)); h[4].w = _v.w; }
    { float4 _v = (float4)(((h[2]).xxxx) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[5].w = _v.w; }
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[1].zw = _v.zw; }
    { float4 _v = (float4)((r[1]).zzzz); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[1]).wwww)); r[0].y = _v.y; }
    { float4 _v = (float4)(((input.tc3).xxyz) + ((h[5]).xxyz)); r[1].yzw = _v.yzw; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].yw = _v.yw; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).ywzw).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((r[1]).yzww).xyz), 1.0)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[4]).xyzw).xyz, ((h[3]).xyzw).xyz)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[5]).xyzw))); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[1].z = _v.z; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[1]).zzzz) + (-((r[1]).zzzz))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[4]).xyzw), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[4]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[0]).xxxx)); h[5].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(1,0,0,0)).xxxx)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(log2(((h[0]).zzzz).x)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0.33,0.133423,0.07953,0.6)).xyzw) * 2.0; r[1].w = _v.w; }
    { float4 _v = (float4)(((r[1]).wwww) * ((float4(0.33,0.133423,0.07953,0.6)).xyzw) + (-((r[1]).xyzw))); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(10.746,0,0,1)).xxxx) * ((float4(10.746,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0,0.0626831,0.103333,0)).yyzz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((r[1]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc7).xyzw).xy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[3]).xyzw) + ((r[1]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).wwww).x)); h[7].z = _v.z; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[5]).xyzw) * ((h[7]).zzzz)); h[5].w = _v.w; }
    { float4 _v = (float4)(((h[5]).xyzw) * ((float4(0.6612,0,0,1)).xxxx)); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[3]).xyzw)) / 2.0; h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).wwww) * ((r[0]).xxxx) + ((h[2]).xyzw)) * 2.0; h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D874801 vmoff=0xCD874800 raw: 9E 00 17 02 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 18 80 03 40 EE 00 1C 9C 00 02 10 00 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).wywy) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[0].zw = _v.zw; }
    { float4 _v = (float4)((-((h[0]).zzzz)) * ((h[0]).zzzz) + ((float4(1,0,0,0)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)((input.tc1).xyzw); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[0]).wwww)) * ((h[0]).wwww) + ((r[0]).wwww)); r[2].z = _v.z; }
    { float4 _v = (float4)(rsqrt(abs(((r[2]).zzzz).x))); h[1].z = _v.z; }
    { float4 _v = (float4)(((h[0]).wwww) * ((input.tc5).xyzw)); h[5].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).zzzz) * ((input.tc2).xyzw) + (-((h[5]).xyzw))); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc6).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[4]).xyzw).xyz)); h[2].w = _v.w; }
    { float4 _v = (float4)(((h[4]).xyzw) / ((h[1]).zzzz).x); h[5].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[2]).xyzw) + ((h[5]).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((h[2]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[0].z = _v.z; }
    { float4 _v = (float4)(((h[2]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[2].zw = _v.zw; }
    { float4 _v = (float4)((r[2]).zzzz); r[3].w = _v.w; }
    { float4 _v = (float4)(-((r[2]).wwww)); r[3].z = _v.z; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[3]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(10.746,0,0,1)).xxxx) * ((float4(10.746,0,0,1)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[3]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[3].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[3]).xyzw).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[3]).xyzw).xyz)); _v = saturate(_v); h[3].x = _v.x; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((h[0]).xyzw))); h[2].w = _v.w; }
    { float4 _v = (float4)(((h[2]).wwww) * ((r[0]).xyzw)); h[0].x = _v.x; }
    { float4 _v = (float4)(max(((h[0]).zzzz), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[2]).wwww) * ((r[0]).wwww)); r[2].x = _v.x; }
    { float4 _v = (float4)(log2(((h[3]).xyzw).x)); r[0].y = _v.y; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[2]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xxxx) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[2]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).wwww).x)); h[3].z = _v.z; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xxxx) * ((h[3]).zzzz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(0.6612,0,0,1)).xxxx) + ((h[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D891001 vmoff=0xCD891000 raw: C6 00 3A 00 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc2 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc2 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((input.tc3).xyzw).xyz)); h[1].z = _v.z; }
    { float4 _v = (float4)(((h[1]).zzzz) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].x = _v.x; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[0]).xxxx))); h[1].w = _v.w; }
    { float4 _v = (float4)(max(((h[1]).zzzz), ((float4(0,0,0,0)).xxxx))); r[1].x = _v.x; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xxxx) * ((h[1]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[0]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).xyzw); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D88E001 vmoff=0xCD88E000 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 02 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[1].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[1].zw = _v.zw; }
    { float4 _v = (float4)((input.tc6).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[2].w = _v.w; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[1]).zwzz).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(min(((r[0]).xyzw), ((h[0]).wwww))); h[0].x = _v.x; }
    { float4 _v = (float4)(max(((h[2]).xyzw), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[2]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((h[0]).xyzw)); r[0].x = _v.x; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D845801 vmoff=0xCD845800 raw: C6 00 3A 00 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc2 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc2 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((input.tc3).xyzw).xyz)); h[1].w = _v.w; }
    { float4 _v = (float4)(((h[1]).wwww) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].x = _v.x; }
    { float4 _v = (float4)(max(((h[1]).xyzw), ((float4(0,0,0,0)).yyyy))); r[1].w = _v.w; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[0]).xxxx))); h[1].z = _v.z; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((h[1]).zzzz)); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc4).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).xyzw); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D83A001 vmoff=0xCD83A000 raw: 9E 04 17 02 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 22 90 01 40 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
TextureCube rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
    float4 t3 : SV_TARGET3;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[2].xyzw = _v.xyzw; }
    { float4 _v = (float4)((saturate(input.col0)).xyzw); h[8].x = _v.x; }
    { float4 _v = (float4)(((r[2]).wyxz) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[9].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc1).xyzw).xy)); r[1].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[1]).wywy) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[8].zw = _v.zw; }
    { float4 _v = (float4)((input.tc1).xyzw); h[6].xy = _v.xy; }
    { float4 _v = (float4)(((h[8]).xyzw) * ((h[8]).xxxx) + ((h[9]).xxxy)) / 2.0; h[2].zw = _v.zw; }
    { float4 _v = (float4)((-((h[2]).zzzz)) * ((h[2]).zzzz) + ((float4(1,0,0,0)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)((-((h[2]).xyzw)) * ((h[2]).xyzw) + ((r[1]).xyzw)); r[2].w = _v.w; }
    { float4 _v = (float4)((r[1]).xxxx); h[3].z = _v.z; }
    { float4 _v = (float4)(((h[2]).wwww) * (((input.tc4 * _rsx_inv_w(input.position))).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(rsqrt(abs(((r[2]).wwww).x))); r[1].x = _v.x; }
    { float4 _v = (float4)(((r[1]).zzzz) * ((h[8]).xxxx)); h[3].w = _v.w; }
    { float4 _v = (float4)((1.0 / ((r[1]).xyzw).x)); r[4].y = _v.y; }
    { float4 _v = (float4)(dot((((input.tc7 * _rsx_inv_w(input.position))).xyzw).xyz, (((input.tc7 * _rsx_inv_w(input.position))).xyzw).xyz)); r[1].x = _v.x; }
    { float4 _v = (float4)((float4)(((r[4]).yyyy) >  ((float4(0,0,0,0)).xxxx))); h[2].w = _v.w; }
    { float4 _v = (float4)((float4)(((r[4]).yyyy) <  ((float4(0,0,0,0)).xxxx))); h[9].x = _v.x; }
    { float4 _v = (float4)(((h[2]).zzzz) * (((input.tc3 * _rsx_inv_w(input.position))).xyzw) + (-((r[0]).xyzw))); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[2]).xyzw) + (-((h[9]).xxxx))); h[2].w = _v.w; }
    { float4 _v = (float4)(dot((((input.tc5 * _rsx_inv_w(input.position))).xyzw).xyz, (((input.tc5 * _rsx_inv_w(input.position))).xyzw).xyz)); r[0].w = _v.w; }
    { float4 _v = (float4)((abs(((input.tc7 * _rsx_inv_w(input.position))).xyzw) > 0.0 ? (((input.tc7 * _rsx_inv_w(input.position))).xyzw) / sqrt(abs(((r[1]).xyzw).x)) : (float4)0.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)((-(((input.tc6 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc6 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[3].zw = _v.zw; }
    { float4 _v = (float4)((r[3]).zzzz); r[4].w = _v.w; }
    { float4 _v = (float4)(-((r[3]).wwww)); r[4].z = _v.z; }
    { float4 _v = (float4)(((h[2]).wwww) * (((input.tc2 * _rsx_inv_w(input.position))).xyzw) + ((r[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[4]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[4].zw = _v.zw; }
    { float4 _v = (float4)((abs(((input.tc5 * _rsx_inv_w(input.position))).xyzw) > 0.0 ? (((input.tc5 * _rsx_inv_w(input.position))).xyzw) / sqrt(abs(((r[0]).wwww).x)) : (float4)0.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[2]).xyzw) + ((h[1]).xyzw)); h[7].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((h[0]).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[0]).xyzw).xyz)); r[3].y = _v.y; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[4]).zwzz).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)) * 2.0; h[0].w = _v.w; }
    { float4 _v = (float4)((-((h[0]).xyzw)) * ((h[0]).wwww) + ((h[1]).xyzw)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).yyyy) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[0]).xyzw))); h[0].w = _v.w; }
    { float4 _v = (float4)((r[3]).yyyy); h[4].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((h[7]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[4].w = _v.w; }
    { float4 _v = (float4)(((h[3]).xyzw) + ((float4(-1,-0,0,0)).xxxy)); r[3].zw = _v.zw; }
    { float4 _v = (float4)(((h[6]).xxxy) * ((float4(3,0,0,1)).xxxx)); r[4].zw = _v.zw; }
    { float4 _v = (float4)(((h[8]).xxxx) * ((r[3]).zwzz) + ((float4(0,1,0,0)).yzzw)); h[6].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((r[4]).zwzz).xy)); r[1].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[1]).xyzw) + (-((float4(0.598,0.488931,0.379132,1)).xyzw))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).zzzz) * ((r[1]).xyzw)); h[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex6.Sample(rsx_samp[6], ((h[1]).xyzw).xyz)); r[4].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[1]).wwww) * ((r[1]).xyzw) + ((float4(0.598,0.488931,0.379132,1)).xyzw)); h[5].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc1).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + (-((h[5]).xyzw))); h[7].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], (-((h[0]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((r[3]).yyyy), ((float4(0,0,0,0)).xxxx))); r[1].w = _v.w; }
    { float4 _v = (float4)(((h[6]).yyyy) * ((h[7]).xyzw) + ((h[5]).xyzw)); h[7].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[4]).xyzw), ((float4(0,0,0,0)).xxxx))); r[2].zw = _v.zw; }
    { float4 _v = (float4)(((h[0]).wwww) * ((r[1]).wwww)); r[2].y = _v.y; }
    { float4 _v = (float4)(log2(((r[2]).wwww).x)); r[0].z = _v.z; }
    { float4 _v = (float4)(((r[2]).yyyy) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[7]).xyzw) * ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[1]).xyzw)) * ((h[6]).xxxx) + ((h[6]).xxxx)); h[4].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((float4(18,0,0,1)).xxxx)); r[3].z = _v.z; }
    { float4 _v = (float4)(((r[4]).xyzw) * ((float4(0.1,0,0,1)).xxxx)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[2]).zzzz); r[3].x = _v.x; }
    { float4 _v = (float4)(float4(1.0, ((r[3]).yxzz).y, ((r[3]).yxzz).y > 0.0 ? exp2(((r[3]).yxzz).w) : 0.0, 1.0)); r[3].yz = _v.yz; }
    { float4 _v = (float4)(((r[3]).yyyy) + ((float4(0.1,0,0,1)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((h[4]).wwww)); h[6].x = _v.x; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[0]).wwww)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).zzzz) * ((h[6]).xxxx)); h[1].w = _v.w; }
    { float4 _v = (float4)(((h[1]).xyzw) * ((h[0]).xyzw)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[6]).xxxx) * ((h[0]).xyzw) + ((h[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(0.35,0,0,1)).xxxx) + ((h[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0,1,0,0)).yyyy); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    float4 _o3 = h[8];
    _out.t3 = (_o3 == _o3) ? _o3 : (float4)0;
    return _out;
}

/* fp_addr=0x0D844C01 vmoff=0xCD844C00 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 02 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
TextureCube rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[1].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[5].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((h[0]).xyzw))); h[5].w = _v.w; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[0]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[5]).zzzz), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[5]).wwww) * ((r[0]).wwww)); r[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[0]).wwww).x)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).zzzz) * ((float4(0,0.867493,0.777161,0.506531)).yzww) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(3,0,0,1)).xxxx) * ((float4(3,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((r[1]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(((h[5]).wwww) * ((r[0]).xxxx)); h[5].z = _v.z; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).wwww).x)); h[5].w = _v.w; }
    { float4 _v = (float4)(((h[5]).zzzz) * ((h[5]).xyzw)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(0.75,0,0,1)).xxxx) + ((h[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D851001 vmoff=0xCD851000 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
TextureCube rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc3).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[1].xy = _v.xy; }
    { float4 _v = (float4)((input.tc1).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[3]).xyzw).xyz)); h[1].x = _v.x; }
    { float4 _v = (float4)(((h[1]).xxxx) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc2).xyzw) + ((h[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[1]).xxxx), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[1]).xyzw).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[0]).xyzw))); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[2]).xyzw).xyz)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[0]).zzzz).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0,0.0626831,0.103333,0)).yyzz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(3,0,0,1)).xxxx) * ((float4(3,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((r[1]).wwww)); r[3].x = _v.x; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[0]).xxxx)); h[3].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[3]).xyzw).x)); r[1].x = _v.x; }
    { float4 _v = (float4)(((h[3]).wwww) * ((r[1]).xyzw)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((float4(0.5,0,0,1)).xxxx) + ((r[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D843401 vmoff=0xCD843400 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 02 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
TextureCube rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[1].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[5].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((h[0]).xyzw))); h[5].w = _v.w; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[0]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[5]).zzzz), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[5]).wwww) * ((r[0]).wwww)); r[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[0]).wwww).x)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).zzzz) * ((float4(0,0.867493,0.777161,0.506531)).yzww) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(3,0,0,1)).xxxx) * ((float4(3,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((r[1]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(((h[5]).wwww) * ((r[0]).xxxx)); h[5].z = _v.z; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).wwww).x)); h[5].w = _v.w; }
    { float4 _v = (float4)(((h[5]).zzzz) * ((h[5]).xyzw)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(0.75,0,0,1)).xxxx) + ((h[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D813801 vmoff=0xCD813800 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 0E 02 02 00 C8 02 1C 9D FE 02 10 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
TextureCube rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)(((float4(1,0.51482,0.32,0.5)).xyzw) * ((float4(1,0.51482,0.32,0.5)).wwww)) * 2.0; r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[0]).zzzz) + (-((r[0]).zzzz))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc1).xyzw); h[7].xyz = _v.xyz; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(1,0,0,0)).xxxx)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[7]).xyzw).xyz)); h[3].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[6].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[6]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(max(((h[0]).xyzw), ((float4(0,0,0,0)).xxxx))); r[3].w = _v.w; }
    { float4 _v = (float4)(((r[0]).zwzz) + ((float4(0,0.5,0,0)).yyyy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)((float4(1,0.728333,0.185,0.5)).xyzw) * 2.0; r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(((h[3]).zzzz) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[5].w = _v.w; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[6]).xyzw).xyz, ((h[4]).xyzw).xyz)); _v = saturate(_v); h[3].z = _v.z; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[6]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[0]).xxxx), ((h[5]).xyzw))); h[3].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(log2(((h[3]).zzzz).x)); r[0].y = _v.y; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[3]).xyzw)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[2]).wwww) * ((float4(0,0.867493,0.777161,0.506531)).yzww) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(17.358,0,0,1)).xxxx) * ((float4(17.358,0,0,1)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[2]).xyzw)); r[3].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[0]).xxxx)); h[5].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(1,0.728333,0.185,0.5)).xyzw) + (-((r[1]).xyzw))); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc7).xyzw).xy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[3]).xyzw) + ((r[1]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[3]).wwww).x)); h[7].z = _v.z; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[5]).xyzw) * ((h[7]).zzzz)); h[5].w = _v.w; }
    { float4 _v = (float4)(((h[5]).xyzw) * ((float4(0.5292,0,0,1)).xxxx)); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[3]).xyzw)) / 2.0; h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).wwww) * ((r[0]).xxxx) + ((h[2]).xyzw)) * 2.0; h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D813401 vmoff=0xCD813400 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
TextureCube rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc3).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[1].xy = _v.xy; }
    { float4 _v = (float4)((input.tc1).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[3]).xyzw).xyz)); h[1].x = _v.x; }
    { float4 _v = (float4)(((h[1]).xxxx) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc2).xyzw) + ((h[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[1]).xxxx), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[1]).xyzw).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[0]).xyzw))); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[2]).xyzw).xyz)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[0]).zzzz).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0,0.0626831,0.103333,0)).yyzz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(2.5,0,0,1)).xxxx) * ((float4(2.5,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((r[1]).wwww)); r[3].x = _v.x; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[0]).xxxx)); h[3].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[3]).xyzw).x)); r[1].x = _v.x; }
    { float4 _v = (float4)(((h[3]).wwww) * ((r[1]).xyzw)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((float4(1.5,0,0,1)).xxxx) + ((r[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D7FE001 vmoff=0xCD7FE000 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
TextureCube rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[1].zw = _v.zw; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[1].z = _v.z; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[1]).zwzz).xy)); r[2].x = _v.x; }
    { float4 _v = (float4)(((h[1]).zzzz) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(min(((r[2]).xxxx), ((h[0]).xyzw))); h[1].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(0.77686,0.302502,0.138281,0.4876)).xyzw) * ((float4(0.77686,0.302502,0.138281,0.4876)).wwww)) * 2.0; r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[1].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[4]).xyzw).xyz)); _v = saturate(_v); h[5].z = _v.z; }
    { float4 _v = (float4)(max(((h[1]).zzzz), ((float4(0,0,0,0)).xxxx))); r[1].w = _v.w; }
    { float4 _v = (float4)(((float4(0.936,0.690077,0.303264,0.90908)).xyzw) * ((float4(0.936,0.690077,0.303264,0.90908)).wwww)) * 2.0; r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[1]).xyzw) * ((r[1]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).zzzz) + (-((r[1]).zzzz))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[5]).zzzz).x)); r[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[2]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); h[6].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((h[6]).xyzw)); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(6,0,0,1)).xxxx) * ((float4(6,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((h[4]).xyzw) + ((h[4]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc7).xyzw).xy)); r[2].y = _v.y; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).yyyy) + (-((r[2]).yyyy))); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).wwww).x)); r[0].y = _v.y; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(((h[1]).xyzw) * ((r[0]).xxxx)); h[1].w = _v.w; }
    { float4 _v = (float4)(((h[1]).wwww) * ((r[0]).yyyy)); r[0].x = _v.x; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((float4(0.6,0,0,1)).xxxx) + ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D815001 vmoff=0xCD815000 raw: C6 00 3A 00 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
TextureCube rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc2 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc2 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((input.tc3).xyzw).xyz)); h[1].z = _v.z; }
    { float4 _v = (float4)(((h[1]).zzzz) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].x = _v.x; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[0]).xxxx))); h[1].w = _v.w; }
    { float4 _v = (float4)(max(((h[1]).zzzz), ((float4(0,0,0,0)).xxxx))); r[1].x = _v.x; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xxxx) * ((h[1]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[0]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).xyzw); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D7CD001 vmoff=0xCD7CD000 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 02 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
TextureCube rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[1].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[1].zw = _v.zw; }
    { float4 _v = (float4)((input.tc6).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[2].w = _v.w; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[1]).zwzz).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(min(((r[0]).xyzw), ((h[0]).wwww))); h[0].x = _v.x; }
    { float4 _v = (float4)(max(((h[2]).xyzw), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[2]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((h[0]).xyzw)); r[0].x = _v.x; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D7BB001 vmoff=0xCD7BB000 raw: C6 00 3A 00 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
TextureCube rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
TextureCube rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc2 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc2 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(1,1,1,0.5)).xyzw) * ((float4(1,1,1,0.5)).wwww)) * 2.0; r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((input.tc3).xyzw).xyz)); h[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc0).xyzw).xy)); r[1].z = _v.z; }
    { float4 _v = (float4)(((h[0]).xxxx) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[2].z = _v.z; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[2]).zzzz))); h[3].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).zzzz) + (-((r[1]).zzzz))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], (-((input.tc1).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[0]).xxxx), ((float4(0,0,0,0)).xxxx))); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0,1,0,0)).yyyy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc4).xyzw).xy)); r[3].y = _v.y; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((h[3]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[1]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0.42504,0.46,0.436495,0.8)).xyzw) * 2.0; r[2].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).wwww) * ((float4(0.42504,0.46,0.436495,0.8)).xyyz) + (-((r[1]).xyyz))); r[3].xzw = _v.xzw; }
    { float4 _v = (float4)(((r[3]).yyyy) * ((r[3]).xzww) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).xyzw); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D815001 vmoff=0xCD815000 raw: C6 00 3A 00 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
TextureCube rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
TextureCube rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc2 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc2 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((input.tc3).xyzw).xyz)); h[1].z = _v.z; }
    { float4 _v = (float4)(((h[1]).zzzz) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].x = _v.x; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[0]).xxxx))); h[1].w = _v.w; }
    { float4 _v = (float4)(max(((h[1]).zzzz), ((float4(0,0,0,0)).xxxx))); r[1].x = _v.x; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xxxx) * ((h[1]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[0]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).xyzw); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D7DD801 vmoff=0xCD7DD800 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 04 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
TextureCube rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[2].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[2].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(1,1,1,0.5)).xyzw) * ((float4(1,1,1,0.5)).wwww)) * 2.0; r[3].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc6).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)(((r[2]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[2].xy = _v.xy; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(0,10,0,0)).yyyy)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[2]).xyzw).xy)); r[2].x = _v.x; }
    { float4 _v = (float4)(min(((r[2]).xxxx), ((h[0]).xyzw))); h[7].w = _v.w; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[4]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[0].x = _v.x; }
    { float4 _v = (float4)(max(((h[0]).xxxx), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[0]).zzzz) + (-((r[0]).zzzz))); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(0.28926,0.263932,0.260913,0.8)).xyzw) * ((float4(0.28926,0.263932,0.260913,0.8)).wwww)) * 2.0; r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((h[7]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[4]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[2]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[3]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).xyzw) + ((r[2]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc7).xyzw).xy)); r[2].y = _v.y; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).yyyy) + (-((r[2]).yyyy))); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[1].z = _v.z; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[0]).xyzw) + ((r[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[1]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D7A2401 vmoff=0xCD7A2400 raw: 9E 00 17 02 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 18 80 03 40 EE 00 1C 9C 00 02 10 00 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
TextureCube rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).wywy) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[0].zw = _v.zw; }
    { float4 _v = (float4)((-((h[0]).zzzz)) * ((h[0]).zzzz) + ((float4(1,0,0,0)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)((input.tc1).xyzw); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[0]).wwww)) * ((h[0]).wwww) + ((r[0]).wwww)); r[2].z = _v.z; }
    { float4 _v = (float4)(rsqrt(abs(((r[2]).zzzz).x))); h[1].z = _v.z; }
    { float4 _v = (float4)(((h[0]).wwww) * ((input.tc5).xyzw)); h[5].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).zzzz) * ((input.tc2).xyzw) + (-((h[5]).xyzw))); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc6).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[4]).xyzw).xyz)); h[2].w = _v.w; }
    { float4 _v = (float4)(((h[4]).xyzw) / ((h[1]).zzzz).x); h[5].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[2]).xyzw) + ((h[5]).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((h[2]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[0].z = _v.z; }
    { float4 _v = (float4)(((h[2]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[2].zw = _v.zw; }
    { float4 _v = (float4)((r[2]).zzzz); r[3].w = _v.w; }
    { float4 _v = (float4)(-((r[2]).wwww)); r[3].z = _v.z; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[3]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(2.482,0,0,1)).xxxx) * ((float4(2.482,0,0,1)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[3]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[3].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[3]).xyzw).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[3]).xyzw).xyz)); _v = saturate(_v); h[3].x = _v.x; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((h[0]).xyzw))); h[2].w = _v.w; }
    { float4 _v = (float4)(((h[2]).wwww) * ((r[0]).xyzw)); h[0].x = _v.x; }
    { float4 _v = (float4)(max(((h[0]).zzzz), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[2]).wwww) * ((r[0]).wwww)); r[2].x = _v.x; }
    { float4 _v = (float4)(log2(((h[3]).xyzw).x)); r[0].y = _v.y; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[2]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xxxx) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[2]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).wwww).x)); h[3].z = _v.z; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xxxx) * ((h[3]).zzzz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(1.5867,0,0,1)).xxxx) + ((h[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D73D001 vmoff=0xCD73D000 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 04 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
TextureCube rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[2].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[2].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).zwzz) + ((float4(0,0.5,0,0)).yyyy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(((float4(5.75,0,0,1)).xxxx) * ((float4(5.75,0,0,1)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[2].x = _v.x; }
    { float4 _v = (float4)(float4(normalize((((input.tc1 * _rsx_inv_w(input.position))).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[1]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); _v = saturate(_v); h[4].z = _v.z; }
    { float4 _v = (float4)((float4(0.0626667,0.0626667,0.103333,1)).xyzw); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(0,0,0,10)).xyzw)); _v = saturate(_v); h[4].w = _v.w; }
    { float4 _v = (float4)(min(((r[2]).xxxx), ((h[4]).xyzw))); h[4].w = _v.w; }
    { float4 _v = (float4)((-((r[1]).xyzw)) + ((float4(0.93,0.84,0.61,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[2].xz = _v.xz; }
    { float4 _v = (float4)(float4(normalize(((r[3]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc0).xyzw).xy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[0]).wwww).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[4]).wwww) * ((h[4]).zzzz)); h[1].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)((h[1]).xyzw); h[1].x = _v.x; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)); h[3].z = _v.z; }
    { float4 _v = (float4)(((h[1]).xxxx) * ((r[1]).xyzw) + ((float4(0.0626667,0.0626667,0.103333,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xxxx) * ((h[3]).zzzz)); h[7].w = _v.w; }
    { float4 _v = (float4)(rsx_tex14.Sample(rsx_samp[14], (-((h[0]).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[3]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[7]).xyzw) * ((float4(0.5,0,0,1)).xxxx)); h[1].w = _v.w; }
    { float4 _v = (float4)(((h[1]).wwww) * ((h[4]).wwww) + ((r[0]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[3]).xyzw); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) + ((r[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[2]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D73C401 vmoff=0xCD73C400 raw: EE 8E 01 40 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 0E 04 01 00 C8 02 1C 9D C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
TextureCube rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((input.tc3).xyzw); h[7].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0.0626667,0.0626667,0.103333,1)).xyzw); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((-(((input.tc6 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc6 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[1].z = _v.z; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(float4(normalize((((input.tc1 * _rsx_inv_w(input.position))).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[7]).xyzw).xyz, ((h[2]).xyzw).xyz)); _v = saturate(_v); h[1].z = _v.z; }
    { float4 _v = (float4)(dot(((h[7]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[7].w = _v.w; }
    { float4 _v = (float4)((h[7]).xyzw) * 2.0; h[2].w = _v.w; }
    { float4 _v = (float4)(((r[1]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[3].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[3]).xyzw).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(((h[7]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[3].w = _v.w; }
    { float4 _v = (float4)(((h[2]).wwww) * ((h[2]).xyzw) + (-((h[7]).xyzw))); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((h[3]).xyzw))); h[0].w = _v.w; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((input.tc2).xyzw).xyz)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)((h[7]).xyzw); _v = saturate(_v); r[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex14.Sample(rsx_samp[14], (-((h[2]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((r[2]).xyzw) * 2.0; r[1].w = _v.w; }
    { float4 _v = (float4)((-((r[2]).xyzw)) + ((float4(0.93,0.84,0.61,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0.23728,0,0,1)).xxxx); r[2].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((h[1]).zzzz)); h[6].x = _v.x; }
    { float4 _v = (float4)(((h[6]).xxxx) * ((r[2]).xyzw) + ((float4(0.0626667,0.0626667,0.103333,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0,0,0,1)).xyzw)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((r[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[7]).wwww) * ((h[7]).wwww)); r[3].x = _v.x; }
    { float4 _v = (float4)(((h[7]).xyzw) + ((float4(0.23728,0,0,1)).xxxx)); r[3].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((float4(1,1,1,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((r[1]).xyzw); r[1].w = _v.w; }
    { float4 _v = (float4)((-((r[1]).wwww)) + ((float4(3,0,0,0)).xxxx)); r[3].y = _v.y; }
    { float4 _v = (float4)(((r[3]).wwww) / ((r[2]).wwww).x); _v = saturate(_v); r[2].x = _v.x; }
    { float4 _v = (float4)(((r[3]).xxxx) * ((r[3]).yyyy)); r[2].w = _v.w; }
    { float4 _v = (float4)((r[2]).xxxx) * 2.0; r[1].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[2]).xyzw)); r[2].x = _v.x; }
    { float4 _v = (float4)((-((r[1]).wwww)) + ((float4(3,0,0,0)).xxxx)); r[2].z = _v.z; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[2]).zzzz) + (-((r[2]).wwww))); r[2].x = _v.x; }
    { float4 _v = (float4)(log2(((h[0]).zzzz).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(79.336,0,0,1)).xxxx)); r[3].x = _v.x; }
    { float4 _v = (float4)(max(((r[2]).xxxx), ((float4(0,0,0,0)).yyyy))); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[2]).wwww) * ((float4(0.73554,0.0288895,0.0132397,1)).xyzw) + ((r[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[3]).xyzw).x)); r[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((r[2]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(3,0,0,1)).xxxx)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((h[0]).wwww) + ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D738801 vmoff=0xCD738800 raw: 58 04 3A 01 20 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 54 08 1C 9D C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
TextureCube rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc6 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc6 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[2].zw = _v.zw; }
    { float4 _v = (float4)((r[2]).zzzz); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[2]).wwww)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc3).xyzw); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(float4(normalize((((input.tc1 * _rsx_inv_w(input.position))).xyzw).xyz), 1.0)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[4]).xyzw).xyz)); r[2].z = _v.z; }
    { float4 _v = (float4)(((r[2]).zzzz) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); r[2].w = _v.w; }
    { float4 _v = (float4)(((input.tc2).xyzw) + ((h[4]).xyzw)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((r[2]).xyzw))); r[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(((r[0]).yyyy) + ((float4(0.08,0.54,0,1)).yyyy)); r[1].x = _v.x; }
    { float4 _v = (float4)(((r[1]).xxxx) + ((float4(-0.5,0,0,0)).xxxx)); r[3].w = _v.w; }
    { float4 _v = (float4)((input.tc0).xyzw); r[1].xy = _v.xy; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[3]).wwww)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((input.tc5).xyzw) + ((r[3]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((r[3]).xyzw).xyz, ((r[3]).xyzw).xyz)); r[0].y = _v.y; }
    { float4 _v = (float4)(float4(normalize(((h[1]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((r[3]).xyzw).xyz, ((h[1]).xyzw).xyz)); r[3].w = _v.w; }
    { float4 _v = (float4)((abs((r[3]).wwww) > 0.0 ? ((r[3]).wwww) / sqrt(abs(((r[0]).yyyy).x)) : (float4)0.0)); r[0].y = _v.y; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((float4(10,0,0,0)).xxxx)); r[1].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((r[1]).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)((-((r[0]).xyzw)) * ((r[0]).xyzw) + ((float4(1,0,0,0)).xxxx)); r[0].y = _v.y; }
    { float4 _v = (float4)(rsqrt(abs(((r[0]).yyyy).x))); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).zzzz) * ((float4(1.75,0.25,0,0)).xxxx) + ((float4(1.75,0.25,0,0)).yyyy)); _v = saturate(_v); r[0].y = _v.y; }
    { float4 _v = (float4)((float4(0.0626667,0.0626667,0.103333,1)).xyzw); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)((1.0 / ((r[0]).wwww).x)); r[1].x = _v.x; }
    { float4 _v = (float4)(log2(((r[1]).xyzw).x)); r[1].x = _v.x; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[4]).xyzw).xyz)); _v = saturate(_v); r[1].y = _v.y; }
    { float4 _v = (float4)(((r[1]).xxxx) * ((float4(200,15,0,1)).yyyy)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).wwww) * ((r[1]).yyyy)); r[1].x = _v.x; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[0]).zzzz)); r[0].w = _v.w; }
    { float4 _v = (float4)((-((r[3]).xyzw)) + ((float4(0.93,0.84,0.61,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xxxx) * ((r[2]).xyzw) + ((float4(0.0626667,0.0626667,0.103333,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex14.Sample(rsx_samp[14], (-((h[3]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((float4(0.18182,0.116365,0.0800008,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[0]).yyyy)); r[3].w = _v.w; }
    { float4 _v = (float4)((r[1]).xyzw); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).wwww) * ((float4(0.47108,0.263322,0.082137,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0,0,0,1)).xyzw); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[2]).wwww) + ((r[3]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((r[2]).xyzw); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((r[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[0]).xxxx)); r[0].xyz = _v.xyz; }
    PSOutput _out;
    float4 _o0 = r[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = r[2];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = r[3];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D72F401 vmoff=0xCD72F400 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 04 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
TextureCube rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[2].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[2].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).zwzz) + ((float4(0,0.5,0,0)).yyyy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(((float4(0.8,0,0,1)).xxxx) * ((float4(0.8,0,0,1)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[2].x = _v.x; }
    { float4 _v = (float4)(float4(normalize((((input.tc1 * _rsx_inv_w(input.position))).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[1]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); _v = saturate(_v); h[4].z = _v.z; }
    { float4 _v = (float4)((float4(0.0626667,0.0626667,0.103333,1)).xyzw); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(0,0,0,10)).xyzw)); _v = saturate(_v); h[4].w = _v.w; }
    { float4 _v = (float4)(min(((r[2]).xxxx), ((h[4]).xyzw))); h[4].w = _v.w; }
    { float4 _v = (float4)((-((r[1]).xyzw)) + ((float4(0.93,0.84,0.61,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[2].xz = _v.xz; }
    { float4 _v = (float4)(float4(normalize(((r[3]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc0).xyzw).xy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[0]).wwww).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[4]).wwww) * ((h[4]).zzzz)); h[1].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)((h[1]).xyzw); h[1].x = _v.x; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)); h[3].z = _v.z; }
    { float4 _v = (float4)(((h[1]).xxxx) * ((r[1]).xyzw) + ((float4(0.0626667,0.0626667,0.103333,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xxxx) * ((h[3]).zzzz)); h[7].w = _v.w; }
    { float4 _v = (float4)(rsx_tex14.Sample(rsx_samp[14], (-((h[0]).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[3]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[7]).xyzw) * ((float4(0.1,0,0,1)).xxxx)); h[1].w = _v.w; }
    { float4 _v = (float4)(((h[1]).wwww) * ((h[4]).wwww) + ((r[0]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[3]).xyzw); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) + ((r[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[2]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D715801 vmoff=0xCD715800 raw: 58 04 3A 01 20 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 54 08 1C 9D C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
TextureCube rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc6 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc6 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[2].zw = _v.zw; }
    { float4 _v = (float4)((r[2]).zzzz); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[2]).wwww)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc3).xyzw); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(float4(normalize((((input.tc1 * _rsx_inv_w(input.position))).xyzw).xyz), 1.0)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[4]).xyzw).xyz)); r[2].z = _v.z; }
    { float4 _v = (float4)(((r[2]).zzzz) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); r[2].w = _v.w; }
    { float4 _v = (float4)(((input.tc2).xyzw) + ((h[4]).xyzw)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((r[2]).xyzw))); r[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(((r[0]).yyyy) + ((float4(0.3,0.15,0,1)).yyyy)); r[1].x = _v.x; }
    { float4 _v = (float4)(((r[1]).xxxx) + ((float4(-0.5,0,0,0)).xxxx)); r[3].w = _v.w; }
    { float4 _v = (float4)((input.tc0).xyzw); r[1].xy = _v.xy; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[3]).wwww)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((input.tc5).xyzw) + ((r[3]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((r[3]).xyzw).xyz, ((r[3]).xyzw).xyz)); r[0].y = _v.y; }
    { float4 _v = (float4)(float4(normalize(((h[1]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((r[3]).xyzw).xyz, ((h[1]).xyzw).xyz)); r[3].w = _v.w; }
    { float4 _v = (float4)((abs((r[3]).wwww) > 0.0 ? ((r[3]).wwww) / sqrt(abs(((r[0]).yyyy).x)) : (float4)0.0)); r[0].y = _v.y; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((float4(10,0,0,0)).xxxx)); r[1].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((r[1]).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)((-((r[0]).xyzw)) * ((r[0]).xyzw) + ((float4(1,0,0,0)).xxxx)); r[0].y = _v.y; }
    { float4 _v = (float4)(rsqrt(abs(((r[0]).yyyy).x))); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).zzzz) * ((float4(1.75,0.25,0,0)).xxxx) + ((float4(1.75,0.25,0,0)).yyyy)); _v = saturate(_v); r[0].y = _v.y; }
    { float4 _v = (float4)((float4(0.0626667,0.0626667,0.103333,1)).xyzw); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)((1.0 / ((r[0]).wwww).x)); r[1].x = _v.x; }
    { float4 _v = (float4)(log2(((r[1]).xyzw).x)); r[1].x = _v.x; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[4]).xyzw).xyz)); _v = saturate(_v); r[1].y = _v.y; }
    { float4 _v = (float4)(((r[1]).xxxx) * ((float4(200,15,0,1)).yyyy)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).wwww) * ((r[1]).yyyy)); r[1].x = _v.x; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[0]).zzzz)); r[0].w = _v.w; }
    { float4 _v = (float4)((-((r[3]).xyzw)) + ((float4(0.93,0.84,0.61,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xxxx) * ((r[2]).xyzw) + ((float4(0.0626667,0.0626667,0.103333,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex14.Sample(rsx_samp[14], (-((h[3]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((float4(0.424,0.235949,0.04664,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[0]).yyyy)); r[3].w = _v.w; }
    { float4 _v = (float4)((r[1]).xyzw); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).wwww) * ((float4(0.32232,0.294256,0.269782,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0,0,0,1)).xyzw); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[2]).wwww) + ((r[3]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((r[2]).xyzw); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((r[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[0]).xxxx)); r[0].xyz = _v.xyz; }
    PSOutput _out;
    float4 _o0 = r[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = r[2];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = r[3];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D7F4801 vmoff=0xCD7F4800 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
TextureCube rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[4]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(((h[0]).zzzz) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(min(((r[0]).xxxx), ((h[0]).xyzw))); h[3].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[4]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[3]).wwww) * ((h[0]).xyzw)); h[3].z = _v.z; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((input.tc0).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[4]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)((float4)(((h[3]).zzzz) >  ((float4(0.75,0,0,0)).xxxx))); h[5].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc7).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((r[1]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)((-((r[2]).xyzw)) * ((h[5]).wwww) + ((h[5]).wwww)); r[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[2]).xyzw).xyz)); _v = saturate(_v); h[1].z = _v.z; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], (-((h[0]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((r[4]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(1,1,1,0.1157)).xyzw) * ((float4(1,1,1,0.1157)).wwww)) * 2.0; r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[0]).zzzz) + (-((r[0]).zzzz))); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[1]).zzzz).x)); r[0].z = _v.z; }
    { float4 _v = (float4)(max(((h[0]).xyzw), ((float4(0,0,0,0)).xxxx))); r[2].w = _v.w; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[2]).xyzw)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc7).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0,0.0626831,0.103333,0)).yyzz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(5,0,0,1)).xxxx) * ((float4(5,0,0,1)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).zzzz) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)((input.tc0).xyzw); h[0].z = _v.z; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)); h[1].x = _v.x; }
    { float4 _v = (float4)(((float4(0.265,0.121856,0,0.70248)).xyzw) * ((float4(0.265,0.121856,0,0.70248)).wwww)) * 2.0; r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((h[0]).zwzz).xy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[1]).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[3].xz = _v.xz; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[3]).xxxx)); h[5].w = _v.w; }
    { float4 _v = (float4)((r[0]).xyzw); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[2]).xyzw) + (-((r[0]).yyyy))); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[5]).xyzw) * ((h[1]).xxxx)); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw) + ((r[1]).xyzw)) / 2.0; h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(1.5,0,0,1)).xxxx)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((r[0]).xxxx) + ((h[1]).xyzw)) * 2.0; h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[3]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D81FC01 vmoff=0xCD81FC00 raw: 18 00 3A 01 20 01 1C 9E FE 01 50 01 C8 00 BF E1 10 02 01 00 54 00 1C 9D C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].zw = _v.zw; }
    { float4 _v = (float4)((r[0]).zzzz); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).wwww)); r[1].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[1].xy = _v.xy; }
    { float4 _v = (float4)((input.tc1).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[1]).xyzw).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[3]).xyzw).xyz)); h[0].x = _v.x; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[0]).xyzw))); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc7).xyzw).xy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[1]).xyzw).xyz)); _v = saturate(_v); h[0].y = _v.y; }
    { float4 _v = (float4)(max(((h[0]).xxxx), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[3]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[3]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[0]).yyyy).x)); r[0].x = _v.x; }
    { float4 _v = (float4)(((h[0]).wwww) * ((r[0]).wwww)); r[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).zzzz) * ((float4(0,0.867493,0.777161,0.506531)).yzww) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(5,0,0,1)).xxxx) * ((float4(5,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((r[1]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(((h[0]).wwww) * ((r[0]).xyzw)); h[0].x = _v.x; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)); h[0].y = _v.y; }
    { float4 _v = (float4)(((h[0]).xxxx) * ((h[0]).yyyy)); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(0.5,0,0,1)).xxxx) + ((h[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D7F4001 vmoff=0xCD7F4000 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
TextureCube rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)((input.tc6).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[6].y = _v.y; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[6]).yyyy) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)((input.tc7).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(((float4(0.5372,0.494374,0.394842,0.5372)).xyzw) * ((float4(0.5372,0.494374,0.394842,0.5372)).wwww)) * 2.0; r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[5].z = _v.z; }
    { float4 _v = (float4)(min(((r[0]).xyzw), ((h[0]).zzzz))); h[6].x = _v.x; }
    { float4 _v = (float4)((input.tc0).xyzw); h[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((h[0]).zwzz).xy)); r[0].y = _v.y; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[0]).yyyy) + (-((r[0]).yyyy))); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[6]).xxxx) * ((h[6]).yyyy)); h[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc7).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((float4)(((h[2]).xyzw) >  ((float4(0.75,0,0,0)).xxxx))); h[2].w = _v.w; }
    { float4 _v = (float4)((-((r[2]).xxyz)) * ((h[2]).wwww) + ((h[2]).wwww)); r[3].yzw = _v.yzw; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((r[3]).yzww)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[5]).zzzz), ((float4(0,0,0,0)).xxxx))); r[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], (-((h[3]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((h[6]).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((float4(0.902,0.885176,0.846076,0.6033)).xyzw) * ((float4(0.902,0.885176,0.846076,0.6033)).wwww)) * 2.0; r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((input.tc0).xyzw).xy)); r[1].z = _v.z; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[1]).zzzz) + (-((r[1]).zzzz))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[1].z = _v.z; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).xyzw) + ((r[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[1]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D817401 vmoff=0xCD817400 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[0].xy = _v.xy; }
    { float4 _v = (float4)((input.tc6).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[0].z = _v.z; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(min(((r[0]).xxxx), ((h[0]).xyzw))); h[3].z = _v.z; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[0]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[0]).wwww), ((float4(0,0,0,0)).xxxx))); r[0].x = _v.x; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc7).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((h[3]).zzzz)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[1]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D81C001 vmoff=0xCD81C000 raw: C6 00 3A 00 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc2 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc2 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((input.tc3).xyzw).xyz)); h[1].w = _v.w; }
    { float4 _v = (float4)(((h[1]).wwww) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].x = _v.x; }
    { float4 _v = (float4)(max(((h[1]).xyzw), ((float4(0,0,0,0)).yyyy))); r[1].w = _v.w; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[0]).xxxx))); h[1].z = _v.z; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((h[1]).zzzz)); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc4).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).xyzw); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D7ED401 vmoff=0xCD7ED400 raw: 4E 80 01 41 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 10 06 02 00 00 02 1C 9C 00 02 00 00 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((input.tc6).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(5,0,0,1)).xxxx) * ((float4(5,0,0,1)).xxxx)); r[3].w = _v.w; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[1].zw = _v.zw; }
    { float4 _v = (float4)((r[1]).zzzz); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[1]).wwww)); r[0].z = _v.z; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[5].w = _v.w; }
    { float4 _v = (float4)(((r[0]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[1].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[1]).xyzw).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[1]).xyzw), ((h[5]).wwww))); h[1].x = _v.x; }
    { float4 _v = (float4)(max(((h[0]).xyzw), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc7).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[4]).xyzw).xyz)); _v = saturate(_v); h[3].z = _v.z; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[0]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[3]).zzzz).x)); r[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((input.tc0).xyzw).xy)); r[3].z = _v.z; }
    { float4 _v = (float4)(((float4(0.569,0.564797,0.558758,1)).xyzw) * ((float4(0.569,0.564797,0.558758,1)).wwww)) * 2.0; r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc7).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[3]).zzzz) + (-((r[3]).zzzz))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[1]).xyzw) * ((r[0]).wwww)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[3]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[2]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)); h[1].y = _v.y; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[2].xz = _v.xz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[3]).xyzw) + ((r[3]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc0).xyzw); h[0].z = _v.z; }
    { float4 _v = (float4)(((float4(0.4628,0.389609,0.28601,0.5868)).xyzw) * ((float4(0.4628,0.389609,0.28601,0.5868)).wwww)) * 2.0; r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[1]).xxxx) * ((r[2]).xxxx)); h[7].w = _v.w; }
    { float4 _v = (float4)((r[0]).xyzw); r[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((h[0]).zwzz).xy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[3]).xyzw) + (-((r[0]).yyyy))); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[7]).xyzw) * ((h[1]).yyyy)); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[1]).xyzw) + ((r[1]).xyzw)) / 2.0; h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(0.4,0,0,1)).xxxx)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((r[0]).xxxx) + ((h[1]).xyzw)) * 2.0; h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[2]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D7ED001 vmoff=0xCD7ED000 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 02 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[1].z = _v.z; }
    { float4 _v = (float4)((input.tc3).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(5,0,0,1)).xxxx) * ((float4(5,0,0,1)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[1]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[0].xy = _v.xy; }
    { float4 _v = (float4)((input.tc1).xyzw); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[4]).xyzw).xyz)); h[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(((h[1]).wwww) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(min(((r[0]).xxxx), ((h[0]).zzzz))); h[3].w = _v.w; }
    { float4 _v = (float4)(((input.tc2).xyzw) + ((h[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[1]).xyzw), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc5).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((r[0]).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[4]).xyzw).xyz, ((h[0]).xyzw).xyz)); _v = saturate(_v); h[3].z = _v.z; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[0]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[3]).zzzz).x)); r[1].x = _v.x; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[0]).xxxx)); h[1].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xxxx) * ((r[2]).wwww)); r[0].y = _v.y; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[0]).yyyy).x)); r[0].x = _v.x; }
    { float4 _v = (float4)(((h[1]).wwww) * ((r[0]).xyzw)); r[0].x = _v.x; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((float4(1.2,0,0,1)).xxxx) + ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D7D5C01 vmoff=0xCD7D5C00 raw: C6 00 3A 00 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
TextureCube rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc2 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc2 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((input.tc3).xyzw).xyz)); h[3].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(((h[3]).wwww) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].x = _v.x; }
    { float4 _v = (float4)(max(((h[3]).xyzw), ((float4(0,0,0,0)).yyyy))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc0).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)(min(((r[1]).xyzw), ((h[0]).xyzw))); h[0].x = _v.x; }
    { float4 _v = (float4)((input.tc0).xyzw); h[3].z = _v.z; }
    { float4 _v = (float4)((float4(0.453,0.391681,0.352887,0.4463)).wwww) * 2.0; r[0].y = _v.y; }
    { float4 _v = (float4)(((float4(1,1,1,0.5)).xyzw) * ((float4(1,1,1,0.5)).wwww)) * 2.0; r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[0]).zzzz) + (-((r[0]).zzzz))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc4).zzzz); h[3].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(1,0,0,0)).xxxx)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((h[0]).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((h[3]).zwzz).xy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((float4(0.453,0.391681,0.352887,0.4463)).xyzw) + (-((r[1]).xyzw))); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], (-((input.tc1).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[3]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[3]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((h[3]).zwzz).xy)); r[0].y = _v.y; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[2]).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[3]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).xyzw); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D817801 vmoff=0xCD817800 raw: 06 04 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 04 06 01 00 00 08 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[2].xy = _v.xy; }
    { float4 _v = (float4)((r[2]).xxxx); r[3].y = _v.y; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].yzw = _v.yzw; }
    { float4 _v = (float4)(((r[0]).wywy) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[1].zw = _v.zw; }
    { float4 _v = (float4)(-((r[2]).yyyy)); r[3].x = _v.x; }
    { float4 _v = (float4)((-((h[1]).zzzz)) * ((h[1]).zzzz) + ((float4(1,0,0,0)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((h[1]).wwww) * ((input.tc5).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[1]).zzzz) * ((input.tc2).xyzw) + (-((h[0]).xyzw))); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[1]).xyzw)) * ((h[1]).xyzw) + ((r[2]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[2].xy = _v.xy; }
    { float4 _v = (float4)((input.tc6).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[3].w = _v.w; }
    { float4 _v = (float4)(rsqrt(abs(((r[0]).wwww).x))); h[5].x = _v.x; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[2]).xyzw) / ((h[5]).xyzw).x); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[3]).xyzw) + ((h[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[2]).xyzw).xy)); r[2].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((r[1]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[2].w = _v.w; }
    { float4 _v = (float4)(min(((r[2]).xxxx), ((h[0]).xyzw))); h[3].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc7).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[2]).xyzw), ((float4(0,0,0,0)).xxxx))); r[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[2]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((h[3]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[1]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D7B9001 vmoff=0xCD7B9000 raw: 9C 08 17 02 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 06 88 03 40 CE 10 1C 9D 00 02 10 00 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
TextureCube rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
    float4 t3 : SV_TARGET3;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[4].yzw = _v.yzw; }
    { float4 _v = (float4)(((r[4]).wyzw) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[4].xy = _v.xy; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[4]).xxxx)) * ((h[4]).xxxx) + ((float4(1,0,0,0)).xxxx)); r[2].y = _v.y; }
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((-((h[4]).xyzw)) * ((h[4]).xyzw) + ((r[2]).xyzw)); r[2].y = _v.y; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[2].zw = _v.zw; }
    { float4 _v = (float4)((input.tc6).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[1]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[1].w = _v.w; }
    { float4 _v = (float4)(((h[4]).yyyy) * ((input.tc5).xyzw)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[2]).zwzz).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(min(((r[0]).xyzw), ((h[1]).wwww))); h[8].x = _v.x; }
    { float4 _v = (float4)(((h[8]).xxxx) * ((h[0]).xyzw)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[4]).xxxx) * ((input.tc2).xyzw) + (-((h[3]).xyzw))); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((float4)(((h[0]).xyzw) >  ((float4(0.75,0,0,0)).xxxx))); h[0].w = _v.w; }
    { float4 _v = (float4)(rsqrt(abs(((r[2]).yyyy).x))); h[2].w = _v.w; }
    { float4 _v = (float4)(((h[2]).xyzw) / ((h[2]).wwww).x); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) + ((h[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((r[1]).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); h[7].z = _v.z; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc7).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(0.518,0.440578,0.377104,0.8)).xyzw) * ((float4(0.518,0.440578,0.377104,0.8)).wwww)) * 2.0; r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((-((r[2]).xyzw)) * ((h[0]).wwww) + ((h[0]).wwww)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((r[3]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], (-((h[0]).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[3]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[7]).zzzz), ((float4(0,0,0,0)).xxxx))); r[3].w = _v.w; }
    { float4 _v = (float4)(((r[3]).wwww) * ((h[8]).xyzw)); r[3].x = _v.x; }
    { float4 _v = (float4)((input.tc0).xyzw); h[7].z = _v.z; }
    { float4 _v = (float4)(((r[3]).xxxx) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[0]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(1,1,1,0.5)).xyzw) * ((float4(1,1,1,0.5)).wwww)) * 2.0; r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc7).zzzz); h[7].w = _v.w; }
    { float4 _v = (float4)(((r[3]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((input.tc0).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[0]).zzzz) + (-((r[0]).zzzz))); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[3]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzz) * ((r[3]).xyzz) + ((r[3]).xyzz)); r[4].xyw = _v.xyw; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((h[7]).zwzz).xy)); r[0].y = _v.y; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[0]).yyyy) + (-((r[0]).yyyy))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((r[4]).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[4]).xywz) + ((r[4]).xywz)); h[0].xyz = _v.xyz; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    float4 _o3 = h[8];
    _out.t3 = (_o3 == _o3) ? _o3 : (float4)0;
    return _out;
}

/* fp_addr=0x0D7B7001 vmoff=0xCD7B7000 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 08 04 01 00 AA 00 1C 9E C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
TextureCube rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[2].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).xxxx); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[2]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[2].xy = _v.xy; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[3].xyzw = _v.xyzw; }
    { float4 _v = (float4)(float4(normalize(((r[1]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).wywy) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[3].zw = _v.zw; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(0,10,0,0)).yyyy)); _v = saturate(_v); h[3].x = _v.x; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[2]).xyzw).xy)); r[2].x = _v.x; }
    { float4 _v = (float4)((-((h[3]).zzzz)) * ((h[3]).zzzz) + ((float4(1,0,0,0)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(min(((r[2]).xxxx), ((h[3]).xxxx))); h[6].z = _v.z; }
    { float4 _v = (float4)((-((h[3]).xyzw)) * ((h[3]).xyzw) + ((r[2]).xyzw)); r[2].w = _v.w; }
    { float4 _v = (float4)(((h[3]).wwww) * ((input.tc5).xyzz)); h[3].xyw = _v.xyw; }
    { float4 _v = (float4)(((h[6]).zzzz) * ((r[3]).xxxx)); h[6].w = _v.w; }
    { float4 _v = (float4)(((h[3]).zzzz) * ((input.tc2).xyzw) + (-((h[3]).xywz))); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsqrt(abs(((r[2]).wwww).x))); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).xyzw) / ((h[0]).wwww).x); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[3]).xyzw) + ((h[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((h[0]).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[2]).xyzw).xyz)); _v = saturate(_v); h[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[1]).wwww).x)); r[2].w = _v.w; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc7).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[0]).xyzw), ((float4(0,0,0,0)).xxxx))); r[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[0]).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(4.132,0,0,1)).xxxx) * ((float4(4.132,0,0,1)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[6]).zzzz) * ((r[1]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[1]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[0]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)); h[1].z = _v.z; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[6]).xyzw) * ((h[1]).zzzz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(1.0581,0,0,1)).xxxx) + ((h[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[3]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D766801 vmoff=0xCD766800 raw: C6 04 3A 00 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 04 01 00 00 08 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
TextureCube rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc2 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc2 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[2].xy = _v.xy; }
    { float4 _v = (float4)((r[2]).xxxx); r[2].w = _v.w; }
    { float4 _v = (float4)(-((r[2]).yyyy)); r[2].z = _v.z; }
    { float4 _v = (float4)((input.tc0).zzzz); h[2].x = _v.x; }
    { float4 _v = (float4)(((r[2]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[2].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[2]).xyzw).xy)); r[4].x = _v.x; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((input.tc0).xyzw).xy)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + (-((r[2]).xyzw))); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc3).zzzz); h[2].y = _v.y; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((h[2]).xyzw).xy)); r[1].yz = _v.yz; }
    { float4 _v = (float4)(((r[1]).yyyy) * ((r[3]).xyzw) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex6.Sample(rsx_samp[6], ((h[2]).xyzw).xy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzz) + (-((r[2]).xyzz))); r[1].xyw = _v.xyw; }
    { float4 _v = (float4)((input.tc4).xyzw); h[6].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[6]).xyzw).xyz)); h[0].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[6]).xyzw).xyz)); h[7].z = _v.z; }
    { float4 _v = (float4)(((h[0]).xxxx) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], (-((h[1]).xyzw)).xyz)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[4]).xxxx), ((h[0]).xyzw))); h[7].w = _v.w; }
    { float4 _v = (float4)(((r[1]).zzzz) * ((r[1]).xywz) + ((r[2]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc3).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[7]).zzzz), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((h[7]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(1,0,0,0)).xxxx); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D766001 vmoff=0xCD766000 raw: 4E 80 01 41 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 10 06 02 00 00 02 1C 9C 00 02 00 00 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((input.tc6).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(4,0,0,1)).xxxx) * ((float4(4,0,0,1)).xxxx)); r[3].w = _v.w; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[1].zw = _v.zw; }
    { float4 _v = (float4)((r[1]).zzzz); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[1]).wwww)); r[0].z = _v.z; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[5].w = _v.w; }
    { float4 _v = (float4)(((r[0]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[1].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[1]).xyzw).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[1]).xyzw), ((h[5]).wwww))); h[1].x = _v.x; }
    { float4 _v = (float4)(max(((h[0]).xyzw), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc7).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[4]).xyzw).xyz)); _v = saturate(_v); h[3].z = _v.z; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[0]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[3]).zzzz).x)); r[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((input.tc0).xyzw).xy)); r[3].z = _v.z; }
    { float4 _v = (float4)(((float4(0.80992,0.80992,0.80992,0.49586)).xyzw) * ((float4(0.80992,0.80992,0.80992,0.49586)).wwww)) * 2.0; r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc7).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[3]).zzzz) + (-((r[3]).zzzz))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[1]).xyzw) * ((r[0]).wwww)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[3]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[2]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)); h[1].y = _v.y; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[2].xz = _v.xz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[3]).xyzw) + ((r[3]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc0).xyzw); h[0].z = _v.z; }
    { float4 _v = (float4)(((float4(0.438,0.42954,0.41391,0.8843)).xyzw) * ((float4(0.438,0.42954,0.41391,0.8843)).wwww)) * 2.0; r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[1]).xxxx) * ((r[2]).xxxx)); h[7].w = _v.w; }
    { float4 _v = (float4)((r[0]).xyzw); r[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((h[0]).zwzz).xy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[3]).xyzw) + (-((r[0]).yyyy))); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[7]).xyzw) * ((h[1]).yyyy)); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[1]).xyzw) + ((r[1]).xyzw)) / 2.0; h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(0.5,0,0,1)).xxxx)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((r[0]).xxxx) + ((h[1]).xyzw)) * 2.0; h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[2]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D765801 vmoff=0xCD765800 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
TextureCube rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)((input.tc6).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[6].y = _v.y; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[6]).yyyy) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)((input.tc7).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(((float4(0.6529,0.623084,0.593486,0.5868)).xyzw) * ((float4(0.6529,0.623084,0.593486,0.5868)).wwww)) * 2.0; r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[5].z = _v.z; }
    { float4 _v = (float4)(min(((r[0]).xyzw), ((h[0]).zzzz))); h[6].x = _v.x; }
    { float4 _v = (float4)((input.tc0).xyzw); h[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((h[0]).zwzz).xy)); r[0].y = _v.y; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[0]).yyyy) + (-((r[0]).yyyy))); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[6]).xxxx) * ((h[6]).yyyy)); h[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc7).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((float4)(((h[2]).xyzw) >  ((float4(0.75,0,0,0)).xxxx))); h[2].w = _v.w; }
    { float4 _v = (float4)((-((r[2]).xxyz)) * ((h[2]).wwww) + ((h[2]).wwww)); r[3].yzw = _v.yzw; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((r[3]).yzww)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[5]).zzzz), ((float4(0,0,0,0)).xxxx))); r[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], (-((h[3]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((h[6]).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((float4(0.9091,0.9091,0.9091,0.90082)).xyzw) * ((float4(0.9091,0.9091,0.9091,0.90082)).wwww)) * 2.0; r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((input.tc0).xyzw).xy)); r[1].z = _v.z; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[1]).zzzz) + (-((r[1]).zzzz))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[1].z = _v.z; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).xyzw) + ((r[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[1]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D765001 vmoff=0xCD765000 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 08 04 01 00 AA 00 1C 9E C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[2].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).xxxx); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[2]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[2].xy = _v.xy; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[3].xyzw = _v.xyzw; }
    { float4 _v = (float4)(float4(normalize(((r[1]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).wywy) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[3].zw = _v.zw; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(0,10,0,0)).yyyy)); _v = saturate(_v); h[3].x = _v.x; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[2]).xyzw).xy)); r[2].x = _v.x; }
    { float4 _v = (float4)((-((h[3]).zzzz)) * ((h[3]).zzzz) + ((float4(1,0,0,0)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(min(((r[2]).xxxx), ((h[3]).xxxx))); h[6].z = _v.z; }
    { float4 _v = (float4)((-((h[3]).xyzw)) * ((h[3]).xyzw) + ((r[2]).xyzw)); r[2].w = _v.w; }
    { float4 _v = (float4)(((h[3]).wwww) * ((input.tc5).xyzz)); h[3].xyw = _v.xyw; }
    { float4 _v = (float4)(((h[6]).zzzz) * ((r[3]).xxxx)); h[6].w = _v.w; }
    { float4 _v = (float4)(((h[3]).zzzz) * ((input.tc2).xyzw) + (-((h[3]).xywz))); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsqrt(abs(((r[2]).wwww).x))); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).xyzw) / ((h[0]).wwww).x); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[3]).xyzw) + ((h[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((h[0]).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[2]).xyzw).xyz)); _v = saturate(_v); h[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[1]).wwww).x)); r[2].w = _v.w; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc7).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[0]).xyzw), ((float4(0,0,0,0)).xxxx))); r[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[0]).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(2,0,0,1)).xxxx) * ((float4(2,0,0,1)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[6]).zzzz) * ((r[1]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[1]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[0]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)); h[1].z = _v.z; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[6]).xyzw) * ((h[1]).zzzz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(2,0,0,1)).xxxx) + ((h[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[3]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D764801 vmoff=0xCD764800 raw: 9C 08 17 02 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 06 88 03 40 CE 10 1C 9D 00 02 10 00 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
TextureCube rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
    float4 t3 : SV_TARGET3;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[4].yzw = _v.yzw; }
    { float4 _v = (float4)(((r[4]).wyzw) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[4].xy = _v.xy; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[4]).xxxx)) * ((h[4]).xxxx) + ((float4(1,0,0,0)).xxxx)); r[2].y = _v.y; }
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((-((h[4]).xyzw)) * ((h[4]).xyzw) + ((r[2]).xyzw)); r[2].y = _v.y; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[2].zw = _v.zw; }
    { float4 _v = (float4)((input.tc6).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[1]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[1].w = _v.w; }
    { float4 _v = (float4)(((h[4]).yyyy) * ((input.tc5).xyzw)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[2]).zwzz).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(min(((r[0]).xyzw), ((h[1]).wwww))); h[8].x = _v.x; }
    { float4 _v = (float4)(((h[8]).xxxx) * ((h[0]).xyzw)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[4]).xxxx) * ((input.tc2).xyzw) + (-((h[3]).xyzw))); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((float4)(((h[0]).xyzw) >  ((float4(0.75,0,0,0)).xxxx))); h[0].w = _v.w; }
    { float4 _v = (float4)(rsqrt(abs(((r[2]).yyyy).x))); h[2].w = _v.w; }
    { float4 _v = (float4)(((h[2]).xyzw) / ((h[2]).wwww).x); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) + ((h[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((r[1]).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); h[7].z = _v.z; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc7).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(0.3471,0.3471,0.3471,0.76858)).xyzw) * ((float4(0.3471,0.3471,0.3471,0.76858)).wwww)) * 2.0; r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((-((r[2]).xyzw)) * ((h[0]).wwww) + ((h[0]).wwww)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((r[3]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], (-((h[0]).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[3]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[7]).zzzz), ((float4(0,0,0,0)).xxxx))); r[3].w = _v.w; }
    { float4 _v = (float4)(((r[3]).wwww) * ((h[8]).xyzw)); r[3].x = _v.x; }
    { float4 _v = (float4)((input.tc0).xyzw); h[7].z = _v.z; }
    { float4 _v = (float4)(((r[3]).xxxx) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[0]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(0.32232,0.302336,0.307216,0.66114)).xyzw) * ((float4(0.32232,0.302336,0.307216,0.66114)).wwww)) * 2.0; r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc7).zzzz); h[7].w = _v.w; }
    { float4 _v = (float4)(((r[3]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((input.tc0).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[0]).zzzz) + (-((r[0]).zzzz))); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[3]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzz) * ((r[3]).xyzz) + ((r[3]).xyzz)); r[4].xyw = _v.xyw; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((h[7]).zwzz).xy)); r[0].y = _v.y; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[0]).yyyy) + (-((r[0]).yyyy))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((r[4]).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[4]).xywz) + ((r[4]).xywz)); h[0].xyz = _v.xyz; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    float4 _o3 = h[8];
    _out.t3 = (_o3 == _o3) ? _o3 : (float4)0;
    return _out;
}

/* fp_addr=0x0D763C01 vmoff=0xCD763C00 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 04 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
TextureCube rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[2].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[2].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).zzww) + ((float4(0.5,0,0,0)).xxxx)); r[3].yz = _v.yz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[1].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[1]).wyzw) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[6].xy = _v.xy; }
    { float4 _v = (float4)((input.tc1).xyzw); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[6]).xxxx)) * ((h[6]).xxxx) + ((float4(1,0,0,0)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[4]).xyzw).xyz)); h[7].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[3]).yzzw).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)((-((h[6]).xyzw)) * ((h[6]).xyzw) + ((r[2]).wwww)); r[3].y = _v.y; }
    { float4 _v = (float4)(((h[7]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(rsqrt(abs(((r[3]).yyyy).x))); h[4].w = _v.w; }
    { float4 _v = (float4)(min(((r[0]).xxxx), ((h[0]).wwww))); h[2].z = _v.z; }
    { float4 _v = (float4)(((h[6]).yyyy) * ((input.tc5).xyzw)); h[5].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[2]).zzzz) * ((h[7]).xyzw)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[6]).xxxx) * ((input.tc2).xyzw) + (-((h[5]).xyzw))); h[6].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[4]).xyzw) / ((h[4]).wwww).x); h[7].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[6]).xyzw) + ((h[7]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)((float4)(((h[0]).xyzw) >  ((float4(0.75,0,0,0)).xxxx))); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc7).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((r[3]).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[5].z = _v.z; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[1]).xyzw)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)((h[0]).xyzw); h[0].w = _v.w; }
    { float4 _v = (float4)((-((r[2]).xyzw)) * ((h[0]).wwww) + ((h[0]).wwww)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((r[3]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(0.57,0.43548,0.437789,0.66942)).xyzw) * ((float4(0.57,0.43548,0.437789,0.66942)).wwww)) * 2.0; r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((h[1]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); _v = saturate(_v); h[1].z = _v.z; }
    { float4 _v = (float4)(max(((h[5]).zzzz), ((float4(0,0,0,0)).xxxx))); r[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], (-((h[0]).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(2,0,0,1)).xxxx) * ((float4(2,0,0,1)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((h[2]).zzzz) * ((r[1]).wwww)); r[2].x = _v.x; }
    { float4 _v = (float4)((input.tc0).xyzw); h[3].z = _v.z; }
    { float4 _v = (float4)(((r[2]).xxxx) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((input.tc0).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[0]).zzzz) + (-((r[0]).zzzz))); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[1]).zzzz).x)); r[0].w = _v.w; }
    { float4 _v = (float4)((input.tc7).zzzz); h[3].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).xyzw)); r[3].w = _v.w; }
    { float4 _v = (float4)((r[0]).xyzw); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[2]).zzzz) * ((r[1]).xxxx)); h[1].w = _v.w; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[0]).xyzw) + ((r[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((h[3]).zwzz).xy)); r[1].xy = _v.xy; }
    { float4 _v = (float4)(exp2(((r[3]).wwww).x)); h[3].z = _v.z; }
    { float4 _v = (float4)(((float4(0.446,0.392034,0.394723,0.73554)).xyzw) * ((float4(0.446,0.392034,0.394723,0.73554)).wwww)) * 2.0; r[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[1]).xyzw); r[1].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[1]).yyyy) * ((r[0]).xyzw) + (-((r[1]).yyyy))); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[1]).xyzw) * ((h[3]).zzzz)); h[1].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).xyzw) + ((r[2]).xyzw)) / 2.0; h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[1]).xyzw) * ((float4(2,0,0,1)).xxxx)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((r[1]).xxxx) + ((h[0]).xyzw)) * 2.0; h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[1]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D762001 vmoff=0xCD762000 raw: 18 00 3A 01 20 01 1C 9E FE 01 50 01 C8 00 BF E1 10 02 01 00 54 00 1C 9D C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].zw = _v.zw; }
    { float4 _v = (float4)((r[0]).zzzz); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).wwww)); r[1].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[1].xy = _v.xy; }
    { float4 _v = (float4)((input.tc1).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[1]).xyzw).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[3]).xyzw).xyz)); h[0].x = _v.x; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[0]).xyzw))); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc7).xyzw).xy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[1]).xyzw).xyz)); _v = saturate(_v); h[0].y = _v.y; }
    { float4 _v = (float4)(max(((h[0]).xxxx), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[3]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[3]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[0]).yyyy).x)); r[0].x = _v.x; }
    { float4 _v = (float4)(((h[0]).wwww) * ((r[0]).wwww)); r[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).zzzz) * ((float4(0,0.867493,0.777161,0.506531)).yzww) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(2.482,0,0,1)).xxxx) * ((float4(2.482,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((r[1]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(((h[0]).wwww) * ((r[0]).xyzw)); h[0].x = _v.x; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)); h[0].y = _v.y; }
    { float4 _v = (float4)(((h[0]).xxxx) * ((h[0]).yyyy)); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(0.3969,0,0,1)).xxxx) + ((h[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D817401 vmoff=0xCD817400 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[0].xy = _v.xy; }
    { float4 _v = (float4)((input.tc6).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[0].z = _v.z; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(min(((r[0]).xxxx), ((h[0]).xyzw))); h[3].z = _v.z; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[0]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[0]).wwww), ((float4(0,0,0,0)).xxxx))); r[0].x = _v.x; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc7).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((h[3]).zzzz)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[1]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D760C01 vmoff=0xCD760C00 raw: C6 00 3A 00 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
TextureCube rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc2 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc2 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((input.tc3).xyzw).xyz)); h[3].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(((h[3]).wwww) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].x = _v.x; }
    { float4 _v = (float4)(max(((h[3]).xyzw), ((float4(0,0,0,0)).yyyy))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc0).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)(min(((r[1]).xyzw), ((h[0]).xyzw))); h[0].x = _v.x; }
    { float4 _v = (float4)((input.tc0).xyzw); h[3].z = _v.z; }
    { float4 _v = (float4)((float4(0.47108,0.455466,0.421617,0.72728)).wwww) * 2.0; r[0].y = _v.y; }
    { float4 _v = (float4)(((float4(0.7686,0.734908,0.648698,0.87602)).xyzw) * ((float4(0.7686,0.734908,0.648698,0.87602)).wwww)) * 2.0; r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[0]).zzzz) + (-((r[0]).zzzz))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc4).zzzz); h[3].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(1,0,0,0)).xxxx)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((h[0]).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((h[3]).zwzz).xy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((float4(0.47108,0.455466,0.421617,0.72728)).xyzw) + (-((r[1]).xyzw))); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], (-((input.tc1).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[3]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[3]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((h[3]).zwzz).xy)); r[0].y = _v.y; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[2]).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[3]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).xyzw); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D825401 vmoff=0xCD825400 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
TextureCube rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[4]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(((h[0]).zzzz) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(min(((r[0]).xxxx), ((h[0]).xyzw))); h[3].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[4]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[3]).wwww) * ((h[0]).xyzw)); h[3].z = _v.z; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((input.tc0).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[4]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)((float4)(((h[3]).zzzz) >  ((float4(0.75,0,0,0)).xxxx))); h[5].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc7).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(float4(normalize(((r[1]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)((-((r[2]).xyzw)) * ((h[5]).wwww) + ((h[5]).wwww)); r[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[2]).xyzw).xyz)); _v = saturate(_v); h[1].z = _v.z; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], (-((h[0]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((r[4]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(1,0.991898,0.985,0.5124)).xyzw) * ((float4(1,0.991898,0.985,0.5124)).wwww)) * 2.0; r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[0]).zzzz) + (-((r[0]).zzzz))); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[1]).zzzz).x)); r[0].z = _v.z; }
    { float4 _v = (float4)(max(((h[0]).xyzw), ((float4(0,0,0,0)).xxxx))); r[2].w = _v.w; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[2]).xyzw)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc7).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0,0.0626831,0.103333,0)).yyzz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(5,0,0,1)).xxxx) * ((float4(5,0,0,1)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).zzzz) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)((input.tc0).xyzw); h[0].z = _v.z; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)); h[1].x = _v.x; }
    { float4 _v = (float4)(((float4(0.56,0.479547,0.31864,0.80992)).xyzw) * ((float4(0.56,0.479547,0.31864,0.80992)).wwww)) * 2.0; r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex5.Sample(rsx_samp[5], ((h[0]).zwzz).xy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[1]).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[3].xz = _v.xz; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[3]).xxxx)); h[5].w = _v.w; }
    { float4 _v = (float4)((r[0]).xyzw); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[2]).xyzw) + (-((r[0]).yyyy))); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[5]).xyzw) * ((h[1]).xxxx)); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw) + ((r[1]).xyzw)) / 2.0; h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(0.7,0,0,1)).xxxx)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((r[0]).xxxx) + ((h[1]).xyzw)) * 2.0; h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[3]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D80D801 vmoff=0xCD80D800 raw: E2 00 05 00 C8 01 1C 9D C8 01 00 01 C8 00 BF E1 C4 00 05 00 C8 01 1C 9D C8 01 00 01 C8 00 BF E1 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
TextureCube rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(dot((((input.tc3 * _rsx_inv_w(input.position))).xyzw).xyz, (((input.tc3 * _rsx_inv_w(input.position))).xyzw).xyz)); r[0].x = _v.x; }
    { float4 _v = (float4)(dot((((input.tc2 * _rsx_inv_w(input.position))).xyzw).xyz, (((input.tc2 * _rsx_inv_w(input.position))).xyzw).xyz)); r[0].y = _v.y; }
    { float4 _v = (float4)((abs(((input.tc2 * _rsx_inv_w(input.position))).xyzw) > 0.0 ? (((input.tc2 * _rsx_inv_w(input.position))).xyzw) / sqrt(abs(((r[0]).yyyy).x)) : (float4)0.0)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((abs(((input.tc3 * _rsx_inv_w(input.position))).xyzw) > 0.0 ? (((input.tc3 * _rsx_inv_w(input.position))).xyzw) / sqrt(abs(((r[0]).xyzw).x)) : (float4)0.0)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((r[1]).xyzw).xyz, ((r[0]).xyzw).xyz)); _v = saturate(_v); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], (((input.tc1 * _rsx_inv_w(input.position))).xyzw).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((r[0]).wwww).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((float4(0,0,0,36)).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)((-((r[0]).xyzw)) + ((float4(0.367228,0.34542,0.38,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((float4(0.45,0,0,1)).xxxx) + ((r[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)) / 4.0; h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((r[1]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((h[0]).xyzw) + ((h[0]).wwww)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0.367228,0.34542,0.38,1)).xyzw); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D7B3401 vmoff=0xCD7B3400 raw: E2 00 05 00 C8 01 1C 9D C8 01 00 01 C8 00 BF E1 C4 00 05 00 C8 01 1C 9D C8 01 00 01 C8 00 BF E1 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
TextureCube rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
TextureCube rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(dot((((input.tc3 * _rsx_inv_w(input.position))).xyzw).xyz, (((input.tc3 * _rsx_inv_w(input.position))).xyzw).xyz)); r[0].x = _v.x; }
    { float4 _v = (float4)(dot((((input.tc2 * _rsx_inv_w(input.position))).xyzw).xyz, (((input.tc2 * _rsx_inv_w(input.position))).xyzw).xyz)); r[0].y = _v.y; }
    { float4 _v = (float4)((abs(((input.tc2 * _rsx_inv_w(input.position))).xyzw) > 0.0 ? (((input.tc2 * _rsx_inv_w(input.position))).xyzw) / sqrt(abs(((r[0]).yyyy).x)) : (float4)0.0)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((abs(((input.tc3 * _rsx_inv_w(input.position))).xyzw) > 0.0 ? (((input.tc3 * _rsx_inv_w(input.position))).xyzw) / sqrt(abs(((r[0]).xyzw).x)) : (float4)0.0)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((r[1]).xyzw).xyz, ((r[0]).xyzw).xyz)); _v = saturate(_v); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], (((input.tc1 * _rsx_inv_w(input.position))).xyzw).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((r[0]).wwww).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((float4(0,0,0,36)).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)((-((r[0]).xyzw)) + ((float4(0.23966,0.23966,0.23966,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((float4(0.45,0,0,1)).xxxx) + ((r[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)) / 4.0; h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((r[1]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((h[0]).xyzw) + ((h[0]).wwww)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0.23966,0.23966,0.23966,1)).xyzw); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D75C801 vmoff=0xCD75C800 raw: 9E 00 17 02 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 18 80 03 40 EE 00 1C 9C 00 02 10 00 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
TextureCube rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).wywy) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[0].zw = _v.zw; }
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[2].zw = _v.zw; }
    { float4 _v = (float4)(-((r[2]).xyzw)); r[2].w = _v.w; }
    { float4 _v = (float4)((input.tc1).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).zzwz) + ((float4(0.5,0,0,0)).xxxx)); r[2].zw = _v.zw; }
    { float4 _v = (float4)((-((h[0]).zzzz)) * ((h[0]).zzzz) + ((float4(1,0,0,0)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((input.tc5).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[0]).xyzw)) * ((h[0]).xyzw) + ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).zzzz) * ((input.tc2).xyzw) + (-((h[2]).xyzw))); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsqrt(abs(((r[0]).wwww).x))); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[3]).xyzw) / ((h[0]).wwww).x); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[2]).xyzw) + ((h[4]).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc6).xyzw); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[4]).xyzw).xyz)); h[2].w = _v.w; }
    { float4 _v = (float4)(((h[2]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[2].w = _v.w; }
    { float4 _v = (float4)(((h[4]).xxyz) + ((input.tc3).xxyz)); r[3].yzw = _v.yzw; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[2]).zwzz).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((r[3]).yzww).xyz), 1.0)); h[7].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[3]).xyzw), ((h[2]).wwww))); h[3].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((h[2]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[7]).xyzw).xyz)); _v = saturate(_v); h[6].z = _v.z; }
    { float4 _v = (float4)((input.tc0).xyzw); h[0].z = _v.z; }
    { float4 _v = (float4)((r[0]).xyzw); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((h[3]).xxxx)); h[3].w = _v.w; }
    { float4 _v = (float4)((input.tc7).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[4]).xyzw).xyz)); h[0].x = _v.x; }
    { float4 _v = (float4)(max(((h[0]).xyzw), ((float4(0,0,0,0)).xxxx))); r[3].x = _v.x; }
    { float4 _v = (float4)(log2(((h[6]).zzzz).x)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[3]).xxxx) * ((h[3]).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)(((float4(0.58678,0.576218,0.582893,0.4463)).xyzw) * ((float4(0.58678,0.576218,0.582893,0.4463)).wwww)) * 2.0; r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], (-((h[2]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0,0.867493,0.777161,0.506531)).yzww) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(6,0,0,1)).xxxx) * ((float4(6,0,0,1)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((h[0]).zwzz).xy)); r[2].xz = _v.xz; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((r[0]).xyzw)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzz) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[0].xyw = _v.xyw; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[2]).xxxx) + (-((r[2]).xxxx))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[2]).wwww).x)); h[3].z = _v.z; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xywz) * ((r[3]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((h[3]).zzzz)); h[3].w = _v.w; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((float4(7,0,0,1)).xxxx)); h[3].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[3]).xyzw) + ((r[3]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc7).xyzw).xy)); r[0].y = _v.y; }
    { float4 _v = (float4)(((r[2]).zzzz) * ((h[3]).xyzw)); h[1].w = _v.w; }
    { float4 _v = (float4)(((float4(0.375196,0.388,0.37917,0.77684)).xyzw) * ((float4(0.375196,0.388,0.37917,0.77684)).wwww)) * 2.0; r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[0]).yyyy) + (-((r[0]).yyyy))); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((-((r[0]).yyyy)) * ((h[1]).xyzw) + ((h[1]).xyzw)) * 2.0; h[5].w = _v.w; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)((r[1]).xyzw); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw) + ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) + ((h[5]).wwww)); h[0].xyz = _v.xyz; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D75C401 vmoff=0xCD75C400 raw: 82 82 01 40 54 01 1C 9D C8 00 00 01 C8 00 3F E1 0E 04 02 00 C8 02 1C 9D FE 02 10 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
TextureCube rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((input.tc0).zzzz); h[1].x = _v.x; }
    { float4 _v = (float4)(((float4(0.58678,0.576218,0.582893,0.4463)).xyzw) * ((float4(0.58678,0.576218,0.582893,0.4463)).wwww)) * 2.0; r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc7).zzzz); h[1].y = _v.y; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((h[1]).xyzw).xy)); r[1].xz = _v.xz; }
    { float4 _v = (float4)(((r[1]).xxxx) * ((r[2]).xyzw) + (-((r[1]).xxxx))); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc6).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc1).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].zw = _v.zw; }
    { float4 _v = (float4)((r[0]).zzzz); r[3].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).wwww)); r[3].z = _v.z; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[0]).xyzw)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[3]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[1].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[1]).xyzw).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((h[0]).xyzw))); h[0].w = _v.w; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[0].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((h[1]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[1]).xyzw).xyz)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(max(((h[0]).xxxx), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[0]).xyzw)); r[3].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((r[0]).xxxx)); h[0].y = _v.y; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], (-((h[2]).xyzw)).xyz)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[0]).zzzz).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[3]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[3]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(6,0,0,1)).xxxx) * ((float4(6,0,0,1)).xxxx)); r[3].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[3]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[3]).xyzz) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[1].xyw = _v.xyw; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)); h[0].x = _v.x; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xywz) * ((r[3]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).yyyy) * ((h[0]).xxxx)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(7,0,0,1)).xxxx)); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[3]).xyzw) + ((r[3]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[1]).zzzz)); h[1].w = _v.w; }
    { float4 _v = (float4)(((float4(0.375196,0.388,0.37917,0.77684)).xyzw) * ((float4(0.375196,0.388,0.37917,0.77684)).wwww)) * 2.0; r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc7).xyzw).xy)); r[0].y = _v.y; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[1]).xyzw) + (-((r[0]).yyyy))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw) + ((r[2]).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[1]).wwww) * ((r[0]).yyyy) + ((h[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D75A801 vmoff=0xCD75A800 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[1].zw = _v.zw; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[1].z = _v.z; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[1]).zwzz).xy)); r[2].x = _v.x; }
    { float4 _v = (float4)(((h[1]).zzzz) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(min(((r[2]).xxxx), ((h[0]).xyzw))); h[1].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(0.03306,0.03306,0.03306,0.17356)).xyzw) * ((float4(0.03306,0.03306,0.03306,0.17356)).wwww)) * 2.0; r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[1].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[4]).xyzw).xyz)); _v = saturate(_v); h[5].z = _v.z; }
    { float4 _v = (float4)(max(((h[1]).zzzz), ((float4(0,0,0,0)).xxxx))); r[1].w = _v.w; }
    { float4 _v = (float4)(((float4(0.42148,0.403004,0.355729,0.66942)).xyzw) * ((float4(0.42148,0.403004,0.355729,0.66942)).wwww)) * 2.0; r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[1]).xyzw) * ((r[1]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).zzzz) + (-((r[1]).zzzz))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[5]).zzzz).x)); r[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[2]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); h[6].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((h[6]).xyzw)); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(1.2,0,0,1)).xxxx) * ((float4(1.2,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((h[4]).xyzw) + ((h[4]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc7).xyzw).xy)); r[2].y = _v.y; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).yyyy) + (-((r[2]).yyyy))); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).wwww).x)); r[0].y = _v.y; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(((h[1]).xyzw) * ((r[0]).xxxx)); h[1].w = _v.w; }
    { float4 _v = (float4)(((h[1]).wwww) * ((r[0]).yyyy)); r[0].x = _v.x; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((float4(0.6,0,0,1)).xxxx) + ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D7CDC01 vmoff=0xCD7CDC00 raw: C6 00 3A 00 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
TextureCube rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc2 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc2 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(0.523004,0.119392,0.533,1)).xyzw) * ((float4(0.523004,0.119392,0.533,1)).wwww)) * 2.0; r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((input.tc3).xyzw).xyz)); h[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc0).xyzw).xy)); r[1].z = _v.z; }
    { float4 _v = (float4)(((h[0]).xxxx) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[2].z = _v.z; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[2]).zzzz))); h[3].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).zzzz) + (-((r[1]).zzzz))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], (-((input.tc1).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[0]).xxxx), ((float4(0,0,0,0)).xxxx))); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0,1,0,0)).yyyy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc4).xyzw).xy)); r[3].y = _v.y; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((h[3]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[1]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0.293061,0.113,1,0.73552)).xyzw) * 2.0; r[2].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).wwww) * ((float4(0.293061,0.113,1,0.73552)).xyyz) + (-((r[1]).xyyz))); r[3].xzw = _v.xzw; }
    { float4 _v = (float4)(((r[3]).yyyy) * ((r[3]).xzww) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).xyzw); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D741001 vmoff=0xCD741000 raw: 9E 00 17 02 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 1E 81 01 40 C8 00 1C 9D C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)((r[0]).xyzw); h[0].xyzw = _v.xyzw; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D7C9401 vmoff=0xCD7C9400 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 04 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[2].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[2].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(0.18182,0.18182,0.18182,1)).xyzw) * ((float4(0.18182,0.18182,0.18182,1)).wwww)) * 2.0; r[3].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc6).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)(((r[2]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[2].xy = _v.xy; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(0,10,0,0)).yyyy)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[2]).xyzw).xy)); r[2].x = _v.x; }
    { float4 _v = (float4)(min(((r[2]).xxxx), ((h[0]).xyzw))); h[7].w = _v.w; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[4]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[0].x = _v.x; }
    { float4 _v = (float4)(max(((h[0]).xxxx), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[0]).zzzz) + (-((r[0]).zzzz))); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(0.25852,0.562,0.556386,1)).xyzw) * ((float4(0.25852,0.562,0.556386,1)).wwww)) * 2.0; r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((h[7]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[4]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[2]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[3]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).xyzw) + ((r[2]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc7).xyzw).xy)); r[2].y = _v.y; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).yyyy) + (-((r[2]).yyyy))); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[1].z = _v.z; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[0]).xyzw) + ((r[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[1]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x02E36801 vmoff=0xC2E36800 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 04 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[2].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[2].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).zwzz) + ((float4(0,0.5,0,0)).yyyy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(((float4(23.966,0,0,1)).xxxx) * ((float4(23.966,0,0,1)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[2].x = _v.x; }
    { float4 _v = (float4)(float4(normalize((((input.tc1 * _rsx_inv_w(input.position))).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[1]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); _v = saturate(_v); h[4].z = _v.z; }
    { float4 _v = (float4)((float4(0.0626667,0.0626667,0.103333,1)).xyzw); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(0,0,0,10)).xyzw)); _v = saturate(_v); h[4].w = _v.w; }
    { float4 _v = (float4)(min(((r[2]).xxxx), ((h[4]).xyzw))); h[4].w = _v.w; }
    { float4 _v = (float4)((-((r[1]).xyzw)) + ((float4(0.93,0.84,0.61,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[2].xz = _v.xz; }
    { float4 _v = (float4)(float4(normalize(((r[3]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc0).xyzw).xy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[0]).wwww).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[4]).wwww) * ((h[4]).zzzz)); h[1].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)((h[1]).xyzw); h[1].x = _v.x; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)); h[3].z = _v.z; }
    { float4 _v = (float4)(((h[1]).xxxx) * ((r[1]).xyzw) + ((float4(0.0626667,0.0626667,0.103333,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xxxx) * ((h[3]).zzzz)); h[7].w = _v.w; }
    { float4 _v = (float4)(rsx_tex14.Sample(rsx_samp[14], (-((h[0]).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[3]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[7]).xyzw) * ((float4(1.8516,0,0,1)).xxxx)); h[1].w = _v.w; }
    { float4 _v = (float4)(((h[1]).wwww) * ((h[4]).wwww) + ((r[0]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[3]).xyzw); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) + ((r[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[2]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x02E34401 vmoff=0xC2E34400 raw: EE 8E 01 40 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 0E 04 01 00 C8 02 1C 9D C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((input.tc3).xyzw); h[7].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0.0626667,0.0626667,0.103333,1)).xyzw); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((-(((input.tc6 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc6 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[1].z = _v.z; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(float4(normalize((((input.tc1 * _rsx_inv_w(input.position))).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[7]).xyzw).xyz, ((h[2]).xyzw).xyz)); _v = saturate(_v); h[1].z = _v.z; }
    { float4 _v = (float4)(dot(((h[7]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[7].w = _v.w; }
    { float4 _v = (float4)((h[7]).xyzw) * 2.0; h[2].w = _v.w; }
    { float4 _v = (float4)(((r[1]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[3].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[3]).xyzw).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(((h[7]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[3].w = _v.w; }
    { float4 _v = (float4)(((h[2]).wwww) * ((h[2]).xyzw) + (-((h[7]).xyzw))); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((h[3]).xyzw))); h[0].w = _v.w; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((input.tc2).xyzw).xyz)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)((h[7]).xyzw); _v = saturate(_v); r[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex14.Sample(rsx_samp[14], (-((h[2]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((r[2]).xyzw) * 2.0; r[1].w = _v.w; }
    { float4 _v = (float4)((-((r[2]).xyzw)) + ((float4(0.93,0.84,0.61,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0.2,0,0,1)).xxxx); r[2].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((h[1]).zzzz)); h[6].x = _v.x; }
    { float4 _v = (float4)(((h[6]).xxxx) * ((r[2]).xyzw) + ((float4(0.0626667,0.0626667,0.103333,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0,0,0,1)).xyzw)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((r[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[7]).wwww) * ((h[7]).wwww)); r[3].x = _v.x; }
    { float4 _v = (float4)(((h[7]).xyzw) + ((float4(0.2,0,0,1)).xxxx)); r[3].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((float4(1,0.914854,0.793,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((r[1]).xyzw); r[1].w = _v.w; }
    { float4 _v = (float4)((-((r[1]).wwww)) + ((float4(3,0,0,0)).xxxx)); r[3].y = _v.y; }
    { float4 _v = (float4)(((r[3]).wwww) / ((r[2]).wwww).x); _v = saturate(_v); r[2].x = _v.x; }
    { float4 _v = (float4)(((r[3]).xxxx) * ((r[3]).yyyy)); r[2].w = _v.w; }
    { float4 _v = (float4)((r[2]).xxxx) * 2.0; r[1].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[2]).xyzw)); r[2].x = _v.x; }
    { float4 _v = (float4)((-((r[1]).wwww)) + ((float4(3,0,0,0)).xxxx)); r[2].z = _v.z; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[2]).zzzz) + (-((r[2]).wwww))); r[2].x = _v.x; }
    { float4 _v = (float4)(log2(((h[0]).zzzz).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(6.612,0,0,1)).xxxx)); r[3].x = _v.x; }
    { float4 _v = (float4)(max(((r[2]).xxxx), ((float4(0,0,0,0)).yyyy))); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[2]).wwww) * ((float4(1,0.2,0.2,1)).xyzw) + ((r[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[3]).xyzw).x)); r[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((r[2]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.5292,0,0,1)).xxxx)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((h[0]).wwww) + ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x02E2EC01 vmoff=0xC2E2EC00 raw: 58 04 3A 01 20 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 54 08 1C 9D C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc6 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc6 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[2].zw = _v.zw; }
    { float4 _v = (float4)((r[2]).zzzz); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[2]).wwww)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc3).xyzw); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(float4(normalize((((input.tc1 * _rsx_inv_w(input.position))).xyzw).xyz), 1.0)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[4]).xyzw).xyz)); r[2].z = _v.z; }
    { float4 _v = (float4)(((r[2]).zzzz) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); r[2].w = _v.w; }
    { float4 _v = (float4)(((input.tc2).xyzw) + ((h[4]).xyzw)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((r[2]).xyzw))); r[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(((r[0]).yyyy) + ((float4(0.08,0.54,0,1)).yyyy)); r[1].x = _v.x; }
    { float4 _v = (float4)(((r[1]).xxxx) + ((float4(-0.5,0,0,0)).xxxx)); r[3].w = _v.w; }
    { float4 _v = (float4)((input.tc0).xyzw); r[1].xy = _v.xy; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[3]).wwww)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((input.tc5).xyzw) + ((r[3]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((r[3]).xyzw).xyz, ((r[3]).xyzw).xyz)); r[0].y = _v.y; }
    { float4 _v = (float4)(float4(normalize(((h[1]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((r[3]).xyzw).xyz, ((h[1]).xyzw).xyz)); r[3].w = _v.w; }
    { float4 _v = (float4)((abs((r[3]).wwww) > 0.0 ? ((r[3]).wwww) / sqrt(abs(((r[0]).yyyy).x)) : (float4)0.0)); r[0].y = _v.y; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((float4(10,0,0,0)).xxxx)); r[1].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((r[1]).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)((-((r[0]).xyzw)) * ((r[0]).xyzw) + ((float4(1,0,0,0)).xxxx)); r[0].y = _v.y; }
    { float4 _v = (float4)(rsqrt(abs(((r[0]).yyyy).x))); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).zzzz) * ((float4(1.75,0.25,0,0)).xxxx) + ((float4(1.75,0.25,0,0)).yyyy)); _v = saturate(_v); r[0].y = _v.y; }
    { float4 _v = (float4)((float4(0.0626667,0.0626667,0.103333,1)).xyzw); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)((1.0 / ((r[0]).wwww).x)); r[1].x = _v.x; }
    { float4 _v = (float4)(log2(((r[1]).xyzw).x)); r[1].x = _v.x; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[4]).xyzw).xyz)); _v = saturate(_v); r[1].y = _v.y; }
    { float4 _v = (float4)(((r[1]).xxxx) * ((float4(150,15,0,1)).yyyy)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).wwww) * ((r[1]).yyyy)); r[1].x = _v.x; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[0]).zzzz)); r[0].w = _v.w; }
    { float4 _v = (float4)((-((r[3]).xyzw)) + ((float4(0.93,0.84,0.61,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xxxx) * ((r[2]).xyzw) + ((float4(0.0626667,0.0626667,0.103333,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex14.Sample(rsx_samp[14], (-((h[3]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((float4(0.58678,0.306079,0.146695,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[0]).yyyy)); r[3].w = _v.w; }
    { float4 _v = (float4)((r[1]).xyzw); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).wwww) * ((float4(0.77686,0.434245,0.135453,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0,0,0,1)).xyzw); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[2]).wwww) + ((r[3]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((r[2]).xyzw); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((r[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[0]).xxxx)); r[0].xyz = _v.xyz; }
    PSOutput _out;
    float4 _o0 = r[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = r[2];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = r[3];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D836001 vmoff=0xCD836000 raw: E2 00 05 00 C8 01 1C 9D C8 01 00 01 C8 00 BF E1 C4 00 05 00 C8 01 1C 9D C8 01 00 01 C8 00 BF E1 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
TextureCube rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(dot((((input.tc3 * _rsx_inv_w(input.position))).xyzw).xyz, (((input.tc3 * _rsx_inv_w(input.position))).xyzw).xyz)); r[0].x = _v.x; }
    { float4 _v = (float4)(dot((((input.tc2 * _rsx_inv_w(input.position))).xyzw).xyz, (((input.tc2 * _rsx_inv_w(input.position))).xyzw).xyz)); r[0].y = _v.y; }
    { float4 _v = (float4)((abs(((input.tc2 * _rsx_inv_w(input.position))).xyzw) > 0.0 ? (((input.tc2 * _rsx_inv_w(input.position))).xyzw) / sqrt(abs(((r[0]).yyyy).x)) : (float4)0.0)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((abs(((input.tc3 * _rsx_inv_w(input.position))).xyzw) > 0.0 ? (((input.tc3 * _rsx_inv_w(input.position))).xyzw) / sqrt(abs(((r[0]).xyzw).x)) : (float4)0.0)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((r[1]).xyzw).xyz, ((r[0]).xyzw).xyz)); _v = saturate(_v); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], (((input.tc1 * _rsx_inv_w(input.position))).xyzw).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((r[0]).wwww).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((float4(0,0,0,36)).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)((-((r[0]).xyzw)) + ((float4(0.448,0.8,0.700267,0.5)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((float4(0.25,0,0,1)).xxxx) + ((r[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)) / 4.0; h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((r[1]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((h[0]).xyzw) + ((h[0]).wwww)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0.448,0.8,0.700267,0.5)).xyzw); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D883801 vmoff=0xCD883800 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 02 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[1].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[2]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[1]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[5].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((h[0]).xyzw))); h[5].w = _v.w; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[1]).xyzw).xyz)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[0]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[5]).zzzz), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[5]).wwww) * ((r[0]).wwww)); r[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[0]).wwww).x)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).zzzz) * ((float4(0,0.867493,0.777161,0.506531)).yzww) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(9,0,0,1)).xxxx) * ((float4(9,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((r[1]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(((h[5]).wwww) * ((r[0]).xxxx)); h[5].z = _v.z; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).wwww).x)); h[5].w = _v.w; }
    { float4 _v = (float4)(((h[5]).zzzz) * ((h[5]).xyzw)); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).wwww) * ((float4(0.5292,0,0,1)).xxxx) + ((h[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D743001 vmoff=0xCD743000 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 0E 02 02 00 C8 02 1C 9D FE 02 10 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)(((float4(0,0.400833,1,0.47)).xyzw) * ((float4(0,0.400833,1,0.47)).wwww)) * 2.0; r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[0]).zzzz) + (-((r[0]).zzzz))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc1).xyzw); h[7].xyz = _v.xyz; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc6).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(1,0,0,0)).xxxx)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[7]).xyzw).xyz)); h[3].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[6].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[6]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(max(((h[0]).xyzw), ((float4(0,0,0,0)).xxxx))); r[3].w = _v.w; }
    { float4 _v = (float4)(((r[0]).zwzz) + ((float4(0,0.5,0,0)).yyyy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)((float4(0.228,1,0.949691,0.628)).xyzw) * 2.0; r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(((h[3]).zzzz) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[5].w = _v.w; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[6]).xyzw).xyz, ((h[4]).xyzw).xyz)); _v = saturate(_v); h[3].z = _v.z; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[6]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(min(((r[0]).xxxx), ((h[5]).xyzw))); h[3].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(log2(((h[3]).zzzz).x)); r[0].y = _v.y; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[3]).xyzw)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[2]).wwww) * ((float4(0,0.867493,0.777161,0.506531)).yzww) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(35,0,0,1)).xxxx) * ((float4(35,0,0,1)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[2]).xyzw)); r[3].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((r[0]).xxxx)); h[5].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.228,1,0.949691,0.628)).xyzw) + (-((r[1]).xyzw))); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc7).xyzw).xy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[3]).xyzw) + ((r[1]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[3]).wwww).x)); h[7].z = _v.z; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[5]).xyzw) * ((h[7]).zzzz)); h[5].w = _v.w; }
    { float4 _v = (float4)(((h[5]).xyzw) * ((float4(2,0,0,1)).xxxx)); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[3]).xyzw)) / 2.0; h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).wwww) * ((r[0]).xxxx) + ((h[2]).xyzw)) * 2.0; h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D7CA801 vmoff=0xCD7CA800 raw: 06 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc3).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[1].xy = _v.xy; }
    { float4 _v = (float4)((input.tc1).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[3]).xyzw).xyz)); h[1].x = _v.x; }
    { float4 _v = (float4)(((h[1]).xxxx) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((input.tc2).xyzw) + ((h[0]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[1]).xxxx), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[1]).xyzw).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[0]).xyzw))); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[3]).xyzw).xyz, ((h[2]).xyzw).xyz)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[0]).zzzz).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0,0.0626831,0.103333,0)).yyzz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(1,0,0,1)).xxxx) * ((float4(1,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((r[1]).wwww)); r[3].x = _v.x; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[0]).xxxx)); h[3].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc0).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[3]).xyzw).x)); r[1].x = _v.x; }
    { float4 _v = (float4)(((h[3]).wwww) * ((r[1]).xyzw)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((float4(0.1,0,0,1)).xxxx) + ((r[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D89A801 vmoff=0xCD89A800 raw: 9E 80 17 00 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 3E 81 02 40 C9 00 1C 9D C8 01 00 01 C8 00 3F E1 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
Texture2D   rsx_tex0 : register(t0);
TextureCube rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((input.tc0).xyzw).xy)); h[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((saturate(input.col0)).xyzw)); h[0].xyzw = _v.xyzw; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x02E66001 vmoff=0xC2E66000 raw: 8E 00 17 00 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 02 04 05 00 C8 00 1C 9D C8 02 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((input.tc0).xyzw).xy)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((r[0]).xyzw).xyz, ((float4(0.8,0.6,0.5,1)).xyzw).xyz)); r[2].x = _v.x; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)((-((r[1]).xxxx)) * ((float4(1799.5,1800,0,0)).xxxx) + ((float4(1799.5,1800,0,0)).yyyy)); r[0].w = _v.w; }
    { float4 _v = (float4)(((float4(900,0,0,0)).xxxx) / ((r[0]).wwww).x); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((float4(150,2500,0.7,1)).wwww)); r[2].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xyzw) + (-((float4(150,2500,0.7,1)).xxxx))); r[2].w = _v.w; }
    { float4 _v = (float4)((-((r[0]).xyzw)) + ((r[2]).xxxx)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((float4(0,0,0,-0.5)).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)((-((r[0]).xyzw)) + ((float4(1,0.9,0.7,1)).xyzw)); r[1].xyz = _v.xyz; }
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

/* fp_addr=0x03777801 vmoff=0xC3777800 raw: BE 02 01 00 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 8A 00 17 00 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((input.tc1).xyzw); r[1].xyzw = _v.xyzw; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((input.tc0).xyzw).xy)); r[0].xz = _v.xz; }
    { float4 _v = (float4)((-((r[0]).xxxx)) * ((r[1]).xyzw) + ((r[1]).xyzw)); r[1].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((input.tc2).xyzw) * ((r[0]).xxxx) + ((r[1]).xyzw)); h[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)((h[0]).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[0]).zzzz)); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D702001 vmoff=0xCD702000 raw: 1E 81 01 40 00 02 1C 9C C8 00 00 01 C8 00 00 01 00 00 3F 80 00 00 00 00 00 00 00 00 00 00 00 00 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((float4(1,0,0,0)).xxxx); h[0].xyzw = _v.xyzw; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x02E42001 vmoff=0xC2E42000 raw: A2 00 18 00 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 0E 80 81 40 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float _rsx_shadow_cmp0(float reference, float depth) { return (float)(reference >= depth); }
float4 _rsx_shadow0(float3 coordinate) {
    float reference = saturate(coordinate.z);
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

/* fp_addr=0x03A12401 vmoff=0xC3A12400 raw: 1E 81 01 40 80 02 1C 9C C8 00 00 01 C8 00 00 01 00 00 00 00 00 00 3F 80 00 00 00 00 00 00 00 00 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((float4(0,1,0,0)).xxxy); h[0].xyzw = _v.xyzw; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x038B7801 vmoff=0xC38B7800 raw: 1E 7E 7E 00 C8 00 1C 9D C8 00 00 01 C8 00 00 01 1E 01 01 00 08 02 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((float4(1,0,0,0)).xyxx); r[0].xyzw = _v.xyzw; }
    float4 _o = r[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x038B7001 vmoff=0xC38B7000 raw: 1E 7E 7E 00 C8 00 1C 9D C8 00 00 01 C8 00 00 01 1E 01 01 00 08 02 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((float4(1,0,0,0)).xyxx); r[0].xyzw = _v.xyzw; }
    float4 _o = r[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x038B7401 vmoff=0xC38B7400 raw: 1E 7E 7E 00 C8 00 1C 9D C8 00 00 01 C8 00 00 01 1E 01 01 00 08 02 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((float4(1,0,0,0)).xyxx); r[0].xyzw = _v.xyzw; }
    float4 _o = r[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x02E66C01 vmoff=0xC2E66C00 raw: 1E 7E 7E 00 C8 00 1C 9D C8 00 00 01 C8 00 00 01 1E 01 01 00 80 02 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((float4(0,1,0,0)).xxxy); r[0].xyzw = _v.xyzw; }
    float4 _o = r[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D896801 vmoff=0xCD896800 raw: 9E 00 17 02 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 06 84 03 40 CE 00 1C 9D 00 02 10 00 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).wyzw) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[2].xy = _v.xy; }
    { float4 _v = (float4)(((h[2]).yyyy) * (((input.tc5 * _rsx_inv_w(input.position))).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[2]).xxxx)) * ((h[2]).xxxx) + ((float4(1,0,0,0)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)((-((h[2]).yyyy)) * ((h[2]).yyyy) + ((r[0]).xyzw)); r[2].w = _v.w; }
    { float4 _v = (float4)(rsqrt(abs(((r[2]).wwww).x))); r[0].y = _v.y; }
    { float4 _v = (float4)(((h[2]).xxxx) * (((input.tc2 * _rsx_inv_w(input.position))).xyzw) + (-((r[2]).xyzw))); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((((input.tc1 * _rsx_inv_w(input.position))).xyzw) / ((r[0]).yyyy).x); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((r[3]).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[1].zw = _v.zw; }
    { float4 _v = (float4)(-((r[1]).wwww)); r[3].z = _v.z; }
    { float4 _v = (float4)((r[1]).zzzz); r[3].w = _v.w; }
    { float4 _v = (float4)((input.tc6).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[3].xy = _v.xy; }
    { float4 _v = (float4)(float4(normalize(((h[2]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[3]).xyzw).xyz)); h[2].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[3]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[3]).xyzw).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[4]).xyzw).xyz)); _v = saturate(_v); h[4].x = _v.x; }
    { float4 _v = (float4)(((h[2]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[6].w = _v.w; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((h[6]).xyzw))); h[0].w = _v.w; }
    { float4 _v = (float4)((float4(0.0626667,0.0626667,0.103333,1)).xyzw); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[4]).xyzw).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[3]).xyzw).xyz)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex14.Sample(rsx_samp[14], (-((h[2]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(62.812,0,0,1)).xxxx) * ((float4(62.812,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((r[1]).wwww)); r[1].x = _v.x; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((h[0]).zzzz)); h[2].w = _v.w; }
    { float4 _v = (float4)((-((r[3]).xyzw)) + ((float4(0.93,0.84,0.61,1)).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).xyzw).x)); h[3].z = _v.z; }
    { float4 _v = (float4)(((h[2]).wwww) * ((r[3]).xyzw) + ((float4(0.0626667,0.0626667,0.103333,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((h[3]).zzzz)); h[5].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc0).xyzw).xy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[3]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[5]).xyzw) * ((float4(0.6612,0,0,1)).xxxx)); h[1].w = _v.w; }
    { float4 _v = (float4)(((h[1]).wwww) * ((h[0]).wwww) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((r[2]).xyzw); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x0D861C01 vmoff=0xCD861C00 raw: 9E 02 17 04 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 2E 80 01 40 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
TextureCube rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
TextureCube rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc0).xyzw).xy)); r[1].xyzw = _v.xyzw; }
    { float4 _v = (float4)((saturate(input.col0)).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[2].xyz = _v.xyz; }
    { float4 _v = (float4)((-(((input.tc6 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc6 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].zw = _v.zw; }
    { float4 _v = (float4)(((r[1]).wwww) * ((h[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); r[2].w = _v.w; }
    { float4 _v = (float4)((input.tc3).xyzw); _v = saturate(_v); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(-((r[0]).wwww)); r[2].z = _v.z; }
    { float4 _v = (float4)(((h[3]).xyzw) + ((float4(-0.5,0,0,0)).xxxx)); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((h[2]).xyzw)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[1].xy = _v.xy; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[1]).xyzw).xy)); r[2].x = _v.x; }
    { float4 _v = (float4)((saturate(input.col1)).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((float4(2,0,0,0)).xxxx).xyz)); _v = saturate(_v); h[2].w = _v.w; }
    { float4 _v = (float4)((input.tc5).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[2]).wwww).x)); r[1].w = _v.w; }
    { float4 _v = (float4)(((h[2]).xyzw) * ((h[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((float4(16,0,0,0)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(dot(((input.tc4).xyzw).xyz, ((h[1]).xyzw).xyz)); h[4].z = _v.z; }
    { float4 _v = (float4)(exp2(((r[1]).wwww).x)); r[2].z = _v.z; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((float4(0.477143,0.245344,0.902,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).zzzz) * ((float4(0.477143,0.245344,0.902,1)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[4]).zzzz) * ((float4(0,0,0,10)).xyzw)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(min(((r[2]).xyzw), ((h[0]).wwww))); h[1].x = _v.x; }
    { float4 _v = (float4)(max(((h[4]).zzzz), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[1]).xxxx) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((h[1]).xxxx) + ((h[0]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], (-((input.tc5).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[0]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc2).xyzw); _v = saturate(_v); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], (((input.tc7 * _rsx_inv_w(input.position))).xyzw).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((h[2]).xyzw) + ((r[3]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[0]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(1,0,0,0)).xxxx); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D842401 vmoff=0xCD842400 raw: 46 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 02 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc6 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc6 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[1].z = _v.z; }
    { float4 _v = (float4)((input.tc3).xyzw); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0.2,0,0,1)).xxxx); r[2].x = _v.x; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[2].zw = _v.zw; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xxxx) + ((float4(1,0,0,0)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[1]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[1].z = _v.z; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[1]).xyzw) + ((float4(0.2,0,0,1)).xxxx)); r[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[2]).zwzz).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(min(((r[0]).xyzw), ((h[0]).wwww))); h[4].x = _v.x; }
    { float4 _v = (float4)(((r[0]).zzzz) / ((r[1]).wwww).x); _v = saturate(_v); r[0].x = _v.x; }
    { float4 _v = (float4)((h[1]).xyzw); _v = saturate(_v); r[0].z = _v.z; }
    { float4 _v = (float4)((r[0]).zzzz) * 2.0; r[0].y = _v.y; }
    { float4 _v = (float4)((r[0]).xxxx) * 2.0; r[1].w = _v.w; }
    { float4 _v = (float4)((-((r[0]).yyyy)) + ((float4(3,0,0,0)).xxxx)); r[3].x = _v.x; }
    { float4 _v = (float4)(((h[1]).zzzz) * ((h[1]).zzzz)); r[3].w = _v.w; }
    { float4 _v = (float4)(((r[3]).wwww) * ((r[3]).xyzw)); r[3].x = _v.x; }
    { float4 _v = (float4)((-((r[1]).wwww)) + ((float4(3,0,0,0)).xxxx)); r[0].z = _v.z; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[0]).xyzw)); r[0].x = _v.x; }
    { float4 _v = (float4)(max(((h[1]).zzzz), ((float4(0,0,0,0)).xxxx))); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[0]).zzzz) + (-((r[3]).xyzw))); r[0].x = _v.x; }
    { float4 _v = (float4)(max(((r[0]).xxxx), ((float4(0,0,0,0)).xyzw))); r[1].w = _v.w; }
    { float4 _v = (float4)((float4(0.411765,0.411765,0.411765,1)).xyzw); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).wwww) * ((float4(1,0.2,0.2,1)).xyzw) + ((r[0]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.901,0.901,0.901,1)).xyzw) + ((r[0]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[4]).xxxx) * ((float4(0.199951,0.799805,0,0)).xxxx) + ((float4(0.199951,0.799805,0,0)).yyyy)); h[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((h[0]).wwww)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x0D83FC01 vmoff=0xCD83FC00 raw: 46 00 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc6 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc6 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[0].xy = _v.xy; }
    { float4 _v = (float4)((input.tc3).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).xyzw).xy)); r[0].x = _v.x; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[3]).xyzw).xyz)); h[0].z = _v.z; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(min(((r[0]).xxxx), ((h[0]).zzzz))); h[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xy = _v.xy; }
    { float4 _v = (float4)(float4(normalize(((input.tc1).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.08,0.54,0,1)).yyyy)); r[0].y = _v.y; }
    { float4 _v = (float4)(((r[0]).yyyy) + ((float4(-0.5,0,0,0)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((input.tc2).xyzw) + ((h[3]).xyzw)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[2]).xyzw) * ((r[2]).wwww)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((input.tc5).xyzw) + ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((r[2]).xyzw).xyz, ((r[2]).xyzw).xyz)); r[2].w = _v.w; }
    { float4 _v = (float4)(float4(normalize(((h[1]).xyzw).xyz), 1.0)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((r[2]).xyzw).xyz, ((h[1]).xyzw).xyz)); r[0].y = _v.y; }
    { float4 _v = (float4)((abs((r[0]).xyzw) > 0.0 ? ((r[0]).xyzw) / sqrt(abs(((r[2]).wwww).x)) : (float4)0.0)); r[0].y = _v.y; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[3]).xyzw).xyz)); r[1].z = _v.z; }
    { float4 _v = (float4)((-((r[0]).xyzw)) * ((r[0]).xyzw) + ((float4(1,0,0,0)).xxxx)); r[0].y = _v.y; }
    { float4 _v = (float4)((input.tc0).xxxy); r[0].zw = _v.zw; }
    { float4 _v = (float4)(((r[0]).zwzz) * ((float4(10,0,0,0)).xxxx)); r[2].xy = _v.xy; }
    { float4 _v = (float4)(rsqrt(abs(((r[0]).yyyy).x))); r[0].y = _v.y; }
    { float4 _v = (float4)((1.0 / ((r[0]).yyyy).x)); r[0].y = _v.y; }
    { float4 _v = (float4)(log2(((r[0]).yyyy).x)); r[0].y = _v.y; }
    { float4 _v = (float4)(((r[0]).yyyy) * ((float4(200,15,0,1)).yyyy)); r[0].w = _v.w; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x));
      r[0].y = _v.y;
      cc0.y = r[0].y;
    }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((r[2]).xyzw).xy));
      float4 _p = (float4)((cc0).yyyy != (float4)0.0);
      r[0].z = (_p.z != 0.0) ? _v.z : r[0].z;
    }
    { float4 _v = (float4)(((r[0]).yyyy) * ((r[0]).zzzz)); r[2].x = _v.x; }
    { float4 _v = (float4)(((r[1]).zzzz) * ((float4(1.75,0.25,0,0)).xxxx) + ((float4(1.75,0.25,0,0)).yyyy)); _v = saturate(_v); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[2]).xyzw) * ((r[0]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xxxx) * ((float4(0.43,0.297698,0.18232,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((float4(1,1,1,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((r[1]).zzzz), ((float4(0,0,0,0)).xyzw))); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[0]).wwww)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((h[2]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[2]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0,0,0,1)).xyzw); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((float4(0.12396,0.0801575,0.0552862,1)).xyzw) + ((r[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[0]).xxxx)); r[0].xyz = _v.xyz; }
    PSOutput _out;
    float4 _o0 = r[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = r[2];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    return _out;
}

/* fp_addr=0x02E36C01 vmoff=0xC2E36C00 raw: 9E 00 17 02 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 06 84 03 40 CE 00 1C 9D 00 02 10 00 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).wyzw) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[2].xy = _v.xy; }
    { float4 _v = (float4)(((h[2]).yyyy) * (((input.tc5 * _rsx_inv_w(input.position))).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[2]).xxxx)) * ((h[2]).xxxx) + ((float4(1,0,0,0)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)((-((h[2]).yyyy)) * ((h[2]).yyyy) + ((r[0]).xyzw)); r[2].w = _v.w; }
    { float4 _v = (float4)(rsqrt(abs(((r[2]).wwww).x))); r[0].y = _v.y; }
    { float4 _v = (float4)(((h[2]).xxxx) * (((input.tc2 * _rsx_inv_w(input.position))).xyzw) + (-((r[2]).xyzw))); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((((input.tc1 * _rsx_inv_w(input.position))).xyzw) / ((r[0]).yyyy).x); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((r[3]).xyzw)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[1].zw = _v.zw; }
    { float4 _v = (float4)(-((r[1]).wwww)); r[3].z = _v.z; }
    { float4 _v = (float4)((r[1]).zzzz); r[3].w = _v.w; }
    { float4 _v = (float4)((input.tc6).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).zwzz) + ((float4(0.5,0,0,0)).xxxx)); r[3].xy = _v.xy; }
    { float4 _v = (float4)(float4(normalize(((h[2]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[3]).xyzw).xyz)); h[2].w = _v.w; }
    { float4 _v = (float4)(((input.tc3).xyzw) + ((h[3]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[3]).xyzw).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((r[2]).xyzw).xyz), 1.0)); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[4]).xyzw).xyz)); _v = saturate(_v); h[4].x = _v.x; }
    { float4 _v = (float4)(((h[2]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[6].w = _v.w; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((h[6]).xyzw))); h[0].w = _v.w; }
    { float4 _v = (float4)((float4(0.0626667,0.0626667,0.103333,1)).xyzw); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((h[4]).xyzw).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[3]).xyzw).xyz)); _v = saturate(_v); h[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex14.Sample(rsx_samp[14], (-((h[2]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((float4(23.966,0,0,1)).xxxx) * ((float4(23.966,0,0,1)).xxxx)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((r[1]).wwww)); r[1].x = _v.x; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((h[0]).zzzz)); h[2].w = _v.w; }
    { float4 _v = (float4)((-((r[3]).xyzw)) + ((float4(0.93,0.84,0.61,1)).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[1]).xyzw).x)); h[3].z = _v.z; }
    { float4 _v = (float4)(((h[2]).wwww) * ((r[3]).xyzw) + ((float4(0.0626667,0.0626667,0.103333,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((h[3]).zzzz)); h[5].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc0).xyzw).xy)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[3]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[5]).xyzw) * ((float4(1.8516,0,0,1)).xxxx)); h[1].w = _v.w; }
    { float4 _v = (float4)(((h[1]).wwww) * ((h[0]).wwww) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((r[2]).xyzw); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x02E34801 vmoff=0xC2E34800 raw: 46 02 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 02 01 00 00 04 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc6 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc6 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[1].xy = _v.xy; }
    { float4 _v = (float4)((r[1]).xxxx); r[1].w = _v.w; }
    { float4 _v = (float4)(-((r[1]).yyyy)); r[1].z = _v.z; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).wyzw) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[2].xy = _v.xy; }
    { float4 _v = (float4)((-((h[2]).xxxx)) * ((h[2]).xxxx) + ((float4(1,0,0,0)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)(((h[2]).yyyy) * (((input.tc5 * _rsx_inv_w(input.position))).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[2]).yyyy)) * ((h[2]).yyyy) + ((r[0]).xyzw)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[1]).zzww) + ((float4(0.5,0,0,0)).xxxx)); r[0].yw = _v.yw; }
    { float4 _v = (float4)(rsqrt(abs(((r[2]).wwww).x))); r[1].w = _v.w; }
    { float4 _v = (float4)(((h[2]).xxxx) * (((input.tc4 * _rsx_inv_w(input.position))).xyzw) + (-((r[2]).xyzw))); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0.0626667,0.0626667,0.103333,1)).xyzw); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((((input.tc1 * _rsx_inv_w(input.position))).xyzw) / ((r[1]).wwww).x); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((r[3]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).ywzw).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((r[1]).xyzw).xyz), 1.0)); h[7].xyz = _v.xyz; }
    { float4 _v = (float4)((-((r[2]).xyzw)) + ((float4(0.93,0.84,0.61,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((input.tc3).xyzw); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0.2,0,0,1)).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(1,0,0,0)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)(dot(((h[4]).xyzw).xyz, ((h[7]).xyzw).xyz)); h[0].z = _v.z; }
    { float4 _v = (float4)(((h[0]).zzzz) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((h[0]).xyzw))); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[0]).zzzz) + ((float4(0.2,0,0,1)).xxxx)); r[3].x = _v.x; }
    { float4 _v = (float4)(((r[3]).xyzw) / ((r[0]).wwww).x); _v = saturate(_v); r[3].x = _v.x; }
    { float4 _v = (float4)((h[0]).zzzz) * 2.0; h[6].w = _v.w; }
    { float4 _v = (float4)(dot(((h[4]).xyzw).xyz, ((h[7]).xyzw).xyz)); _v = saturate(_v); h[3].z = _v.z; }
    { float4 _v = (float4)(((h[6]).wwww) * ((h[7]).xyzw) + (-((h[4]).xyzw))); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((h[3]).zzzz)); h[1].w = _v.w; }
    { float4 _v = (float4)((h[0]).zzzz); _v = saturate(_v); r[1].w = _v.w; }
    { float4 _v = (float4)(dot(((h[4]).xyzw).xyz, ((input.tc2).xyzw).xyz)); _v = saturate(_v); h[1].z = _v.z; }
    { float4 _v = (float4)((r[1]).xyzw) * 2.0; r[2].w = _v.w; }
    { float4 _v = (float4)((r[1]).xyzw); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[1]).wwww) * ((r[1]).xyzw) + ((float4(0.0626667,0.0626667,0.103333,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[0]).zzzz) * ((h[0]).zzzz)); r[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex14.Sample(rsx_samp[14], (-((h[7]).xyzw)).xyz)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((r[3]).xyzw) * 2.0; r[2].x = _v.x; }
    { float4 _v = (float4)((-((r[2]).wwww)) + ((float4(3,0,0,0)).xxxx)); r[3].y = _v.y; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((float4(1,0.914854,0.793,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((-((r[2]).xxxx)) + ((float4(0,0,0,3)).xyzw)); r[3].w = _v.w; }
    { float4 _v = (float4)(((r[1]).wwww) * ((r[3]).yyyy)); r[2].x = _v.x; }
    { float4 _v = (float4)(((r[3]).xxxx) * ((r[3]).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[2]).wwww) * ((r[3]).wwww) + (-((r[2]).xyzw))); r[3].x = _v.x; }
    { float4 _v = (float4)(log2(((h[1]).zzzz).x)); r[3].y = _v.y; }
    { float4 _v = (float4)(((r[3]).yyyy) * ((float4(6.612,0,0,1)).xxxx)); r[2].x = _v.x; }
    { float4 _v = (float4)(max(((r[3]).xxxx), ((float4(0,0,0,0)).yyyy))); r[2].w = _v.w; }
    { float4 _v = (float4)(((r[2]).wwww) * ((float4(1,0.2,0.2,1)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[2]).xyzw).x)); r[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], ((input.tc0).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((r[1]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.5292,0,0,1)).xxxx)); r[0].x = _v.x; }
    { float4 _v = (float4)(((r[0]).xxxx) * ((h[0]).wwww) + ((r[2]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    PSOutput _out;
    float4 _o0 = h[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = h[4];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = h[6];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    return _out;
}

/* fp_addr=0x02E2F001 vmoff=0xC2E2F000 raw: 58 04 3A 01 20 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 54 08 1C 9D C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
Texture2D   rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
struct PSOutput {
    float4 t0 : SV_TARGET0;
    float4 t1 : SV_TARGET1;
    float4 t2 : SV_TARGET2;
    float4 t3 : SV_TARGET3;
};
PSOutput main(PSInput input) {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc6 * _rsx_inv_w(input.position))).xxyx)) / (((input.tc6 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[2].zw = _v.zw; }
    { float4 _v = (float4)((r[2]).zzzz); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[2]).wwww)); r[0].z = _v.z; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[4].xy = _v.xy; }
    { float4 _v = (float4)(float4(normalize((((input.tc1 * _rsx_inv_w(input.position))).xyzw).xyz), 1.0)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)((input.tc3).xyzw); h[4].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[4]).yyyy) + ((float4(-0.5,0,0,0)).xxxx)); r[4].w = _v.w; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[4]).xyzw).xyz)); r[2].w = _v.w; }
    { float4 _v = (float4)((input.tc5).xyzw); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).wwww) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); r[1].x = _v.x; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[3].x = _v.x; }
    { float4 _v = (float4)(min(((r[3]).xxxx), ((r[1]).xxxx))); r[3].w = _v.w; }
    { float4 _v = (float4)(((r[4]).wwww) + ((float4(0.08,0.54,0,1)).yyyy)); r[1].x = _v.x; }
    { float4 _v = (float4)((r[1]).xyzw); r[1].zw = _v.zw; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[1]).xxxx) + ((h[3]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(((input.tc2).xyzw) + ((h[4]).xyzw)); h[1].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((r[3]).xyzw).xyz, ((r[3]).xyzw).xyz)); r[2].z = _v.z; }
    { float4 _v = (float4)(float4(normalize(((h[1]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((r[3]).xyzw).xyz)); r[3].x = _v.x; }
    { float4 _v = (float4)((input.tc0).xxxy); r[0].zw = _v.zw; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((float4(10,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((r[0]).zwzz).xy)); r[0].z = _v.z; }
    { float4 _v = (float4)((abs((r[3]).xxxx) > 0.0 ? ((r[3]).xxxx) / sqrt(abs(((r[2]).zzzz).x)) : (float4)0.0)); r[0].w = _v.w; }
    { float4 _v = (float4)((-((r[0]).xyzw)) * ((r[0]).xyzw) + ((float4(1,0,0,0)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)(rsqrt(abs(((r[0]).wwww).x))); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[4]).wwww) + ((float4(0.08,0.54,0,1)).xxxx)); r[3].x = _v.x; }
    { float4 _v = (float4)(((h[0]).xyzw) * ((r[3]).xxxx) + ((h[3]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)((1.0 / ((r[0]).wwww).x)); r[0].w = _v.w; }
    { float4 _v = (float4)((r[1]).xyzw); r[1].xy = _v.xy; }
    { float4 _v = (float4)(log2(((r[0]).wwww).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(dot(((r[3]).xyzw).xyz, ((h[2]).xyzw).xyz)); r[1].x = _v.x; }
    { float4 _v = (float4)(dot(((r[3]).xyzw).xyz, ((r[3]).xyzw).xyz)); r[1].y = _v.y; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((float4(150,15,0,1)).yyyy)); r[0].w = _v.w; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[0]).zzzz)); r[1].w = _v.w; }
    { float4 _v = (float4)((abs((r[1]).xyzw) > 0.0 ? ((r[1]).xyzw) / sqrt(abs(((r[1]).yyyy).x)) : (float4)0.0)); r[1].x = _v.x; }
    { float4 _v = (float4)((-((r[1]).xxxx)) * ((r[1]).xxxx) + ((float4(1,0,0,0)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((h[4]).xyzw).xyz)); _v = saturate(_v); r[0].z = _v.z; }
    { float4 _v = (float4)(rsqrt(abs(((r[0]).wwww).x))); r[0].w = _v.w; }
    { float4 _v = (float4)((float4(0.0626667,0.0626667,0.103333,1)).xyzw); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((-((r[1]).xyzw)) + ((float4(0.93,0.84,0.61,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) * ((r[0]).zzzz)); r[4].w = _v.w; }
    { float4 _v = (float4)(((r[4]).wwww) * ((r[1]).xyzw) + ((float4(0.0626667,0.0626667,0.103333,1)).xyzw)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)((1.0 / ((r[0]).wwww).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).wwww) * ((float4(0.77686,0.434245,0.135453,1)).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((float4(1.75,0.25,0,0)).xxxx) + ((float4(1.75,0.25,0,0)).yyyy)); _v = saturate(_v); r[1].w = _v.w; }
    { float4 _v = (float4)(rsx_tex14.Sample(rsx_samp[14], (-((h[0]).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(log2(((r[0]).wwww).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((float4(0.58678,0.306079,0.146695,1)).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((float4(150,15,0,1)).xxxx)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[2]).xyzw)); r[3].xyz = _v.xyz; }
    { float4 _v = (float4)(exp2(((r[0]).wwww).x)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.627,0.61168,0.484044,1)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)((float4(0,0,0,1)).xyzw); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[1]).wwww)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[3]).wwww) + ((r[3]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((r[1]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[4]).xxxx)); r[0].xyz = _v.xyz; }
    PSOutput _out;
    float4 _o0 = r[0];
    _out.t0 = (_o0 == _o0) ? _o0 : (float4)0;
    float4 _o1 = r[2];
    _out.t1 = (_o1 == _o1) ? _o1 : (float4)0;
    float4 _o2 = r[3];
    _out.t2 = (_o2 == _o2) ? _o2 : (float4)0;
    float4 _o3 = r[4];
    _out.t3 = (_o3 == _o3) ? _o3 : (float4)0;
    return _out;
}

/* fp_addr=0x02E6C801 vmoff=0xC2E6C800 raw: 9E 82 17 00 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 3E 80 01 40 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((input.tc0).xyzw).xy)); h[1].xyzw = _v.xyzw; }
    { float4 _v = (float4)((saturate(input.col0)).xyzw); h[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((h[1]).xyzw) * ((h[0]).xyzw)); h[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)((float4)(((h[1]).wwww) <  ((float4(0.0010004,0,0,0)).xxxx)));
      cc0.x = _v.x;
    }
    if (any(cc0.xxxx != (float4)0)) discard;
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x02E6C801 vmoff=0xC2E6C800 raw: 9E 82 17 00 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 3E 80 01 40 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((input.tc0).xyzw).xy)); h[1].xyzw = _v.xyzw; }
    { float4 _v = (float4)((saturate(input.col0)).xyzw); h[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((h[1]).xyzw) * ((h[0]).xyzw)); h[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)((float4)(((h[1]).wwww) <  ((float4(0.0010004,0,0,0)).xxxx)));
      cc0.x = _v.x;
    }
    if (any(cc0.xxxx != (float4)0)) discard;
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x02E6C801 vmoff=0xC2E6C800 raw: 9E 82 17 00 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 3E 80 01 40 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((input.tc0).xyzw).xy)); h[1].xyzw = _v.xyzw; }
    { float4 _v = (float4)((saturate(input.col0)).xyzw); h[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((h[1]).xyzw) * ((h[0]).xyzw)); h[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)((float4)(((h[1]).wwww) <  ((float4(0.0010004,0,0,0)).xxxx)));
      cc0.x = _v.x;
    }
    if (any(cc0.xxxx != (float4)0)) discard;
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x02E6C801 vmoff=0xC2E6C800 raw: 9E 82 17 00 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 3E 80 01 40 C8 01 1C 9D C8 00 00 01 C8 00 3F E1 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((input.tc0).xyzw).xy)); h[1].xyzw = _v.xyzw; }
    { float4 _v = (float4)((saturate(input.col0)).xyzw); h[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((h[1]).xyzw) * ((h[0]).xyzw)); h[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)((float4)(((h[1]).wwww) <  ((float4(0.0010004,0,0,0)).xxxx)));
      cc0.x = _v.x;
    }
    if (any(cc0.xxxx != (float4)0)) discard;
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D815001 vmoff=0xCD815000 raw: C6 00 3A 00 02 01 1C 9E FE 01 50 01 C8 00 BF E1 10 00 01 00 00 00 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
TextureCube rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc2 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc2 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[0].xy = _v.xy; }
    { float4 _v = (float4)((r[0]).xxxx); r[0].w = _v.w; }
    { float4 _v = (float4)(-((r[0]).yyyy)); r[0].z = _v.z; }
    { float4 _v = (float4)((input.tc1).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[0].zw = _v.zw; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[0]).zwzz).xy)); r[1].x = _v.x; }
    { float4 _v = (float4)(dot(((h[0]).xyzw).xyz, ((input.tc3).xyzw).xyz)); h[1].z = _v.z; }
    { float4 _v = (float4)(((h[1]).zzzz) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].x = _v.x; }
    { float4 _v = (float4)(min(((r[1]).xxxx), ((h[0]).xxxx))); h[1].w = _v.w; }
    { float4 _v = (float4)(max(((h[1]).zzzz), ((float4(0,0,0,0)).xxxx))); r[1].x = _v.x; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((input.tc1).xyzw)).xyz)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xxxx) * ((h[1]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)(((r[0]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[0]).xyzw)); r[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[0]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].xyzw = _v.xyzw; }
    { float4 _v = (float4)(((r[0]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).xyzw); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

/* fp_addr=0x0D817801 vmoff=0xCD817800 raw: 06 04 3A 01 02 01 1C 9E FE 01 50 01 C8 00 BF E1 04 06 01 00 00 08 1C 9C C8 00 00 01 C8 00 00 01 */
struct PSInput {
    float4 position : SV_POSITION; float4 col0 : COLOR0; float4 col1 : COLOR1;
    float4 fog : FOG;
    float4 tc0:TEXCOORD0; float4 tc1:TEXCOORD1; float4 tc2:TEXCOORD2; float4 tc3:TEXCOORD3;
    float4 tc4:TEXCOORD4; float4 tc5:TEXCOORD5; float4 tc6:TEXCOORD6; float4 tc7:TEXCOORD7;
};
#ifdef RSX_FRAGCOORD_W_IS_RCP
#define _rsx_inv_w(p) ((p).w)
#else
#define _rsx_inv_w(p) (1.0 / (p).w)
#endif
Texture2D   rsx_tex0 : register(t0);
Texture2D   rsx_tex1 : register(t1);
TextureCube rsx_tex2 : register(t2);
Texture2D   rsx_tex3 : register(t3);
Texture2D   rsx_tex4 : register(t4);
Texture2D   rsx_tex5 : register(t5);
Texture2D   rsx_tex6 : register(t6);
TextureCube rsx_tex7 : register(t7);
TextureCube rsx_tex8 : register(t8);
Texture2D   rsx_tex9 : register(t9);
Texture2D   rsx_tex10 : register(t10);
Texture2D   rsx_tex11 : register(t11);
Texture2D   rsx_tex12 : register(t12);
Texture2D   rsx_tex13 : register(t13);
TextureCube rsx_tex14 : register(t14);
Texture2D   rsx_tex15 : register(t15);
SamplerState rsx_samp[16] : register(s0);
float4 main(PSInput input) : SV_TARGET {
    float4 r[48]; float4 h[48];
    [unroll] for (int _i = 0; _i < 48; _i++) { r[_i] = (float4)0; h[_i] = (float4)0; }
    float4 cc0 = (float4)0; float4 cc1 = (float4)0;
    { float4 _v = (float4)((-(((input.tc4 * _rsx_inv_w(input.position))).yxxx)) / (((input.tc4 * _rsx_inv_w(input.position))).wwww).x) / 2.0; r[2].xy = _v.xy; }
    { float4 _v = (float4)((r[2]).xxxx); r[3].y = _v.y; }
    { float4 _v = (float4)(rsx_tex1.Sample(rsx_samp[1], ((input.tc0).xyzw).xy)); r[0].yzw = _v.yzw; }
    { float4 _v = (float4)(((r[0]).wywy) + ((float4(-0.5,0,0,0)).xxxx)) * 2.0; h[1].zw = _v.zw; }
    { float4 _v = (float4)(-((r[2]).yyyy)); r[3].x = _v.x; }
    { float4 _v = (float4)((-((h[1]).zzzz)) * ((h[1]).zzzz) + ((float4(1,0,0,0)).xxxx)); r[2].w = _v.w; }
    { float4 _v = (float4)(((h[1]).wwww) * ((input.tc5).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[1]).zzzz) * ((input.tc2).xyzw) + (-((h[0]).xyzw))); h[3].xyz = _v.xyz; }
    { float4 _v = (float4)((-((h[1]).xyzw)) * ((h[1]).xyzw) + ((r[2]).xyzw)); r[0].w = _v.w; }
    { float4 _v = (float4)((input.tc1).xyzw); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[3]).xyzw) + ((float4(0.5,0,0,0)).xxxx)); r[2].xy = _v.xy; }
    { float4 _v = (float4)((input.tc6).xyzw); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[3].w = _v.w; }
    { float4 _v = (float4)(rsqrt(abs(((r[0]).wwww).x))); h[5].x = _v.x; }
    { float4 _v = (float4)(((h[3]).xyzw) * ((float4(10,0,0,0)).xxxx)); _v = saturate(_v); h[0].w = _v.w; }
    { float4 _v = (float4)(((h[2]).xyzw) / ((h[5]).xyzw).x); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(((h[3]).xyzw) + ((h[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex0.Sample(rsx_samp[0], ((r[2]).xyzw).xy)); r[2].x = _v.x; }
    { float4 _v = (float4)(float4(normalize(((r[1]).xyzw).xyz), 1.0)); h[2].xyz = _v.xyz; }
    { float4 _v = (float4)(dot(((h[2]).xyzw).xyz, ((h[0]).xyzw).xyz)); h[2].w = _v.w; }
    { float4 _v = (float4)(min(((r[2]).xxxx), ((h[0]).xyzw))); h[3].w = _v.w; }
    { float4 _v = (float4)(rsx_tex3.Sample(rsx_samp[3], ((input.tc7).xyzw).xy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(max(((h[2]).xyzw), ((float4(0,0,0,0)).xxxx))); r[2].w = _v.w; }
    { float4 _v = (float4)(rsx_tex2.Sample(rsx_samp[2], (-((h[2]).xyzw)).xyz)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) * ((r[2]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((h[3]).xyzw)); r[1].w = _v.w; }
    { float4 _v = (float4)(((r[1]).wwww) * ((float4(0.867493,0.777161,0.506531,0)).xyzw) + ((r[1]).xyzw)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[1]).xyzw) + ((float4(0.0626831,0.103333,0,0)).xxyy)); r[2].xyz = _v.xyz; }
    { float4 _v = (float4)(rsx_tex4.Sample(rsx_samp[4], ((input.tc0).xyzw).xy)); r[1].xyz = _v.xyz; }
    { float4 _v = (float4)(((r[2]).xyzw) * ((r[1]).xyzw)); h[0].xyz = _v.xyz; }
    { float4 _v = (float4)((r[0]).zzzz); h[0].w = _v.w; }
    float4 _o = h[0];
    return (_o == _o) ? _o : (float4)0;
}

