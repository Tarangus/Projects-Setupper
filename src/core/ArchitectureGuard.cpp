#include "ArchitectureGuard.hpp"
#include <filesystem>
#include <string_view>

namespace fs = std::filesystem;

ValidationResult ArchitectureGuard::validate(const ProjectConfig &cfg, const ToolchainReport &tools)
{
    ValidationResult res;

    /** Empty/space check */
    std::string_view name(cfg.project_name);
    if (name.empty() || name.find(' ') != std::string_view::npos)
    {
        res.valid = false;
        res.errors.push_back("Project name must not be empty or contain spaces.");
        return res;
    }

    /** Protect from invalid characters*/
    if (name.find_first_of("\\/:*?\"<>|") != std::string_view::npos)
    {
        res.valid = false;
        res.errors.push_back("Project name contains invalid path characters.");
        return res;
    }

    /** Protect from unexisting directory */
    std::error_code ec;
    fs::path base_dir(cfg.target_dir);
    if (!fs::exists(base_dir, ec) || !fs::is_directory(base_dir, ec))
    {
        res.valid = false;
        res.errors.push_back("Target directory does not exist.");
        return res;
    }

    fs::path project_root    = fs::weakly_canonical(base_dir / cfg.project_name, ec);
    fs::path current_exe_dir = fs::weakly_canonical(fs::current_path(ec), ec);

    /** Protect from recreate/erase current dir (app) files */
    if (!ec && project_root == current_exe_dir)
    {
        res.valid = false;
        res.errors.push_back(
            "Cannot generate a project directly inside the wizard's own directory.");
        return res;
    }

    /** Check on already exist and not empty. Up warning */
    if (fs::exists(project_root, ec) && fs::is_directory(project_root, ec))
    {
        if (!fs::is_empty(project_root, ec))
        {
            res.target_exists_and_not_empty = true;
            res.warnings.push_back("Target folder already exists and is NOT empty. Existing files "
                                   "may be overwritten!");
        }
    }

    if (cfg.compiler_idx == 0 && !tools.clang.installed)
    {
        res.warnings.push_back("Clang is selected, but not detected in system PATH.");
    }
    if (cfg.compiler_idx == 1 && !tools.gcc.installed)
    {
        res.warnings.push_back("GCC is selected, but not detected in system PATH.");
    }
    if (cfg.build_system_idx == 0 && !tools.cmake.installed)
    {
        res.valid = false;
        res.errors.push_back("CMake is required for the selected build system, but was not found.");
    }

    std::string_view flags(cfg.extra_flags);
    if (cfg.compiler_idx == 2 && flags.find("-Wall") != std::string_view::npos)
    {
        res.warnings.push_back(
            "MSVC compiler selected with GCC/Clang flag '-Wall' (use /W4 instead).");
    }

    return res;
}
