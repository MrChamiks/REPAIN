// video_test.cpp -- tests for src/video.cpp (H.264 through Media Foundation). Not shipped.
//   video_test [stream.h264]
//     1. colours: BGRX -> NV12 -> BGRA keeps grey levels and primaries close
//     2. decode: an H.264 file (Annex B with access unit delimiters, e.g. from test/make_test_h264.py), checks
//        that the pictures come out with the right size and the black/white blocks where they belong
//     3. encode + decode: a moving test picture through this PC's encoder (hardware first) and back; prints the
//        encoder, the size per picture, the time per picture and the difference to the original. Skipped (not
//        failed) where there is no H.264 encoder (Wine, Windows N).
#include "../src/video.h"

#include <objbase.h>

#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <string>
#include <vector>

static int gFail = 0;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); gFail++; } } while (0)

static double Now() {
    using namespace std::chrono;
    return duration<double>(steady_clock::now().time_since_epoch()).count();
}

static void Pattern(int w, int h, int frame, std::vector<uint8_t>& px) {
    px.resize((size_t)w * h * 4);
    for (int y = 0; y < h; y++)
        for (int x = 0; x < w; x++) {
            uint8_t* p = &px[((size_t)y * w + x) * 4];
            int bx = (x + frame * 4) / 40, by = y / 40;
            uint8_t v = ((bx + by) & 1) ? 235 : 20;
            p[0] = v; p[1] = v; p[2] = v; p[3] = 255;
            if (y > h * 3 / 4) { p[0] = (uint8_t)(x * 255 / w); p[1] = 60; p[2] = (uint8_t)(255 - x * 255 / w); }
        }
}

static void TestColours() {
    const int w = 8, h = 2;
    std::vector<uint8_t> px(w * h * 4), nv, back;
    const uint8_t cols[8][3] = {{0, 0, 0}, {255, 255, 255}, {128, 128, 128}, {255, 0, 0},
                                {0, 255, 0}, {0, 0, 255}, {64, 32, 200}, {10, 240, 90}};
    for (int y = 0; y < h; y++)
        for (int x = 0; x < w; x++) {
            uint8_t* p = &px[(y * w + x) * 4];
            const uint8_t* c = cols[(x / 2) * 2 % 8 + (x & 0)];   // pairs of equal pixels (chroma is shared)
            p[0] = c[2]; p[1] = c[1]; p[2] = c[0]; p[3] = 255;
        }
    video::BgrxToNv12(px.data(), w, h, w * 4, nv);
    CHECK(nv.size() == (size_t)w * h * 3 / 2);
    video::Nv12ToBgra(nv.data(), w, nv.data() + w * h, w, w, h, back);
    int worst = 0;
    for (size_t i = 0; i < px.size(); i++) worst = (std::max)(worst, std::abs((int)px[i] - (int)back[i]));
    printf("colours: worst difference after the round trip %d (of 255)\n", worst);
    CHECK(worst <= 6);
}

// Splits Annex B at access unit delimiters (00 00 01 09).
static std::vector<std::vector<uint8_t>> SplitAus(const std::vector<uint8_t>& s) {
    std::vector<size_t> starts;
    for (size_t i = 0; i + 4 < s.size(); i++)
        if (s[i] == 0 && s[i + 1] == 0 && s[i + 2] == 1 && (s[i + 3] & 0x1F) == 9) starts.push_back(i > 0 && s[i - 1] == 0 ? i - 1 : i);
    std::vector<std::vector<uint8_t>> out;
    for (size_t k = 0; k < starts.size(); k++)
        out.emplace_back(s.begin() + starts[k], k + 1 < starts.size() ? s.begin() + starts[k + 1] : s.end());
    return out;
}

