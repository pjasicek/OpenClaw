cmake_minimum_required(VERSION 3.10)

# Build options
option(Android "Android" OFF)

option(Emscripten "Build as WASM" OFF)
option(Extern_Config "Do not embed config file" ON)
set(EMSCRIPTEN_PATH "CHANGE ME PLEASE!!!/emsdk")

# On Apple Silicon always build native arm64, even when CMake itself runs under Rosetta.
# Override with -DCMAKE_OSX_ARCHITECTURES=...
if(CMAKE_HOST_APPLE AND NOT CMAKE_OSX_ARCHITECTURES
        AND NOT Android AND NOT Emscripten)
    execute_process(COMMAND /usr/sbin/sysctl -n hw.optional.arm64
            OUTPUT_VARIABLE HOST_IS_ARM64 OUTPUT_STRIP_TRAILING_WHITESPACE ERROR_QUIET)
    if(HOST_IS_ARM64 STREQUAL "1")
        set(CMAKE_OSX_ARCHITECTURES "arm64" CACHE STRING "Build architectures for macOS" FORCE)
    endif()
endif()

project(OpenClaw)

#if(NOT CMAKE_BUILD_TYPE)
#  set(CMAKE_BUILD_TYPE Release)
#endif()

set(CMAKE_CXX_STANDARD 11)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -O2 -g")

# CMake compiled directories with dependencies
add_subdirectory(Box2D)
add_subdirectory(libwap)
add_subdirectory(./ThirdParty/Tinyxml)
if (WIN32)
    add_subdirectory(MidiProc)
endif (WIN32)

#if(Android)
#    add_subdirectory(./ThirdParty/SDL2-2.0.5)
#    include_directories(./ThirdParty/SDL2-2.0.5/include/)
#    link_directories(./ThirdParty/SDL2-2.0.5/libs/armeabi/)
#    add_subdirectory(./ThirdParty/SDL2_gfx-1.0.1)
#endif(Android)

# Directories with headers
include_directories(./Box2D/)
include_directories(./libwap/)
include_directories(./ThirdParty/)
include_directories(./ThirdParty/Tinyxml/)
if (Emscripten)
    include_directories("${EMSCRIPTEN_PATH}/upstream/emscripten/system/include/emscripten/")
endif (Emscripten)

# Directories with libs
link_directories(./libwap)
link_directories(./Box2D)
if (WIN32)
    link_directories(./ThirdParty/SDL2/lib/x86)
    link_directories(./Build_Release)
endif (WIN32)

set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ../Build_Release)
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY ../android/libs/armeabi-v7a)

# Cmake target definitions
if(Android)
    set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -DANDROID")
    add_library(openclaw SHARED "")
else (Android)
    add_executable(openclaw "")
endif(Android)

add_subdirectory(OpenClaw)

# Linker settings
list(APPEND TARGET_LIBS
    libwap
    tinyxml
    Box2D
)
if (Emscripten)
    if (Extern_Config)
        set(CONFIG_PRELOAD_FILE "")
    else (Extern_Config)
        set(CONFIG_PRELOAD_FILE "--preload-file ../Build_Release/config.xml@config.xml")
    endif (Extern_Config)
    set_target_properties(openclaw PROPERTIES LINK_FLAGS "-s FETCH -s WASM=1 -s BINARYEN_METHOD='native-wasm' -s EXPORTED_FUNCTIONS='[_main]' -s USE_SDL=2 -s USE_SDL_IMAGE=2 -s SDL2_IMAGE_FORMATS='[\"pcx\",\"png\",\"tga\"]' -s USE_SDL_TTF=2 -s USE_SDL_GFX=2 -s ASYNCIFY=1 -s TOTAL_MEMORY=268435456 ${CONFIG_PRELOAD_FILE} --preload-file ../Build_Release/CLAW.REZ@CLAW.REZ --preload-file ../Build_Release/ASSETS.ZIP@ASSETS.ZIP --preload-file ../Build_Release/console02.tga@console02.tga --preload-file ../Build_Release/clacon.ttf@clacon.ttf")
else (Emscripten)
    if (APPLE)
        # Homebrew is not on the default compiler search path on Apple Silicon (/opt/homebrew)
        find_path(SDL2_INCLUDE_ROOT SDL2/SDL.h HINTS /opt/homebrew/include /usr/local/include)
        if (NOT SDL2_INCLUDE_ROOT)
            message(FATAL_ERROR "SDL2 not found. Run: brew install sdl2 sdl2_mixer sdl2_ttf sdl2_image sdl2_gfx")
        endif ()
        # BEFORE: ThirdParty/SDL2 holds old headers for the bundled Windows DLLs, which must not
        # shadow the headers of the SDL we link with
        target_include_directories(openclaw BEFORE PRIVATE ${SDL2_INCLUDE_ROOT} ${SDL2_INCLUDE_ROOT}/SDL2)
        foreach (SDL_LIB SDL2 SDL2_mixer SDL2_ttf SDL2_image SDL2_gfx)
            find_library(${SDL_LIB}_LIBRARY ${SDL_LIB} HINTS /opt/homebrew/lib /usr/local/lib)
            if (NOT ${SDL_LIB}_LIBRARY)
                message(FATAL_ERROR "${SDL_LIB} not found. Run: brew install sdl2 sdl2_mixer sdl2_ttf sdl2_image sdl2_gfx")
            endif ()
            list(APPEND TARGET_LIBS ${${SDL_LIB}_LIBRARY})
        endforeach ()
    else (APPLE)
        list(APPEND TARGET_LIBS
                SDL2
                SDL2_mixer
                SDL2_ttf
                SDL2_image
                SDL2_gfx
                )
    endif (APPLE)
    if (WIN32)
        list(APPEND TARGET_LIBS
                Rpcrt4
                )
    else (WIN32)
        # TODO: Is it really important???
        list(APPEND TARGET_LIBS
                stdc++
                m
                )
    endif (WIN32)
    if (Android)
        list(APPEND TARGET_LIBS
                GLESv2
                GLESv1_CM
                dl
                log
                android
                )
    endif (Android)
endif (Emscripten)

target_link_libraries(openclaw ${TARGET_LIBS})
