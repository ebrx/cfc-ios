# OpenCV iOS framework config
set(OpenCV_FOUND TRUE)
get_filename_component(_opencv_dir "${CMAKE_CURRENT_LIST_DIR}" ABSOLUTE)
set(OpenCV_INCLUDE_DIRS "${_opencv_dir}/opencv2.framework/Headers")
set(OpenCV_LIBS "${_opencv_dir}/opencv2.framework/opencv2")
set(OpenCV_VERSION "4.13.0")
