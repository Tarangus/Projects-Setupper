#pragma once

#include "core/ProjectConfig.hpp"
#include <atomic>
#include <mutex>
#include <vector>

class MainWindow
{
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
