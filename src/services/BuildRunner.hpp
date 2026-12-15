#pragma once

#include "core/ProjectConfig.hpp"
#include <atomic>
#include <mutex>
#include <string>
#include <vector>

class BuildRunner
{
  public:
    static void verify_async(const std::string &project_root,
                             int build_system_idx,
                             std::vector<BuildLog> &logs,
                             std::mutex &log_mutex,
                             std::atomic<bool> &is_building);

    static void install_tool_async(const std::string &winget_id,
                                   const std::string &display_name,
                                   std::vector<BuildLog> &logs,
                                   std::mutex &log_mutex,
                                   std::atomic<bool> &is_building);
};
