// video.cpp -- H.264 through Media Foundation, and the colour conversions (see video.h).
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include "video.h"

#include <codecapi.h>
#include <mfapi.h>
#include <mferror.h>
#include <mfidl.h>
#include <mftransform.h>
#include <strmif.h>

#include <algorithm>
#include <cstring>
#include <mutex>

namespace video {

template <class T> static void Rel(T*& p) { if (p) { p->Release(); p = nullptr; } }

// ---------------------------------------------------------------------------------------------------------------
// Colour (BT.709, limited range: Y 16..235, UV 16..240), fixed point
// ---------------------------------------------------------------------------------------------------------------
void BgrxToNv12(const uint8_t* src, int w, int h, int stride, std::vector<uint8_t>& out) {
    w &= ~1;
    h &= ~1;
    out.resize((size_t)w * h * 3 / 2);
    uint8_t* Y = out.data();
    uint8_t* UV = Y + (size_t)w * h;
    for (int y = 0; y < h; y += 2) {
        const uint8_t* r0 = src + (size_t)y * stride;
        const uint8_t* r1 = r0 + stride;
        uint8_t* y0 = Y + (size_t)y * w;
        uint8_t* y1 = y0 + w;
        uint8_t* uv = UV + (size_t)(y / 2) * w;
        for (int x = 0; x < w; x += 2) {
            int b[4] = {r0[x * 4], r0[x * 4 + 4], r1[x * 4], r1[x * 4 + 4]};
            int g[4] = {r0[x * 4 + 1], r0[x * 4 + 5], r1[x * 4 + 1], r1[x * 4 + 5]};
            int r[4] = {r0[x * 4 + 2], r0[x * 4 + 6], r1[x * 4 + 2], r1[x * 4 + 6]};
            // Y = 16 + (47 R + 157 G + 16 B) / 256  (0.1826, 0.6142, 0.0620)
            y0[x] = (uint8_t)((47 * r[0] + 157 * g[0] + 16 * b[0] + 128) / 256 + 16);
            y0[x + 1] = (uint8_t)((47 * r[1] + 157 * g[1] + 16 * b[1] + 128) / 256 + 16);
            y1[x] = (uint8_t)((47 * r[2] + 157 * g[2] + 16 * b[2] + 128) / 256 + 16);
            y1[x + 1] = (uint8_t)((47 * r[3] + 157 * g[3] + 16 * b[3] + 128) / 256 + 16);
            int R = r[0] + r[1] + r[2] + r[3], G = g[0] + g[1] + g[2] + g[3], B = b[0] + b[1] + b[2] + b[3];
            // U = 128 + (-26 R - 87 G + 112 B) / 256 ; V = 128 + (112 R - 102 G - 10 B) / 256  (sums of 4: /1024)
            int U = 128 + (-26 * R - 87 * G + 112 * B + 512) / 1024;
            int V = 128 + (112 * R - 102 * G - 10 * B + 512) / 1024;
            uv[x] = (uint8_t)std::min(240, std::max(16, U));
            uv[x + 1] = (uint8_t)std::min(240, std::max(16, V));
        }
    }
}

static inline uint8_t Clamp8(int v) { return (uint8_t)(v < 0 ? 0 : v > 255 ? 255 : v); }

void Nv12ToBgra(const uint8_t* Y, int yPitch, const uint8_t* UV, int uvPitch, int w, int h, std::vector<uint8_t>& out) {
    out.resize((size_t)w * h * 4);
    for (int y = 0; y < h; y++) {
        const uint8_t* yr = Y + (size_t)y * yPitch;
        const uint8_t* uvr = UV + (size_t)(y / 2) * uvPitch;
        uint8_t* o = out.data() + (size_t)y * w * 4;
        for (int x = 0; x < w; x++) {
            int c = (yr[x] - 16) * 298;               // 1.164 * 256
            int d = uvr[x & ~1] - 128, e = uvr[(x & ~1) + 1] - 128;
            o[x * 4 + 0] = Clamp8((c + 541 * d + 128) >> 8);            // B = Y + 2.112 U
            o[x * 4 + 1] = Clamp8((c - 55 * d - 136 * e + 128) >> 8);   // G = Y - 0.213 U - 0.533 V
            o[x * 4 + 2] = Clamp8((c + 459 * e + 128) >> 8);            // R = Y + 1.793 V
            o[x * 4 + 3] = 255;
        }
    }
}

// ---------------------------------------------------------------------------------------------------------------
// Media Foundation helpers
// ---------------------------------------------------------------------------------------------------------------
static bool MfStart() {
    static std::once_flag once;
    static bool ok = false;
    std::call_once(once, [] { ok = SUCCEEDED(MFStartup(MF_VERSION, MFSTARTUP_NOSOCKET)); });
    return ok;
}

static void SetU32(ICodecAPI* c, const GUID& g, ULONG v) {
    if (!c) return;
    VARIANT x;
    VariantInit(&x);
    x.vt = VT_UI4;
    x.ulVal = v;
    c->SetValue(&g, &x);
}
static void SetBool(ICodecAPI* c, const GUID& g, bool v) {
    if (!c) return;
    VARIANT x;
    VariantInit(&x);
    x.vt = VT_BOOL;
    x.boolVal = v ? VARIANT_TRUE : VARIANT_FALSE;
    c->SetValue(&g, &x);
}

static IMFSample* MakeSample(const uint8_t* data, size_t n, size_t capacity) {
    IMFSample* s = nullptr;
    IMFMediaBuffer* b = nullptr;
    if (FAILED(MFCreateSample(&s))) return nullptr;
    if (FAILED(MFCreateMemoryBuffer((DWORD)std::max(n, capacity), &b))) { Rel(s); return nullptr; }
    if (data && n) {
        BYTE* p = nullptr;
        if (SUCCEEDED(b->Lock(&p, nullptr, nullptr))) {
            memcpy(p, data, n);
            b->Unlock();
        }
        b->SetCurrentLength((DWORD)n);
    }
    s->AddBuffer(b);
    Rel(b);
    return s;
}

static std::wstring FriendlyName(IMFActivate* a) {
    WCHAR* s = nullptr;
    UINT32 n = 0;
    std::wstring r;
    if (SUCCEEDED(a->GetAllocatedString(MFT_FRIENDLY_NAME_Attribute, &s, &n))) { r = s; CoTaskMemFree(s); }
    return r;
}

// ---------------------------------------------------------------------------------------------------------------
// Encoder
// ---------------------------------------------------------------------------------------------------------------
class MfEncoder final : public Encoder {
public:
    ~MfEncoder() override {
        if (t_) {
            t_->ProcessMessage(MFT_MESSAGE_NOTIFY_END_OF_STREAM, 0);
            t_->ProcessMessage(MFT_MESSAGE_NOTIFY_END_STREAMING, 0);
        }
        Rel(codec_);
        Rel(events_);
        if (t_ && shutdown_) { IMFShutdown* sd = nullptr; if (SUCCEEDED(t_->QueryInterface(IID_PPV_ARGS(&sd)))) { sd->Shutdown(); sd->Release(); } }
        Rel(t_);
        if (act_) { act_->ShutdownObject(); Rel(act_); }
    }

