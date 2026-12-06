// present.cpp -- see present.h.
#include "present.h"

#include <d3d11.h>
#include <d3dcompiler.h>
#include <dxgi.h>

#include <algorithm>
#include <chrono>
#include <cstring>

namespace netplay {

#define DEV ((ID3D11Device*)dev_)
#define CTX ((ID3D11DeviceContext*)ctx_)
#define SWAP ((IDXGISwapChain*)swap_)

template <class T> static void Rel(void*& p) {
    if (p) { ((T*)p)->Release(); p = nullptr; }
}

static double Seconds() {
    using namespace std::chrono;
    return duration<double>(steady_clock::now().time_since_epoch()).count();
}

// ---- shaders ---------------------------------------------------------------------------------------------------
static const char* kHeader = R"(
Texture2D src : register(t0);
SamplerState linearClamp : register(s0);
cbuffer RepainCB : register(b0) { float4 size; float4 params; };
float luma(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }
#line 1
)";

static const char* kVS = R"(
struct VO { float4 pos : SV_POSITION; float2 uv : TEXCOORD0; };
VO main(uint id : SV_VertexID) {
    VO o;
    o.uv = float2((id << 1) & 2, id & 2);
    o.pos = float4(o.uv * float2(2, -2) + float2(-1, 1), 0, 1);
    return o;
}
)";

// the final scale to the window (opaque) and the text box (premultiplied alpha)
static const char* kCopy = R"(
float4 main(float4 pos : SV_POSITION, float2 uv : TEXCOORD0) : SV_TARGET {
    return float4(src.Sample(linearClamp, uv).rgb, 1);
}
)";
static const char* kOverlay = R"(
float4 main(float4 pos : SV_POSITION, float2 uv : TEXCOORD0) : SV_TARGET {
    return src.Sample(linearClamp, uv);
}
)";

// fxaa: luma edge detection, then a blur along the edge (the classic fast approximate anti-aliasing approach)
static const char* kFxaa = R"(
float4 main(float4 pos : SV_POSITION, float2 uv : TEXCOORD0) : SV_TARGET {
    float2 px = size.zw;
    float3 rgbM = src.Sample(linearClamp, uv).rgb;
    float lM = luma(rgbM);
    float lNW = luma(src.Sample(linearClamp, uv + float2(-px.x, -px.y)).rgb);
    float lNE = luma(src.Sample(linearClamp, uv + float2( px.x, -px.y)).rgb);
    float lSW = luma(src.Sample(linearClamp, uv + float2(-px.x,  px.y)).rgb);
    float lSE = luma(src.Sample(linearClamp, uv + float2( px.x,  px.y)).rgb);
    float lMin = min(lM, min(min(lNW, lNE), min(lSW, lSE)));
    float lMax = max(lM, max(max(lNW, lNE), max(lSW, lSE)));
    if (lMax - lMin < max(0.0312, lMax * 0.125)) return float4(rgbM, 1);   // no edge here
    float2 dir = float2(-((lNW + lNE) - (lSW + lSE)), (lNW + lSW) - (lNE + lSE));
    float reduce = max((lNW + lNE + lSW + lSE) * 0.03125, 1.0 / 128.0);
    float rcpMin = 1.0 / (min(abs(dir.x), abs(dir.y)) + reduce);
    dir = clamp(dir * rcpMin, -8.0, 8.0) * px;
    float3 a = 0.5 * (src.Sample(linearClamp, uv + dir * (1.0 / 3.0 - 0.5)).rgb +
                      src.Sample(linearClamp, uv + dir * (2.0 / 3.0 - 0.5)).rgb);
    float3 b = a * 0.5 + 0.25 * (src.Sample(linearClamp, uv - dir * 0.5).rgb + src.Sample(linearClamp, uv + dir * 0.5).rgb);
    float lB = luma(b);
    return float4((lB < lMin || lB > lMax) ? a : b, 1);
}
)";

