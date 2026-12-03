# REPAIN.exe, the launcher. Builds with the project's portable clang-cl toolchain:
#   cmake -S launcher -B launcher/build -G Ninja -DCMAKE_BUILD_TYPE=Release
#         -DCMAKE_TOOLCHAIN_FILE=<repo>/port/toolchain-portable.cmake
#   cmake --build launcher/build
cmake_minimum_required(VERSION 3.20)
project(REPAINLauncher CXX RC)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
# Static CRT: REPAIN.exe sits at the root of the game folder, away from the VC++ DLLs in port\build760,
# and must start on a PC without the Visual C++ runtime installed.
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded")
# The toolchain's RC include flag holds an unquoted "Windows Kits" path the RC preprocessing step splits;
# launcher.rc needs no SDK header, so drop it.
set(CMAKE_RC_FLAGS "")

add_executable(REPAIN WIN32
    src/main.cpp
    src/http.cpp
    src/netplay.cpp
    res/launcher.rc)
target_compile_definitions(REPAIN PRIVATE UNICODE _UNICODE NOMINMAX _CRT_SECURE_NO_WARNINGS)
target_compile_options(REPAIN PRIVATE /W3 /EHsc)
target_link_libraries(REPAIN PRIVATE gdiplus winhttp shlwapi shell32 ole32 oleaut32 user32 gdi32 comdlg32 comctl32
    ws2_32 windowscodecs winmm uuid)
# the .rc embeds these: rebuild the resources when they change
set_source_files_properties(res/launcher.rc PROPERTIES OBJECT_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/background.png;${CMAKE_CURRENT_SOURCE_DIR}/res/repain.ico;${CMAKE_CURRENT_SOURCE_DIR}/res/repain.manifest")

# xinput1_4.dll, the netplay controller proxy: goes to port\build760 next to PainRecomp.exe (work\make_release.py
# packs it there). It forwards to System32\xinput1_4.dll and adds the remote players' controllers while the
# launcher hosts a MULTIPLAYER game (src/netshared.h).
add_library(xinput_proxy SHARED xinput_proxy/xinput_proxy.cpp xinput_proxy/xinput1_4.def)
set_target_properties(xinput_proxy PROPERTIES OUTPUT_NAME xinput1_4 PREFIX "")
target_compile_options(xinput_proxy PRIVATE /W3)
