#include "BuildRunner.hpp"
#include "EnvScanner.hpp"
#include <format>
#include <thread>

void BuildRunner::verify_async(const std::string &project_root,
                               int build_system_idx,
                               std::vector<BuildLog> &logs,
                               std::mutex &log_mutex,
                               std::atomic<bool> &is_building)
{
    if (is_building.exchange(true))
        return;

    std::thread(
        [project_root, build_system_idx, &logs, &log_mutex, &is_building]()
        {
            std::string cmd =
                (build_system_idx == 0)
                    ? std::format("cmake -S \"{}\" -B \"{}/build\" && cmake --build \"{}/build\"",
                                  project_root, project_root, project_root)
                    : std::format("make -C \"{}\"", project_root);

            int code        = 0;
            std::string out = EnvScanner::run_capture(cmd, &code);

            {
                std::lock_guard<std::mutex> lock(log_mutex);
                logs.push_back({code == 0 ? "Test Build: SUCCESS" : "Test Build: FAILED",
                                out.empty() ? "(No output)" : out, code != 0});
            }
            is_building = false;
        })
        .detach();
}

void BuildRunner::install_tool_async(const std::string &winget_id,
                                     const std::string &display_name,
                                     std::vector<BuildLog> &logs,
                                     std::mutex &log_mutex,
                                     std::atomic<bool> &is_building)
{
    if (is_building.exchange(true))
        return;

    std::thread(
        [winget_id, display_name, &logs, &log_mutex, &is_building]()
        {
            std::string cmd = std::format(
                "winget install -e --id {} --accept-source-agreements --accept-package-agreements",
                winget_id);
            int code        = 0;
            std::string out = EnvScanner::run_capture(cmd, &code);

            {
                std::lock_guard<std::mutex> lock(log_mutex);
                logs.push_back(
                    {code == 0 ? "Installed: " + display_name : "Install Failed: " + display_name,
                     out, code != 0});
            }
            is_building = false;
        })
        .detach();
}
