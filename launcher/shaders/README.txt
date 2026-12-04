RE:PAIN multiplayer: picture shaders for the join window
=========================================================

When you join a game, the host's picture can go through a chain of pixel shaders on your PC before it is shown.
Only your own window changes: the game, the host and the other players do not.

chain.txt     the passes, in order (built-in: fxaa, sharpen, light; or a .hlsl file in this folder)
F2            in the join window: shaders on / off
Settings      MULTIPLAYER > Join > "Picture shaders (F2)" off = the window draws without Direct3D

Built-in passes
  fxaa      anti-aliasing: smooths jagged edges
  sharpen   sharpening that holds back on hard edges (no halos); good after fxaa
  light     local contrast, more colour in dull areas, a slight lift of the shadows

Your own pass: a .hlsl file with only the function below. These are already declared for you:
  Texture2D src;                 the previous pass's picture (the first pass: the picture from the host)
  SamplerState linearClamp;
  float4 size;                   (width, height, 1/width, 1/height) of src
  float4 params;                 (seconds since the window opened, frame number, 0, 0)
  float luma(float3 c);          brightness (Rec. 709)

  float4 main(float4 pos : SV_POSITION, float2 uv : TEXCOORD0) : SV_TARGET {
      return float4(src.Sample(linearClamp, uv).rgb, 1);
  }

Shader model 4.0 (ps_4_0). A pass that does not compile is left out and the others still run; the reason is
in work\launcher.log (lines starting with "netplay join: picture"). The passes run at the picture's own size
(480p to 720p), before it is scaled to the window.
