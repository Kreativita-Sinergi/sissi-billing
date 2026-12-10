package routes

import (
	"net/http"
	"os"
	"path/filepath"
	"strings"

	"github.com/gin-gonic/gin"
)

// serveWeb menyajikan kasir web (hasil `npm run build` di sissi-billing-web)
// dari WEB_DIR. Rute yang bukan berkas jatuh ke index.html supaya router
// React yang menangani (/monitor, /member, …). Tanpa WEB_DIR, atau bila
// folder itu tidak ada, server tetap jalan sebagai API saja.
func serveWeb(r *gin.Engine) {
	dir := strings.TrimSpace(os.Getenv("WEB_DIR"))
	if dir == "" {
		return
	}
	index := filepath.Join(dir, "index.html")
	if _, err := os.Stat(index); err != nil {
		return
	}
	root, _ := filepath.Abs(dir)
	r.NoRoute(func(c *gin.Context) {
		path := c.Request.URL.Path
		if c.Request.Method != http.MethodGet && c.Request.Method != http.MethodHead {
			c.JSON(http.StatusNotFound, gin.H{"status": false, "message": "Tidak ditemukan"})
			return
		}
		if strings.HasPrefix(path, "/api/") {
			c.JSON(http.StatusNotFound, gin.H{"status": false, "message": "Endpoint tidak ditemukan"})
			return
		}
		file := filepath.Join(root, filepath.Clean("/"+path))
		if file != root && strings.HasPrefix(file, root+string(os.PathSeparator)) {
			if info, err := os.Stat(file); err == nil && !info.IsDir() {
				// Aset ber-hash Vite aman di-cache lama; sw.js & index.html tidak.
				if strings.HasPrefix(path, "/assets/") {
					c.Header("Cache-Control", "public, max-age=31536000, immutable")
				} else {
					c.Header("Cache-Control", "no-cache")
				}
				c.File(file)
				return
			}
		}
		c.Header("Cache-Control", "no-cache")
		c.File(index)
	})
}
