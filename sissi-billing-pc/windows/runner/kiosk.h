#ifndef RUNNER_KIOSK_H_
#define RUNNER_KIOSK_H_

#include <flutter/binary_messenger.h>

// MethodChannel "sissi/pc": kunci keyboard layar kunci warnet.
//
//   setKeyboardLock(bool) — pasang/lepas hook WH_KEYBOARD_LL yang menelan
//   tombol Windows, Alt+Tab, Alt+Esc, Ctrl+Esc, Ctrl+Shift+Esc, Alt+F4 dan
//   Alt+Spasi. Ctrl+Alt+Del tidak bisa diblokir aplikasi biasa (by design);
//   kunci Task Manager lewat Group Policy bila perlu.
void RegisterKioskChannel(flutter::BinaryMessenger* messenger);

// Lepas hook & channel (dipanggil saat jendela dihancurkan).
void ShutdownKiosk();

#endif  // RUNNER_KIOSK_H_
