package realtime

import (
	"context"
	"encoding/json"
	"log"
	"net"
	"strconv"
	"strings"
)

// DiscoveryPort adalah port UDP tempat server menjawab pencarian dari TV.
const DiscoveryPort = 47900

const discoveryProbe = "SISSI_BILLING_DISCOVER"

// StartDiscovery menjawab broadcast UDP dari aplikasi TV supaya TV bisa
// menemukan server di jaringan lokal tanpa mengetik alamat IP.
func StartDiscovery(ctx context.Context, httpPort string, name func() string) {
	pc, err := net.ListenPacket("udp4", ":"+strconv.Itoa(DiscoveryPort))
	if err != nil {
		log.Printf("⚠️ Discovery UDP tidak aktif: %v", err)
		return
	}
	log.Printf("📡 Discovery UDP mendengarkan di :%d", DiscoveryPort)
	go func() {
		<-ctx.Done()
		_ = pc.Close()
	}()
	go func() {
		buf := make([]byte, 256)
		for {
			n, addr, err := pc.ReadFrom(buf)
			if err != nil {
				return
			}
			if !strings.HasPrefix(string(buf[:n]), discoveryProbe) {
				continue
			}
			port, _ := strconv.Atoi(httpPort)
			reply, _ := json.Marshal(map[string]any{
				"service": "sissi-billing",
				"name":    name(),
				"port":    port,
			})
			_, _ = pc.WriteTo(reply, addr)
		}
	}()
}
