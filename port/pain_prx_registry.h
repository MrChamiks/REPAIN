/* Module table for PAIN's lifted LevelScript PRX modules (see work/build_level_prx.py). */
#ifndef PAIN_PRX_REGISTRY_H
#define PAIN_PRX_REGISTRY_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define PAIN_PRX_BASE 0x70000000u

/* Layout-compatible with the lifter's func_entry. */
typedef struct {
    uint64_t    addr;
    void      (*func)(void* ctx);
    const char* name;
} pain_prx_func;

typedef struct { uint32_t nid; uint32_t addr; } pain_prx_nid_addr;

typedef struct {
    const char*              key;         /* <Theme>__<Mode>__<Level> */
    uint32_t                 toc;
    uint32_t                 start_opd;   /* module_start OPD, 0 if none */
    uint32_t                 stop_opd;    /* module_stop OPD, 0 if none */
    const pain_prx_func*     funcs;
    const uint64_t*          func_count;
    const pain_prx_nid_addr* exports;     /* NID -> absolute OPD address */
    uint32_t                 export_count;
    const pain_prx_nid_addr* imports;     /* NID -> import stub code address */
    uint32_t                 import_count;
} pain_prx_desc;

extern const pain_prx_desc pain_prx_modules[];
extern const unsigned      pain_prx_module_count;

#ifdef __cplusplus
}
#endif

#endif
