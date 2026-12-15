#pragma once

#include "core/ProjectConfig.hpp"
#include <string>

class TemplateEngine {
public:
    static bool generate(
        const ProjectConfig& cfg,
        const ToolchainReport& tools,
        std::string& out_message
    );
};