    bool Setup(IMFActivate* a, int w, int h, int fps, int kbps, std::wstring* err) {
        w_ = w; h_ = h; fps_ = fps;
        name_ = FriendlyName(a);
        if (FAILED(a->ActivateObject(IID_PPV_ARGS(&t_)))) { *err = L"cannot start " + name_; return false; }
        act_ = a;
        act_->AddRef();
        IMFAttributes* at = nullptr;
        if (SUCCEEDED(t_->GetAttributes(&at)) && at) {
            UINT32 async = 0;
            if (SUCCEEDED(at->GetUINT32(MF_TRANSFORM_ASYNC, &async)) && async) {
                at->SetUINT32(MF_TRANSFORM_ASYNC_UNLOCK, TRUE);
                async_ = true;
                shutdown_ = true;
            }
            at->SetUINT32(MF_LOW_LATENCY, TRUE);
            Rel(at);
        }
        if (async_ && FAILED(t_->QueryInterface(IID_PPV_ARGS(&events_)))) { *err = name_ + L": no events"; return false; }
        DWORD ni = 0, no = 0;
        if (SUCCEEDED(t_->GetStreamCount(&ni, &no)) && ni == 1 && no == 1) {
            DWORD a1 = 0, b1 = 0;
            if (SUCCEEDED(t_->GetStreamIDs(1, &a1, 1, &b1))) { in_ = a1; out_ = b1; }
        }
        // the output type first (encoders want it before the input type)
        IMFMediaType* ot = nullptr;
        MFCreateMediaType(&ot);
        ot->SetGUID(MF_MT_MAJOR_TYPE, MFMediaType_Video);
        ot->SetGUID(MF_MT_SUBTYPE, MFVideoFormat_H264);
        ot->SetUINT32(MF_MT_AVG_BITRATE, (UINT32)kbps * 1000);
        MFSetAttributeSize(ot, MF_MT_FRAME_SIZE, w, h);
        MFSetAttributeRatio(ot, MF_MT_FRAME_RATE, fps, 1);
        MFSetAttributeRatio(ot, MF_MT_PIXEL_ASPECT_RATIO, 1, 1);
        ot->SetUINT32(MF_MT_INTERLACE_MODE, MFVideoInterlace_Progressive);
        ot->SetUINT32(MF_MT_MPEG2_PROFILE, eAVEncH264VProfile_Main);
        HRESULT hr = t_->SetOutputType(out_, ot, 0);
        Rel(ot);
        if (FAILED(hr)) { *err = name_ + L": output type refused"; return false; }
        IMFMediaType* it = nullptr;
        MFCreateMediaType(&it);
        it->SetGUID(MF_MT_MAJOR_TYPE, MFMediaType_Video);
        it->SetGUID(MF_MT_SUBTYPE, MFVideoFormat_NV12);
        MFSetAttributeSize(it, MF_MT_FRAME_SIZE, w, h);
        MFSetAttributeRatio(it, MF_MT_FRAME_RATE, fps, 1);
        MFSetAttributeRatio(it, MF_MT_PIXEL_ASPECT_RATIO, 1, 1);
        it->SetUINT32(MF_MT_INTERLACE_MODE, MFVideoInterlace_Progressive);
        hr = t_->SetInputType(in_, it, 0);
        Rel(it);
        if (FAILED(hr)) {
            // take the encoder's own NV12 type and give it the size
            for (DWORD i = 0; FAILED(hr); i++) {
                IMFMediaType* av = nullptr;
                if (FAILED(t_->GetInputAvailableType(in_, i, &av))) break;
                GUID sub = {};
                av->GetGUID(MF_MT_SUBTYPE, &sub);
                if (sub == MFVideoFormat_NV12) {
                    MFSetAttributeSize(av, MF_MT_FRAME_SIZE, w, h);
                    MFSetAttributeRatio(av, MF_MT_FRAME_RATE, fps, 1);
                    hr = t_->SetInputType(in_, av, 0);
                }
                Rel(av);
            }
        }
        if (FAILED(hr)) { *err = name_ + L": NV12 input refused"; return false; }
        if (SUCCEEDED(t_->QueryInterface(IID_ICodecAPI, (void**)&codec_))) {
            SetBool(codec_, CODECAPI_AVLowLatencyMode, true);
            SetU32(codec_, CODECAPI_AVEncCommonRateControlMode, eAVEncCommonRateControlMode_CBR);
            SetU32(codec_, CODECAPI_AVEncCommonMeanBitRate, (ULONG)kbps * 1000);
            SetU32(codec_, CODECAPI_AVEncMPVGOPSize, (ULONG)fps * 2);       // a key frame every 2 s at the latest
            SetU32(codec_, CODECAPI_AVEncMPVDefaultBPictureCount, 0);      // no B frames: no added delay
        }
        t_->ProcessMessage(MFT_MESSAGE_COMMAND_FLUSH, 0);
        if (FAILED(t_->ProcessMessage(MFT_MESSAGE_NOTIFY_BEGIN_STREAMING, 0)) ||
            FAILED(t_->ProcessMessage(MFT_MESSAGE_NOTIFY_START_OF_STREAM, 0))) {
            *err = name_ + L": does not start";
            return false;
        }
        name_ += async_ ? L" (hardware)" : L" (software)";
        return true;
    }

