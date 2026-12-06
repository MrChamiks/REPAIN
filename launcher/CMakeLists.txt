# REPAIN.exe, the launcher, with the MULTIPLAYER parts. Builds with the project's portable clang-cl toolchain:
#   cmake -S launcher -B launcher/build -G Ninja -DCMAKE_BUILD_TYPE=Release
#         -DCMAKE_TOOLCHAIN_FILE=<repo>/port/toolchain-portable.cmake
#   cmake --build launcher/build
# (MinGW-w64 works too, e.g. for CI: -DCMAKE_TOOLCHAIN_FILE=launcher/test/mingw-w64.cmake.)
# Results in launcher/build: REPAIN.exe, REPAIN-Join.exe, xinput1_4.dll (-> port\netplay; the launcher copies it next
# to PainRecomp.exe only while it hosts), repain_nettest.exe, p2p_test.exe, video_test.exe (tests, not shipped),
# test/fake_xinput1_4.dll (tests only, never shipped).
cmake_minimum_required(VERSION 3.20)
project(REPAINLauncher C CXX RC)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
# Static CRT: REPAIN.exe sits at the root of the game folder, away from the VC++ DLLs in port\build760,
# and must start on a PC without the Visual C++ runtime installed.
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded")
# The toolchain's RC include flag holds an unquoted "Windows Kits" path the RC preprocessing step splits;
# launcher.rc needs no SDK header, so drop it.
set(CMAKE_RC_FLAGS "")

if(MSVC)
    set(REPAIN_WARN /W3 /EHsc)
else()
    # MinGW: no libstdc++/libgcc DLLs next to the exe (set before the targets)
    set(REPAIN_WARN -Wall -Wno-unknown-pragmas -Wno-cast-function-type)
    add_compile_definitions(_WIN32_WINNT=0x0A00)
    add_link_options(-static)
endif()

set(REPAIN_SOURCES
    src/main.cpp
    src/http.cpp
    src/netplay.cpp
    src/present.cpp
    src/p2p.cpp
    src/rendezvous.cpp
    src/video.cpp
    third_party/kcp/ikcp.c
    res/launcher.rc)
set(REPAIN_LIBS gdiplus winhttp shlwapi shell32 ole32 oleaut32 user32 gdi32 comdlg32 comctl32
    ws2_32 windowscodecs winmm uuid d3d11 dxgi bcrypt iphlpapi mfplat mfuuid strmiids)

add_executable(REPAIN WIN32 ${REPAIN_SOURCES})
target_compile_definitions(REPAIN PRIVATE UNICODE _UNICODE NOMINMAX _CRT_SECURE_NO_WARNINGS)
target_compile_options(REPAIN PRIVATE ${REPAIN_WARN})
if(NOT MSVC)
    target_link_options(REPAIN PRIVATE -municode)
endif()
target_link_libraries(REPAIN PRIVATE ${REPAIN_LIBS})
# the .rc embeds these: rebuild the resources when they change
set_source_files_properties(res/launcher.rc PROPERTIES OBJECT_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/background.png;${CMAKE_CURRENT_SOURCE_DIR}/res/repain.ico;${CMAKE_CURRENT_SOURCE_DIR}/res/repain.manifest")

# REPAIN-Join.exe: the same program built to only join a friend's game (REPAIN_JOIN_APP in src/main.cpp). A
# friend needs nothing else: no game, no xinput proxy. It keeps its settings and log in work\ next to it.
add_executable(REPAIN_Join WIN32 ${REPAIN_SOURCES})
set_target_properties(REPAIN_Join PROPERTIES OUTPUT_NAME REPAIN-Join)
target_compile_definitions(REPAIN_Join PRIVATE UNICODE _UNICODE NOMINMAX _CRT_SECURE_NO_WARNINGS REPAIN_JOIN_APP)
target_compile_options(REPAIN_Join PRIVATE ${REPAIN_WARN})
if(NOT MSVC)
    target_link_options(REPAIN_Join PRIVATE -municode)
endif()
target_link_libraries(REPAIN_Join PRIVATE ${REPAIN_LIBS})

# xinput1_4.dll, the netplay controller proxy. work\make_release.py packs it in port\netplay, where the game never
# loads it; the launcher copies it next to PainRecomp.exe when it starts the game to host, and removes it when the
# game ends (src/main.cpp, NetProxy*). It forwards to System32\xinput1_4.dll and adds the remote players'
# controllers while the host runs (src/netshared.h). Single player never loads it.
add_library(xinput_proxy SHARED xinput_proxy/xinput_proxy.cpp xinput_proxy/xinput1_4.def)
set_target_properties(xinput_proxy PROPERTIES OUTPUT_NAME xinput1_4 PREFIX "")
target_compile_options(xinput_proxy PRIVATE ${REPAIN_WARN})

# repain_nettest.exe: MULTIPLAYER tests and several players on one PC (test/nettest.cpp, launcher/README.md).
add_executable(repain_nettest test/nettest.cpp)
target_compile_definitions(repain_nettest PRIVATE UNICODE _UNICODE NOMINMAX _CRT_SECURE_NO_WARNINGS)
target_compile_options(repain_nettest PRIVATE ${REPAIN_WARN})
target_link_libraries(repain_nettest PRIVATE ws2_32 user32 shell32)
if(NOT MSVC)
    target_link_options(repain_nettest PRIVATE -municode)
endif()

# TEST ONLY: a scripted stand-in for System32\xinput1_4.dll (test/fake_xinput.cpp), for `repain_nettest pads`
# where there is no controller (CI, Wine). Built into build/test so it can never be packed by mistake.
add_library(fake_xinput SHARED test/fake_xinput.cpp test/fake_xinput.def)
set_target_properties(fake_xinput PROPERTIES OUTPUT_NAME fake_xinput1_4 PREFIX ""
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/test" LIBRARY_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/test")

# p2p_test.exe: tests for the join-code connection (test/p2p_test.cpp): codes, crypto, a host and a player over
# the meeting points; --host / --join to test between two PCs. Not shipped.
add_executable(p2p_test test/p2p_test.cpp src/p2p.cpp src/rendezvous.cpp third_party/kcp/ikcp.c)
target_compile_options(p2p_test PRIVATE ${REPAIN_WARN})
target_link_libraries(p2p_test PRIVATE ws2_32 winhttp bcrypt iphlpapi)

# video_test.exe: tests for the H.264 picture (test/video_test.cpp): colours, decoding (test/make_test_h264.py),
# and this PC's encoder round trip. Not shipped.
add_executable(video_test test/video_test.cpp src/video.cpp)
target_compile_options(video_test PRIVATE ${REPAIN_WARN})
target_link_libraries(video_test PRIVATE mfplat mfuuid ole32 oleaut32 strmiids)