static void TestDecode(const char* file) {
    FILE* f = fopen(file, "rb");
    if (!f) { printf("decode: no file %s, skipped\n", file); return; }
    std::vector<uint8_t> s;
    uint8_t b[65536];
    size_t n;
    while ((n = fread(b, 1, sizeof b, f)) > 0) s.insert(s.end(), b, b + n);
    fclose(f);
    auto aus = SplitAus(s);
    printf("decode: %zu access units in %s\n", aus.size(), file);
    CHECK(aus.size() >= 30);
    std::wstring err;
    auto d = video::CreateDecoder(&err);
    CHECK(d != nullptr);
    if (!d) { wprintf(L"decoder: %ls\n", err.c_str()); return; }
    std::vector<uint8_t> bgra;
    int pics = 0, w = 0, h = 0, wrongBlocks = 0;
    for (size_t i = 0; i < aus.size(); i++) {
        bool failed = false;
        if (d->Decode(aus[i].data(), aus[i].size(), bgra, &w, &h, &failed)) {
            // the picture's frame number is the one in decoding order minus the decoder's delay: check the
            // blocks against the pattern of the same frame (pattern frames move 4 px each)
            int frame = (int)i - (int)(i - pics);
            std::vector<uint8_t> ref;
            Pattern(w, h, pics, ref);
            for (int y = 20; y < h * 3 / 4 - 20; y += 40)
                for (int x = 20; x < w - 20; x += 40) {
                    int a = bgra[((size_t)y * w + x) * 4 + 1], r = ref[((size_t)y * w + x) * 4 + 1];
                    if (std::abs(a - r) > 60) wrongBlocks++;
                }
            (void)frame;
            pics++;
        }
        CHECK(!failed);
    }
    printf("decode: %d pictures %dx%d, %d wrong blocks\n", pics, w, h, wrongBlocks);
    CHECK(pics >= (int)aus.size() - 2);
    CHECK(w == 640 && h == 360);
    CHECK(wrongBlocks == 0);
}

static void TestEncode() {
    const int w = 1280, h = 720, fps = 30;
    std::wstring err;
    auto e = video::CreateEncoder(w, h, fps, 6000, true, &err);
    if (!e) { wprintf(L"encode: skipped, %ls\n", err.c_str()); return; }
    wprintf(L"encode: %ls\n", e->Name().c_str());
    auto d = video::CreateDecoder(&err);
    CHECK(d != nullptr);
    if (!d) return;
    std::vector<uint8_t> px, nv, out, bgra;
    size_t bytes = 0;
    int keys = 0, pics = 0, ow = 0, oh = 0;
    double encT = 0, worstMean = 0;
    for (int i = 0; i < 90; i++) {
        Pattern(w, h, i, px);
        video::BgrxToNv12(px.data(), w, h, w * 4, nv);
        bool key = false;
        double t0 = Now();
        bool ok = e->Encode(nv.data(), (int64_t)i * 10000000 / fps, i == 0 || i == 60, out, &key);
        encT += Now() - t0;
        CHECK(ok);
        if (!ok) return;
        bytes += out.size();
        keys += key ? 1 : 0;
        if (out.empty()) continue;
        bool failed = false;
        if (d->Decode(out.data(), out.size(), bgra, &ow, &oh, &failed)) {
            pics++;
            std::vector<uint8_t> ref;
            Pattern(w, h, i, ref);
            double sum = 0;
            for (size_t k = 0; k < ref.size(); k += 4) sum += std::abs((int)ref[k + 1] - (int)bgra[k + 1]);
            worstMean = (std::max)(worstMean, sum / (ref.size() / 4));
        }
        CHECK(!failed);
    }
    printf("encode: 90 pictures -> %zu KB (%.1f Mbit/s at 30 FPS), %d key frames, %.1f ms per picture\n",
           bytes / 1024, bytes * 8.0 * 30 / 90 / 1e6, keys, encT * 1000 / 90);
    printf("decode back: %d pictures %dx%d, worst mean difference %.1f (of 255)\n", pics, ow, oh, worstMean);
    CHECK(keys >= 2);   // the first picture and the forced one
    CHECK(pics >= 85);
    CHECK(ow == w && oh == h);
    CHECK(worstMean < 12);
}

int main(int argc, char** argv) {
    setvbuf(stdout, nullptr, _IONBF, 0);
    CoInitializeEx(nullptr, COINIT_MULTITHREADED);
    TestColours();
    TestDecode(argc > 1 ? argv[1] : "test.h264");
    TestEncode();
    if (gFail) { printf("%d CHECK(S) FAILED\n", gFail); return 1; }
    printf("video: ALL CHECKS PASS\n");
    return 0;
}
