# setup_repo.ps1 — Автоматическая настройка архитектуры проекта для Git

$ErrorActionPreference = "Stop"

Write-Host ">>> Creating directory structure..." -ForegroundColor Cyan

$dirs = @(
    "src/core",
    "src/services",
    "src/ui",
    "third_party/imgui",
    "docs"
)

foreach ($dir in $dirs) {
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
}

# 1. .gitignore
Write-Host ">>> Generating .gitignore..." -ForegroundColor Cyan
@'
# Build directories
build/
cmake-build-*/
out/
bin/

# IDE & Editors
.vs/
.vscode/
.idea/
.cache/
compile_commands.json

# Binaries & Object files
*.exe
*.dll
*.so
*.dylib
*.obj
*.o
*.a
*.lib
*.pdb
'@ | Set-Content -Encoding UTF8 ".gitignore"

# 2. .clang-format
Write-Host ">>> Generating .clang-format..." -ForegroundColor Cyan
@'
Language: Cpp
BasedOnStyle: LLVM
IndentWidth: 4
TabWidth: 4
UseTab: Never
ColumnLimit: 100
AccessModifierOffset: -4
AllowShortFunctionsOnASingleLine: Empty
'@ | Set-Content -Encoding UTF8 ".clang-format"

# 3. CMakeLists.txt
Write-Host ">>> Generating CMakeLists.txt..." -ForegroundColor Cyan
@'
cmake_minimum_required(VERSION 3.20)
project(ProjectSetupWizard VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

set(IMGUI_DIR "${CMAKE_CURRENT_SOURCE_DIR}/third_party/imgui")

find_package(OpenGL REQUIRED)
find_package(glfw3 QUIET)

set(APP_SOURCES
    src/main.cpp
    src/core/ArchitectureGuard.cpp
    src/services/EnvScanner.cpp
    src/services/TemplateEngine.cpp
    src/services/BuildRunner.cpp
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
    target_link_libraries(${PROJECT_NAME} PRIVATE glfw3 OpenGL::GL gdi32)
else()
    target_link_libraries(${PROJECT_NAME} PRIVATE glfw OpenGL::GL dl pthread)
endif()
'@ | Set-Content -Encoding UTF8 "CMakeLists.txt"

# 4. src/core/ProjectConfig.hpp
Write-Host ">>> Generating src/core/ProjectConfig.hpp..." -ForegroundColor Cyan
@'
#pragma once

#include <mutex>
#include <string>
#include <vector>

struct BuildLog {
    std::string title;
    std::string content;
    bool is_error = false;
};

struct ToolStatus {
    std::string name;
    std::string version;
    std::string path;
    bool installed = false;
};

struct ToolchainReport {
    ToolStatus clang{"Clang", "Scanning...", "", false};
    ToolStatus gcc{"GCC", "Scanning...", "", false};
    ToolStatus cmake{"CMake", "Scanning...", "", false};
    ToolStatus ninja{"Ninja", "Scanning...", "", false};
    ToolStatus clangd{"clangd", "Scanning...", "", false};
    std::string clang_resource_dir = "Not detected";
};

enum class ProjectTemplate {
    ConsoleCpp20 = 0,
    StaticLibrary = 1,
    RaylibApp = 2,
    ImGuiGlfwApp = 3
};

struct ProjectConfig {
    char project_name[128] = "MyCpp20App";
    char target_dir[512] = ".";
    char extra_flags[256] = "-Wall -Wextra";
    char clang_format_buf[2048] =
        "Language: Cpp\n"
        "BasedOnStyle: LLVM\n"
        "IndentWidth: 4\n"
        "ColumnLimit: 100\n";

    int compiler_idx = 0;      // 0: Clang, 1: GCC, 2: MSVC
    int std_idx = 1;           // 0: C++17, 1: C++20, 2: C++23
    int build_system_idx = 0;  // 0: CMake, 1: Makefile
    int template_idx = 0;      // Maps to ProjectTemplate

    bool enable_clang_format = true;
    bool show_build_settings = false;
};
'@ | Set-Content -Encoding UTF8 "src/core/ProjectConfig.hpp"

# 5. src/core/ArchitectureGuard.hpp & .cpp
Write-Host ">>> Generating src/core/ArchitectureGuard..." -ForegroundColor Cyan
@'
#pragma once

#include "ProjectConfig.hpp"
#include <string>
#include <vector>

struct ValidationResult {
    bool valid = true;
    std::vector<std::string> warnings;
    std::vector<std::string> errors;
};

class ArchitectureGuard {
public:
    static ValidationResult validate(const ProjectConfig& cfg, const ToolchainReport& tools);
};
'@ | Set-Content -Encoding UTF8 "src/core/ArchitectureGuard.hpp"

@'
#include "ArchitectureGuard.hpp"
#include <filesystem>
#include <string_view>

namespace fs = std::filesystem;

ValidationResult ArchitectureGuard::validate(const ProjectConfig& cfg, const ToolchainReport& tools) {
    ValidationResult res;

    std::string_view name(cfg.project_name);
    if (name.empty() || name.find(' ') != std::string_view::npos) {
        res.valid = false;
        res.errors.push_back("Project name must not be empty or contain spaces.");
    }

    if (cfg.compiler_idx == 0 && !tools.clang.installed) {
        res.warnings.push_back("Clang is selected, but not detected in system PATH.");
    }
    if (cfg.compiler_idx == 1 && !tools.gcc.installed) {
        res.warnings.push_back("GCC is selected, but not detected in system PATH.");
    }
    if (cfg.build_system_idx == 0 && !tools.cmake.installed) {
        res.valid = false;
        res.errors.push_back("CMake is required for the selected build system, but was not found.");
    }

    std::string_view flags(cfg.extra_flags);
    if (cfg.compiler_idx == 2 && flags.find("-Wall") != std::string_view::npos) {
        res.warnings.push_back("MSVC compiler selected with GCC/Clang flag '-Wall' (use /W4 instead).");
    }

    return res;
}
'@ | Set-Content -Encoding UTF8 "src/core/ArchitectureGuard.cpp"

# 6. src/services/EnvScanner.hpp & .cpp
Write-Host ">>> Generating src/services/EnvScanner..." -ForegroundColor Cyan
@'
#pragma once

#include "core/ProjectConfig.hpp"
#include <mutex>
#include <string>

class EnvScanner {
public:
    static std::string run_capture(const std::string& cmd, int* exit_code = nullptr);
    static void scan_async(ToolchainReport& report, std::mutex& report_mutex);
};
'@ | Set-Content -Encoding UTF8 "src/services/EnvScanner.hpp"

@'
#include "EnvScanner.hpp"
#include <array>
#include <cstdio>
#include <thread>

#ifdef _WIN32
    #define POPEN _popen
    #define PCLOSE _pclose
#else
    #define POPEN popen
    #define PCLOSE pclose
#endif

namespace {
std::string first_line(const std::string& text) {
    auto pos = text.find_first_of("\r\n");
    return (pos == std::string::npos) ? text : text.substr(0, pos);
}

ToolStatus check_tool(const std::string& name, const std::string& version_cmd) {
    int code = 0;
    std::string out = EnvScanner::run_capture(version_cmd, &code);
    ToolStatus status;
    status.name = name;
    status.installed = (code == 0);
    status.version = (code == 0) ? first_line(out) : "Not installed";
    return status;
}
} // namespace

std::string EnvScanner::run_capture(const std::string& cmd, int* exit_code) {
    std::string full_cmd = cmd + " 2>&1";
    FILE* pipe = POPEN(full_cmd.c_str(), "r");
    if (!pipe) {
        if (exit_code) *exit_code = -1;
        return "Failed to execute: " + cmd;
    }

    std::array<char, 1024> buffer{};
    std::string result;
    while (fgets(buffer.data(), static_cast<int>(buffer.size()), pipe) != nullptr) {
        result += buffer.data();
    }

    int status = PCLOSE(pipe);
    if (exit_code) *exit_code = status;
    return result;
}

void EnvScanner::scan_async(ToolchainReport& report, std::mutex& report_mutex) {
    std::thread([&report, &report_mutex]() {
        auto clang = check_tool("Clang", "clang --version");
        auto gcc = check_tool("GCC", "gcc --version");
        auto cmake = check_tool("CMake", "cmake --version");
        auto ninja = check_tool("Ninja", "ninja --version");
        auto clangd = check_tool("clangd", "clangd --version");

        std::string res_dir = "Not detected";
        if (clang.installed) {
            int code = 0;
            std::string out = run_capture("clang -print-resource-dir", &code);
            if (code == 0) res_dir = first_line(out);
        }

        std::lock_guard<std::mutex> lock(report_mutex);
        report.clang = std::move(clang);
        report.gcc = std::move(gcc);
        report.cmake = std::move(cmake);
        report.ninja = std::move(ninja);
        report.clangd = std::move(clangd);
        report.clang_resource_dir = std::move(res_dir);
    }).detach();
}
'@ | Set-Content -Encoding UTF8 "src/services/EnvScanner.cpp"

# 7. src/services/TemplateEngine.hpp & .cpp
Write-Host ">>> Generating src/services/TemplateEngine..." -ForegroundColor Cyan
@'
#pragma once

#include "core/ProjectConfig.hpp"
#include <string>

class TemplateEngine {
public:
    static bool generate(
        const ProjectConfig& cfg,
        const ToolchainReport& tools,
        std::string& out_message
    );
};
'@ | Set-Content -Encoding UTF8 "src/services/TemplateEngine.hpp"

@'
#include "TemplateEngine.hpp"
#include <filesystem>
#include <format>
#include <fstream>

namespace fs = std::filesystem;

namespace {
bool write_file(const fs::path& path, const std::string& content) {
    std::ofstream out(path, std::ios::binary);
    if (!out.is_open()) return false;
    out << content;
    return out.good();
}
} // namespace

bool TemplateEngine::generate(
    const ProjectConfig& cfg,
    const ToolchainReport& tools,
    std::string& out_message
) {
    std::error_code ec;
    fs::path root = fs::path(cfg.target_dir) / cfg.project_name;
    fs::path src_dir = root / "src";
    fs::path include_dir = root / "include";

    fs::create_directories(src_dir, ec);
    fs::create_directories(include_dir, ec);
    if (ec) {
        out_message = "Failed to create directories: " + ec.message();
        return false;
    }

    const char* std_nums[] = {"17", "20", "23"};
    const char* cxx_bins[] = {"clang++", "g++", "cl"};
    std::string std_num = std_nums[cfg.std_idx];
    std::string cxx_bin = cxx_bins[cfg.compiler_idx];

    std::string main_cpp = std::format(
        "#include <iostream>\n\n"
        "int main() {{\n"
        "    std::cout << \"Hello from {} (C++{})!\\n\";\n"
        "    return 0;\n"
        "}}\n",
        cfg.project_name, std_num
    );
    write_file(src_dir / "main.cpp", main_cpp);

    if (cfg.build_system_idx == 0) {
        std::string cmake = std::format(
            "cmake_minimum_required(VERSION 3.20)\n"
            "project({} LANGUAGES CXX)\n\n"
            "set(CMAKE_CXX_STANDARD {})\n"
            "set(CMAKE_CXX_STANDARD_REQUIRED ON)\n"
            "set(CMAKE_EXPORT_COMPILE_COMMANDS ON)\n\n"
            "add_executable(${{PROJECT_NAME}} src/main.cpp)\n"
            "target_include_directories(${{PROJECT_NAME}} PRIVATE include)\n"
            "target_compile_options(${{PROJECT_NAME}} PRIVATE {})\n",
            cfg.project_name, std_num, cfg.extra_flags
        );
        if (cfg.compiler_idx == 0 && tools.clang.installed) {
            cmake += std::format("# Clang resource dir: {}\n", tools.clang_resource_dir);
        }
        write_file(root / "CMakeLists.txt", cmake);
    } else {
        std::string makefile = std::format(
            "CXX = {}\n"
            "CXXFLAGS = -std=c++{} -Iinclude {}\n"
            "TARGET = {}\n\n"
            "all:\n"
            "\t$(CXX) $(CXXFLAGS) src/main.cpp -o $(TARGET)\n\n"
            "clean:\n"
            "\trm -f $(TARGET) $(TARGET).exe\n",
            cxx_bin, std_num, cfg.extra_flags, cfg.project_name
        );
        write_file(root / "Makefile", makefile);
    }

    if (cfg.enable_clang_format) {
        write_file(root / ".clang-format", cfg.clang_format_buf);
    }

    out_message = "Generated clean C++ architecture in: " + root.string();
    return true;
}
'@ | Set-Content -Encoding UTF8 "src/services/TemplateEngine.cpp"

# 8. src/services/BuildRunner.hpp & .cpp
Write-Host ">>> Generating src/services/BuildRunner..." -ForegroundColor Cyan
@'
#pragma once

#include "core/ProjectConfig.hpp"
#include <atomic>
#include <mutex>
#include <string>
#include <vector>

class BuildRunner {
public:
    static void verify_async(
        const std::string& project_root,
        int build_system_idx,
        std::vector<BuildLog>& logs,
        std::mutex& log_mutex,
        std::atomic<bool>& is_building
    );

    static void install_tool_async(
        const std::string& winget_id,
        const std::string& display_name,
        std::vector<BuildLog>& logs,
        std::mutex& log_mutex,
        std::atomic<bool>& is_building
    );
};
'@ | Set-Content -Encoding UTF8 "src/services/BuildRunner.hpp"

@'
#include "BuildRunner.hpp"
#include "EnvScanner.hpp"
#include <format>
#include <thread>

void BuildRunner::verify_async(
    const std::string& project_root,
    int build_system_idx,
    std::vector<BuildLog>& logs,
    std::mutex& log_mutex,
    std::atomic<bool>& is_building
) {
    if (is_building.exchange(true)) return;

    std::thread([project_root, build_system_idx, &logs, &log_mutex, &is_building]() {
        std::string cmd = (build_system_idx == 0)
            ? std::format("cmake -S \"{}\" -B \"{}/build\" && cmake --build \"{}/build\"",
                          project_root, project_root, project_root)
            : std::format("make -C \"{}\"", project_root);

        int code = 0;
        std::string out = EnvScanner::run_capture(cmd, &code);

        {
            std::lock_guard<std::mutex> lock(log_mutex);
            logs.push_back({
                code == 0 ? "Test Build: SUCCESS" : "Test Build: FAILED",
                out.empty() ? "(No output)" : out,
                code != 0
            });
        }
        is_building = false;
    }).detach();
}

void BuildRunner::install_tool_async(
    const std::string& winget_id,
    const std::string& display_name,
    std::vector<BuildLog>& logs,
    std::mutex& log_mutex,
    std::atomic<bool>& is_building
) {
    if (is_building.exchange(true)) return;

    std::thread([winget_id, display_name, &logs, &log_mutex, &is_building]() {
        std::string cmd = std::format(
            "winget install -e --id {} --accept-source-agreements --accept-package-agreements",
            winget_id
        );
        int code = 0;
        std::string out = EnvScanner::run_capture(cmd, &code);

        {
            std::lock_guard<std::mutex> lock(log_mutex);
            logs.push_back({
                code == 0 ? "Installed: " + display_name : "Install Failed: " + display_name,
                out,
                code != 0
            });
        }
        is_building = false;
    }).detach();
}
'@ | Set-Content -Encoding UTF8 "src/services/BuildRunner.cpp"

# 9. src/ui/MainWindow.hpp & .cpp
Write-Host ">>> Generating src/ui/MainWindow..." -ForegroundColor Cyan
@'
#pragma once

#include "core/ProjectConfig.hpp"
#include <atomic>
#include <mutex>
#include <vector>

class MainWindow {
public:
    MainWindow();
    void render();

private:
    ProjectConfig cfg_;
    ToolchainReport tools_;
    std::mutex tools_mutex_;

    std::vector<BuildLog> logs_;
    std::mutex log_mutex_;
    std::atomic<bool> is_busy_{false};
};
'@ | Set-Content -Encoding UTF8 "src/ui/MainWindow.hpp"

@'
#include "MainWindow.hpp"
#include "core/ArchitectureGuard.hpp"
#include "services/BuildRunner.hpp"
#include "services/EnvScanner.hpp"
#include "services/TemplateEngine.hpp"

#include <imgui.h>
#include <filesystem>

namespace fs = std::filesystem;

MainWindow::MainWindow() {
    EnvScanner::scan_async(tools_, tools_mutex_);
}

void MainWindow::render() {
    ImGui::SetNextWindowPos(ImVec2(20, 20), ImGuiCond_FirstUseEver);
    ImGui::SetNextWindowSize(ImVec2(660, 680), ImGuiCond_FirstUseEver);
    ImGui::Begin("C++20 Project Setup Wizard");

    // 1. Environment Status & Missing Tool Installer
    ToolchainReport snapshot;
    {
        std::lock_guard<std::mutex> lock(tools_mutex_);
        snapshot = tools_;
    }

    ImGui::TextColored(ImVec4(0.4f, 0.8f, 1.0f, 1.0f), "Environment & Installed Tools:");
    auto draw_tool_row = [&](const ToolStatus& t, const char* winget_id) {
        if (t.installed) {
            ImGui::TextColored(ImVec4(0.35f, 1.0f, 0.45f, 1.0f), "[OK] %s: %s", t.name.c_str(), t.version.c_str());
        } else {
            ImGui::TextColored(ImVec4(1.0f, 0.4f, 0.4f, 1.0f), "[MISSING] %s", t.name.c_str());
            if (winget_id) {
                ImGui::SameLine();
                ImGui::BeginDisabled(is_busy_.load());
                std::string btn = "Install " + t.name;
                if (ImGui::SmallButton(btn.c_str())) {
                    BuildRunner::install_tool_async(winget_id, t.name, logs_, log_mutex_, is_busy_);
                }
                ImGui::EndDisabled();
            }
        }
    };

    draw_tool_row(snapshot.clang, "LLVM.LLVM");
    draw_tool_row(snapshot.gcc, nullptr);
    draw_tool_row(snapshot.cmake, "Kitware.CMake");
    draw_tool_row(snapshot.ninja, "Ninja-build.Ninja");

    ImGui::SameLine();
    if (ImGui::SmallButton("Rescan")) {
        EnvScanner::scan_async(tools_, tools_mutex_);
    }

    ImGui::Separator();

    // 2. Project Configuration
    ImGui::InputText("Project Name", cfg_.project_name, sizeof(cfg_.project_name));
    ImGui::InputText("Target Directory", cfg_.target_dir, sizeof(cfg_.target_dir));

    const char* compilers[] = {"Clang", "GCC", "MSVC"};
    ImGui::Combo("Compiler", &cfg_.compiler_idx, compilers, IM_ARRAYSIZE(compilers));

    const char* standards[] = {"C++17", "C++20", "C++23"};
    ImGui::Combo("C++ Standard", &cfg_.std_idx, standards, IM_ARRAYSIZE(standards));

    const char* builds[] = {"CMake", "Makefile"};
    ImGui::Combo("Build System", &cfg_.build_system_idx, builds, IM_ARRAYSIZE(builds));

    ImGui::Checkbox("Generate .clang-format", &cfg_.enable_clang_format);
    ImGui::SameLine();
    if (ImGui::Button("Build & Format Settings...")) {
        cfg_.show_build_settings = !cfg_.show_build_settings;
    }

    // 3. Architecture Guard Validation
    ValidationResult val = ArchitectureGuard::validate(cfg_, snapshot);
    for (const auto& err : val.errors) {
        ImGui::TextColored(ImVec4(1.0f, 0.3f, 0.3f, 1.0f), "[ARCH ERROR] %s", err.c_str());
    }
    for (const auto& warn : val.warnings) {
        ImGui::TextColored(ImVec4(1.0f, 0.85f, 0.3f, 1.0f), "[ARCH WARN] %s", warn.c_str());
    }

    ImGui::Separator();

    // 4. Actions
    ImGui::BeginDisabled(!val.valid || is_busy_.load());
    if (ImGui::Button("Generate Project", ImVec2(150, 30))) {
        std::string msg;
        bool ok = TemplateEngine::generate(cfg_, snapshot, msg);
        std::lock_guard<std::mutex> lock(log_mutex_);
        logs_.push_back({ok ? "Project Generated" : "Generation Error", msg, !ok});
    }
    ImGui::SameLine();
    if (ImGui::Button("Test Build", ImVec2(150, 30))) {
        fs::path root = fs::path(cfg_.target_dir) / cfg_.project_name;
        BuildRunner::verify_async(root.string(), cfg_.build_system_idx, logs_, log_mutex_, is_busy_);
    }
    ImGui::EndDisabled();

    ImGui::SameLine();
    if (ImGui::Button("Clear Logs", ImVec2(100, 30))) {
        std::lock_guard<std::mutex> lock(log_mutex_);
        logs_.clear();
    }

    // 5. Console Output
    ImGui::Separator();
    ImGui::BeginChild("LogsRegion", ImVec2(0, 0), true);
    {
        std::lock_guard<std::mutex> lock(log_mutex_);
        for (const auto& log : logs_) {
            ImVec4 col = log.is_error ? ImVec4(1.0f, 0.35f, 0.35f, 1.0f)
                                      : ImVec4(0.35f, 1.0f, 0.45f, 1.0f);
            ImGui::TextColored(col, "[%s] %s", log.is_error ? "ERR" : "OK", log.title.c_str());
            ImGui::TextWrapped("%s", log.content.c_str());
            ImGui::Separator();
        }
    }
    ImGui::EndChild();
    ImGui::End();

    // Secondary Settings Window
    if (cfg_.show_build_settings) {
        ImGui::SetNextWindowPos(ImVec2(700, 20), ImGuiCond_FirstUseEver);
        ImGui::SetNextWindowSize(ImVec2(400, 450), ImGuiCond_FirstUseEver);
        if (ImGui::Begin("Build & Format Settings", &cfg_.show_build_settings)) {
            ImGui::Text("Compiler Flags:");
            ImGui::InputText("##ExtraFlags", cfg_.extra_flags, sizeof(cfg_.extra_flags));
            ImGui::Spacing();
            ImGui::Text(".clang-format:");
            ImGui::InputTextMultiline("##ClangFmt", cfg_.clang_format_buf, sizeof(cfg_.clang_format_buf),
                                     ImVec2(-FLT_MIN, -FLT_MIN));
        }
        ImGui::End();
    }
}
'@ | Set-Content -Encoding UTF8 "src/ui/MainWindow.cpp"

# 10. src/main.cpp
Write-Host ">>> Generating src/main.cpp..." -ForegroundColor Cyan
@'
#include "ui/MainWindow.hpp"

#include <GLFW/glfw3.h>
#include <imgui.h>
#include <imgui_impl_glfw.h>
#include <imgui_impl_opengl3.h>
#include <iostream>

int main() {
    if (!glfwInit()) {
        std::cerr << "Failed to initialize GLFW\n";
        return 1;
    }

    glfwWindowHint(GLFW_CONTEXT_VERSION_MAJOR, 3);
    glfwWindowHint(GLFW_CONTEXT_VERSION_MINOR, 3);
    glfwWindowHint(GLFW_OPENGL_PROFILE, GLFW_OPENGL_CORE_PROFILE);

    GLFWwindow* window = glfwCreateWindow(1140, 740, "C++20 Project Setup Wizard", nullptr, nullptr);
    if (!window) {
        glfwTerminate();
        return 1;
    }
    glfwMakeContextCurrent(window);
    glfwSwapInterval(1);

    IMGUI_CHECKVERSION();
    ImGui::CreateContext();
    ImGui::StyleColorsDark();

    ImGui_ImplGlfw_InitForOpenGL(window, true);
    ImGui_ImplOpenGL3_Init("#version 330");

    MainWindow main_window;

    while (!glfwWindowShouldClose(window)) {
        glfwPollEvents();

        ImGui_ImplOpenGL3_NewFrame();
        ImGui_ImplGlfw_NewFrame();
        ImGui::NewFrame();

        main_window.render();

        ImGui::Render();
        int display_w = 0, display_h = 0;
        glfwGetFramebufferSize(window, &display_w, &display_h);
        glViewport(0, 0, display_w, display_h);
        glClearColor(0.11f, 0.12f, 0.14f, 1.0f);
        glClear(GL_COLOR_BUFFER_BIT);
        ImGui_ImplOpenGL3_RenderDrawData(ImGui::GetDrawData());

        glfwSwapBuffers(window);
    }

    ImGui_ImplOpenGL3_Shutdown();
    ImGui_ImplGlfw_Shutdown();
    ImGui::DestroyContext();

    glfwDestroyWindow(window);
    glfwTerminate();
    return 0;
}
'@ | Set-Content -Encoding UTF8 "src/main.cpp"

# 11. README.md
Write-Host ">>> Generating README.md..." -ForegroundColor Cyan
@'
# C++20 Project Setup Wizard

Lightweight desktop utility built with **C++20** and **Dear ImGui** to scaffold, configure, and verify C++ projects.

## Features
- **Environment Scanner:** Automatically detects installed Clang, GCC, CMake, Ninja, and clangd.
- **One-Click Installer:** Installs missing tools via winget on Windows.
- **Architecture Guard:** Validates compiler/flag compatibility and enforces clean project layout (src/, include/).
- **Build & Format Setup:** Generates CMakeLists.txt or Makefile with compile_commands.json and optional .clang-format.
- **Async Test Build:** Runs verification builds in a background thread with live log output.

## Project Structure
- CMakeLists.txt — Root build configuration
- src/main.cpp — Application entry point & GLFW/OpenGL3 setup
- src/core/ — ProjectConfig & ArchitectureGuard
- src/services/ — EnvScanner, TemplateEngine, BuildRunner
- src/ui/ — Dear ImGui views (MainWindow)
- third_party/imgui/ — Dear ImGui source & GLFW/OpenGL3 backends

## Build Instructions
1. Copy Dear ImGui source files (imgui*.cpp, imgui*.h) and backends (imgui_impl_glfw.*, imgui_impl_opengl3.*) into third_party/imgui/.
2. Configure and build:
   cmake -B build -G Ninja && cmake --build build
'@ | Set-Content -Encoding UTF8 "README.md"

# 12. Initialize Git
Write-Host ">>> Initializing Git repository..." -ForegroundColor Cyan
git init -b main

Write-Host "`nDone! Copy your Dear ImGui files into 'third_party/imgui/' and run 'git add . && git commit -m `"Initial modular architecture`"'." -ForegroundColor Green
