#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
LIBCIMBAR_DIR="${SCRIPT_DIR}/../libcimbar"
BUILD_DIR="${SCRIPT_DIR}/build"
LIB_DIR="${BUILD_DIR}/lib"
LIBCIMBAR_BUILD="${BUILD_DIR}/libcimbar"
BRIDGE_BUILD="${BUILD_DIR}/bridge"

# --- OpenCV iOS framework ---
# Download from: https://github.com/opencv/opencv/releases
# Expected path: ${SCRIPT_DIR}/libs/opencv2.framework
OPENCV_FW="${SCRIPT_DIR}/libs/opencv2.framework"

if [ ! -d "${OPENCV_FW}" ]; then
    echo "==> OpenCV iOS framework not found at ${OPENCV_FW}"
    echo "    Download from https://opencv.org/releases/ and place opencv2.framework in libs/"
    echo "    Continuing without OpenCV (some features will be disabled)..."
    OPENCV_FLAGS="-DNO_OPENCV=ON"
else
    echo "==> Using OpenCV framework: ${OPENCV_FW}"
    OPENCV_FLAGS="-DOpenCV_DIR=${SCRIPT_DIR}/libs"
fi

mkdir -p "${LIB_DIR}"

# --- Build libcimbar static libs for iOS ---
if [ ! -f "${LIB_DIR}/libwirehair.a" ]; then
    echo "==> Building libcimbar for iOS arm64..."
    mkdir -p "${LIBCIMBAR_BUILD}"
    cd "${LIBCIMBAR_BUILD}"

    cmake "${LIBCIMBAR_DIR}" \
        -G "Unix Makefiles" \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_SYSTEM_NAME=iOS \
        -DCMAKE_OSX_ARCHITECTURES=arm64 \
        -DCMAKE_OSX_DEPLOYMENT_TARGET=17.0 \
        -DCMAKE_CXX_STANDARD=17 \
        -DDISABLE_TESTS=ON \
        -DCMAKE_INSTALL_PREFIX="${LIBCIMBAR_BUILD}/install" \
        -DIOS=ON \
        -DANDROID=ON \
        -DHAVE_SSE=OFF \
        -DCMAKE_C_FLAGS="-DIOS -I${OPENCV_FW}/Headers" \
        -DCMAKE_CXX_FLAGS="-DIOS -I${OPENCV_FW}/Headers" \
        ${OPENCV_FLAGS:-}

    cmake --build . -j$(sysctl -n hw.ncpu) -- -k 2>&1 || true

    # Collect all .a files
    find . -name "*.a" -exec cp {} "${LIB_DIR}/" \;
    # Also collect from install dir if any
    if [ -d "${LIBCIMBAR_BUILD}/install" ]; then
        find "${LIBCIMBAR_BUILD}/install" -name "*.a" -exec cp {} "${LIB_DIR}/" \;
    fi
    echo "==> libcimbar built: $(ls ${LIB_DIR}/*.a 2>/dev/null | wc -l) static libraries"
else
    echo "==> libcimbar already built, skipping..."
fi

# --- Build cfc bridge library for iOS ---
echo "==> Building cfc bridge for iOS arm64..."
mkdir -p "${BRIDGE_BUILD}"
cd "${BRIDGE_BUILD}"

cmake "${SCRIPT_DIR}" \
    -G "Unix Makefiles" \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_SYSTEM_NAME=iOS \
    -DCMAKE_OSX_ARCHITECTURES=arm64 \
    -DCMAKE_OSX_DEPLOYMENT_TARGET=17.0 \
    -DCMAKE_CXX_STANDARD=17 \
    ${OPENCV_FLAGS:-}

cmake --build . -j$(sysctl -n hw.ncpu)

# Copy bridge lib
find . -name "libcfc_bridge.a" -exec cp {} "${LIB_DIR}/" \;

echo "==> Build complete:"
ls -la "${LIB_DIR}/"
