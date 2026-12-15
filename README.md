<<<<<<< HEAD
﻿# C++ Project Setup Wizard

Lightweight desktop utility built with **C++** and **Dear ImGui** to scaffold, configure, and verify C++ projects.

## Features
- **Environment Scanner:** Automatically detects installed Clang, GCC, CMake, Ninja, and clangd.
- **One-Click Installer:** Installs missing tools via winget on Windows.
- **Architecture Guard:** Validates compiler/flag compatibility and enforces clean project layout (src/, include/).
- **Build & Format Setup:** Generates CMakeLists.txt or Makefile with compile_commands.json and optional .clang-format.
- **Async Test Build:** Runs verification builds in a background thread with live log output.

## Project Structure
- CMakeLists.txt вЂ” Root build configuration
- src/main.cpp вЂ” Application entry point & GLFW/OpenGL3 setup
- src/core/ вЂ” ProjectConfig & ArchitectureGuard
- src/services/ вЂ” EnvScanner, TemplateEngine, BuildRunner
- src/ui/ вЂ” Dear ImGui views (MainWindow)
- third_party/imgui/ вЂ” Dear ImGui source & GLFW/OpenGL3 backends

## Build Instructions
1. Copy Dear ImGui source files (imgui*.cpp, imgui*.h) and backends (imgui_impl_glfw.*, imgui_impl_opengl3.*) into third_party/imgui/.
2. Configure and build:
   cmake -B build -G Ninja && cmake --build build
=======
# Projects-Setupper
Gui application for setupping projects, if you didn't use IDE. or use, it have some useful stuff like download missed libs, tools etc.
>>>>>>> 26c3386c0037c36bab2d1619a1889f187ab4c879
