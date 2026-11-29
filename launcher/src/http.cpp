// http.cpp -- see http.h.
#define WIN32_LEAN_AND_MEAN
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <winhttp.h>
#include <vector>
#include "http.h"

#ifndef WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY
#define WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY 4  // Windows 8.1+: system proxy settings, PAC included
#endif

namespace {

// Closes a WinHTTP handle on scope exit.
struct Handle {
    HINTERNET h = nullptr;
    Handle(HINTERNET x = nullptr) : h(x) {}
    ~Handle() { if (h) WinHttpCloseHandle(h); }
    Handle(const Handle&) = delete;
    Handle& operator=(const Handle&) = delete;
    operator HINTERNET() const { return h; }
};

// Runs one GET and hands every received chunk to `sink` (which returns false to cancel).
// `total` receives the Content-Length (0 when the server sent none).
template <class Sink>
HttpResult Request(const std::wstring& url, const wchar_t* accept, uint64_t& total, Sink&& sink) {
    HttpResult r;
    total = 0;

    // split the URL
    URL_COMPONENTS uc = {sizeof(uc)};
    wchar_t host[256] = {}, path[2048] = {}, extra[2048] = {};
    uc.lpszHostName = host; uc.dwHostNameLength = ARRAYSIZE(host);
    uc.lpszUrlPath = path; uc.dwUrlPathLength = ARRAYSIZE(path);
    uc.lpszExtraInfo = extra; uc.dwExtraInfoLength = ARRAYSIZE(extra);
    if (!WinHttpCrackUrl(url.c_str(), 0, 0, &uc)) { r.error = GetLastError(); return r; }
    std::wstring object = std::wstring(path) + extra;
    if (object.empty()) object = L"/";

    Handle session(WinHttpOpen(L"REPAIN-Launcher", WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY,
                               WINHTTP_NO_PROXY_NAME, WINHTTP_NO_PROXY_BYPASS, 0));
    if (!session) {  // before Windows 8.1
        session.h = WinHttpOpen(L"REPAIN-Launcher", WINHTTP_ACCESS_TYPE_DEFAULT_PROXY,
                                WINHTTP_NO_PROXY_NAME, WINHTTP_NO_PROXY_BYPASS, 0);
    }
    if (!session) { r.error = GetLastError(); return r; }
    // resolve, connect, send, receive (per read): generous enough for a slow CDN, short enough to fail clearly
    WinHttpSetTimeouts(session, 15000, 15000, 30000, 60000);

    Handle connect(WinHttpConnect(session, host, uc.nPort, 0));
    if (!connect) { r.error = GetLastError(); return r; }
    DWORD flags = (uc.nScheme == INTERNET_SCHEME_HTTPS) ? WINHTTP_FLAG_SECURE : 0;
    Handle request(WinHttpOpenRequest(connect, L"GET", object.c_str(), nullptr, WINHTTP_NO_REFERER,
                                      WINHTTP_DEFAULT_ACCEPT_TYPES, flags));
    if (!request) { r.error = GetLastError(); return r; }

    std::wstring headers;
    if (accept) headers = std::wstring(L"Accept: ") + accept + L"\r\n";
    if (!WinHttpSendRequest(request, headers.empty() ? WINHTTP_NO_ADDITIONAL_HEADERS : headers.c_str(),
                            headers.empty() ? 0 : (DWORD)-1L, WINHTTP_NO_REQUEST_DATA, 0, 0, 0) ||
        !WinHttpReceiveResponse(request, nullptr)) {
        r.error = GetLastError(); return r;
    }

    DWORD status = 0, size = sizeof(status);
    WinHttpQueryHeaders(request, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER, WINHTTP_HEADER_NAME_BY_INDEX,
                        &status, &size, WINHTTP_NO_HEADER_INDEX);
    r.status = (int)status;
    if (status != 200) return r;  // the caller reports the code; the body is not needed

    wchar_t len[32] = {}; size = sizeof(len);
    if (WinHttpQueryHeaders(request, WINHTTP_QUERY_CONTENT_LENGTH, WINHTTP_HEADER_NAME_BY_INDEX, len, &size,
                            WINHTTP_NO_HEADER_INDEX))
        total = _wcstoui64(len, nullptr, 10);

    std::vector<char> buf(1 << 18);
    for (;;) {
        DWORD got = 0;
        if (!WinHttpReadData(request, buf.data(), (DWORD)buf.size(), &got)) { r.error = GetLastError(); r.status = 0; return r; }
        if (got == 0) break;  // end of the body
        if (!sink(buf.data(), (size_t)got)) return r;  // the sink sets cancelled / error
    }
    return r;
}

}  // namespace

HttpResult HttpGet(const std::wstring& url, const wchar_t* accept) {
    std::string body;
    uint64_t total = 0;
    bool tooBig = false;
    HttpResult r = Request(url, accept, total, [&](const char* p, size_t n) {
        // a release JSON is a few KB (a few hundred with long notes): refuse anything absurd
        if (body.size() + n > (16u << 20)) { tooBig = true; return false; }
        body.append(p, n);
        return true;
    });
    if (tooBig) { r.status = 0; r.error = ERROR_INSUFFICIENT_BUFFER; }
    r.body = std::move(body);
    return r;
}

HttpResult HttpDownload(const std::wstring& url, const std::wstring& path, const HttpProgress& progress) {
    HANDLE f = CreateFileW(path.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, nullptr);
    if (f == INVALID_HANDLE_VALUE) { HttpResult r; r.error = GetLastError(); return r; }
    uint64_t total = 0, done = 0;
    DWORD writeError = 0;
    bool cancelled = false;
    HttpResult r = Request(url, L"application/octet-stream", total, [&](const char* p, size_t n) {
        DWORD wrote = 0;
        if (!WriteFile(f, p, (DWORD)n, &wrote, nullptr) || wrote != n) { writeError = GetLastError(); return false; }
        done += n;
        if (progress && !progress(done, total)) { cancelled = true; return false; }
        return true;
    });
    CloseHandle(f);
    if (writeError) { r.status = 0; r.error = writeError; }
    r.cancelled = cancelled;
    bool ok = r.status == 200 && !r.cancelled && !r.error && (total == 0 || done == total);
    if (r.status == 200 && !r.cancelled && !r.error && total && done != total) r.error = ERROR_HANDLE_EOF;  // cut short
    if (!ok) DeleteFileW(path.c_str());
    return r;
}

std::wstring HttpDescribe(const HttpResult& r) {
    if (r.cancelled) return L"cancelled";
    if (r.status == 0 || r.error) {
        switch (r.error) {
        case ERROR_WINHTTP_NAME_NOT_RESOLVED:
        case ERROR_WINHTTP_CANNOT_CONNECT: return L"no connection";
        case ERROR_WINHTTP_TIMEOUT: return L"the server did not answer";
        case ERROR_WINHTTP_SECURE_FAILURE: return L"secure connection failed";
        case ERROR_DISK_FULL:
        case ERROR_HANDLE_DISK_FULL: return L"the disk is full";
        case ERROR_HANDLE_EOF: return L"the download was cut short";
        default: return L"network error " + std::to_wstring(r.error);
        }
    }
    if (r.status == 404) return L"no public release found";
    if (r.status == 403) return L"GitHub refused the request (rate limit?)";
    return L"HTTP " + std::to_wstring(r.status);
}
