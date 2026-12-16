package entity

// Cara TV dipindah antara PlayStation dan layar billing.
const (
	// TvModeAndroid: aplikasi terpasang di Android TV yang punya port HDMI sendiri.
	TvModeAndroid = ""
	// TvModeBroadlink: pemancar IR Broadlink di WiFi rental.
	TvModeBroadlink = "broadlink"
	// TvModeHTTP: perintah HTTP ke alat di WiFi rental (Tasmota IR, ESPHome,
	// Home Assistant, pengendali CEC, HDMI switch).
	TvModeHTTP = "http"
	// TvModeCec: HDMI-CEC langsung dari STB (butuh akses sistem / root).
	TvModeCec = "cec"
	// TvModeManual: dipindah orang dengan remote.
	TvModeManual = "manual"

	TvCommandPS      = "ps"
	TvCommandBilling = "billing"
	TvCommandOn      = "on"
	TvCommandOff     = "off"

	TvActionRun      = "run"
	TvActionLearn    = "learn"
	TvActionDiscover = "discover"
)

// TvCommands: semua perintah yang bisa diatur.
var TvCommands = []string{TvCommandPS, TvCommandBilling, TvCommandOn, TvCommandOff}

// TvControl dijalankan oleh aplikasi TV, bukan server: server di internet
// tidak bisa menjangkau alat di jaringan rental.
type TvControl struct {
	Mode string `json:"mode"`
	// Host: alamat IP Broadlink.
	Host string `json:"host,omitempty"`
	// Token: isi header Authorization untuk mode HTTP. Tidak dikirim ke kasir.
	Token string `json:"token,omitempty"`
	// PsPort & StbPort: nomor port HDMI di TV (mode CEC).
	PsPort  int `json:"ps_port,omitempty"`
	StbPort int `json:"stb_port,omitempty"`
	// PowerToggle: remote hanya punya satu tombol daya (nyala/mati bergantian).
	PowerToggle bool `json:"power_toggle,omitempty"`
	// WakeDelaySec: jeda sampai TV siap menerima perintah setelah dinyalakan.
	WakeDelaySec int                 `json:"wake_delay_sec,omitempty"`
	Commands     map[string][]TvStep `json:"commands,omitempty"`
}

// TvStep adalah satu tombol / satu permintaan. Beberapa langkah dipakai untuk
// remote yang harus lewat menu Source.
type TvStep struct {
	Code   string `json:"code,omitempty"`
	Method string `json:"method,omitempty"`
	Url    string `json:"url,omitempty"`
	Body   string `json:"body,omitempty"`
	// DelayMs: jeda setelah langkah ini.
	DelayMs int `json:"delay_ms,omitempty"`
}
