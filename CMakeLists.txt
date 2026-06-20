cmake_minimum_required(VERSION 3.16)
project(cfc-ios-bridge CXX OBJCXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(LIBCIMBAR_ROOT "${CMAKE_CURRENT_SOURCE_DIR}/../libcimbar")

# cfc bridge static library
add_library(cfc_bridge STATIC
    bridge/CimbarDecoderBridge.mm
)

target_include_directories(cfc_bridge PRIVATE
    ${LIBCIMBAR_ROOT}/src/lib
    ${LIBCIMBAR_ROOT}/src/third_party_lib
    ${LIBCIMBAR_ROOT}/src/third_party_lib/concurrentqueue
    ${LIBCIMBAR_ROOT}/src/third_party_lib/wirehair/include
    ${CMAKE_CURRENT_SOURCE_DIR}/bridge
    ${CMAKE_CURRENT_SOURCE_DIR}/bridge/concurrent
)

target_link_libraries(cfc_bridge
    cimb_translator
    encoder
    extractor
    fountain
    compression
    image_hash
    chromatic_adaptation
    serialize
    bit_file
    util
    base91
    correct_static
    wirehair
    zstd
    intx
    libpopcnt
)

# OpenCV
if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/libs/opencv2.framework")
    target_include_directories(cfc_bridge PRIVATE
        "${CMAKE_CURRENT_SOURCE_DIR}/libs/opencv2.framework/Headers"
    )
    target_link_libraries(cfc_bridge
        "${CMAKE_CURRENT_SOURCE_DIR}/libs/opencv2.framework/opencv2"
    )
endif()

target_compile_options(cfc_bridge PRIVATE
    -DZSTD_STATIC_LINKING_ONLY
    -fobjc-arc
)
