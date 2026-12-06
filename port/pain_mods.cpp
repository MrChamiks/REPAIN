/* pain_mods.cpp -- texture replacement for the port.
 *
 * work\mods\textures.txt lists replacements, one per line:
 *     <hash> <png path>        (hash: 8 hex digits, path relative to work\mods\)
 * The hash is the D3D12 backend's FNV-1a of the texture's guest bytes (PAIN_TEX_LIST=1
 * logs every texture uploaded with its hash, size and format). The PNG is fitted into a
 * canvas with the original texture's aspect ratio -- scaled to fit, centred, transparent
 * margins -- so the game's UVs still frame it. Decoded with WIC (part of Windows). */
#define WIN32_LEAN_AND_MEAN
#define COBJMACROS
#include <windows.h>
#include <wincodec.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <string>
#include <vector>
#pragma comment(lib, "windowscodecs.lib")
#pragma comment(lib, "ole32.lib")

namespace {
struct Repl { uint32_t hash; std::string path; };
std::vector<Repl> g_list;
bool g_loaded = false;
/* REPAIN: the per-controller textures (button prompts, the CONTROLLER page picture), made by
 * work\\pad_prompts\\pad_prompts.py from the game's own PlayStation 3 ones: mods\\<set>\\textures.txt for the
 * sets below, in the backend's order (rsx_d3d12_backend.c, TEX_SET_*). The backend shows a set's version
 * while that controller is the one in use (cellPad g_pad_model). */
static const char* const k_sets[4] = { "xbox", "xbox360", "ps4", "ps5" };
std::vector<Repl> g_list_set[4];
/* "callout <DS3 x> <DS3 y> <x> <y>" lines of a set's textures.txt: where the CONTROLLER page's callout lines,
 * placed by the game for its DualShock 3 photo, end on that set's controller.png (picture pixels, 352x232). */
std::vector<float> g_callouts[4];

void load_one(const char* file, const char* dir, std::vector<Repl>* out, std::vector<float>* callouts = NULL)
{
    FILE* f = fopen(file, "r");
    if (!f) return;
    char line[600];
    while (fgets(line, sizeof line, f)) {
        unsigned h; char p[512]; float c[4];
        if (!strncmp(line, "callout ", 8)) {
            if (callouts && sscanf(line + 8, "%f %f %f %f", &c[0], &c[1], &c[2], &c[3]) == 4)
                callouts->insert(callouts->end(), c, c + 4);
            continue;
        }
        if (line[0] == '#' || sscanf(line, " %x %511[^\r\n]", &h, p) != 2) continue;
        out->push_back({ (uint32_t)h, std::string(dir) + p });
    }
    fclose(f);
}

void load_list()
{
    if (g_loaded) return;
    g_loaded = true;
    load_one("mods\\textures.txt", "mods\\", &g_list);
    char f[64], d[64];
    for (int i = 0; i < 4; i++) {
        snprintf(f, sizeof f, "mods\\%s\\textures.txt", k_sets[i]); snprintf(d, sizeof d, "mods\\%s\\", k_sets[i]);
        load_one(f, d, &g_list_set[i], &g_callouts[i]);
    }
    fprintf(stderr, "[mods] %zu texture replacement(s) listed; controller sets: xbox %zu, xbox360 %zu, ps4 %zu, ps5 %zu\n",
            g_list.size(), g_list_set[0].size(), g_list_set[1].size(), g_list_set[2].size(), g_list_set[3].size());
}

/* PNG -> top-down RGBA8 via WIC. */
bool load_png(const std::string& path, uint32_t* w, uint32_t* h, std::vector<uint8_t>* px)
{
    static bool com = false;
    if (!com) { CoInitializeEx(NULL, COINIT_MULTITHREADED); com = true; }
    IWICImagingFactory* fac = NULL;
    if (FAILED(CoCreateInstance(CLSID_WICImagingFactory, NULL, CLSCTX_INPROC_SERVER,
                                IID_IWICImagingFactory, (void**)&fac)) || !fac) return false;
    std::wstring wp(path.begin(), path.end());
    IWICBitmapDecoder* dec = NULL; IWICBitmapFrameDecode* fr = NULL; IWICFormatConverter* cv = NULL;
    bool ok = SUCCEEDED(fac->CreateDecoderFromFilename(wp.c_str(), NULL, GENERIC_READ,
                                                       WICDecodeMetadataCacheOnLoad, &dec)) &&
              SUCCEEDED(dec->GetFrame(0, &fr)) && SUCCEEDED(fac->CreateFormatConverter(&cv)) &&
              SUCCEEDED(cv->Initialize(fr, GUID_WICPixelFormat32bppRGBA, WICBitmapDitherTypeNone,
                                       NULL, 0.0, WICBitmapPaletteTypeCustom));
    UINT iw = 0, ih = 0;
    if (ok) ok = SUCCEEDED(cv->GetSize(&iw, &ih)) && iw && ih;
    if (ok) { px->resize((size_t)iw * ih * 4);
              ok = SUCCEEDED(cv->CopyPixels(NULL, iw * 4, (UINT)px->size(), px->data())); }
    if (cv) cv->Release(); if (fr) fr->Release(); if (dec) dec->Release(); fac->Release();
    *w = iw; *h = ih;
    return ok;
}

/* Bilinear sample of straight-alpha RGBA at (x, y) in source pixels. */
void sample(const std::vector<uint8_t>& s, uint32_t sw, uint32_t sh, float x, float y, uint8_t* o)
{
    x -= 0.5f; y -= 0.5f;
    int x0 = (int)floorf(x), y0 = (int)floorf(y); float fx = x - x0, fy = y - y0;
    float acc[4] = {0, 0, 0, 0};
    for (int j = 0; j < 2; j++) for (int i = 0; i < 2; i++) {
        int xx = x0 + i, yy = y0 + j;
        xx = xx < 0 ? 0 : xx >= (int)sw ? sw - 1 : xx; yy = yy < 0 ? 0 : yy >= (int)sh ? sh - 1 : yy;
        const float wgt = (i ? fx : 1 - fx) * (j ? fy : 1 - fy);
        const uint8_t* p = &s[((size_t)yy * sw + xx) * 4];
        const float a = p[3] / 255.0f;   /* premultiply while filtering: no dark fringes */
        acc[0] += p[0] * a * wgt; acc[1] += p[1] * a * wgt; acc[2] += p[2] * a * wgt; acc[3] += p[3] * wgt;
    }
    const float a = acc[3] / 255.0f;
    for (int c = 0; c < 3; c++) o[c] = (uint8_t)(a > 0.001f ? fminf(255.f, acc[c] / a + 0.5f) : 0);
    o[3] = (uint8_t)(acc[3] + 0.5f);
}
} // namespace

