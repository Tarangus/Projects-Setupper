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
