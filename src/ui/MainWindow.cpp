#include "MainWindow.hpp"
#include "core/ArchitectureGuard.hpp"
#include "services/BuildRunner.hpp"
#include "services/EnvScanner.hpp"
#include "services/FileDialog.hpp"
#include "services/TemplateEngine.hpp"
#include <filesystem>
#include <imgui.h>

namespace fs = std::filesystem;

MainWindow::MainWindow() { EnvScanner::scan_async(tools_, tools_mutex_); }

void MainWindow::render()
{
    auto &winStyle = ImGui::GetStyle();

    winStyle.WindowMinSize = {960, 800};
    winStyle.FontScaleMain = 1.5f;
    ImGui::SetWindowPos(ImVec2(ImGui::GetWindowWidth() / 2, ImGui::GetWindowHeight() / 2),
                        ImGuiCond_FirstUseEver);
    ImGui::Begin("C++ Project Setup Wizard");

    // 1. Environment Status & Missing Tool Installer
    ToolchainReport snapshot;
    {
        std::lock_guard<std::mutex> lock(tools_mutex_);
        snapshot = tools_;
    }

    ImGui::TextColored(ImVec4(0.4f, 0.8f, 1.0f, 1.0f), "Environment & Installed Tools:");
    auto draw_tool_row = [&](const ToolStatus &t, const char *winget_id)
    {
        if (t.installed)
        {
            ImGui::TextColored(ImVec4(0.35f, 1.0f, 0.45f, 1.0f), "[OK] %s: %s", t.name.c_str(),
                               t.version.c_str());
        }
        else
        {
            ImGui::TextColored(ImVec4(1.0f, 0.4f, 0.4f, 1.0f), "[MISSING] %s", t.name.c_str());
            if (winget_id)
            {
                ImGui::SameLine();
                ImGui::BeginDisabled(is_busy_.load());
                std::string btn = "Install " + t.name;
                if (ImGui::SmallButton(btn.c_str()))
                {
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
    if (ImGui::SmallButton("Rescan"))
    {
        EnvScanner::scan_async(tools_, tools_mutex_);
    }

    ImGui::Separator();

    // 2. Project Configuration
    ImGui::InputText("Project Name", cfg_.project_name, sizeof(cfg_.project_name));

    ImGui::InputText("##TargetDir", cfg_.target_dir, sizeof(cfg_.target_dir));
    ImGui::SameLine();
    if (ImGui::Button("Browse..."))
    {
        if (auto chosen = FileDialog::select_folder(cfg_.target_dir))
        {
            std::snprintf(cfg_.target_dir, sizeof(cfg_.target_dir), "%s", chosen->c_str());
        }
    }
    ImGui::SameLine();
    ImGui::Text("Target Directory");

    if (ImGui::Button("Build & Format Settings..."))
    {
        cfg_.show_build_settings = !cfg_.show_build_settings;
    }

    // 3. Architecture Guard Validation
    ValidationResult val = ArchitectureGuard::validate(cfg_, snapshot);
    for (const auto &err : val.errors)
    {
        ImGui::TextColored(ImVec4(1.0f, 0.3f, 0.3f, 1.0f), "[ARCH ERROR] %s", err.c_str());
    }
    for (const auto &warn : val.warnings)
    {
        ImGui::TextColored(ImVec4(1.0f, 0.85f, 0.3f, 1.0f), "[ARCH WARN] %s", warn.c_str());
    }

    ImGui::Separator();

    // 4. Actions
    ImGui::BeginDisabled(!val.valid || is_busy_.load());
    if (ImGui::Button("Generate Project", ImVec2(150, 30)))
    {
        std::string msg;
        bool ok = TemplateEngine::generate(cfg_, snapshot, msg);
        std::lock_guard<std::mutex> lock(log_mutex_);
        logs_.push_back({ok ? "Project Generated" : "Generation Error", msg, !ok});
    }
    ImGui::SameLine();
    if (ImGui::Button("Test Build", ImVec2(150, 30)))
    {
        fs::path root = fs::path(cfg_.target_dir) / cfg_.project_name;
        BuildRunner::verify_async(root.string(), cfg_.build_system_idx, logs_, log_mutex_,
                                  is_busy_);
    }
    ImGui::EndDisabled();

    ImGui::SameLine();
    if (ImGui::Button("Clear Logs", ImVec2(100, 30)))
    {
        std::lock_guard<std::mutex> lock(log_mutex_);
        logs_.clear();
    }

    // 5. Console Output
    ImGui::Separator();
    ImGui::BeginChild("LogsRegion", ImVec2(0, 0), true);
    {
        std::lock_guard<std::mutex> lock(log_mutex_);
        for (const auto &log : logs_)
        {
            ImVec4 col =
                log.is_error ? ImVec4(1.0f, 0.35f, 0.35f, 1.0f) : ImVec4(0.35f, 1.0f, 0.45f, 1.0f);
            ImGui::TextColored(col, "[%s] %s", log.is_error ? "ERR" : "OK", log.title.c_str());
            ImGui::TextWrapped("%s", log.content.c_str());
            ImGui::Separator();
        }
    }
    ImGui::EndChild();
    ImGui::End();

    // Secondary Settings Window
    if (cfg_.show_build_settings)
    {
        ImGui::SetNextWindowPos(ImVec2(700, 20), ImGuiCond_FirstUseEver);
        ImGui::SetNextWindowSize(ImVec2(400, 450), ImGuiCond_FirstUseEver);
        if (ImGui::Begin("Build & Format Settings", &cfg_.show_build_settings))
        {
            ImGui::Text("Compiler Flags:");
            ImGui::InputText("##ExtraFlags", cfg_.extra_flags, sizeof(cfg_.extra_flags));
            ImGui::Spacing();
            ImGui::Text(".clang-format:");
            ImGui::InputTextMultiline("##ClangFmt", cfg_.clang_format_buf,
                                      sizeof(cfg_.clang_format_buf), ImVec2(-FLT_MIN, -FLT_MIN));
        }
        ImGui::End();
    }
}