    bool Encode(const uint8_t* nv12, int64_t time, bool forceKey, std::vector<uint8_t>& out, bool* key) override {
        out.clear();
        *key = false;
        size_t n = (size_t)w_ * h_ * 3 / 2;
        IMFSample* s = MakeSample(nv12, n, n);
        if (!s) return false;
        s->SetSampleTime(time);
        s->SetSampleDuration(10000000LL / fps_);
        if (forceKey) SetU32(codec_, CODECAPI_AVEncVideoForceKeyFrame, 1);
        bool ok = async_ ? EncodeAsync(s, out, key) : EncodeSync(s, out, key);
        Rel(s);
        return ok;
    }
    void SetBitrate(int kbps) override { SetU32(codec_, CODECAPI_AVEncCommonMeanBitRate, (ULONG)kbps * 1000); }
    std::wstring Name() const override { return name_; }

private:
    IMFActivate* act_ = nullptr;
    IMFTransform* t_ = nullptr;
    ICodecAPI* codec_ = nullptr;
    IMFMediaEventGenerator* events_ = nullptr;
    bool async_ = false, shutdown_ = false;
    DWORD in_ = 0, out_ = 0;
    int w_ = 0, h_ = 0, fps_ = 30;
    int needInput_ = 0, haveOutput_ = 0;
    std::wstring name_;

