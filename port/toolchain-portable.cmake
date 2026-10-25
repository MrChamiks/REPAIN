# Portable clang-cl toolchain: LLVM in tools/llvm, MSVC CRT + Windows SDK
# splatted by xwin (winsysroot layout) in tools/msvc-sdk. Nothing installed system-wide.
set(PAIN_TOOLS "${CMAKE_CURRENT_LIST_DIR}/../tools")
get_filename_component(PAIN_TOOLS "${PAIN_TOOLS}" ABSOLUTE)
set(PAIN_SYSROOT "${PAIN_TOOLS}/msvc-sdk")

set(CMAKE_SYSTEM_NAME Windows)
set(CMAKE_C_COMPILER   "${PAIN_TOOLS}/llvm/bin/clang-cl.exe")
set(CMAKE_CXX_COMPILER "${PAIN_TOOLS}/llvm/bin/clang-cl.exe")
set(CMAKE_LINKER       "${PAIN_TOOLS}/llvm/bin/lld-link.exe")
set(CMAKE_AR           "${PAIN_TOOLS}/llvm/bin/llvm-lib.exe")
set(CMAKE_RC_COMPILER  "${PAIN_TOOLS}/llvm/bin/llvm-rc.exe")
set(CMAKE_MT           "${PAIN_TOOLS}/llvm/bin/llvm-mt.exe")

set(CMAKE_C_FLAGS_INIT   "/winsysroot${PAIN_SYSROOT}")
set(CMAKE_CXX_FLAGS_INIT "/winsysroot${PAIN_SYSROOT}")
set(CMAKE_RC_FLAGS_INIT  "-I${PAIN_SYSROOT}/Windows\\ Kits/10/Include")
foreach(kind EXE SHARED MODULE)
    set(CMAKE_${kind}_LINKER_FLAGS_INIT "/winsysroot:${PAIN_SYSROOT} /MANIFEST:NO")
endforeach()

# xwin ships no debug CRT (msvcrtd.lib), so never select it -- try_compile included.
set(CMAKE_TRY_COMPILE_CONFIGURATION Release)
set(CMAKE_MSVC_RUNTIME_LIBRARY MultiThreadedDLL)

set(Python3_EXECUTABLE "${PAIN_TOOLS}/../.venv/Scripts/python.exe")