// sharpen: a negative cross lobe, weaker where the local contrast is already high (no halos on hard edges)
static const char* kSharpen = R"(
float4 main(float4 pos : SV_POSITION, float2 uv : TEXCOORD0) : SV_TARGET {
    float2 px = size.zw;
    float3 c = src.Sample(linearClamp, uv).rgb;
    float3 n = src.Sample(linearClamp, uv + float2(0, -px.y)).rgb;
    float3 s = src.Sample(linearClamp, uv + float2(0,  px.y)).rgb;
    float3 w = src.Sample(linearClamp, uv + float2(-px.x, 0)).rgb;
    float3 e = src.Sample(linearClamp, uv + float2( px.x, 0)).rgb;
    float3 mn = min(c, min(min(n, s), min(w, e)));
    float3 mx = max(c, max(max(n, s), max(w, e)));
    float3 amp = sqrt(saturate(min(mn, 1.0 - mx) / max(mx, 1e-4)));
    float3 wgt = -amp * 0.16;
    return float4(saturate((c + (n + s + w + e) * wgt) / (1.0 + 4.0 * wgt)), 1);
}
)";

// light: local contrast ("clarity"), more colour in dull areas (vibrance), a slight lift of the shadows.
// A picture-only effect: it brightens what the stream shows, it does not change the game's lighting.
static const char* kLight = R"(
float4 main(float4 pos : SV_POSITION, float2 uv : TEXCOORD0) : SV_TARGET {
    float2 r = size.zw * 4.0;
    float3 c = src.Sample(linearClamp, uv).rgb;
    float3 blur = c;
    blur += src.Sample(linearClamp, uv + float2(-r.x, 0)).rgb + src.Sample(linearClamp, uv + float2(r.x, 0)).rgb;
    blur += src.Sample(linearClamp, uv + float2(0, -r.y)).rgb + src.Sample(linearClamp, uv + float2(0, r.y)).rgb;
    blur += src.Sample(linearClamp, uv + r * 0.7).rgb + src.Sample(linearClamp, uv - r * 0.7).rgb;
    blur += src.Sample(linearClamp, uv + float2(r.x, -r.y) * 0.7).rgb + src.Sample(linearClamp, uv + float2(-r.x, r.y) * 0.7).rgb;
    blur /= 9.0;
    float3 res = c + (luma(c) - luma(blur)) * 0.35;
    float l = luma(res);
    float sat = max(res.r, max(res.g, res.b)) - min(res.r, min(res.g, res.b));
    res = lerp(float3(l, l, l), res, 1.0 + 0.25 * (1.0 - sat));
    return float4(pow(saturate(res), 0.95), 1);
}
)";

static const struct { const wchar_t* name; const char* body; } kBuiltins[] = {
    {L"fxaa", kFxaa}, {L"sharpen", kSharpen}, {L"light", kLight},
};

typedef HRESULT(WINAPI* CompileFn)(LPCVOID, SIZE_T, LPCSTR, const D3D_SHADER_MACRO*, ID3DInclude*, LPCSTR, LPCSTR, UINT,
                                    UINT, ID3DBlob**, ID3DBlob**);
static CompileFn Compiler() {
    static CompileFn fn = nullptr;
    static bool tried = false;
    if (!tried) {
        tried = true;
        for (const wchar_t* n : {L"d3dcompiler_47.dll", L"d3dcompiler_46.dll", L"d3dcompiler_43.dll"})
            if (HMODULE m = LoadLibraryW(n)) {
                fn = (CompileFn)(void*)GetProcAddress(m, "D3DCompile");
                if (fn) break;
            }
    }
    return fn;
}

static ID3DBlob* CompileBlob(const std::string& src, const char* target, std::wstring& err) {
    CompileFn fn = Compiler();
    if (!fn) { err = L"no shader compiler (d3dcompiler_47.dll)"; return nullptr; }
    ID3DBlob *code = nullptr, *msg = nullptr;
    HRESULT hr = fn(src.data(), src.size(), "repain", nullptr, nullptr, "main", target, D3DCOMPILE_OPTIMIZATION_LEVEL3, 0,
                    &code, &msg);
    if (FAILED(hr)) {
        std::string m = msg ? std::string((const char*)msg->GetBufferPointer(), msg->GetBufferSize()) : "failed";
        while (!m.empty() && (m.back() == '\n' || m.back() == '\r' || m.back() == 0)) m.pop_back();
        err.assign(m.begin(), m.end());
        if (code) code->Release();
        code = nullptr;
    }
    if (msg) msg->Release();
    return code;
}