    // One ProcessOutput; appends the bytes. Returns S_OK, MF_E_TRANSFORM_NEED_MORE_INPUT or an error.
    HRESULT TakeOutput(std::vector<uint8_t>& out, bool* key) {
        MFT_OUTPUT_STREAM_INFO si = {};
        t_->GetOutputStreamInfo(out_, &si);
        MFT_OUTPUT_DATA_BUFFER ob = {};
        ob.dwStreamID = out_;
        if (!(si.dwFlags & (MFT_OUTPUT_STREAM_PROVIDES_SAMPLES | MFT_OUTPUT_STREAM_CAN_PROVIDE_SAMPLES)))
            ob.pSample = MakeSample(nullptr, 0, std::max<size_t>(si.cbSize, (size_t)w_ * h_));
        DWORD status = 0;
        HRESULT hr = t_->ProcessOutput(0, 1, &ob, &status);
        if (hr == MF_E_TRANSFORM_STREAM_CHANGE) {
            IMFMediaType* nt = nullptr;
            if (SUCCEEDED(t_->GetOutputAvailableType(out_, 0, &nt))) { t_->SetOutputType(out_, nt, 0); Rel(nt); }
        } else if (SUCCEEDED(hr) && ob.pSample) {
            IMFMediaBuffer* b = nullptr;
            if (SUCCEEDED(ob.pSample->ConvertToContiguousBuffer(&b))) {
                BYTE* p = nullptr;
                DWORD len = 0;
                if (SUCCEEDED(b->Lock(&p, nullptr, &len))) {
                    out.insert(out.end(), p, p + len);
                    b->Unlock();
                }
                Rel(b);
            }
            UINT32 clean = 0;
            if (SUCCEEDED(ob.pSample->GetUINT32(MFSampleExtension_CleanPoint, &clean)) && clean) *key = true;
        }
        Rel(ob.pSample);
        Rel(ob.pEvents);
        return hr;
    }

    bool EncodeSync(IMFSample* s, std::vector<uint8_t>& out, bool* key) {
        HRESULT hr = t_->ProcessInput(in_, s, 0);
        if (hr == MF_E_NOTACCEPTING) {
            while (TakeOutput(out, key) == S_OK) {}
            hr = t_->ProcessInput(in_, s, 0);
        }
        if (FAILED(hr)) return false;
        for (int i = 0; i < 8; i++) {
            hr = TakeOutput(out, key);
            if (hr == MF_E_TRANSFORM_NEED_MORE_INPUT) return true;
            if (hr == MF_E_TRANSFORM_STREAM_CHANGE) continue;
            if (FAILED(hr)) return false;
        }
        return true;
    }

