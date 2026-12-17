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

namespace
{
std::string first_line(const std::string &text)
{
    auto pos = text.find_first_of("\r\n");
    return (pos == std::string::npos) ? text : text.substr(0, pos);
}

ToolStatus check_tool(const std::string &name, const std::string &version_cmd)
{
    int code        = 0;
    std::string out = EnvScanner::run_capture(version_cmd, &code);
    ToolStatus status;
    status.name      = name;
    status.installed = (code == 0);
    status.version   = (code == 0) ? first_line(out) : "Not installed";
    return status;
}
} // namespace

std::string EnvScanner::run_capture(const std::string &cmd, int *exit_code)
{
    std::string full_cmd = cmd + " 2>&1";
    FILE *pipe           = POPEN(full_cmd.c_str(), "r");
    if (!pipe)
    {
        if (exit_code)
            *exit_code = -1;
        return "Failed to execute: " + cmd;
    }

    std::array<char, 1024> buffer{};
    std::string result;
    while (fgets(buffer.data(), static_cast<int>(buffer.size()), pipe) != nullptr)
    {
        result += buffer.data();
    }

    int status = PCLOSE(pipe);
    if (exit_code)
        *exit_code = status;
    return result;
}

void EnvScanner::scan_async(ToolchainReport &report, std::mutex &report_mutex)
{
    std::thread(
        [&report, &report_mutex]()
        {
            auto clang  = check_tool("Clang", "clang --version");
            auto gcc    = check_tool("GCC", "gcc --version");
            auto cmake  = check_tool("CMake", "cmake --version");
            auto ninja  = check_tool("Ninja", "ninja --version");
            auto clangd = check_tool("clangd", "clangd --version");

            std::string res_dir = "Not detected";
            if (clang.installed)
            {
                int code        = 0;
                std::string out = run_capture("clang -print-resource-dir", &code);
                if (code == 0)
                    res_dir = first_line(out);
            }

            std::lock_guard<std::mutex> lock(report_mutex);
            report.clang              = std::move(clang);
            report.gcc                = std::move(gcc);
            report.cmake              = std::move(cmake);
            report.ninja              = std::move(ninja);
            report.clangd             = std::move(clangd);
            report.clang_resource_dir = std::move(res_dir);
        })
        .detach();
}
