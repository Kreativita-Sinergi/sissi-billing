-- ── Input HDMI per TV ─────────────────────────────────────────────────────
-- hdmi_inputs  : daftar input HDMI yang dilaporkan TV sendiri ([{id,label}]),
--                karena id input berbeda-beda per merek/model TV.
-- hdmi_input_id: input yang dipilih kasir untuk tombol "Mulai Main";
--                kosong = otomatis (input HDMI pertama).
ALTER TABLE devices ADD COLUMN IF NOT EXISTS hdmi_inputs JSONB NOT NULL DEFAULT '[]';
ALTER TABLE devices ADD COLUMN IF NOT EXISTS hdmi_input_id TEXT NOT NULL DEFAULT '';
