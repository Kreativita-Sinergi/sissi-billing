// seed-demo mengisi riwayat transaksi 14 hari terakhir supaya dashboard dan
// laporan bisa dicoba tanpa menunggu data sungguhan. Jangan dijalankan di
// database produksi.
//
//	go run ./cmd/seed-demo
package main

import (
	"context"
	"fmt"
	"log"
	"math/rand/v2"
	"time"

	"sissi-billing/config"
	"sissi-billing/entity"
	"sissi-billing/helper"
	"sissi-billing/seeder"

	"github.com/google/uuid"
	"github.com/joho/godotenv"
)

type station struct {
	id    uuid.UUID
	name  string
	price int64
}

type product struct {
	id    uuid.UUID
	name  string
	price int64
}

func main() {
	_ = godotenv.Load(".env")
	ctx := context.Background()
	db := config.SetupDatabase()
	defer db.Close()
	seeder.Run(ctx, db)
	// Data demo masuk ke tenant bawaan.
	tenant := entity.DefaultTenantID

	var stations []station
	rows, err := db.Query(ctx, `SELECT s.id, s.name, r.price_per_hour FROM stations s JOIN rate_plans r ON r.id = s.rate_plan_id
		WHERE s.tenant_id=$1 AND s.deleted_at IS NULL`, tenant)
	if err != nil {
		log.Fatal(err)
	}
	for rows.Next() {
		var s station
		_ = rows.Scan(&s.id, &s.name, &s.price)
		stations = append(stations, s)
	}
	rows.Close()

	var products []product
	rows, err = db.Query(ctx, `SELECT id, name, price FROM products WHERE tenant_id=$1 AND deleted_at IS NULL`, tenant)
	if err != nil {
		log.Fatal(err)
	}
	for rows.Next() {
		var p product
		_ = rows.Scan(&p.id, &p.name, &p.price)
		products = append(products, p)
	}
	rows.Close()

	var cashierID uuid.UUID
	var cashierName string
	_ = db.QueryRow(ctx, `SELECT id, name FROM users WHERE tenant_id=$1 AND role='kasir' LIMIT 1`, tenant).Scan(&cashierID, &cashierName)

	methods := []string{"cash", "cash", "cash", "qris", "qris", "transfer"}
	names := []string{"", "", "Budi", "Andi", "Rizky", "Dimas", "Fajar", "Bayu", "Reza", "Tono"}
	today := time.Now()
	start := time.Date(today.Year(), today.Month(), today.Day(), 0, 0, 0, 0, today.Location()).AddDate(0, 0, -14)
	count := 0

	for day := 0; day <= 14; day++ {
		date := start.AddDate(0, 0, day)
		weekend := date.Weekday() == time.Saturday || date.Weekday() == time.Sunday
		perDay := 14 + rand.IntN(10)
		if weekend {
			perDay += 12
		}
		for i := 0; i < perDay; i++ {
			// Ramai sore sampai malam.
			hour := []int{10, 11, 13, 14, 15, 16, 16, 17, 18, 19, 19, 20, 20, 21, 21, 22}[rand.IntN(16)]
			startedAt := date.Add(time.Duration(hour)*time.Hour + time.Duration(rand.IntN(60))*time.Minute)
			st := stations[rand.IntN(len(stations))]
			minutes := []int{30, 45, 60, 60, 90, 120, 120, 180, 240}[rand.IntN(9)]
			played := int64(minutes * 60)
			endedAt := startedAt.Add(time.Duration(played) * time.Second)
			if endedAt.After(today) {
				continue
			}
			rental := helper.RentalAmount(played, st.price, 30, 5)
			mode := "open"
			pkgName := ""
			if rand.IntN(2) == 0 && minutes >= 60 {
				mode, pkgName = "package", fmt.Sprintf("%d Jam", minutes/60)
				rental = rental * 92 / 100 / 100 * 100
			}

			tx, err := db.Begin(ctx)
			if err != nil {
				log.Fatal(err)
			}
			suffix := uuid.NewString()[:4]
			number := fmt.Sprintf("SS-%s-D%03d%s", startedAt.Format("20060102"), i+1, suffix)
			var sid uuid.UUID
			if err := tx.QueryRow(ctx, `INSERT INTO sessions (tenant_id, number, station_id, billing_mode, status, customer_name, price_per_hour,
				booked_minutes, booked_amount, rental_amount, started_at, ended_at, package_name, created_by, created_at)
				VALUES ($12,$1,$2,$3,'paid',$4,$5,$6,$7,$7,$8,$9,$10,$11,$8) RETURNING id`,
				number, st.id, mode, names[rand.IntN(len(names))], st.price, minutes, rental, startedAt, endedAt, pkgName, cashierID, tenant).Scan(&sid); err != nil {
				log.Fatal(err)
			}
			var fnb int64
			type line struct {
				p   product
				qty int
			}
			var lines []line
			for n := rand.IntN(4); n > 0; n-- {
				p := products[rand.IntN(len(products))]
				q := 1 + rand.IntN(2)
				fnb += p.price * int64(q)
				lines = append(lines, line{p, q})
			}
			total := rental + fnb
			method := methods[rand.IntN(len(methods))]
			paid := total
			if method == "cash" {
				paid = helper.CeilTo(total, 10000)
			}
			trxNumber := fmt.Sprintf("TRX-%s-D%03d%s", startedAt.Format("20060102"), i+1, suffix)
			var tid uuid.UUID
			if err := tx.QueryRow(ctx, `INSERT INTO transactions (tenant_id, number, session_id, station_name, rental_amount, fnb_amount, total, paid,
				change_amount, payment_method, play_seconds, cashier_id, cashier_name, created_at)
				VALUES ($14,$1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13) RETURNING id`,
				trxNumber, sid, st.name, rental, fnb, total, paid, paid-total, method, played, cashierID, cashierName, endedAt, tenant).Scan(&tid); err != nil {
				log.Fatal(err)
			}
			_, _ = tx.Exec(ctx, `INSERT INTO transaction_items (tenant_id, transaction_id, kind, name, qty, price, subtotal)
				VALUES ($4,$1,'rental',$2,1,$3,$3)`, tid, "Sewa "+st.name, rental, tenant)
			for _, l := range lines {
				_, _ = tx.Exec(ctx, `INSERT INTO transaction_items (tenant_id, transaction_id, kind, product_id, name, qty, price, subtotal)
					VALUES ($7,$1,'product',$2,$3,$4,$5,$6)`, tid, l.p.id, l.p.name, l.qty, l.p.price, l.p.price*int64(l.qty), tenant)
			}
			_, _ = tx.Exec(ctx, `INSERT INTO session_events (tenant_id, session_id, station_id, type, message, user_name, created_at)
				VALUES ($6,$1,$2,'start','Sesi dimulai',$3,$4), ($6,$1,$2,'paid','Lunas',$3,$5)`, sid, st.id, cashierName, startedAt, endedAt, tenant)
			if err := tx.Commit(ctx); err != nil {
				log.Fatal(err)
			}
			count++
		}
	}
	log.Printf("✅ %d transaksi demo dibuat untuk 14 hari terakhir + hari ini", count)
}