void* Presenter::Compile(const std::string& body, const std::wstring& name, std::wstring& err) {
    ID3DBlob* b = CompileBlob(std::string(kHeader) + body, "ps_4_0", err);
    if (!b) return nullptr;
    ID3D11PixelShader* ps = nullptr;
    if (FAILED(DEV->CreatePixelShader(b->GetBufferPointer(), b->GetBufferSize(), nullptr, &ps))) err = L"CreatePixelShader failed";
    b->Release();
    return ps;
}

static std::string ReadFileA(const std::wstring& p, bool* ok) {
    *ok = false;
    HANDLE f = CreateFileW(p.c_str(), GENERIC_READ, FILE_SHARE_READ, nullptr, OPEN_EXISTING, 0, nullptr);
    if (f == INVALID_HANDLE_VALUE) return std::string();
    std::string s;
    char buf[8192];
    DWORD n = 0;
    while (ReadFile(f, buf, sizeof buf, &n, nullptr) && n) s.append(buf, n);
    CloseHandle(f);
    *ok = true;
    return s;
}

// ---- setup -----------------------------------------------------------------------------------------------------
Presenter::~Presenter() { Release(); }

void Presenter::Release() {
    for (auto& p : passes_) Rel<ID3D11PixelShader>(p.ps);
    passes_.clear();
    for (auto& t : rt_) { Rel<ID3D11ShaderResourceView>(t.srv); Rel<ID3D11RenderTargetView>(t.rtv); Rel<ID3D11Texture2D>(t.tex); t.w = t.h = 0; }
    Rel<ID3D11ShaderResourceView>(srcSrv_); Rel<ID3D11Texture2D>(srcTex_);
    Rel<ID3D11ShaderResourceView>(ovlSrv_); Rel<ID3D11Texture2D>(ovlTex_);
    Rel<ID3D11RenderTargetView>(backRtv_);
    Rel<ID3D11BlendState>(blend_); Rel<ID3D11Buffer>(cb_); Rel<ID3D11SamplerState>(sampler_);
    Rel<ID3D11PixelShader>(copyPs_); Rel<ID3D11VertexShader>(vs_);
    Rel<IDXGISwapChain>(swap_); Rel<ID3D11DeviceContext>(ctx_); Rel<ID3D11Device>(dev_);
}

