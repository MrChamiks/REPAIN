// json.h -- a minimal JSON reader, just enough for GitHub's "releases/latest" answer.
// Parses the whole document into a small tree (objects keep their key order). No writer, no streaming.
// Strings are kept in UTF-8; \uXXXX escapes (surrogate pairs included) are converted.
#pragma once
#include <cstdint>
#include <cctype>
#include <cstdlib>
#include <cstring>
#include <string>
#include <utility>
#include <vector>

struct JValue {
    enum Type { Null, Bool, Number, String, Array, Object } type = Null;
    bool b = false;
    std::string s;                                          // String value, or a Number's raw text
    std::vector<JValue> items;                              // Array
    std::vector<std::pair<std::string, JValue>> members;    // Object

    // Object member by key, or nullptr (also when this is not an object).
    const JValue* get(const char* key) const {
        if (type != Object) return nullptr;
        for (auto& m : members)
            if (m.first == key) return &m.second;
        return nullptr;
    }
    // Convenience accessors with a default for missing / mistyped values.
    std::string str(const char* key, const std::string& def = {}) const {
        const JValue* v = get(key);
        return (v && v->type == String) ? v->s : def;
    }
    int64_t num(const char* key, int64_t def = -1) const {
        const JValue* v = get(key);
        return (v && v->type == Number) ? _strtoi64(v->s.c_str(), nullptr, 10) : def;
    }
};

class JParser {
public:
    // Returns false on malformed input; `out` is then partial and must not be used.
    static bool parse(const std::string& text, JValue& out) {
        JParser p(text);
        p.ws();
        if (!p.value(out, 0)) return false;
        p.ws();
        return p.i == p.t.size();
    }

private:
    explicit JParser(const std::string& text) : t(text) {}
    const std::string& t;
    size_t i = 0;

    void ws() { while (i < t.size() && (t[i] == ' ' || t[i] == '\t' || t[i] == '\n' || t[i] == '\r')) ++i; }
    bool lit(const char* w) {
        size_t n = strlen(w);
        if (t.compare(i, n, w) != 0) return false;
        i += n; return true;
    }

    bool value(JValue& v, int depth) {
        if (depth > 64 || i >= t.size()) return false;
        char c = t[i];
        if (c == '{') return object(v, depth);
        if (c == '[') return array(v, depth);
        if (c == '"') { v.type = JValue::String; return string(v.s); }
        if (c == 't') { v.type = JValue::Bool; v.b = true; return lit("true"); }
        if (c == 'f') { v.type = JValue::Bool; v.b = false; return lit("false"); }
        if (c == 'n') { v.type = JValue::Null; return lit("null"); }
        return number(v);
    }

    bool object(JValue& v, int depth) {
        v.type = JValue::Object; ++i; ws();
        if (i < t.size() && t[i] == '}') { ++i; return true; }
        for (;;) {
            ws();
            std::string key;
            if (i >= t.size() || t[i] != '"' || !string(key)) return false;
            ws();
            if (i >= t.size() || t[i] != ':') return false;
            ++i; ws();
            v.members.emplace_back(std::move(key), JValue());
            if (!value(v.members.back().second, depth + 1)) return false;
            ws();
            if (i >= t.size()) return false;
            if (t[i] == ',') { ++i; continue; }
            if (t[i] == '}') { ++i; return true; }
            return false;
        }
    }

    bool array(JValue& v, int depth) {
        v.type = JValue::Array; ++i; ws();
        if (i < t.size() && t[i] == ']') { ++i; return true; }
        for (;;) {
            ws();
            v.items.emplace_back();
            if (!value(v.items.back(), depth + 1)) return false;
            ws();
            if (i >= t.size()) return false;
            if (t[i] == ',') { ++i; continue; }
            if (t[i] == ']') { ++i; return true; }
            return false;
        }
    }

    bool number(JValue& v) {
        size_t start = i;
        while (i < t.size() && (isdigit((unsigned char)t[i]) || t[i] == '-' || t[i] == '+' || t[i] == '.' ||
                                t[i] == 'e' || t[i] == 'E')) ++i;
        if (i == start) return false;
        v.type = JValue::Number; v.s = t.substr(start, i - start);
        return true;
    }

    static void utf8(std::string& o, uint32_t cp) {
        if (cp < 0x80) o += char(cp);
        else if (cp < 0x800) { o += char(0xC0 | (cp >> 6)); o += char(0x80 | (cp & 0x3F)); }
        else if (cp < 0x10000) { o += char(0xE0 | (cp >> 12)); o += char(0x80 | ((cp >> 6) & 0x3F)); o += char(0x80 | (cp & 0x3F)); }
        else { o += char(0xF0 | (cp >> 18)); o += char(0x80 | ((cp >> 12) & 0x3F)); o += char(0x80 | ((cp >> 6) & 0x3F)); o += char(0x80 | (cp & 0x3F)); }
    }
    bool hex4(uint32_t& cp) {
        if (i + 4 > t.size()) return false;
        cp = 0;
        for (int k = 0; k < 4; ++k) {
            char c = t[i++]; cp <<= 4;
            if (c >= '0' && c <= '9') cp |= c - '0';
            else if (c >= 'a' && c <= 'f') cp |= c - 'a' + 10;
            else if (c >= 'A' && c <= 'F') cp |= c - 'A' + 10;
            else return false;
        }
        return true;
    }

    bool string(std::string& o) {
        ++i;  // opening quote
        while (i < t.size()) {
            char c = t[i++];
            if (c == '"') return true;
            if (c != '\\') { o += c; continue; }
            if (i >= t.size()) return false;
            char e = t[i++];
            switch (e) {
            case '"': o += '"'; break;   case '\\': o += '\\'; break; case '/': o += '/'; break;
            case 'b': o += '\b'; break;  case 'f': o += '\f'; break;  case 'n': o += '\n'; break;
            case 'r': o += '\r'; break;  case 't': o += '\t'; break;
            case 'u': {
                uint32_t cp;
                if (!hex4(cp)) return false;
                if (cp >= 0xD800 && cp < 0xDC00 && i + 6 <= t.size() && t[i] == '\\' && t[i + 1] == 'u') {
                    i += 2; uint32_t lo;
                    if (!hex4(lo)) return false;
                    cp = 0x10000 + ((cp - 0xD800) << 10) + (lo - 0xDC00);
                }
                utf8(o, cp); break;
            }
            default: return false;
            }
        }
        return false;  // unterminated
    }
};
