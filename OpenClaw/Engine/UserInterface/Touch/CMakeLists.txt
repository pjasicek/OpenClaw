cmake_minimum_required(VERSION 3.10)

target_sources(openclaw
    PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/TouchEvents.h

    ${CMAKE_CURRENT_SOURCE_DIR}/TouchManager.h
    ${CMAKE_CURRENT_SOURCE_DIR}/TouchManager.cpp
)

add_subdirectory(TouchRecognizers)