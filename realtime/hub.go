package realtime

import (
	"encoding/json"
	"log"
	"net/http"
	"sync"
	"time"

	"github.com/google/uuid"
	"github.com/gorilla/websocket"
)

const (
	writeWait  = 10 * time.Second
	pongWait   = 60 * time.Second
	pingPeriod = 25 * time.Second
)

// Message adalah amplop setiap pesan WebSocket: {"type": "...", "data": ...}.
type Message struct {
	Type string `json:"type"`
	Data any    `json:"data"`
}

var upgrader = websocket.Upgrader{
	ReadBufferSize:  1024,
	WriteBufferSize: 4096,
	// Klien adalah aplikasi Flutter di jaringan lokal, bukan halaman web
	// pihak ketiga; autentikasi tetap lewat token.
	CheckOrigin: func(*http.Request) bool { return true },
}

type client struct {
	conn     *websocket.Conn
	send     chan []byte
	deviceID uuid.UUID
	// tenantID: rental pemilik koneksi monitor kasir.
	tenantID uuid.UUID
	once     sync.Once
}

func (c *client) close() {
	c.once.Do(func() { close(c.send) })
}

// Hub menyimpan koneksi monitor kasir (admins, dikelompokkan per tenant) dan
// koneksi TV (devices). Satu TV hanya punya satu koneksi aktif; koneksi baru
// menggantikan yang lama.
type Hub struct {
	mu      sync.RWMutex
	admins  map[uuid.UUID]map[*client]struct{}
	devices map[uuid.UUID]*client

	// OnDeviceStatus dipanggil (di goroutine sendiri) saat TV tersambung
	// atau terputus.
	OnDeviceStatus func(deviceID uuid.UUID, online bool)
	// OnDeviceMessage dipanggil untuk setiap pesan teks dari TV.
	OnDeviceMessage func(deviceID uuid.UUID, msg Message)
}

func NewHub() *Hub {
	return &Hub{admins: map[uuid.UUID]map[*client]struct{}{}, devices: map[uuid.UUID]*client{}}
}

func encode(typ string, data any) []byte {
	b, err := json.Marshal(Message{Type: typ, Data: data})
	if err != nil {
		log.Printf("⚠️ realtime: gagal encode %s: %v", typ, err)
		return nil
	}
	return b
}

// ServeAdmin melayani monitor kasir milik tenantID; ia hanya menerima
// siaran untuk tenant itu.
func (h *Hub) ServeAdmin(w http.ResponseWriter, r *http.Request, tenantID uuid.UUID, hello any) {
	if tenantID == uuid.Nil {
		http.Error(w, "tenant tidak dikenal", http.StatusForbidden)
		return
	}
	conn, err := upgrader.Upgrade(w, r, nil)
	if err != nil {
		return
	}
	c := &client{conn: conn, send: make(chan []byte, 128), tenantID: tenantID}
	h.mu.Lock()
	if h.admins[tenantID] == nil {
		h.admins[tenantID] = map[*client]struct{}{}
	}
	h.admins[tenantID][c] = struct{}{}
	h.mu.Unlock()
	if hello != nil {
		c.send <- encode("hello", hello)
	}
	go h.writePump(c)
	h.readPump(c, func() {
		h.mu.Lock()
		delete(h.admins[tenantID], c)
		if len(h.admins[tenantID]) == 0 {
			delete(h.admins, tenantID)
		}
		h.mu.Unlock()
	})
}

func (h *Hub) ServeDevice(w http.ResponseWriter, r *http.Request, deviceID uuid.UUID, hello any) {
	conn, err := upgrader.Upgrade(w, r, nil)
	if err != nil {
		return
	}
	c := &client{conn: conn, send: make(chan []byte, 64), deviceID: deviceID}
	h.mu.Lock()
	if old, ok := h.devices[deviceID]; ok {
		old.close()
	}
	h.devices[deviceID] = c
	h.mu.Unlock()
	if hello != nil {
		c.send <- encode("state", hello)
	}
	if h.OnDeviceStatus != nil {
		go h.OnDeviceStatus(deviceID, true)
	}
	go h.writePump(c)
	h.readPump(c, func() {
		h.mu.Lock()
		current := h.devices[deviceID] == c
		if current {
			delete(h.devices, deviceID)
		}
		h.mu.Unlock()
		if current && h.OnDeviceStatus != nil {
			go h.OnDeviceStatus(deviceID, false)
		}
	})
}

