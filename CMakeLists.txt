cmake_minimum_required(VERSION 3.16)
project(ZDay LANGUAGES CXX)

option(Z_DAY_BUILD_GODOT "Build the Godot GDExtension" OFF)
include(CTest)

add_subdirectory(src/z-core)
if(Z_DAY_BUILD_GODOT)
    if(CMAKE_INSTALL_PREFIX_INITIALIZED_TO_DEFAULT)
        set(CMAKE_INSTALL_PREFIX "${CMAKE_SOURCE_DIR}/_build/z-godot"
            CACHE PATH "Staged Godot project directory" FORCE)
    endif()

    add_subdirectory(src/z-godot)

    install(DIRECTORY z-project/ DESTINATION .
        COMPONENT GodotProject
        PATTERN ".godot" EXCLUDE
        PATTERN "addons/z-day/bin" EXCLUDE
        PATTERN "export_credentials.cfg" EXCLUDE
    )

    add_custom_target(z-project
        COMMAND "${CMAKE_COMMAND}" --install "${CMAKE_BINARY_DIR}"
            --config "$<CONFIG>" --component GodotProject
        COMMAND "${CMAKE_COMMAND}" -E make_directory
            "${CMAKE_SOURCE_DIR}/_app/linux"
            "${CMAKE_SOURCE_DIR}/_app/windows"
            "${CMAKE_SOURCE_DIR}/_app/android"
            "${CMAKE_SOURCE_DIR}/_app/web"
        DEPENDS z-godot
        USES_TERMINAL
        VERBATIM
    )
endif()
