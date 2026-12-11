package main

import (
	"net"
	"sort"
	"strings"
)

// lanAddresses: IPv4 jaringan lokal komputer ini (Wi-Fi/LAN), yang dipakai
// TV, PC warnet, dan HP kasir untuk tersambung. Adaptor virtual dilewati.
func lanAddresses() []string {
	ifaces, err := net.Interfaces()
	if err != nil {
		return nil
	}
	var out []string
	for _, ifc := range ifaces {
		if ifc.Flags&net.FlagUp == 0 || ifc.Flags&net.FlagLoopback != 0 || virtualAdapter(ifc.Name) {
			continue
		}
		addrs, _ := ifc.Addrs()
		for _, a := range addrs {
			ipn, ok := a.(*net.IPNet)
			if !ok {
				continue
			}
			ip := ipn.IP.To4()
			if ip == nil || !ip.IsPrivate() {
				continue
			}
			out = append(out, ip.String())
		}
	}
	// 192.168.x dulu: paling umum untuk router rumahan/rental.
	sort.SliceStable(out, func(i, j int) bool {
		return strings.HasPrefix(out[i], "192.168.") && !strings.HasPrefix(out[j], "192.168.")
	})
	return out
}

func virtualAdapter(name string) bool {
	n := strings.ToLower(name)
	for _, v := range []string{"vethernet", "virtualbox", "vmware", "hyper-v", "docker", "wsl", "loopback", "tailscale", "zerotier", "vpn"} {
		if strings.Contains(n, v) {
			return true
		}
	}
	return false
}
