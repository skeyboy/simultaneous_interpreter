# Project-level configuration.
cmake_minimum_required(VERSION 3.15)
cmake_policy(SET CMP0091 NEW)
# Flutter writes base64 Dart defines before configuring CMake. Installed Debug
# builds retain Dart JIT/debugging, but must not depend on the VS Debug CRT.
set(SI_PACKAGED_APP OFF)
set(SI_BUNDLED_DEMO OFF)
if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/flutter/ephemeral/generated_config.cmake")
  file(READ "${CMAKE_CURRENT_SOURCE_DIR}/flutter/ephemeral/generated_config.cmake" SI_FLUTTER_CONFIG)
  string(FIND "${SI_FLUTTER_CONFIG}" "UEFDS0FHRURfQVBQPXRydWU=" SI_PACKAGED_DEFINE)
  if(NOT SI_PACKAGED_DEFINE EQUAL -1)
    set(SI_PACKAGED_APP ON)
  endif()
  string(FIND "${SI_FLUTTER_CONFIG}" "VVNFX0JVTkRMRURfREVNTz10cnVl" SI_DEMO_DEFINE)
  if(NOT SI_DEMO_DEFINE EQUAL -1)
    set(SI_BUNDLED_DEMO ON)
  endif()
endif()
if(SI_PACKAGED_APP)
  set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreadedDLL")
endif()
project(simultaneous_interpreter LANGUAGES CXX)

# The name of the executable created for the application. Change this to change
# the on-disk name of your application.
set(BINARY_NAME "simultaneous_interpreter")

# Explicitly opt in to modern CMake behaviors to avoid warnings with recent
# versions of CMake.
cmake_policy(VERSION 3.14...3.25)

# Define build configuration option.
get_property(IS_MULTICONFIG GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
if(IS_MULTICONFIG)
  set(CMAKE_CONFIGURATION_TYPES "Debug;Profile;Release"
    CACHE STRING "" FORCE)
else()
  if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE "Debug" CACHE
      STRING "Flutter build mode" FORCE)
    set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS
      "Debug" "Profile" "Release")
  endif()
endif()
# Define settings for the Profile build mode.
set(CMAKE_EXE_LINKER_FLAGS_PROFILE "${CMAKE_EXE_LINKER_FLAGS_RELEASE}")
set(CMAKE_SHARED_LINKER_FLAGS_PROFILE "${CMAKE_SHARED_LINKER_FLAGS_RELEASE}")
set(CMAKE_C_FLAGS_PROFILE "${CMAKE_C_FLAGS_RELEASE}")
set(CMAKE_CXX_FLAGS_PROFILE "${CMAKE_CXX_FLAGS_RELEASE}")

# Use Unicode for all projects.
add_definitions(-DUNICODE -D_UNICODE)
if(SI_PACKAGED_APP)
  # Plugins can define _DEBUG themselves. /U is processed after /D by MSVC.
  # All C++ modules must agree on the release STL/CRT ABI.
  add_compile_options("$<$<CONFIG:Debug>:/U_DEBUG>")
  add_compile_definitions("$<$<CONFIG:Debug>:_ITERATOR_DEBUG_LEVEL=0>")
endif()

# Compilation settings that should be applied to most targets.
#
# Be cautious about adding new options here, as plugins use this function by
# default. In most cases, you should add new options to specific targets instead
# of modifying this function.
function(APPLY_STANDARD_SETTINGS TARGET)
  # Modern Windows SDK C++/WinRT uses standard coroutine support. C++17 falls
  # back to experimental/coroutine, rejected by MSVC 14.51 (STL1011).
  target_compile_features(${TARGET} PUBLIC cxx_std_20)
  target_compile_options(${TARGET} PRIVATE /W4 /WX /wd"4100")
  target_compile_options(${TARGET} PRIVATE /EHsc)
  target_compile_definitions(${TARGET} PRIVATE "_HAS_EXCEPTIONS=0")
  if(NOT SI_PACKAGED_APP)
    target_compile_definitions(${TARGET} PRIVATE "$<$<CONFIG:Debug>:_DEBUG>")
  endif()
endfunction()

# Flutter library and tool build rules.
set(FLUTTER_MANAGED_DIR "${CMAKE_CURRENT_SOURCE_DIR}/flutter")
add_subdirectory(${FLUTTER_MANAGED_DIR})

# Application build; see runner/CMakeLists.txt.
add_subdirectory("runner")


# Generated plugin build rules, which manage building the plugins and adding
# them to the application.
# JNI is a transitive dependency of the Android WebView implementation. The
# Windows host uses WebView2, not a JVM. Avoid discovering an unrelated JDK
# (which may also have a different architecture from this Windows target).
set(CMAKE_DISABLE_FIND_PACKAGE_JNI TRUE)
include(flutter/generated_plugins.cmake)


