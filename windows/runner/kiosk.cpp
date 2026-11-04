#include "kiosk.h"

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <windows.h>

#include <memory>
#include <variant>

namespace {

HHOOK g_hook = nullptr;
std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> g_channel;

bool IsDown(int vk) { return (::GetAsyncKeyState(vk) & 0x8000) != 0; }

// Harus cepat: Windows melepas hook yang terlalu lama menjawab.
LRESULT CALLBACK LowLevelKeyboardProc(int code, WPARAM wparam, LPARAM lparam) {
  if (code == HC_ACTION) {
    const auto* kb = reinterpret_cast<const KBDLLHOOKSTRUCT*>(lparam);
    const bool alt = (kb->flags & LLKHF_ALTDOWN) != 0;
    const bool ctrl = IsDown(VK_CONTROL);
    switch (kb->vkCode) {
      case VK_LWIN:
      case VK_RWIN:
      case VK_APPS:
        return 1;
      case VK_TAB:  // Alt+Tab
      case VK_F4:   // Alt+F4
      case VK_SPACE:  // Alt+Spasi (menu jendela)
        if (alt) return 1;
        break;
      case VK_ESCAPE:  // Alt+Esc, Ctrl+Esc, Ctrl+Shift+Esc (Task Manager)
        if (alt || ctrl) return 1;
        break;
      default:
        break;
    }
  }
  return ::CallNextHookEx(g_hook, code, wparam, lparam);
}

void SetKeyboardLock(bool locked) {
  if (locked && g_hook == nullptr) {
    g_hook = ::SetWindowsHookEx(WH_KEYBOARD_LL, LowLevelKeyboardProc,
                                ::GetModuleHandle(nullptr), 0);
  } else if (!locked && g_hook != nullptr) {
    ::UnhookWindowsHookEx(g_hook);
    g_hook = nullptr;
  }
}

}  // namespace

void RegisterKioskChannel(flutter::BinaryMessenger* messenger) {
  g_channel = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "sissi/pc", &flutter::StandardMethodCodec::GetInstance());
  g_channel->SetMethodCallHandler(
      [](const flutter::MethodCall<flutter::EncodableValue>& call,
         std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
             result) {
        if (call.method_name() == "setKeyboardLock") {
          const auto* locked = std::get_if<bool>(call.arguments());
          SetKeyboardLock(locked != nullptr && *locked);
          result->Success();
          return;
        }
        result->NotImplemented();
      });
}

void ShutdownKiosk() {
  SetKeyboardLock(false);
  g_channel = nullptr;
}
