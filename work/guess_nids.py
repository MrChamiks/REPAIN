"""Name unknown sys_libc / sys_libstdcxx NIDs by hashing candidate symbol names.
usage: python -I guess_nids.py <ps3recomp> <nid_hex> [...]"""
import sys

sys.path.insert(0, sys.argv[1] + "/tools")
from nid_database import compute_nid  # noqa: E402

libc = """memcpy memset memmove memcmp memchr strlen strcpy strncpy strcat strncat strcmp strncmp
strchr strrchr strstr strtok strtol strtoul strtod atoi atof sprintf snprintf vsprintf vsnprintf
printf puts putchar fprintf sscanf malloc free calloc realloc memalign reallocalign abs labs
rand srand qsort bsearch toupper tolower isalpha isdigit isspace sqrt sqrtf sin sinf cos cosf
tan tanf atan atanf atan2 atan2f asin asinf acos acosf pow powf exp expf log logf fabs fabsf
floor floorf ceil ceilf fmod fmodf time clock exit abort _Assert wcslen wcscpy swprintf
_Printf _Stoul _Stod _Stof _Getpctype _Getptolower _Getptoupper _Errno __errno_location
_Feraise _FDtest _Dtest _Fltrounds""".split()
cxx = """_Znwj _Znaj _ZdlPv _ZdaPv _Znwm _Znam _ZnwjRKSt9nothrow_t _ZnajRKSt9nothrow_t
_ZdlPvRKSt9nothrow_t _ZdaPvRKSt9nothrow_t __cxa_pure_virtual __cxa_guard_acquire
__cxa_guard_release __cxa_guard_abort __cxa_atexit __cxa_finalize __cxa_allocate_exception
__cxa_throw __cxa_begin_catch __cxa_end_catch __cxa_rethrow _ZSt9terminatev __dso_handle
_ZNSt9exceptionD2Ev _ZNSt9exceptionD1Ev _ZNSt9exceptionD0Ev _ZNKSt9exception4whatEv
_ZTVN10__cxxabiv117__class_type_infoE _ZTVN10__cxxabiv120__si_class_type_infoE
_ZTVN10__cxxabiv121__vmi_class_type_infoE _ZSt7nothrow __gxx_personality_v0
_ZNSt8ios_base4InitC1Ev _ZNSt8ios_base4InitD1Ev _ZSt17__throw_bad_allocv
_ZSt20__throw_length_errorPKc _ZSt19__throw_logic_errorPKc""".split()
table = {compute_nid(n): n for n in libc + cxx}
for h in sys.argv[2:]:
    v = int(h, 16)
    print(f"0x{v:08X} -> {table.get(v, '?')}")
