#pragma once

#include <optional>
#include <string>

class FileDialog
{
  public:
    // Открывает нативный диалог выбора папки и возвращает путь в UTF-8
    static std::optional<std::string> select_folder(const std::string &initial_dir = "");
};