bool Presenter::Init(HWND hwnd, const std::wstring& shaderDir, std::wstring& log) {
    hwnd_ = hwnd;
    t0_ = Seconds();
    DXGI_SWAP_CHAIN_DESC sd = {};
    sd.BufferDesc.Format = DXGI_FORMAT_B8G8R8A8_UNORM;
    sd.SampleDesc.Count = 1;
    sd.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT;
    sd.OutputWindow = hwnd;
    sd.Windowed = TRUE;
    // flip model where Windows has it (no tearing, low delay), else the old blt model
    struct { DXGI_SWAP_EFFECT fx; UINT buffers; } modes[] = {{DXGI_SWAP_EFFECT_FLIP_DISCARD, 2}, {DXGI_SWAP_EFFECT_DISCARD, 1}};
    HRESULT hr = E_FAIL;
    for (D3D_DRIVER_TYPE dt : {D3D_DRIVER_TYPE_HARDWARE, D3D_DRIVER_TYPE_WARP}) {
        for (auto& m : modes) {
            sd.SwapEffect = m.fx;
            sd.BufferCount = m.buffers;
            ID3D11Device* d = nullptr;
            ID3D11DeviceContext* c = nullptr;
            IDXGISwapChain* s = nullptr;
            hr = D3D11CreateDeviceAndSwapChain(nullptr, dt, nullptr, 0, nullptr, 0, D3D11_SDK_VERSION, &sd, &s, &d, nullptr, &c);
            if (SUCCEEDED(hr)) { dev_ = d; ctx_ = c; swap_ = s; break; }
        }
        if (dev_) break;
    }
    if (!dev_) {
        wchar_t b[96];
        swprintf(b, 96, L"no Direct3D 11 (0x%08lX)", (unsigned long)hr);
        log = b;
        return false;
    }
    std::wstring err;
    ID3DBlob* vb = CompileBlob(kVS, "vs_4_0", err);
    ID3D11VertexShader* vs = nullptr;
    if (vb) { DEV->CreateVertexShader(vb->GetBufferPointer(), vb->GetBufferSize(), nullptr, &vs); vb->Release(); }
    vs_ = vs;
    copyPs_ = Compile(kCopy, L"copy", err);
    void* ovl = Compile(kOverlay, L"overlay", err);
    if (!vs_ || !copyPs_ || !ovl) {
        log = L"shader setup failed: " + err;
        Rel<ID3D11PixelShader>(ovl);
        Release();
        return false;
    }
    passes_.push_back({L"(overlay)", ovl});  // passes_[0] is the text box shader, not part of the chain

    D3D11_SAMPLER_DESC smp = {};
    smp.Filter = D3D11_FILTER_MIN_MAG_MIP_LINEAR;
    smp.AddressU = smp.AddressV = smp.AddressW = D3D11_TEXTURE_ADDRESS_CLAMP;
    smp.MaxLOD = D3D11_FLOAT32_MAX;
    ID3D11SamplerState* ss = nullptr;
    DEV->CreateSamplerState(&smp, &ss);
    sampler_ = ss;
    D3D11_BUFFER_DESC bd = {};
    bd.ByteWidth = 32;
    bd.Usage = D3D11_USAGE_DYNAMIC;
    bd.BindFlags = D3D11_BIND_CONSTANT_BUFFER;
    bd.CPUAccessFlags = D3D11_CPU_ACCESS_WRITE;
    ID3D11Buffer* cb = nullptr;
    DEV->CreateBuffer(&bd, nullptr, &cb);
    cb_ = cb;
    D3D11_BLEND_DESC bl = {};
    bl.RenderTarget[0].BlendEnable = TRUE;
    bl.RenderTarget[0].SrcBlend = D3D11_BLEND_ONE;  // premultiplied
    bl.RenderTarget[0].DestBlend = D3D11_BLEND_INV_SRC_ALPHA;
    bl.RenderTarget[0].BlendOp = D3D11_BLEND_OP_ADD;
    bl.RenderTarget[0].SrcBlendAlpha = D3D11_BLEND_ONE;
    bl.RenderTarget[0].DestBlendAlpha = D3D11_BLEND_INV_SRC_ALPHA;
    bl.RenderTarget[0].BlendOpAlpha = D3D11_BLEND_OP_ADD;
    bl.RenderTarget[0].RenderTargetWriteMask = D3D11_COLOR_WRITE_ENABLE_ALL;
    ID3D11BlendState* bs = nullptr;
    DEV->CreateBlendState(&bl, &bs);
    blend_ = bs;
    if (!sampler_ || !cb_ || !blend_) { log = L"Direct3D 11 objects failed"; Release(); return false; }

    // the chain
    std::vector<std::wstring> names;
    bool haveFile = false;
    if (!shaderDir.empty()) {
        std::string txt = ReadFileA(shaderDir + L"\\chain.txt", &haveFile);
        size_t p = 0;
        while (haveFile && p < txt.size()) {
            size_t e = txt.find_first_of("\r\n", p);
            std::string line = txt.substr(p, e == std::string::npos ? std::string::npos : e - p);
            p = e == std::string::npos ? txt.size() : e + 1;
            size_t hash = line.find('#');
            if (hash != std::string::npos) line.resize(hash);
            while (!line.empty() && isspace((unsigned char)line.back())) line.pop_back();
            while (!line.empty() && isspace((unsigned char)line.front())) line.erase(0, 1);
            if (!line.empty()) names.push_back(std::wstring(line.begin(), line.end()));
        }
    }
    if (!haveFile) names = {L"fxaa", L"sharpen"};
    log = std::wstring(L"Direct3D 11") + (haveFile ? L", chain.txt:" : L", default chain:");
    for (const std::wstring& n : names) {
        std::string body;
        bool found = false;
        for (auto& b : kBuiltins)
            if (_wcsicmp(b.name, n.c_str()) == 0) { body = b.body; found = true; }
        if (!found) {
            bool ok = false;
            body = ReadFileA(shaderDir + L"\\" + n, &ok);
            if (!ok) { log += L" " + n + L" (not found, left out)"; continue; }
        }
        std::wstring e;
        void* ps = Compile(body, n, e);
        if (!ps) {
            if (e.size() > 300) e.resize(300);
            log += L" " + n + L" (does not compile, left out: " + e + L")";
            continue;
        }
        passes_.push_back({n, ps});
        log += L" " + n;
        if (!chainText_.empty()) chainText_ += L", ";
        chainText_ += n;
    }
    if (chainText_.empty()) chainText_ = L"none";
    return true;
}

