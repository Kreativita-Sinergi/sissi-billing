//go:build !windows

package localsetup

import "os/exec"

func hideWindow(*exec.Cmd) {}
