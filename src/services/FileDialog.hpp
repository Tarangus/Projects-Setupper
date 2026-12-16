#pragma once

#include <optional>
#include <string>

class FileDialog
{
  public:
    // Open dialogue and return UTF-8 result
    static std::optional<std::string> select_folder(const std::string &initial_dir = "");
};
