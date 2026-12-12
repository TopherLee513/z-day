set(Z_DAY_GODOT_CPP_DIR "" CACHE PATH "Path to the Godot 4.5 godot-cpp checkout")
if(NOT EXISTS "${Z_DAY_GODOT_CPP_DIR}/CMakeLists.txt")
    message(FATAL_ERROR "Set Z_DAY_GODOT_CPP_DIR to a godot-cpp checkout at godot-4.5-stable.")
endif()

if(EMSCRIPTEN)
    set(GODOTCPP_THREADS OFF CACHE BOOL "Match the single-threaded Godot Web export preset")
endif()

set(GODOTCPP_BUILD_PROFILE "${CMAKE_CURRENT_SOURCE_DIR}/build_profile.json")
add_subdirectory("${Z_DAY_GODOT_CPP_DIR}" "${CMAKE_CURRENT_BINARY_DIR}/godot-cpp" EXCLUDE_FROM_ALL)

if(EMSCRIPTEN)
    include("${Z_DAY_GODOT_CPP_DIR}/cmake/emsdkHack.cmake")
    set(z_godot_platform web)
elseif(ANDROID)
    set(z_godot_platform android)
elseif(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    set(z_godot_platform linux)
elseif(WIN32)
    set(z_godot_platform windows)
else()
    message(FATAL_ERROR "Unsupported Z-Day Godot target: ${CMAKE_SYSTEM_NAME}")
endif()

string(TOLOWER "${CMAKE_SYSTEM_PROCESSOR}" z_godot_arch)
if(z_godot_arch MATCHES "^(amd64|x86_64)$")
    set(z_godot_arch x86_64)
elseif(z_godot_arch MATCHES "^(aarch64|arm64|arm64-v8a)$")
    set(z_godot_arch arm64)
endif()

set(z_godot_target "${z_godot_platform}.${z_godot_arch}")
set(z_godot_supported linux.x86_64 linux.arm64 windows.x86_64 android.arm64 web.wasm32)
if(NOT z_godot_target IN_LIST z_godot_supported)
    message(FATAL_ERROR "No GDExtension library entry for ${z_godot_target}")
endif()

add_library(z-godot SHARED register_types.cpp z_simulation.cpp)
target_link_libraries(z-godot PRIVATE godot::cpp zday::core)
set_target_properties(z-godot PROPERTIES
    PREFIX ""
    OUTPUT_NAME "z-godot.${z_godot_target}"
    CXX_VISIBILITY_PRESET hidden
)
if(EMSCRIPTEN)
    set_target_properties(z-godot PROPERTIES SUFFIX ".wasm")
elseif(ANDROID)
    set_target_properties(z-godot PROPERTIES PREFIX "lib")
endif()

install(TARGETS z-godot
    RUNTIME DESTINATION addons/z-day/bin COMPONENT GodotProject
    LIBRARY DESTINATION addons/z-day/bin COMPONENT GodotProject
)