    // Reads the events waiting (or waits up to `ms` for one).
    void PumpEvents(int ms) {
        DWORD end = GetTickCount() + (DWORD)ms;
        for (;;) {
            IMFMediaEvent* e = nullptr;
            HRESULT hr = events_->GetEvent(MF_EVENT_FLAG_NO_WAIT, &e);
            if (hr == MF_E_NO_EVENTS_AVAILABLE) {
                if ((LONG)(GetTickCount() - end) >= 0) return;
                Sleep(1);
                continue;
            }
            if (FAILED(hr) || !e) return;
            MediaEventType type = MEUnknown;
            e->GetType(&type);
            if (type == METransformNeedInput) needInput_++;
            else if (type == METransformHaveOutput) haveOutput_++;
            Rel(e);
            ms = 0;   // got one: only the rest that is already waiting
            end = GetTickCount();
        }
    }

    bool EncodeAsync(IMFSample* s, std::vector<uint8_t>& out, bool* key) {
        // wait for the encoder to ask for input (it may still be busy with the last picture)
        for (int i = 0; i < 20 && needInput_ == 0; i++) {
            PumpEvents(10);
            while (haveOutput_ > 0) { haveOutput_--; TakeOutput(out, key); }
        }
        if (needInput_ == 0) return true;   // too slow: this picture is skipped (the next one goes)
        needInput_--;
        if (FAILED(t_->ProcessInput(in_, s, 0))) return false;
        // the result usually comes within a few milliseconds
        for (int i = 0; i < 25 && out.empty(); i++) {
            PumpEvents(2);
            while (haveOutput_ > 0) { haveOutput_--; if (FAILED(TakeOutput(out, key))) return false; }
        }
        return true;
    }
};

std::unique_ptr<Encoder> CreateEncoder(int w, int h, int fps, int kbps, bool hardware, std::wstring* err) {
    if (!MfStart()) { *err = L"Media Foundation is not available (Windows N edition without the Media Feature Pack?)"; return nullptr; }
    MFT_REGISTER_TYPE_INFO in = {MFMediaType_Video, MFVideoFormat_NV12};
    MFT_REGISTER_TYPE_INFO out = {MFMediaType_Video, MFVideoFormat_H264};
    std::wstring last = L"no H.264 encoder";
    for (int pass = hardware ? 0 : 1; pass < 2; pass++) {
        UINT32 flags = pass == 0 ? MFT_ENUM_FLAG_HARDWARE | MFT_ENUM_FLAG_SORTANDFILTER
                                 : MFT_ENUM_FLAG_SYNCMFT | MFT_ENUM_FLAG_LOCALMFT | MFT_ENUM_FLAG_SORTANDFILTER;
        IMFActivate** list = nullptr;
        UINT32 n = 0;
        if (FAILED(MFTEnumEx(MFT_CATEGORY_VIDEO_ENCODER, flags, &in, &out, &list, &n))) continue;
        std::unique_ptr<Encoder> found;
        for (UINT32 i = 0; i < n; i++) {
            if (!found) {
                auto e = std::make_unique<MfEncoder>();
                std::wstring why;
                if (e->Setup(list[i], w, h, fps, kbps, &why)) found = std::move(e);
                else last = why;
            }
            list[i]->Release();
        }
        CoTaskMemFree(list);
        if (found) return found;
    }
    *err = last;
    return nullptr;
}

// ---------------------------------------------------------------------------------------------------------------
// Decoder
// ---------------------------------------------------------------------------------------------------------------
class MfDecoder final : public Decoder {
public:
    ~MfDecoder() override {
        if (t_) t_->ProcessMessage(MFT_MESSAGE_NOTIFY_END_STREAMING, 0);
        Rel(t_);
        if (act_) { act_->ShutdownObject(); Rel(act_); }
    }
    bool Setup(IMFActivate* a, std::wstring* err) {
        if (FAILED(a->ActivateObject(IID_PPV_ARGS(&t_)))) { *err = L"cannot start the H.264 decoder"; return false; }
        act_ = a;
        act_->AddRef();
        IMFAttributes* at = nullptr;
        if (SUCCEEDED(t_->GetAttributes(&at)) && at) { at->SetUINT32(MF_LOW_LATENCY, TRUE); Rel(at); }
        ICodecAPI* c = nullptr;
        if (SUCCEEDED(t_->QueryInterface(IID_ICodecAPI, (void**)&c))) { SetBool(c, CODECAPI_AVLowLatencyMode, true); Rel(c); }
        IMFMediaType* it = nullptr;
        MFCreateMediaType(&it);
        it->SetGUID(MF_MT_MAJOR_TYPE, MFMediaType_Video);
        it->SetGUID(MF_MT_SUBTYPE, MFVideoFormat_H264);
        it->SetUINT32(MF_MT_INTERLACE_MODE, MFVideoInterlace_Progressive);
        HRESULT hr = t_->SetInputType(0, it, 0);
        Rel(it);
        if (FAILED(hr)) { *err = L"the H.264 decoder refused the input"; return false; }
        if (!SetOutput()) { *err = L"the H.264 decoder gives no NV12"; return false; }
        t_->ProcessMessage(MFT_MESSAGE_NOTIFY_BEGIN_STREAMING, 0);
        t_->ProcessMessage(MFT_MESSAGE_NOTIFY_START_OF_STREAM, 0);
        return true;
    }