func (h *Hub) readPump(c *client, onClose func()) {
	defer func() {
		onClose()
		c.close()
		_ = c.conn.Close()
	}()
	c.conn.SetReadLimit(8 << 10)
	_ = c.conn.SetReadDeadline(time.Now().Add(pongWait))
	c.conn.SetPongHandler(func(string) error {
		return c.conn.SetReadDeadline(time.Now().Add(pongWait))
	})
	for {
		_, data, err := c.conn.ReadMessage()
		if err != nil {
			return
		}
		_ = c.conn.SetReadDeadline(time.Now().Add(pongWait))
		if c.deviceID == uuid.Nil || h.OnDeviceMessage == nil {
			continue
		}
		var msg Message
		if json.Unmarshal(data, &msg) == nil && msg.Type != "" {
			h.OnDeviceMessage(c.deviceID, msg)
		}
	}
}

func (h *Hub) writePump(c *client) {
	ticker := time.NewTicker(pingPeriod)
	defer func() {
		ticker.Stop()
		_ = c.conn.Close()
	}()
	for {
		select {
		case msg, ok := <-c.send:
			_ = c.conn.SetWriteDeadline(time.Now().Add(writeWait))
			if !ok {
				_ = c.conn.WriteMessage(websocket.CloseMessage, []byte{})
				return
			}
			if err := c.conn.WriteMessage(websocket.TextMessage, msg); err != nil {
				return
			}
		case <-ticker.C:
			_ = c.conn.SetWriteDeadline(time.Now().Add(writeWait))
			if err := c.conn.WriteMessage(websocket.PingMessage, nil); err != nil {
				return
			}
		}
	}
}

// trySend tidak pernah memblokir: klien yang terlalu lambat kehilangan pesan
// (layar akan disinkronkan lagi oleh snapshot berikutnya).
func trySend(c *client, b []byte) (sent bool) {
	defer func() {
		if recover() != nil {
			sent = false
		}
	}()
	select {
	case c.send <- b:
		return true
	default:
		return false
	}
}

// BroadcastAdmins mengirim ke semua monitor kasir milik tenantID saja.
func (h *Hub) BroadcastAdmins(tenantID uuid.UUID, typ string, data any) {
	if tenantID == uuid.Nil {
		return
	}
	b := encode(typ, data)
	if b == nil {
		return
	}
	h.mu.RLock()
	defer h.mu.RUnlock()
	for c := range h.admins[tenantID] {
		trySend(c, b)
	}
}

func (h *Hub) SendDevice(deviceID uuid.UUID, typ string, data any) bool {
	b := encode(typ, data)
	if b == nil {
		return false
	}
	h.mu.RLock()
	c, ok := h.devices[deviceID]
	h.mu.RUnlock()
	return ok && trySend(c, b)
}

// DisconnectDevice memutus koneksi TV (mis. saat perangkat dihapus).
func (h *Hub) DisconnectDevice(deviceID uuid.UUID) {
	h.mu.RLock()
	c, ok := h.devices[deviceID]
	h.mu.RUnlock()
	if ok {
		c.close()
	}
}

func (h *Hub) IsOnline(deviceID uuid.UUID) bool {
	h.mu.RLock()
	defer h.mu.RUnlock()
	_, ok := h.devices[deviceID]
	return ok
}

// DisconnectTenant memutus semua monitor kasir milik tenantID (mis. saat
// rental dinonaktifkan Admin Sissi). Monitor yang menyambung ulang ditolak
// middleware karena rentalnya sudah tidak aktif.
func (h *Hub) DisconnectTenant(tenantID uuid.UUID) int {
	h.mu.RLock()
	clients := make([]*client, 0, len(h.admins[tenantID]))
	for c := range h.admins[tenantID] {
		clients = append(clients, c)
	}
	h.mu.RUnlock()
	for _, c := range clients {
		c.close()
	}
	return len(clients)
}

// AdminCount: jumlah monitor kasir yang tersambung untuk tenantID.
func (h *Hub) AdminCount(tenantID uuid.UUID) int {
	h.mu.RLock()
	defer h.mu.RUnlock()
	return len(h.admins[tenantID])
}

// OnlineDevices: id semua TV yang sedang tersambung (semua rental).
func (h *Hub) OnlineDevices() []uuid.UUID {
	h.mu.RLock()
	defer h.mu.RUnlock()
	out := make([]uuid.UUID, 0, len(h.devices))
	for id := range h.devices {
		out = append(out, id)
	}
	return out
}
