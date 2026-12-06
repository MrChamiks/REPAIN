// video.h -- H.264 for the MULTIPLAYER picture (Windows Media Foundation).
//
// JPEG pictures (the first netplay versions) cost much bandwidth for little sharpness: each picture stands alone.
// H.264 sends only what changed, so at the same bandwidth the friends see a sharper picture at a higher resolution
// and frame rate. Media Foundation is part of Windows (not the "N" editions without the Media Feature Pack); the
// encoder is the graphics card's (NVIDIA NVENC, AMD AMF, Intel Quick Sync) when there is one, else Microsoft's
// software encoder. Without any, netplay keeps JPEG.
//
// Colours: BT.709, limited range, on both sides (both ends are REPAIN).
#pragma once
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>

#include <cstdint>
#include <memory>
#include <string>
#include <vector>

namespace video {

// BGRX (top-down, `stride` bytes per row) -> NV12 of the same size (w, h even). `out` gets w*h*3/2 bytes.
void BgrxToNv12(const uint8_t* bgrx, int w, int h, int stride, std::vector<uint8_t>& out);
// NV12 -> BGRA (alpha 255), w x h of the picture; the planes may have padding (pitch, chroma plane offset).
void Nv12ToBgra(const uint8_t* y, int yPitch, const uint8_t* uv, int uvPitch, int w, int h, std::vector<uint8_t>& out);

class Encoder {
public:
    virtual ~Encoder() {}
    // One picture (NV12, the size given to Create) -> zero or more bytes of H.264 (Annex B, with SPS/PPS before
    // each key frame). `key` tells whether the output is a key frame. False on an encoder error.
    virtual bool Encode(const uint8_t* nv12, int64_t time100ns, bool forceKey, std::vector<uint8_t>& out, bool* key) = 0;
    virtual void SetBitrate(int kbps) = 0;
    virtual std::wstring Name() const = 0;   // e.g. "NVIDIA H.264 Encoder MFT (hardware)"
};
// Needs COM (MTA) on the calling thread. `hardware` false: Microsoft's software encoder only.
std::unique_ptr<Encoder> CreateEncoder(int w, int h, int fps, int kbps, bool hardware, std::wstring* err);

class Decoder {
public:
    virtual ~Decoder() {}
    // H.264 (Annex B) of one picture -> BGRA. Returns true when a picture came out (`w`, `h` set); false with
    // `*failed` = false when the decoder needs more data first, `*failed` = true on a decoder error.
    virtual bool Decode(const uint8_t* data, size_t n, std::vector<uint8_t>& bgra, int* w, int* h, bool* failed) = 0;
};
std::unique_ptr<Decoder> CreateDecoder(std::wstring* err);

// Whether this PC can decode H.264 (a decoder can be created): what a player tells the host.
bool CanDecode();

}  // namespace video
