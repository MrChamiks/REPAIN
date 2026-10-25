/* Registers PAIN's SPURS policy module (12160 bytes, captured with SPU_DUMP_MISS,
 * lifted at LS 0xA00 by work/lift_pm.py) under the fingerprint cellSpurs
 * computes for it in spurs_resolve_pm(). */
#include "spu_workload.h"

/* Image id 2 is what the runtime's WWS job-code paths key on (spu_channels.c:
 * "WWS job-code overlay match"): PAIN's job manager keeps the same LS layout
 * (job code base at LS 0x1320), so registering it as 2 lets lifted job modules
 * be found when the PM streams them in. */
#define PAIN_PM_IMAGE_ID 2
#define PAIN_PM_FP       0xAB4C8373E9204A03ULL

extern void spu_begin_image(int image_id);
extern void pain_pm_spu_func_00000A00(spu_context*);
extern void pain_pm_spu_recomp_register(void);

__attribute__((constructor)) static void pain_pm_register_ctor(void)
{
    spu_begin_image(PAIN_PM_IMAGE_ID);
    pain_pm_spu_recomp_register();
    spu_workload_register_img(PAIN_PM_FP, pain_pm_spu_func_00000A00,
                              PAIN_PM_IMAGE_ID, "pain_pm");
    spu_begin_image(0);
}
