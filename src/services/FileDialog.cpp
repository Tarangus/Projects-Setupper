#include "FileDialog.hpp"
#include <filesystem>

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <shobjidl.h>
#include <windows.h>

namespace
{
std::string wide_to_utf8(const std::wstring &wstr)
{
    if (wstr.empty())
        return {};
    int size_needed = WideCharToMultiByte(CP_UTF8, 0, wstr.data(), static_cast<int>(wstr.size()),
                                          nullptr, 0, nullptr, nullptr);
    std::string result(size_needed, 0);
    WideCharToMultiByte(CP_UTF8, 0, wstr.data(), static_cast<int>(wstr.size()), result.data(),
                        size_needed, nullptr, nullptr);
    return result;
}
} // namespace

std::optional<std::string> FileDialog::select_folder(const std::string &initial_dir)
{
    HRESULT hr = CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED | COINIT_DISABLE_OLE1DDE);
    bool com_initialized = SUCCEEDED(hr);

    IFileOpenDialog *pFileOpen = nullptr;
    hr = CoCreateInstance(CLSID_FileOpenDialog, nullptr, CLSCTX_ALL, IID_IFileOpenDialog,
                          reinterpret_cast<void **>(&pFileOpen));

    std::optional<std::string> selected_path = std::nullopt;

    if (SUCCEEDED(hr) && pFileOpen)
    {
        DWORD dwOptions = 0;
        if (SUCCEEDED(pFileOpen->GetOptions(&dwOptions)))
        {
            pFileOpen->SetOptions(dwOptions | FOS_PICKFOLDERS | FOS_PATHMUSTEXIST);
        }

        // Устанавливаем стартовую папку, если она существует
        if (!initial_dir.empty())
        {
            std::error_code ec;
            auto abs_path = std::filesystem::weakly_canonical(initial_dir, ec);
            if (!ec && std::filesystem::exists(abs_path, ec))
            {
                IShellItem *pFolder = nullptr;
                if (SUCCEEDED(SHCreateItemFromParsingName(abs_path.wstring().c_str(), nullptr,
                                                          IID_PPV_ARGS(&pFolder))))
                {
                    pFileOpen->SetFolder(pFolder);
                    pFolder->Release();
                }
            }
        }

        if (SUCCEEDED(pFileOpen->Show(nullptr)))
        {
            IShellItem *pItem = nullptr;
            if (SUCCEEDED(pFileOpen->GetResult(&pItem)) && pItem)
            {
                PWSTR pszFilePath = nullptr;
                if (SUCCEEDED(pItem->GetDisplayName(SIGDN_FILESYSPATH, &pszFilePath)) &&
                    pszFilePath)
                {
                    selected_path = wide_to_utf8(pszFilePath);
                    CoTaskMemFree(pszFilePath);
                }
                pItem->Release();
            }
        }
        pFileOpen->Release();
    }

    if (com_initialized)
    {
        CoUninitialize();
    }

    return selected_path;
}
#else
std::optional<std::string> FileDialog::select_folder(const std::string &) { return std::nullopt; }
#endif