# === Installation ===
# Support files are copied into place next to the executable, so that it can
# run in place. This is done instead of making a separate bundle (as on Linux)
# so that building and running from within Visual Studio will work.
set(BUILD_BUNDLE_DIR "$<TARGET_FILE_DIR:${BINARY_NAME}>")
# Make the "install" step default, as it's required to run.
set(CMAKE_VS_INCLUDE_INSTALL_TO_DEFAULT_BUILD 1)
if(CMAKE_INSTALL_PREFIX_INITIALIZED_TO_DEFAULT)
  set(CMAKE_INSTALL_PREFIX "${BUILD_BUNDLE_DIR}" CACHE PATH "..." FORCE)
endif()

set(INSTALL_BUNDLE_DATA_DIR "${CMAKE_INSTALL_PREFIX}/data")
set(INSTALL_BUNDLE_LIB_DIR "${CMAKE_INSTALL_PREFIX}")

install(TARGETS ${BINARY_NAME} RUNTIME DESTINATION "${CMAKE_INSTALL_PREFIX}"
  COMPONENT Runtime)
install(TARGETS update_helper RUNTIME DESTINATION "${CMAKE_INSTALL_PREFIX}"
  COMPONENT Runtime)

install(FILES "${FLUTTER_ICU_DATA_FILE}" DESTINATION "${INSTALL_BUNDLE_DATA_DIR}"
  COMPONENT Runtime)

install(FILES "${FLUTTER_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
  COMPONENT Runtime)

if(PLUGIN_BUNDLED_LIBRARIES)
  install(FILES "${PLUGIN_BUNDLED_LIBRARIES}"
    DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
    COMPONENT Runtime)
endif()

# Copy the native assets provided by the build.dart from all packages.
set(NATIVE_ASSETS_DIR "${PROJECT_BUILD_DIR}native_assets/windows/")
install(DIRECTORY "${NATIVE_ASSETS_DIR}"
   DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
   COMPONENT Runtime)

# Fully re-copy the assets directory on each build to avoid having stale files
# from a previous install.
set(FLUTTER_ASSET_DIR_NAME "flutter_assets")
install(CODE "
  file(REMOVE_RECURSE \"${INSTALL_BUNDLE_DATA_DIR}/${FLUTTER_ASSET_DIR_NAME}\")
  " COMPONENT Runtime)
install(DIRECTORY "${PROJECT_BUILD_DIR}/${FLUTTER_ASSET_DIR_NAME}"
  DESTINATION "${INSTALL_BUNDLE_DATA_DIR}" COMPONENT Runtime)

# Ship only the ZIP pair. The host extracts to a versioned user directory.
set(SI_WEB_MODE "$<IF:$<CONFIG:Debug>,debug,release>")
set(SI_WEB_SOURCE "${CMAKE_CURRENT_SOURCE_DIR}/../assets/web/${SI_WEB_MODE}")
install(CODE "
  set(web_source \"${SI_WEB_SOURCE}\")
  set(web_destination \"${INSTALL_BUNDLE_DATA_DIR}/flutter_assets/assets/web\")
  if(NOT \"${SI_BUNDLED_DEMO}\" STREQUAL \"ON\" AND EXISTS \"\${web_source}/web-build.json\")
    file(REMOVE_RECURSE \"\${web_destination}\")
    file(MAKE_DIRECTORY \"\${web_destination}/${SI_WEB_MODE}\")
    if(NOT EXISTS \"\${web_source}/web.zip\")
      message(FATAL_ERROR \"Web ZIP missing. Rebuild with tool/build_web.ps1\")
    endif()
    file(COPY \"\${web_source}/web.zip\" \"\${web_source}/web-build.json\" DESTINATION \"\${web_destination}/${SI_WEB_MODE}\")
    file(READ \"\${web_source}/web-build.json\" web_manifest)
    string(JSON web_profile GET \"\${web_manifest}\" runtimeProfile)
    file(WRITE \"${CMAKE_INSTALL_PREFIX}/runtime-profile.txt\" \"\${web_profile}\")
    file(WRITE \"${CMAKE_INSTALL_PREFIX}/app-build.json\" \"{\\\"buildMode\\\":\\\"${SI_WEB_MODE}\\\"}\")
    if(\"${SI_WEB_MODE}\" STREQUAL \"debug\")
      file(REMOVE \"${INSTALL_BUNDLE_DATA_DIR}/app.so\")
    endif()
  elseif(NOT \"${SI_WEB_MODE}\" STREQUAL \"debug\")
    message(FATAL_ERROR \"Release Web resources missing. Use tool/package_windows.ps1\")
  else()
    file(REMOVE \"${CMAKE_INSTALL_PREFIX}/runtime-profile.txt\")
  endif()
" COMPONENT Runtime)

# Install the AOT library on non-Debug builds only.
install(FILES "${AOT_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_DATA_DIR}"
  CONFIGURATIONS Profile;Release
  COMPONENT Runtime)
