# C++ Project Setup Wizard

Lightweight desktop utility built with **C++** and **Dear ImGui** to scaffold, configure, and verify C++ projects.
Gui application for setupping projects, if you didn't use IDE. or use, it have some useful stuff like download missed libs, tools etc.

## Features
- **Environment Scanner:** Automatically detects installed Clang, GCC, CMake, Ninja, and clangd.
- **One-Click Installer:** Installs missing tools via winget on Windows.
- **Architecture Guard:** Validates compiler/flag compatibility and enforces clean project layout (src/, include/).
- **Build & Format Setup:** Generates CMakeLists.txt or Makefile with compile_commands.json and optional .clang-format.
- **Async Test Build:** Runs verification builds in a background thread with live log output.

