cmake_minimum_required(VERSION 3.14)
project(runner LANGUAGES CXX)

# Define the application target. To change its name, change BINARY_NAME in the
# top-level CMakeLists.txt, not the value here, or `flutter run` will no longer
# work.
#
# Any new source files that you add to the application should be added here.
add_executable(${BINARY_NAME} WIN32
  "flutter_window.cpp"
  "window_channel.cpp"
  "web_runtime_channel.cpp"
  "update_channel.cpp"
  "shortcut_channel.cpp"
  "web_shortcut_hook.cpp"
  "window_presentation.cpp"
  "tray_icon.cpp"
  "$<$<CONFIG:Debug>:tray_smoke_test.cpp>"
  "main.cpp"
  "utils.cpp"
  "win32_window.cpp"
  "window_caption.cpp"
  "${FLUTTER_MANAGED_DIR}/generated_plugin_registrant.cc"
  "Runner.rc"
  "runner.exe.manifest"
)

# Apply the standard set of build settings. This can be removed for applications
# that need different build settings.
apply_standard_settings(${BINARY_NAME})
target_compile_definitions(${BINARY_NAME} PRIVATE "$<$<CONFIG:Debug>:SI_DEBUG_BUILD>")

# Add preprocessor definitions for the build version.
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION=\"${FLUTTER_VERSION}\"")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_MAJOR=${FLUTTER_VERSION_MAJOR}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_MINOR=${FLUTTER_VERSION_MINOR}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_PATCH=${FLUTTER_VERSION_PATCH}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_BUILD=${FLUTTER_VERSION_BUILD}")

# Disable Windows macros that collide with C++ standard library functions.
target_compile_definitions(${BINARY_NAME} PRIVATE "NOMINMAX")

# Add dependency libraries and include directories. Add any application-specific
# dependencies here.
target_link_libraries(${BINARY_NAME} PRIVATE flutter flutter_wrapper_app)
target_link_libraries(${BINARY_NAME} PRIVATE "dwmapi.lib" "shell32.lib" "windowsapp.lib" "advapi32.lib" "crypt32.lib")
target_link_libraries(${BINARY_NAME} PRIVATE comctl32)
target_include_directories(${BINARY_NAME} PRIVATE "${CMAKE_SOURCE_DIR}")

# Reusable update engine/native helper lives in the app_update package.
set(APP_UPDATE_WINDOWS "${CMAKE_CURRENT_SOURCE_DIR}/../../../../packages/app_update/windows")
target_sources(${BINARY_NAME} PRIVATE "${APP_UPDATE_WINDOWS}/update_security.cpp")
target_include_directories(${BINARY_NAME} PRIVATE "${APP_UPDATE_WINDOWS}")
target_link_libraries(${BINARY_NAME} PRIVATE bcrypt wintrust crypt32 version)
add_executable(update_helper WIN32
  "${APP_UPDATE_WINDOWS}/update_helper.cpp"
  "${APP_UPDATE_WINDOWS}/update_security.cpp")
apply_standard_settings(update_helper)
target_compile_definitions(update_helper PRIVATE NOMINMAX NDEBUG _ITERATOR_DEBUG_LEVEL=0)
target_compile_options(update_helper PRIVATE "/U_DEBUG")
target_link_libraries(update_helper PRIVATE bcrypt wintrust crypt32 shell32)
# The helper is copied out of the installation directory and must not need
# Flutter, plugin DLLs, or a Debug VC runtime after the application exits.
set_property(TARGET update_helper PROPERTY MSVC_RUNTIME_LIBRARY "MultiThreaded")
add_dependencies(${BINARY_NAME} update_helper)

# Run the Flutter tool portions of the build. This must not be removed.
add_dependencies(${BINARY_NAME} flutter_assemble)
