cmake_minimum_required(VERSION 3.20)
project(PainRecomp
    VERSION 0.1.0
    LANGUAGES C CXX
    DESCRIPTION "Recompiled PS3 game project (ps3recomp)"
)

# ---------------------------------------------------------------------------
# Standards
# ---------------------------------------------------------------------------
set(CMAKE_C_STANDARD 17)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Prefer Ninja if available
if(NOT CMAKE_GENERATOR MATCHES "Ninja" AND NOT DEFINED ENV{CMAKE_GENERATOR})
    message(STATUS "Tip: use -G Ninja for faster builds")
endif()

# ---------------------------------------------------------------------------
# The two directories this project is built from
# ---------------------------------------------------------------------------
# PS3RECOMP_DIR is the toolkit checkout: include/, runtime/, libs/, tools/.
# RECOMP_DIR is where the lifter's output for THIS game lives. They are
# separate on purpose -- a port keeps its generated code in its own tree and
# points at whatever toolkit checkout it is building against:
#
#   cmake -B build -G Ninja \
#         -DPS3RECOMP_DIR=/path/to/ps3recomp \
#         -DRECOMP_DIR=/path/to/my_game/recompiled
#
if(NOT DEFINED PS3RECOMP_DIR)
    # Default: the ps3recomp checkout beside port/ (README: upstream + patches/ps3recomp-pain.patch)
    get_filename_component(PS3RECOMP_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../ps3recomp" ABSOLUTE)
endif()
get_filename_component(PS3RECOMP_DIR "${PS3RECOMP_DIR}" ABSOLUTE)

# PAIN: the lifted 07.60 EBOOT (the only version built since 26 Nov 2026; the 03.43 disc build is gone).
set(RECOMP_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../work/recompiled760" CACHE PATH
    "Directory holding the lifter's output: ppu_recomp.h and the lifted sources")
get_filename_component(RECOMP_DIR "${RECOMP_DIR}" ABSOLUTE)

message(STATUS "ps3recomp SDK:   ${PS3RECOMP_DIR}")
message(STATUS "Lifted output:   ${RECOMP_DIR}")

if(NOT EXISTS "${RECOMP_DIR}/ppu_recomp.h")
    message(FATAL_ERROR
        "No ppu_recomp.h in ${RECOMP_DIR}.\n"
        "That header and the lifted sources beside it are what "
        "tools/ppu_lifter.py writes. Run the lifter, drop its output there, "
        "or point -DRECOMP_DIR= at wherever it already is.")
endif()

# The lifted translation units. A game's lift is hundreds of generated files,
# so they are globbed rather than listed; re-run CMake after a fresh lift.
file(GLOB RECOMP_SOURCES CONFIGURE_DEPENDS
    "${RECOMP_DIR}/*.c"
    "${RECOMP_DIR}/*.cpp"
)
if(NOT RECOMP_SOURCES)
    message(FATAL_ERROR
        "${RECOMP_DIR} has a ppu_recomp.h but no .c or .cpp beside it. The "
        "lifted functions and the function table live in those; without them "
        "there is nothing to run.")
endif()
list(LENGTH RECOMP_SOURCES RECOMP_SOURCE_COUNT)
message(STATUS "Lifted sources:  ${RECOMP_SOURCE_COUNT} file(s)")

# ---------------------------------------------------------------------------
# ps3recomp runtime library
# ---------------------------------------------------------------------------
# Built from source as a subdirectory rather than imported as a prebuilt
# archive. A static library carries none of its own link requirements, so an
# imported one arrives without SDL2, pthreads, the Metal frameworks or the
# Winsock/XInput imports -- the link then fails on every platform for a
# different reason. add_subdirectory hands all of that over with the target.
#
# PAIN_AVX2 (default ON): build everything, runtime included, for AVX2 + FMA.
# Without it clang-cl targets SSE2 and the SPU helpers fall back to their
# scalar forms (spu_shufb's byte loop, libm fma) -- the bulk of an SPU job's
# time. The resulting binary needs an AVX2 CPU (Haswell / Zen or newer).
option(PAIN_AVX2 "Compile for AVX2 + FMA" ON)
if(PAIN_AVX2)
    if(MSVC)
        add_compile_options(/arch:AVX2)
    else()
        add_compile_options(-mavx2 -mfma -mbmi2)
    endif()
endif()
# PAIN_PGO: profile-guided optimisation with clang's IR PGO (work\pgo_train.ps1 drives the whole cycle).
#   GEN : instrumented build (-fprofile-generate + the profile runtime); run it with LLVM_PROFILE_FILE set and
#         PAIN_PGO_DUMP=<file> (touch the file to write the .profraw), merge with llvm-profdata.
#   USE : -fprofile-use=PAIN_PGO_PROFILE (a merged .profdata); a lifted source that changed since the profile was
#         taken simply loses its data (those functions are built unprofiled), so retrain after a re-lift.
#   PAIN_PGO_ALL (default ON): the runtime (ps3recomp), the lifted SPU code and the port as well as the lifted PPU
#         EBOOT code; the per-level PRX modules (port/prx760) are never instrumented or profile-built.
#   Default: USE with port/pgo/pain760.profdata (the profile of the committed lift), OFF if that file is missing.
set(PAIN_PGO_DEFAULT_PROFILE "${CMAKE_CURRENT_SOURCE_DIR}/pgo/pain760.profdata")
if(EXISTS "${PAIN_PGO_DEFAULT_PROFILE}")
    set(PAIN_PGO_DEFAULT USE)
else()
    set(PAIN_PGO_DEFAULT OFF)
endif()
set(PAIN_PGO "${PAIN_PGO_DEFAULT}" CACHE STRING "OFF | GEN | USE: profile-guided optimisation")
set(PAIN_PGO_PROFILE "${PAIN_PGO_DEFAULT_PROFILE}" CACHE FILEPATH "merged .profdata for PAIN_PGO=USE")
option(PAIN_PGO_ALL "PGO covers the runtime and the lifted SPU code too, not just the lifted PPU code" ON)
set(PAIN_PGO_USE_FLAGS "-fprofile-use=${PAIN_PGO_PROFILE}" -Wno-profile-instr-unprofiled -Wno-profile-instr-out-of-date
    -Wno-backend-plugin)
if(MSVC AND CMAKE_CXX_COMPILER_ID MATCHES "Clang" AND PAIN_PGO_ALL)
    if(PAIN_PGO STREQUAL "GEN")
        add_compile_options(-fprofile-generate)
    elseif(PAIN_PGO STREQUAL "USE")
        if(NOT EXISTS "${PAIN_PGO_PROFILE}")
            message(FATAL_ERROR "PAIN_PGO=USE needs PAIN_PGO_PROFILE=<merged .profdata>")
        endif()
        add_compile_options(${PAIN_PGO_USE_FLAGS})
    endif()
endif()
add_subdirectory("${PS3RECOMP_DIR}" "${CMAKE_BINARY_DIR}/ps3recomp_sdk"
                 EXCLUDE_FROM_ALL)

# ---------------------------------------------------------------------------
# The HLE NID table
# ---------------------------------------------------------------------------
# Maps each firmware import NID onto the handler in the runtime that answers
# it. A port may keep a hand-curated one beside its lift; otherwise generate
# the canonical every-module table, which is what the toolkit's own boot
# harness uses.
if(EXISTS "${RECOMP_DIR}/ppu_hle_nids.cpp")
    set(HLE_NID_TABLE "${RECOMP_DIR}/ppu_hle_nids.cpp")
    message(STATUS "HLE NID table:   ${HLE_NID_TABLE}")
else()
    find_package(Python3 COMPONENTS Interpreter REQUIRED)
    set(HLE_NID_TABLE "${CMAKE_CURRENT_BINARY_DIR}/ppu_hle_nids.cpp")
    # The generator discovers handlers from library definitions. Rebuild when
    # an existing module changes, and reconfigure when a new module is added.
    file(GLOB_RECURSE HLE_NID_SOURCES CONFIGURE_DEPENDS
        "${PS3RECOMP_DIR}/libs/*.c")
    # A removed input cannot make the output older than a remaining dependency.
    # Track the list itself so deletions also remove stale handler references.
    set(HLE_NID_SOURCE_LIST "${CMAKE_CURRENT_BINARY_DIR}/hle_nid_sources.txt")
    file(GENERATE OUTPUT "${HLE_NID_SOURCE_LIST}" CONTENT "${HLE_NID_SOURCES}\n")
    add_custom_command(
        OUTPUT "${HLE_NID_TABLE}"
        COMMAND "${Python3_EXECUTABLE}"
                "${PS3RECOMP_DIR}/tools/gen_hle_nids.py"
                --out "${HLE_NID_TABLE}" --all
        DEPENDS "${PS3RECOMP_DIR}/tools/gen_hle_nids.py"
                "${PS3RECOMP_DIR}/tools/nid_database.py"
                ${HLE_NID_SOURCES} "${HLE_NID_SOURCE_LIST}"
        COMMENT "Generating the HLE NID -> handler table")
    message(STATUS "HLE NID table:   generated (every module)")
endif()

# ---------------------------------------------------------------------------
# The game executable
# ---------------------------------------------------------------------------
# The PPU boot scaffold is compiled here rather than taken from the runtime
# library: every one of these files #includes the lifter's per-game
# ppu_recomp.h, so they can only be built against a particular lift.
set(PS3RECOMP_SCAFFOLD
    "${PS3RECOMP_DIR}/runtime/ppu/ppu_loader.cpp"
    "${PS3RECOMP_DIR}/runtime/ppu/ppu_hle.cpp"
    "${PS3RECOMP_DIR}/runtime/ppu/ppu_fs.cpp"
    "${PS3RECOMP_DIR}/runtime/ppu/ppu_sysprx.cpp"
)

# ---------------------------------------------------------------------------
# Lifted SPU images (optional)
# ---------------------------------------------------------------------------
# A title that runs SPU work gets its images lifted into <SPU_DIR>/<image>/ by
# tools/spu_lifter.py, with a registration TU generated by
# tools/build_spu_workloads.py. cellSpurs dispatches them by content
# fingerprint, so the generated table is keyed to the images THIS build ships:
# a table generated from another release registers signatures that can never
# match, which is worse than shipping none. Both the table and the job-module
# registry self-register from constructors and are therefore optional -- a tree
# that has not lifted its SPU images yet configures and links without them.
# PAIN: the 07.60 title update's EBOOT is the only one built (the 03.43 disc build was removed on
# 26 Nov 2026; it is in the git history before that). Its pieces: RECOMP_DIR=work/recompiled760,
# PORT_SPU_INPUTS=game/EBOOT_0760.ELF, port/prx760, port/spu_jobs760; PAIN_0760 still marks the
# address-bound glue in main.cpp / pain_coro.cpp / pain_prx.cpp.
set(PAIN_JOBMOD_DIR "spu_jobs760")
set(PAIN_PRX_DIR "prx760")
add_compile_definitions(PAIN_0760=1)
message(STATUS "PAIN EBOOT:      0760")

set(SPU_DIR "${CMAKE_CURRENT_SOURCE_DIR}/spu" CACHE PATH
    "Directory holding the lifted SPU images (<SPU_DIR>/<image>/spu_recomp.c)")
option(PORT_ENABLE_SPU "Compile and register the title's lifted SPU images" ON)

get_filename_component(PAIN_EBOOT_DEFAULT "${CMAKE_CURRENT_SOURCE_DIR}/../game/EBOOT_0760.ELF" ABSOLUTE)
set(PORT_SPU_INPUTS "${PAIN_EBOOT_DEFAULT}" CACHE STRING
    "Input files to scan for all embedded SPU ELF programs (semicolon-separated decrypted ELF/PRX/data paths)")
set(SPU_SOURCES "")
if(PORT_ENABLE_SPU AND PORT_SPU_INPUTS)
    include("${PS3RECOMP_DIR}/cmake/PS3RecompSPU.cmake")
    ps3recomp_generate_spu("${CMAKE_CURRENT_BINARY_DIR}/generated_spu" ${PORT_SPU_INPUTS})
    list(APPEND SPU_SOURCES ${SPU_GENERATED_SOURCES}
         "${PS3RECOMP_DIR}/runtime/spu/spu_dispatch_mt.c")
    # PAIN: SPURS policy module captured at run time (SPU_DUMP_MISS), lifted by
    # work/lift_pm.py -- not an embedded ELF, so the scan above cannot see it.
    list(APPEND SPU_SOURCES
         "${CMAKE_CURRENT_SOURCE_DIR}/spu_pm/spu_recomp.c"
         "${CMAKE_CURRENT_SOURCE_DIR}/spu_pm/pain_pm_register.c")
    # PAIN: WWS job modules embedded in the EBOOT (work/find_jobmods.py), lifted at
    # LS 0x4000 by work/lift_pain_jobmods.py and registered by content signature.
    file(GLOB PAIN_JOBMOD_SOURCES CONFIGURE_DEPENDS
         "${CMAKE_CURRENT_SOURCE_DIR}/${PAIN_JOBMOD_DIR}/*/spu_recomp.c")
    # Native loop fast paths for the geometry job (job 203), same flags as the jobs.
    list(APPEND PAIN_JOBMOD_SOURCES "${CMAKE_CURRENT_SOURCE_DIR}/${PAIN_JOBMOD_DIR}/j203_native.c")
    list(APPEND SPU_SOURCES ${PAIN_JOBMOD_SOURCES}
         "${CMAKE_CURRENT_SOURCE_DIR}/${PAIN_JOBMOD_DIR}/jobmods_register.c")
elseif(PORT_ENABLE_SPU)
    file(GLOB SPU_LIFTED CONFIGURE_DEPENDS "${SPU_DIR}/*/spu_recomp.c")
    if(SPU_LIFTED)
        list(LENGTH SPU_LIFTED SPU_IMAGE_COUNT)
        message(STATUS "Lifted SPU:      ${SPU_IMAGE_COUNT} image(s)")
        # The musttail indirect-branch fast path. Excluded from the runtime
        # library on purpose (see the SDK root CMakeLists): it must be built
        # here, by clang, or the tail call degrades to a plain call and a guest
        # loop that branches indirectly walks the thread stack off its guard
        # page a few thousand iterations in.
        list(APPEND SPU_SOURCES ${SPU_LIFTED}
             "${PS3RECOMP_DIR}/runtime/spu/spu_dispatch_mt.c")
        # Generated beside the lift; each is present only once its generator
        # has been run, so each is included only if it is actually here.
        foreach(gen IN ITEMS spu_workloads.c jobmods_register.c taskset_policy_bytes.c)
            if(EXISTS "${SPU_DIR}/${gen}")
                list(APPEND SPU_SOURCES "${SPU_DIR}/${gen}")
            else()
                message(STATUS "  (no ${gen} -- not registered)")
            endif()
        endforeach()
    else()
        message(STATUS "Lifted SPU:      none found in ${SPU_DIR}")
    endif()
endif()

# PAIN: lifted LevelScript PRX modules (work/build_level_prx.py) and their loader.
file(GLOB PAIN_PRX_SOURCES CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/${PAIN_PRX_DIR}/*/ppu_recomp.cpp")
list(APPEND PAIN_PRX_SOURCES "${CMAKE_CURRENT_SOURCE_DIR}/${PAIN_PRX_DIR}/prx_registry.c")

add_executable(${PROJECT_NAME}
    main.cpp
    stubs.cpp
    pain_prx.cpp
    pain_coro.cpp
    pain_prof.cpp
    pain_mods.cpp
    ${PAIN_PRX_SOURCES}
    ${PS3RECOMP_SCAFFOLD}
    ${HLE_NID_TABLE}
    ${RECOMP_SOURCES}
    ${SPU_SOURCES}
)

# The lifted SPU sources use bare #include "spu_context.h". Scope that include
# directory (and their flags) to those TUs alone: adding it to the whole target
# changes the compile command of every lifted PPU TU, and those are large enough
# that the needless rebuild is measured in tens of minutes.
#   SPU_USE_DISPATCH_MT -- route SPU_IB_DISPATCH through the musttail path.
#   SPU_FAST_FLOAT      -- native single-precision ops under the SPU's MXCSR
#                          mode (main.cpp sets g_spu_fast_float).
#   -O2                 -- the target-wide -O1 exists for the huge PPU TUs; the
#                          SPU sources are small and decode-hot, so they get
#                          full optimization. The last -O on the line wins.
if(SPU_SOURCES)
    set_source_files_properties(${SPU_SOURCES} PROPERTIES
        INCLUDE_DIRECTORIES "${PS3RECOMP_DIR}/runtime/spu"
        COMPILE_DEFINITIONS "SPU_USE_DISPATCH_MT;SPU_FAST_FLOAT")
    if(NOT MSVC OR CMAKE_CXX_COMPILER_ID MATCHES "Clang")
        set_source_files_properties(${SPU_SOURCES} PROPERTIES COMPILE_OPTIONS "-O2")
    endif()
    # PAIN job modules: no local-store debug probes/watches in the hot accessors
    # (they only ever target the policy module, image 2).
    if(PAIN_JOBMOD_SOURCES)
        set_source_files_properties(${PAIN_JOBMOD_SOURCES} PROPERTIES
            COMPILE_DEFINITIONS "SPU_USE_DISPATCH_MT;SPU_FAST_FLOAT;SPU_LS_NO_HOOKS=1")
    endif()
endif()

# app.rc carries the icon, the version block and the manifest, and needs a
# resource compiler. Listing it as a source on a host that has none is not a
# link error, it is a "no rule to make" for a file nothing can consume.
if(WIN32 AND EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/app.rc")
    target_sources(${PROJECT_NAME} PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/app.rc")
endif()

target_include_directories(${PROJECT_NAME} PRIVATE
    "${RECOMP_DIR}"                            # the generated ppu_recomp.h
    "${PS3RECOMP_DIR}/include"
    "${PS3RECOMP_DIR}/runtime/ppu"
    "${PS3RECOMP_DIR}/runtime/spu"
    "${PS3RECOMP_DIR}/runtime/memory"
    "${PS3RECOMP_DIR}/runtime/syscalls"
    "${PS3RECOMP_DIR}/runtime/platform"        # win32_compat.h and friends
    "${PS3RECOMP_DIR}/libs/video"
    "${CMAKE_CURRENT_SOURCE_DIR}"              # pain_prx_registry.h (port/prx760/prx_registry.c)
)

target_link_libraries(${PROJECT_NAME} PRIVATE
    ps3recomp_runtime
)

# The runtime is C++, and on Apple also Objective-C. Letting CMake infer the
# link language from the generated C would leave the C++ standard library out.
set_target_properties(${PROJECT_NAME} PROPERTIES LINKER_LANGUAGE CXX)
if(MSVC)
    target_link_options(${PROJECT_NAME} PRIVATE "/MAP:${CMAKE_BINARY_DIR}/PainRecomp.map")  # PAIN_PROF symbolization
endif()

# Windows system import libraries. dbghelp symbolizes crash-handler addresses
# against the PDB, user32 and gdi32 are what the backend's window and its GDI
# present are made of, and winmm is timeBeginPeriod. None of the four names
# anything a POSIX linker can find; the D3D12 backend's own imports come in
# through the #pragma comment(lib) in libs/video/rsx_d3d12_backend.c.
if(WIN32)
    target_link_libraries(${PROJECT_NAME} PRIVATE
        dbghelp
        user32
        gdi32
        winmm
    )
endif()

# ---------------------------------------------------------------------------
# Compiler-specific flags
# ---------------------------------------------------------------------------
if(CMAKE_CXX_COMPILER_ID MATCHES "Clang|GNU")
    target_compile_options(${PROJECT_NAME} PRIVATE
        -Wall -Wextra -Wno-unused-parameter
        -fno-strict-aliasing
        # The lift spells PPC arithmetic as signed C arithmetic, which must wrap;
        # without this, clang exploits overflow UB (e.g. folds "x*x < 0" to false).
        -fwrapv
    )
elseif(MSVC)
    target_compile_options(${PROJECT_NAME} PRIVATE
        /W3 /wd4100 /wd4244 /wd4267
        /Zc:__cplusplus         # report correct __cplusplus value
        # ppu_recomp.h defines PPU_FENCE, the lowering of the guest's
        # sync/lwsync/eieio/isync, and in C that is <stdatomic.h>. The lifter
        # writes C++ by default, but --single-file writes ppu_recomp.c, and a
        # port that took it would not compile without this. The runtime's own
        # build already carries the same flag for the same reason.
        /experimental:c11atomics
    )
    target_compile_definitions(${PROJECT_NAME} PRIVATE
        _CRT_SECURE_NO_WARNINGS
    )
endif()

# The lifted translation units are machine-generated and can run to hundreds of
# thousands of lines each, so they get their own flags:
#
#   - warnings off. They are about generated code and nobody will act on them,
#     and at this volume they bury the diagnostics that matter.
#   - no floating-point contraction. arm64 fuses a multiply and an add by
#     default; a PPC fmadd is spelt as one where the lifter means one.
#   - /bigobj on MSVC. A single lifted file routinely passes the 65,536-section
#     limit of the default object format.
#   - PAIN_PPU_LTO: ThinLTO over the lifted PPU sources, so the game's many tiny
#     -O0 helpers (func_0092A3F8, a u16 max, is 3% of the main thread) can be
#     inlined across translation units; lld-link runs the LTO backend.
option(PAIN_PPU_LTO "ThinLTO over the lifted PPU sources (clang-cl + lld-link)" ON)
if(MSVC)
    if(PAIN_PPU_LTO AND CMAKE_CXX_COMPILER_ID MATCHES "Clang")
        set(PAIN_PPU_LTO_IMPORT 400 CACHE STRING "ThinLTO -import-instr-limit for the lifted PPU code")
        set(PAIN_PPU_LTO_INLINE 600 CACHE STRING "LTO backend -inline-threshold for the lifted PPU code")
        set_source_files_properties(${RECOMP_SOURCES} PROPERTIES
            COMPILE_OPTIONS "/w;/bigobj;-flto=thin")
        set_source_files_properties(${PAIN_PRX_SOURCES} PROPERTIES
            COMPILE_OPTIONS "/w;/bigobj")
        target_link_options(${PROJECT_NAME} PRIVATE
            "/opt:lldltojobs=8" "/lldltocache:${CMAKE_BINARY_DIR}/ltocache"
            # A lifted function is several times its guest size (context loads,
            # checked accesses): the default import limit (100) never imports
            # even a two-load helper, so nothing crosses a TU.
            "/mllvm:-import-instr-limit=${PAIN_PPU_LTO_IMPORT}" "/mllvm:-inline-threshold=${PAIN_PPU_LTO_INLINE}")
    else()
        set_source_files_properties(${RECOMP_SOURCES} ${PAIN_PRX_SOURCES} PROPERTIES
            COMPILE_OPTIONS "/w;/bigobj")
    endif()
else()
    set_source_files_properties(${RECOMP_SOURCES} ${PAIN_PRX_SOURCES} PROPERTIES
        COMPILE_OPTIONS "-w;-ffp-contract=off")
endif()

# PAIN_PGO, the part that is per source: the lifted PPU sources when PAIN_PGO_ALL is off, the PRX modules never,
# and the profile runtime / the watcher thread (PAIN_PGO_DUMP) of an instrumented build.
if(MSVC AND CMAKE_CXX_COMPILER_ID MATCHES "Clang")
    get_filename_component(_pain_llvm_bin "${CMAKE_CXX_COMPILER}" DIRECTORY)
    file(GLOB _pain_rt_dirs "${_pain_llvm_bin}/../lib/clang/*/lib/windows")
    if(PAIN_PGO STREQUAL "GEN")
        if(NOT PAIN_PGO_ALL)
            set_property(SOURCE ${RECOMP_SOURCES} APPEND PROPERTY COMPILE_OPTIONS "-fprofile-generate")
        else()
            set_property(SOURCE ${PAIN_PRX_SOURCES} APPEND PROPERTY COMPILE_OPTIONS "-fno-profile-generate")
        endif()
        set_property(SOURCE "${CMAKE_CURRENT_SOURCE_DIR}/pain_prof.cpp" APPEND PROPERTY COMPILE_DEFINITIONS "PAIN_PGO_GEN=1")
        foreach(_d ${_pain_rt_dirs})
            target_link_options(${PROJECT_NAME} PRIVATE "/libpath:${_d}")
        endforeach()
        target_link_options(${PROJECT_NAME} PRIVATE "clang_rt.profile-x86_64.lib")
    elseif(PAIN_PGO STREQUAL "USE" AND NOT PAIN_PGO_ALL)
        if(NOT EXISTS "${PAIN_PGO_PROFILE}")
            message(FATAL_ERROR "PAIN_PGO=USE needs PAIN_PGO_PROFILE=<merged .profdata>")
        endif()
        set_property(SOURCE ${RECOMP_SOURCES} APPEND PROPERTY COMPILE_OPTIONS ${PAIN_PGO_USE_FLAGS})
    endif()
endif()

# ---------------------------------------------------------------------------
# Install
# ---------------------------------------------------------------------------
install(TARGETS ${PROJECT_NAME} RUNTIME DESTINATION bin)