/* The backend's hook (rsx_d3d12_backend.c, g_rsx_tex_replace): a replacement for the
 * texture with this hash, as tightly packed RGBA8 in *out (malloc'ed, the backend frees it). */
static int tex_replace_from(const std::vector<Repl>& list, uint32_t hash, uint32_t tw, uint32_t th,
                            uint32_t* ow, uint32_t* oh, uint8_t** out)
{
    for (const Repl& r : list) {
        if (r.hash != hash) continue;
        uint32_t sw = 0, sh = 0; std::vector<uint8_t> src;
        if (!load_png(r.path, &sw, &sh, &src)) {
            fprintf(stderr, "[mods] cannot load %s\n", r.path.c_str());
            return 0;
        }
        /* Canvas: the original's aspect ratio, at least the PNG's resolution (capped at 4096). */
        uint32_t k = (sw + tw - 1) / tw; if ((sh + th - 1) / th > k) k = (sh + th - 1) / th;
        if (k < 1) k = 1; while (tw * k > 4096 || th * k > 4096) k--;
        if (k < 1) k = 1;
        const uint32_t cw = tw * k, ch = th * k;
        const float s = fminf((float)cw / sw, (float)ch / sh);
        const float dw = sw * s, dh = sh * s, ox = (cw - dw) * 0.5f, oy = (ch - dh) * 0.5f;
        uint8_t* px = (uint8_t*)calloc((size_t)cw * ch, 4);
        if (!px) return 0;
        for (uint32_t y = 0; y < ch; y++)
            for (uint32_t x = 0; x < cw; x++) {
                const float u = (x + 0.5f - ox) / s, v = (y + 0.5f - oy) / s;
                if (u < 0 || v < 0 || u >= sw || v >= sh) continue;
                sample(src, sw, sh, u, v, px + ((size_t)y * cw + x) * 4);
            }
        *ow = cw; *oh = ch; *out = px;
        fprintf(stderr, "[mods] texture %08X (%ux%u) replaced by %s (%ux%u canvas)\n",
                hash, tw, th, r.path.c_str(), cw, ch);
        return 1;
    }
    return 0;
}