void Presenter::Resize() { resized_ = true; }

bool Presenter::EnsureTargets(int w, int h) {
    for (auto& t : rt_) {
        if (t.w == w && t.h == h && t.tex) continue;
        Rel<ID3D11ShaderResourceView>(t.srv); Rel<ID3D11RenderTargetView>(t.rtv); Rel<ID3D11Texture2D>(t.tex);
        D3D11_TEXTURE2D_DESC td = {};
        td.Width = (UINT)w;
        td.Height = (UINT)h;
        td.MipLevels = td.ArraySize = 1;
        td.Format = DXGI_FORMAT_B8G8R8A8_UNORM;
        td.SampleDesc.Count = 1;
        td.Usage = D3D11_USAGE_DEFAULT;
        td.BindFlags = D3D11_BIND_RENDER_TARGET | D3D11_BIND_SHADER_RESOURCE;
        ID3D11Texture2D* tex = nullptr;
        ID3D11RenderTargetView* rtv = nullptr;
        ID3D11ShaderResourceView* srv = nullptr;
        if (FAILED(DEV->CreateTexture2D(&td, nullptr, &tex))) return false;
        DEV->CreateRenderTargetView(tex, nullptr, &rtv);
        DEV->CreateShaderResourceView(tex, nullptr, &srv);
        t.tex = tex; t.rtv = rtv; t.srv = srv; t.w = w; t.h = h;
        if (!rtv || !srv) return false;
    }
    return true;
}

bool Presenter::Upload(void** tex, void** srv, int* tw, int* th, const uint8_t* px, int w, int h) {
    if (!*tex || *tw != w || *th != h) {
        Rel<ID3D11ShaderResourceView>(*srv);
        Rel<ID3D11Texture2D>(*tex);
        D3D11_TEXTURE2D_DESC td = {};
        td.Width = (UINT)w;
        td.Height = (UINT)h;
        td.MipLevels = td.ArraySize = 1;
        td.Format = DXGI_FORMAT_B8G8R8A8_UNORM;
        td.SampleDesc.Count = 1;
        td.Usage = D3D11_USAGE_DYNAMIC;
        td.BindFlags = D3D11_BIND_SHADER_RESOURCE;
        td.CPUAccessFlags = D3D11_CPU_ACCESS_WRITE;
        ID3D11Texture2D* t = nullptr;
        ID3D11ShaderResourceView* v = nullptr;
        if (FAILED(DEV->CreateTexture2D(&td, nullptr, &t))) return false;
        DEV->CreateShaderResourceView(t, nullptr, &v);
        *tex = t; *srv = v; *tw = w; *th = h;
        if (!v) return false;
    }
    D3D11_MAPPED_SUBRESOURCE m;
    if (FAILED(CTX->Map((ID3D11Texture2D*)*tex, 0, D3D11_MAP_WRITE_DISCARD, 0, &m))) return false;
    for (int y = 0; y < h; ++y) memcpy((uint8_t*)m.pData + (size_t)y * m.RowPitch, px + (size_t)y * w * 4, (size_t)w * 4);
    CTX->Unmap((ID3D11Texture2D*)*tex, 0);
    return true;
}

