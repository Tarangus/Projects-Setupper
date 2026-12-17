#pragma once

#include "ProjectConfig.hpp"
#include <string>
#include <vector>

struct ValidationResult
{
    bool valid                       = true;
    bool target_exists_and_not_empty = false;
    std::vector<std::string> warnings;
    std::vector<std::string> errors;
};

class ArchitectureGuard
{
  public:
    static ValidationResult validate(const ProjectConfig &cfg, const ToolchainReport &tools);
};