    bool Decode(const uint8_t* data, size_t n, std::vector<uint8_t>& bgra, int* w, int* h, bool* failed) override {
        *failed = false;
        IMFSample* s = MakeSample(data, n, n);
        if (!s) { *failed = true; return false; }
        s->SetSampleTime(time_);
        s->SetSampleDuration(333333);
        time_ += 333333;
        HRESULT hr = t_->ProcessInput(0, s, 0);
        bool got = false;
        if (hr == MF_E_NOTACCEPTING) {
            got = Drain(bgra, w, h, failed);
            hr = t_->ProcessInput(0, s, 0);
        }
        Rel(s);
        if (FAILED(hr)) { *failed = true; return got; }
        got = Drain(bgra, w, h, failed) || got;
        return got;
    }

private:
    IMFActivate* act_ = nullptr;
    IMFTransform* t_ = nullptr;
    UINT32 codedW_ = 0, codedH_ = 0, showW_ = 0, showH_ = 0;
    LONG stride_ = 0;
    LONGLONG time_ = 0;

    bool SetOutput() {
        for (DWORD i = 0;; i++) {
            IMFMediaType* av = nullptr;
            if (FAILED(t_->GetOutputAvailableType(0, i, &av))) return false;
            GUID sub = {};
            av->GetGUID(MF_MT_SUBTYPE, &sub);
            if (sub == MFVideoFormat_NV12 && SUCCEEDED(t_->SetOutputType(0, av, 0))) {
                MFGetAttributeSize(av, MF_MT_FRAME_SIZE, &codedW_, &codedH_);
                showW_ = codedW_;
                showH_ = codedH_;
                MFVideoArea area;
                UINT32 sz = 0;
                if (SUCCEEDED(av->GetBlob(MF_MT_MINIMUM_DISPLAY_APERTURE, (UINT8*)&area, sizeof area, &sz)) &&
                    sz == sizeof area && area.Area.cx > 0 && area.Area.cy > 0) {
                    showW_ = (UINT32)area.Area.cx;
                    showH_ = (UINT32)area.Area.cy;
                }
                UINT32 st = 0;
                stride_ = SUCCEEDED(av->GetUINT32(MF_MT_DEFAULT_STRIDE, &st)) ? (LONG)st : (LONG)codedW_;
                Rel(av);
                return true;
            }
            Rel(av);
        }
    }

