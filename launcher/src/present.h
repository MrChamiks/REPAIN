// present.h -- the MULTIPLAYER join window's picture through Direct3D 11 and a chain of pixel shaders
// (anti-aliasing, sharpening, lighting, or the player's own .hlsl files). Only the join window's own picture is
// changed: the game, the host and the other players are not.
//
// The chain: <shaders dir>\chain.txt, one pass per line, in order -- a built-in name (fxaa, sharpen, light) or a
// .hlsl file in that folder; '#' starts a comment. Without chain.txt: fxaa, sharpen. A pass that does not compile
// is left out (the log says why); if Direct3D 11 is not available the window draws with GDI as before.
//
// A shader file holds only `float4 main(float4 pos : SV_POSITION, float2 uv : TEXCOORD0) : SV_TARGET`; these are
// declared before it:
//   Texture2D src : register(t0);           the previous pass's output (the first pass: the received picture)
//   SamplerState linearClamp : register(s0);
//   cbuffer RepainCB : register(b0) { float4 size; float4 params; }
//       size   = (width, height, 1/width, 1/height) of src
//       params = (seconds since start, frame number, 0, 0)
//   float luma(float3 c)                    Rec. 709 luma
#pragma once
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>

#include <cstdint>
#include <string>
#include <vector>

namespace netplay {

class Presenter {
public:
    ~Presenter();
    // Direct3D 11 on `hwnd` and the chain from `shaderDir` (empty: built-in default chain). False: use GDI.
    bool Init(HWND hwnd, const std::wstring& shaderDir, std::wstring& log);
    // Draws the picture (BGRX, w x h) letterboxed, the chain applied when `effects` is true, then the text box
    // `overlay` (BGRA, ow x oh, top-left at 10,10; none when ow == 0). False: drawing failed, use GDI.
    bool Draw(const uint8_t* bgrx, int w, int h, bool effects, const uint8_t* overlay, int ow, int oh);
    void Resize();
    int Passes() const { return (int)passes_.size(); }
    const std::wstring& ChainText() const { return chainText_; }

private:
    struct Pass { std::wstring name; void* ps = nullptr; };
    struct Target { void* tex = nullptr; void* rtv = nullptr; void* srv = nullptr; int w = 0, h = 0; };
    HWND hwnd_ = nullptr;
    void *dev_ = nullptr, *ctx_ = nullptr, *swap_ = nullptr, *backRtv_ = nullptr, *vs_ = nullptr, *copyPs_ = nullptr;
    void *sampler_ = nullptr, *cb_ = nullptr, *blend_ = nullptr;
    void *srcTex_ = nullptr, *srcSrv_ = nullptr, *ovlTex_ = nullptr, *ovlSrv_ = nullptr;
    int srcW_ = 0, srcH_ = 0, ovlW_ = 0, ovlH_ = 0;
    Target rt_[2];
    std::vector<Pass> passes_;
    std::wstring chainText_;
    uint32_t frame_ = 0;
    double t0_ = 0;
    bool resized_ = true;
    void Release();
    bool EnsureTargets(int w, int h);
    bool Upload(void** tex, void** srv, int* tw, int* th, const uint8_t* px, int w, int h);
    void* Compile(const std::string& body, const std::wstring& name, std::wstring& err);
};

}  // namespace netplay
