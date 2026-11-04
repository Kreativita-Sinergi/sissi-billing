package routes

import (
	"context"
	"net/http"
	"net/http/httptest"
	"testing"

	"sissi-billing/repository"
	"sissi-billing/service"

	"github.com/google/uuid"
)

// Server lokal (database sendiri) mengirim data ke server cloud (database lain)
// lewat HTTP sungguhan; rental di cloud menjadi mirror read-only.
func TestCloudSyncLocalToCloud(t *testing.T) {
	local := newHTTPEnvDB(t, "sissi_billing_test_sync_local")
	cloud := newHTTPEnvDB(t, "sissi_billing_test_sync_cloud")
	cloudSrv := httptest.NewServer(cloud.r)
	t.Cleanup(cloudSrv.Close)

	// ── Cloud: pemilik mendaftar rental & membuat kunci sinkron ──
	var reg loginOut
	cloud.ok(http.MethodPost, "/auth/register", "", map[string]string{
		"business_name": "Rental Budi", "name": "Budi", "email": "budi@example.com", "phone": "081234567890", "password": "rahasia123",
	}, &reg)
	var key struct {
		SyncKey string `json:"sync_key"`
	}
	cloud.ok(http.MethodPost, "/sync/key", reg.Token, nil, &key)
	if len(key.SyncKey) < 20 {
		t.Fatalf("kunci terlalu pendek: %q", key.SyncKey)
	}
	// Kunci salah ditolak.
	cloud.want(http.MethodPost, "/sync/ping", "", nil, http.StatusUnauthorized, "")

	// ── Lokal: pemilik (admin bawaan) menyambungkan server ini ──
	owner := local.login("admin", "admin123")
	// Kunci salah → gagal tersambung.
	local.want(http.MethodPost, "/sync/connect", owner.Token, map[string]string{"cloud_url": cloudSrv.URL, "sync_key": "salah"},
		http.StatusBadRequest, "")
	var status struct {
		Local struct {
			Enabled bool  `json:"enabled"`
			Pending int64 `json:"pending"`
			Online  bool  `json:"online"`
		} `json:"local"`
		Cloud struct {
			Linked bool `json:"linked"`
			Mirror bool `json:"mirror"`
		} `json:"cloud"`
	}
	local.ok(http.MethodPost, "/sync/connect", owner.Token, map[string]string{"cloud_url": cloudSrv.URL, "sync_key": key.SyncKey}, &status)
	if !status.Local.Enabled || status.Local.Pending < 20 {
		t.Fatalf("snapshot tidak masuk antrean: %+v", status.Local)
	}

	syncSvc := service.NewSyncService(repository.NewTxManager(local.db), repository.NewSyncRepository(local.db),
		repository.NewTenantRepository(local.db), nil)
	service.SetSyncHTTPClient(syncSvc, cloudSrv.Client())
	drain := func() {
		t.Helper()
		for i := 0; i < 20; i++ {
			n, err := syncSvc.PushOnce(context.Background())
			if err != nil {
				t.Fatal(err)
			}
			if n == 0 {
				return
			}
		}
		t.Fatal("antrean tidak pernah habis")
	}
	drain()
	if n := local.count(`SELECT COUNT(*) FROM sync_outbox`); n != 0 {
		t.Fatalf("antrean masih %d", n)
	}
	tid := reg.Tenant.Id
	if n := cloud.count(`SELECT COUNT(*) FROM stations WHERE tenant_id=$1`, tid); n != 8 {
		t.Fatalf("stasiun di cloud = %d, ingin 8 (salinan dari lokal)", n)
	}
	if n := cloud.count(`SELECT COUNT(*) FROM tenants WHERE id=$1 AND sync_mode='mirror'`, tid); n != 1 {
		t.Fatal("rental di cloud harus menjadi mirror")
	}

	// ── Lokal: main + bayar → muncul di cloud ──
	station := local.uuidOf(`SELECT id FROM stations WHERE code='TV01'`)
	var started struct {
		Session struct {
			Id uuid.UUID `json:"id"`
		} `json:"session"`
	}
	local.ok(http.MethodPost, "/stations/"+station.String()+"/start", owner.Token, map[string]any{"billing_mode": "open"}, &started)
	local.ok(http.MethodPost, "/sessions/"+started.Session.Id.String()+"/checkout", owner.Token,
		map[string]any{"payment_method": "cash", "paid": 100000}, nil)
	drain()
	if n := cloud.count(`SELECT COUNT(*) FROM transactions WHERE tenant_id=$1 AND session_id=$2`, tid, started.Session.Id); n != 1 {
		t.Fatal("transaksi dari lokal tidak sampai di cloud")
	}
	// Akun lokal tidak ikut ke cloud; kolom akun dikosongkan.
	if n := cloud.count(`SELECT COUNT(*) FROM transactions WHERE tenant_id=$1 AND cashier_id IS NOT NULL`, tid); n != 0 {
		t.Fatal("cashier_id lokal tidak boleh dibawa ke cloud")
	}

	// Hapus di lokal → terhapus di cloud.
	product := local.uuidOf(`SELECT id FROM products WHERE name='Pop Ice'`)
	local.ok(http.MethodDelete, "/products/"+product.String(), owner.Token, nil, nil)
	drain()
	if n := cloud.count(`SELECT COUNT(*) FROM products WHERE id=$1 AND deleted_at IS NULL`, product); n != 0 {
		t.Fatal("produk yang dihapus di lokal masih aktif di cloud")
	}

	// ── Cloud: pemilik hanya bisa memantau ──
	var stations []struct {
		Code string `json:"code"`
	}
	cloud.ok(http.MethodGet, "/stations", reg.Token, nil, &stations)
	if len(stations) != 8 {
		t.Fatalf("pemilik di cloud melihat %d stasiun", len(stations))
	}
	cloud.want(http.MethodPost, "/stations/"+station.String()+"/start", reg.Token, map[string]any{"billing_mode": "open"},
		http.StatusConflict, "MIRROR_READ_ONLY")
	cloud.ok(http.MethodGet, "/sync/status", reg.Token, nil, &status)
	if !status.Cloud.Linked || !status.Cloud.Mirror {
		t.Fatalf("status cloud salah: %+v", status.Cloud)
	}

	// Putus di cloud: kunci lama ditolak dan rental bisa diubah lagi.
	cloud.ok(http.MethodPost, "/sync/unlink", reg.Token, nil, nil)
	if _, err := syncSvc.PushOnce(context.Background()); err != nil {
		t.Fatal(err) // antrean kosong: tidak ada kiriman
	}
	cloud.want(http.MethodPost, "/sync/ping", "", nil, http.StatusUnauthorized, "")
	if n := cloud.count(`SELECT COUNT(*) FROM tenants WHERE id=$1 AND sync_mode='none'`, tid); n != 1 {
		t.Fatal("rental harus kembali ke mode biasa setelah diputus")
	}
	// Lokal memutus dirinya sendiri: trigger tidak mencatat lagi.
	local.ok(http.MethodPost, "/sync/disconnect", owner.Token, nil, nil)
	local.ok(http.MethodPost, "/stations/"+station.String()+"/start", owner.Token, map[string]any{"billing_mode": "open"}, nil)
	if n := local.count(`SELECT COUNT(*) FROM sync_outbox`); n != 0 {
		t.Fatalf("antrean terisi padahal sinkron mati: %d", n)
	}
}
