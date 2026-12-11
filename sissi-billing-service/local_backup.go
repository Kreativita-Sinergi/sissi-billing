package main

import (
	"context"
	"fmt"
	"os"
	"time"

	"sissi-billing/localsetup"
)

// runBackupNow: `sissi-billing-server backup` — satu backup sekarang memakai
// .env yang sudah dimuat (DB_*, BACKUP_DIR, PG_BIN).
func runBackupNow() int {
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Minute)
	defer cancel()
	file, err := localsetup.Backup(ctx, localsetup.BackupFromEnv(), time.Now())
	if err != nil {
		fmt.Fprintln(os.Stderr, "❌ "+err.Error())
		return 1
	}
	fmt.Println("💾 Backup tersimpan: " + file)
	return 0
}
