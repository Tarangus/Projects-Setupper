#pragma once

#include "core/ProjectConfig.hpp"
#include <mutex>
#include <string>

class EnvScanner
{
  public:
    static std::string run_capture(const std::string &cmd, int *exit_code = nullptr);
    static void scan_async(ToolchainReport &report, std::mutex &report_mutex);
};
