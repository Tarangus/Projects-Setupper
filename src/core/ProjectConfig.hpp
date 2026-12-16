#pragma once

#include <mutex>
#include <string>
#include <vector>

struct BuildLog
{
    std::string title;
    std::string content;
    bool is_error = false;
};

struct ToolStatus
{
    std::string name;
    std::string version;
    std::string path;
    bool installed = false;
};

struct ToolchainReport
{
    ToolStatus clang{"Clang", "Scanning...", "", false};
    ToolStatus gcc{"GCC", "Scanning...", "", false};
    ToolStatus cmake{"CMake", "Scanning...", "", false};
    ToolStatus ninja{"Ninja", "Scanning...", "", false};
    ToolStatus clangd{"clangd", "Scanning...", "", false};
    std::string clang_resource_dir = "Not detected";
};

enum class ProjectTemplate
{
    ConsoleCpp    = 0,
    StaticLibrary = 1,
    RaylibApp     = 2,
    ImGuiGlfwApp  = 3
};

struct ProjectConfig
{
    char project_name[128]      = "MyProject";
    char target_dir[512]        = ".";
    char extra_flags[256]       = "-Wall -Wextra";
    char clang_format_buf[2048] = "Language: Cpp\n"
                                  "BasedOnStyle: LLVM\n"
                                  "IndentWidth: 4\n"
                                  "ColumnLimit: 100\n";

    int compiler_idx     = 0; // 0: Clang, 1: GCC, 2: MSVC
    int std_idx          = 0; // 0: C++17, 1: C++20, 2: C++23 etc.
    int build_system_idx = 0; // 0: CMake, 1: Makefile
    int template_idx     = 0; // Maps to ProjectTemplate

    bool enable_clang_format = true;
    bool show_build_settings = false;
};
