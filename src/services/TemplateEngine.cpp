#include "TemplateEngine.hpp"
#include <filesystem>
#include <format>
#include <fstream>

namespace fs = std::filesystem;

namespace
{
bool write_file(const fs::path &path, const std::string &content)
{
    std::ofstream out(path, std::ios::binary);
    if (!out.is_open())
        return false;
    out << content;
    return out.good();
}
} // namespace

bool TemplateEngine::generate(const ProjectConfig &cfg,
                              const ToolchainReport &tools,
                              std::string &out_message)
{
    std::error_code ec;
    fs::path root        = fs::path(cfg.target_dir) / cfg.project_name;
    fs::path src_dir     = root / "src";
    fs::path include_dir = root / "include";

    fs::create_directories(src_dir, ec);
    fs::create_directories(include_dir, ec);
    if (ec)
    {
        out_message = "Failed to create directories: " + ec.message();
        return false;
    }

    const char *std_nums[] = {"17", "20", "23"};
    const char *cxx_bins[] = {"clang++", "g++", "cl"};
    std::string std_num    = std_nums[cfg.std_idx];
    std::string cxx_bin    = cxx_bins[cfg.compiler_idx];

    std::string main_cpp = std::format("#include <iostream>\n\n"
                                       "int main() {{\n"
                                       "    std::cout << \"Hello from {} (C++{})!\\n\";\n"
                                       "    return 0;\n"
                                       "}}\n",
                                       cfg.project_name, std_num);
    write_file(src_dir / "main.cpp", main_cpp);

    if (cfg.build_system_idx == 0)
    {
        std::string cmake =
            std::format("cmake_minimum_required(VERSION 3.20)\n"
                        "project({} LANGUAGES CXX)\n\n"
                        "set(CMAKE_CXX_STANDARD {})\n"
                        "set(CMAKE_CXX_STANDARD_REQUIRED ON)\n"
                        "set(CMAKE_EXPORT_COMPILE_COMMANDS ON)\n\n"
                        "add_executable(${{PROJECT_NAME}} src/main.cpp)\n"
                        "target_include_directories(${{PROJECT_NAME}} PRIVATE include)\n"
                        "target_compile_options(${{PROJECT_NAME}} PRIVATE {})\n",
                        cfg.project_name, std_num, cfg.extra_flags);
        if (cfg.compiler_idx == 0 && tools.clang.installed)
        {
            cmake += std::format("# Clang resource dir: {}\n", tools.clang_resource_dir);
        }
        write_file(root / "CMakeLists.txt", cmake);
    }
    else
    {
        std::string makefile = std::format("CXX = {}\n"
                                           "CXXFLAGS = -std=c++{} -Iinclude {}\n"
                                           "TARGET = {}\n\n"
                                           "all:\n"
                                           "\t$(CXX) $(CXXFLAGS) src/main.cpp -o $(TARGET)\n\n"
                                           "clean:\n"
                                           "\trm -f $(TARGET) $(TARGET).exe\n",
                                           cxx_bin, std_num, cfg.extra_flags, cfg.project_name);
        write_file(root / "Makefile", makefile);
    }

    if (cfg.enable_clang_format)
    {
        write_file(root / ".clang-format", cfg.clang_format_buf);
    }

    out_message = "Generated clean C++ architecture in: " + root.string();
    return true;
}
