cmake_minimum_required(VERSION 3.20)
project(Setupper VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

set(IMGUI_DIR "${CMAKE_CURRENT_SOURCE_DIR}/third_party/imgui")

find_package(OpenGL REQUIRED)

set(APP_SOURCES
    src/main.cpp
    src/core/ArchitectureGuard.cpp
    src/services/EnvScanner.cpp
    src/services/TemplateEngine.cpp
    src/services/BuildRunner.cpp
    src/services/FileDialog.cpp
    src/ui/MainWindow.cpp
)

set(IMGUI_SOURCES
    ${IMGUI_DIR}/imgui.cpp
    ${IMGUI_DIR}/imgui_draw.cpp
    ${IMGUI_DIR}/imgui_tables.cpp
    ${IMGUI_DIR}/imgui_widgets.cpp
    ${IMGUI_DIR}/imgui_impl_glfw.cpp
    ${IMGUI_DIR}/imgui_impl_opengl3.cpp
)

add_executable(${PROJECT_NAME} ${APP_SOURCES} ${IMGUI_SOURCES})

target_include_directories(${PROJECT_NAME} PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/src
    ${IMGUI_DIR}
)

if(WIN32)
    target_link_libraries(${PROJECT_NAME} PRIVATE glfw3 OpenGL::GL gdi32 ole32 uuid)
else()
    target_link_libraries(${PROJECT_NAME} PRIVATE glfw OpenGL::GL dl pthread)
endif()
