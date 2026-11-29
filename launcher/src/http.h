// http.h -- tiny WinHTTP wrapper: GET into memory, GET into a file with progress. Synchronous: call from a worker
// thread. User-Agent "REPAIN-Launcher"; redirects (GitHub asset downloads go to a CDN host) are followed.
#pragma once
#include <cstdint>
#include <functional>
#include <string>

struct HttpResult {
    int status = 0;          // HTTP status code, 0 when the request never got an answer
    unsigned long error = 0; // Win32 / WinHTTP error code when status == 0 (or the file could not be written)
    bool cancelled = false;  // the progress callback asked to stop
    std::string body;        // HttpGet only
};

// GET `url` into memory (meant for small answers such as the release JSON). `accept` may be null.
HttpResult HttpGet(const std::wstring& url, const wchar_t* accept);

// Called with (bytes received so far, total bytes or 0 when unknown); return false to cancel.
using HttpProgress = std::function<bool(uint64_t done, uint64_t total)>;

// GET `url` into the file `path` (created / truncated). On any failure the partial file is deleted.
HttpResult HttpDownload(const std::wstring& url, const std::wstring& path, const HttpProgress& progress);

// A short English description of a failed result, for the status line and the log.
std::wstring HttpDescribe(const HttpResult& r);
