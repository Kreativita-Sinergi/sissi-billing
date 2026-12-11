//go:build windows

package localsetup

import (
	"os/exec"
	"syscall"
)

// hideWindow: pg_dump dari layanan/tray tanpa jendela konsol berkedip.
func hideWindow(c *exec.Cmd) {
	c.SysProcAttr = &syscall.SysProcAttr{HideWindow: true, CreationFlags: 0x08000000} // CREATE_NO_WINDOW
}
