//go:build !windows

package main

import (
	"fmt"
	"os"
)

// Perintah pemasangan server lokal hanya ada di Windows.
func runLocalCommand(cmd string, _ []string) (int, bool) {
	switch cmd {
	case "install", "uninstall", "service", "restart":
		fmt.Fprintln(os.Stderr, "Perintah '"+cmd+"' hanya untuk server lokal Windows.")
		return 2, true
	case "backup":
		return runBackupNow(), true
	}
	return 0, false
}