    bool Drain(std::vector<uint8_t>& bgra, int* w, int* h, bool* failed) {
        bool got = false;
        for (int i = 0; i < 8; i++) {
            MFT_OUTPUT_STREAM_INFO si = {};
            t_->GetOutputStreamInfo(0, &si);
            MFT_OUTPUT_DATA_BUFFER ob = {};
            if (!(si.dwFlags & (MFT_OUTPUT_STREAM_PROVIDES_SAMPLES | MFT_OUTPUT_STREAM_CAN_PROVIDE_SAMPLES)))
                ob.pSample = MakeSample(nullptr, 0, std::max<size_t>(si.cbSize, (size_t)codedW_ * codedH_ * 3 / 2 + 4096));
            DWORD status = 0;
            HRESULT hr = t_->ProcessOutput(0, 1, &ob, &status);
            if (hr == MF_E_TRANSFORM_STREAM_CHANGE) {
                Rel(ob.pSample);
                Rel(ob.pEvents);
                if (!SetOutput()) { *failed = true; return got; }
                continue;
            }
            if (hr == MF_E_TRANSFORM_NEED_MORE_INPUT) { Rel(ob.pSample); Rel(ob.pEvents); return got; }
            if (FAILED(hr) || !ob.pSample) { Rel(ob.pSample); Rel(ob.pEvents); *failed = FAILED(hr); return got; }
            IMFMediaBuffer* b = nullptr;
            if (SUCCEEDED(ob.pSample->GetBufferByIndex(0, &b))) {
                IMF2DBuffer* b2 = nullptr;
                BYTE* p = nullptr;
                LONG pitch = 0;
                if (SUCCEEDED(b->QueryInterface(IID_PPV_ARGS(&b2))) && SUCCEEDED(b2->Lock2D(&p, &pitch))) {
                    Nv12ToBgra(p, pitch, p + (size_t)pitch * codedH_, pitch, (int)showW_ & ~1, (int)showH_ & ~1, bgra);
                    b2->Unlock2D();
                    got = true;
                } else if (SUCCEEDED(b->Lock(&p, nullptr, nullptr))) {
                    LONG pt = stride_ > 0 ? stride_ : (LONG)codedW_;
                    Nv12ToBgra(p, pt, p + (size_t)pt * codedH_, pt, (int)showW_ & ~1, (int)showH_ & ~1, bgra);
                    b->Unlock();
                    got = true;
                }
                Rel(b2);
                Rel(b);
                if (got) { *w = (int)showW_ & ~1; *h = (int)showH_ & ~1; }
            }
            Rel(ob.pSample);
            Rel(ob.pEvents);
        }
        return got;
    }
};

std::unique_ptr<Decoder> CreateDecoder(std::wstring* err) {
    if (!MfStart()) { *err = L"Media Foundation is not available"; return nullptr; }
    MFT_REGISTER_TYPE_INFO in = {MFMediaType_Video, MFVideoFormat_H264};
    IMFActivate** list = nullptr;
    UINT32 n = 0;
    std::unique_ptr<Decoder> found;
    *err = L"no H.264 decoder";
    if (SUCCEEDED(MFTEnumEx(MFT_CATEGORY_VIDEO_DECODER,
                            MFT_ENUM_FLAG_SYNCMFT | MFT_ENUM_FLAG_LOCALMFT | MFT_ENUM_FLAG_SORTANDFILTER, &in, nullptr,
                            &list, &n))) {
        for (UINT32 i = 0; i < n; i++) {
            if (!found) {
                auto d = std::make_unique<MfDecoder>();
                if (d->Setup(list[i], err)) found = std::move(d);
            }
            list[i]->Release();
        }
        CoTaskMemFree(list);
    }
    return found;
}

bool CanDecode() {
    static int cached = -1;
    if (cached < 0) {
        HRESULT co = CoInitializeEx(nullptr, COINIT_MULTITHREADED);
        std::wstring err;
        cached = CreateDecoder(&err) ? 1 : 0;
        if (SUCCEEDED(co)) CoUninitialize();
    }
    return cached == 1;
}

}  // namespace video