bool Presenter::Draw(const uint8_t* bgrx, int w, int h, bool effects, const uint8_t* overlay, int ow, int oh) {
    if (!dev_) return false;
    RECT cr;
    GetClientRect(hwnd_, &cr);
    int cw = std::max(1L, cr.right), ch = std::max(1L, cr.bottom);
    if (resized_ || !backRtv_) {
        Rel<ID3D11RenderTargetView>(backRtv_);
        CTX->OMSetRenderTargets(0, nullptr, nullptr);
        if (FAILED(SWAP->ResizeBuffers(0, (UINT)cw, (UINT)ch, DXGI_FORMAT_UNKNOWN, 0))) return false;
        ID3D11Texture2D* bb = nullptr;
        if (FAILED(SWAP->GetBuffer(0, __uuidof(ID3D11Texture2D), (void**)&bb))) return false;
        ID3D11RenderTargetView* rtv = nullptr;
        DEV->CreateRenderTargetView(bb, nullptr, &rtv);
        bb->Release();
        backRtv_ = rtv;
        resized_ = false;
        if (!backRtv_) return false;
    }
    ID3D11RenderTargetView* back = (ID3D11RenderTargetView*)backRtv_;
    const float black[4] = {0, 0, 0, 1};
    CTX->ClearRenderTargetView(back, black);
    CTX->IASetPrimitiveTopology(D3D11_PRIMITIVE_TOPOLOGY_TRIANGLELIST);
    CTX->IASetInputLayout(nullptr);
    CTX->VSSetShader((ID3D11VertexShader*)vs_, nullptr, 0);
    ID3D11SamplerState* smp = (ID3D11SamplerState*)sampler_;
    CTX->PSSetSamplers(0, 1, &smp);
    ID3D11Buffer* cb = (ID3D11Buffer*)cb_;
    CTX->PSSetConstantBuffers(0, 1, &cb);
    CTX->OMSetBlendState(nullptr, nullptr, 0xFFFFFFFF);
    auto setCb = [&](int sw, int sh) {
        D3D11_MAPPED_SUBRESOURCE m;
        if (SUCCEEDED(CTX->Map(cb, 0, D3D11_MAP_WRITE_DISCARD, 0, &m))) {
            float v[8] = {(float)sw, (float)sh, 1.0f / sw, 1.0f / sh, (float)(Seconds() - t0_), (float)frame_, 0, 0};
            memcpy(m.pData, v, sizeof v);
            CTX->Unmap(cb, 0);
        }
    };
    auto draw = [&](ID3D11RenderTargetView* rtv, ID3D11ShaderResourceView* input, void* ps, float x, float y, float vw, float vh) {
        ID3D11ShaderResourceView* none = nullptr;
        CTX->PSSetShaderResources(0, 1, &none);
        CTX->OMSetRenderTargets(1, &rtv, nullptr);
        D3D11_VIEWPORT vp = {x, y, vw, vh, 0, 1};
        CTX->RSSetViewports(1, &vp);
        CTX->PSSetShader((ID3D11PixelShader*)ps, nullptr, 0);
        CTX->PSSetShaderResources(0, 1, &input);
        CTX->Draw(3, 0);
    };

    if (bgrx && w > 0 && h > 0) {
        if (!Upload(&srcTex_, &srcSrv_, &srcW_, &srcH_, bgrx, w, h)) return false;
        ID3D11ShaderResourceView* cur = (ID3D11ShaderResourceView*)srcSrv_;
        // the chain at the picture's own size (anti-aliasing works best before the scaling)
        if (effects && passes_.size() > 1 && EnsureTargets(w, h)) {
            setCb(w, h);
            for (size_t i = 1; i < passes_.size(); ++i) {
                Target& t = rt_[i & 1];
                draw((ID3D11RenderTargetView*)t.rtv, cur, passes_[i].ps, 0, 0, (float)w, (float)h);
                cur = (ID3D11ShaderResourceView*)t.srv;
            }
        }
        // letterboxed scale to the window
        float dw = (float)cw, dh = (float)cw * h / w;
        if (dh > ch) { dh = (float)ch; dw = (float)ch * w / h; }
        setCb(w, h);
        draw(back, cur, copyPs_, (cw - dw) / 2, (ch - dh) / 2, dw, dh);
    }
    if (overlay && ow > 0 && oh > 0 && Upload(&ovlTex_, &ovlSrv_, &ovlW_, &ovlH_, overlay, ow, oh)) {
        CTX->OMSetBlendState((ID3D11BlendState*)blend_, nullptr, 0xFFFFFFFF);
        setCb(ow, oh);
        draw(back, (ID3D11ShaderResourceView*)ovlSrv_, passes_[0].ps, 10, 10, (float)ow, (float)oh);
        CTX->OMSetBlendState(nullptr, nullptr, 0xFFFFFFFF);
    }
    ID3D11ShaderResourceView* none = nullptr;
    CTX->PSSetShaderResources(0, 1, &none);
    frame_++;
    HRESULT hr = SWAP->Present(0, 0);
    if (hr == DXGI_ERROR_DEVICE_REMOVED || hr == DXGI_ERROR_DEVICE_RESET) return false;
    return true;
}

}  // namespace netplay