extern "C" int pain_tex_replace(uint32_t hash, uint32_t tw, uint32_t th, uint32_t* ow, uint32_t* oh, uint8_t** out)
{
    load_list();
    return tex_replace_from(g_list, hash, tw, th, ow, oh, out);
}

/* The backend's per-controller hook (g_rsx_tex_replace_set): set's version of a texture (k_sets order). */
extern "C" int pain_tex_replace_set(int set, uint32_t hash, uint32_t tw, uint32_t th, uint32_t* ow, uint32_t* oh, uint8_t** out)
{
    load_list();
    if (set < 0 || set >= 4) return 0;
    return tex_replace_from(g_list_set[set], hash, tw, th, ow, oh, out);
}

/* The backend's callout hook (g_rsx_callouts): the set's callout points, 4 floats each (DS3 x, y, x, y). */
extern "C" int pain_callouts(int set, const float** pts)
{
    load_list();
    if (set < 0 || set >= 4 || g_callouts[set].empty()) return 0;
    *pts = g_callouts[set].data();
    return (int)(g_callouts[set].size() / 4);
}

/* The overlay's PNG hook (rsx_d3d12_backend.c, g_rsx_png_decode): a PNG in memory (the trophy
 * icons of TROPHY.TRP) scaled to w x h, as premultiplied BGRA (0xAARRGGBB words). */
extern "C" int pain_png_decode(const uint8_t* png, uint32_t size, uint32_t w, uint32_t h, uint32_t* bgra)
{
    static bool com = false;
    if (!com) { CoInitializeEx(NULL, COINIT_MULTITHREADED); com = true; }
    IWICImagingFactory* fac = NULL;
    if (FAILED(CoCreateInstance(CLSID_WICImagingFactory, NULL, CLSCTX_INPROC_SERVER,
                                IID_IWICImagingFactory, (void**)&fac)) || !fac) return 0;
    IWICStream* st = NULL; IWICBitmapDecoder* dec = NULL; IWICBitmapFrameDecode* fr = NULL;
    IWICBitmapScaler* sc = NULL; IWICFormatConverter* cv = NULL;
    bool ok = SUCCEEDED(fac->CreateStream(&st)) &&
              SUCCEEDED(st->InitializeFromMemory(const_cast<BYTE*>(png), size)) &&
              SUCCEEDED(fac->CreateDecoderFromStream(st, NULL, WICDecodeMetadataCacheOnLoad, &dec)) &&
              SUCCEEDED(dec->GetFrame(0, &fr)) && SUCCEEDED(fac->CreateBitmapScaler(&sc)) &&
              SUCCEEDED(sc->Initialize(fr, w, h, WICBitmapInterpolationModeFant)) &&
              SUCCEEDED(fac->CreateFormatConverter(&cv)) &&
              SUCCEEDED(cv->Initialize(sc, GUID_WICPixelFormat32bppPBGRA, WICBitmapDitherTypeNone,
                                       NULL, 0.0, WICBitmapPaletteTypeCustom)) &&
              SUCCEEDED(cv->CopyPixels(NULL, w * 4, w * h * 4, (BYTE*)bgra));
    if (cv) cv->Release(); if (sc) sc->Release(); if (fr) fr->Release(); if (dec) dec->Release();
    if (st) st->Release(); fac->Release();
    return ok ? 1 : 0;
}
