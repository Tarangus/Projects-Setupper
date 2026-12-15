#pragma once

#include "ProjectConfig.hpp"
#include <string>
#include <vector>

struct ValidationResult {
    bool valid = true;
    std::vector<std::string> warnings;
    std::vector<std::string> errors;
};

class ArchitectureGuard {
public:
    static ValidationResult validate(const ProjectConfig& cfg, const ToolchainReport& tools);
};
