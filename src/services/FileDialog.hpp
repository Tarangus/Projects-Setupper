#pragma once

#include <optional>
#include <string>

class FileDialog
{
  public:
    /** Open native dialogue and return path with utf-8*/
    static std::optional<std::string> select_folder(const std::string &initial_dir = "");
};
