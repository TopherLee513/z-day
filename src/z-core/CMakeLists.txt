cmake_minimum_required(VERSION 3.16)

if(CMAKE_CURRENT_SOURCE_DIR STREQUAL CMAKE_SOURCE_DIR)
    project(ZDayCore LANGUAGES CXX)
    include(CTest)
endif()

add_library(z-core STATIC simulation.cpp)
add_library(zday::core ALIAS z-core)
target_include_directories(z-core PUBLIC include)
target_compile_features(z-core PUBLIC cxx_std_17)
set_target_properties(z-core PROPERTIES CXX_EXTENSIONS OFF)

if(Z_DAY_BUILD_GODOT)
    set_target_properties(z-core PROPERTIES POSITION_INDEPENDENT_CODE ON)
endif()

if(BUILD_TESTING AND NOT CMAKE_CROSSCOMPILING)
    add_executable(z-core-test tests/simulation_test.cpp)
    target_link_libraries(z-core-test PRIVATE zday::core)
    add_test(NAME z-core.simulation COMMAND z-core-test)
endif()
