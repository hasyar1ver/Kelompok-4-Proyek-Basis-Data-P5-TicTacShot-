-- ============================================================
-- Tic Tac Shot - Export database lengkap (skema, trigger, role, data)
-- Langkah: (1) jalankan 01_create_database.sql pada database postgres,
-- (2) sambungkan ke tic_tac_shot, (3) jalankan berkas ini (Alt+X di DBeaver).
-- ============================================================

-- ============================================================
-- Tic Tac Shot - Fase 3 : File 02 - CREATE TABLE dan INDEX
-- Jalankan pada database tic_tac_shot (Execute Script: Alt+X)
-- Urutan tabel mengikuti dependensi FK (tabel induk lebih dulu)
-- ============================================================

-- 1. KLIEN
CREATE TABLE klien (
    id_klien    VARCHAR(10)  PRIMARY KEY,
    nama        VARCHAR(100) NOT NULL,
    kategori    VARCHAR(30)  NOT NULL DEFAULT 'Fakultas/Sekolah',
    no_telepon  VARCHAR(15)  NOT NULL,
    email       VARCHAR(100),
    CONSTRAINT uq_klien_email    UNIQUE (email),
    CONSTRAINT chk_klien_kategori CHECK (kategori IN
        ('Fakultas/Sekolah', 'Organisasi Mahasiswa', 'Mitra Venue', 'Perorangan')),
    CONSTRAINT chk_klien_telepon CHECK (no_telepon ~ '^\+?[0-9]{10,14}$')
);

-- 2. LAYANAN (superclass)
CREATE TABLE layanan (
    id_layanan    VARCHAR(10)  PRIMARY KEY,
    nama_layanan  VARCHAR(100) NOT NULL,
    tipe_layanan  VARCHAR(10)  NOT NULL,
    CONSTRAINT chk_layanan_tipe CHECK (tipe_layanan IN ('Event', 'Fotobox', 'Studio'))
);

-- 3. LAYANAN_EVENT (subclass)
CREATE TABLE layanan_event (
    id_layanan    VARCHAR(10)  PRIMARY KEY,
    jenis_booth   VARCHAR(50)  NOT NULL,
    butuh_armada  BOOLEAN      NOT NULL DEFAULT TRUE,
    CONSTRAINT fk_layanan_event FOREIGN KEY (id_layanan)
        REFERENCES layanan (id_layanan) ON UPDATE CASCADE ON DELETE CASCADE
);

-- 4. GERAI_FOTOBOX (subclass)
CREATE TABLE gerai_fotobox (
    id_layanan       VARCHAR(10)  PRIMARY KEY,
    lokasi_gerai     VARCHAR(150) NOT NULL,
    jam_operasional  VARCHAR(50)  NOT NULL,
    CONSTRAINT fk_gerai_fotobox FOREIGN KEY (id_layanan)
        REFERENCES layanan (id_layanan) ON UPDATE CASCADE ON DELETE CASCADE
);

-- 5. STUDIO_FOTO (subclass)
CREATE TABLE studio_foto (
    id_layanan             VARCHAR(10)  PRIMARY KEY,
    kapasitas_slot_harian  INT          NOT NULL,
    tipe_latar             VARCHAR(50)  NOT NULL,
    CONSTRAINT chk_studio_kapasitas CHECK (kapasitas_slot_harian > 0),
    CONSTRAINT fk_studio_foto FOREIGN KEY (id_layanan)
        REFERENCES layanan (id_layanan) ON UPDATE CASCADE ON DELETE CASCADE
);

-- 6. PAKET
CREATE TABLE paket (
    id_paket     VARCHAR(10)   PRIMARY KEY,
    nama_paket   VARCHAR(30)   NOT NULL,
    harga        DECIMAL(12,2) NOT NULL,
    durasi_jam   DECIMAL(3,1)  NOT NULL,
    CONSTRAINT uq_paket_nama   UNIQUE (nama_paket),
    CONSTRAINT chk_paket_harga CHECK (harga > 0),
    CONSTRAINT chk_paket_durasi CHECK (durasi_jam > 0 AND durasi_jam <= 24)
);

-- 7. ITEM_PAKET (entitas lemah dari PAKET)
CREATE TABLE item_paket (
    id_paket   VARCHAR(10)  NOT NULL,
    nama_item  VARCHAR(50)  NOT NULL,
    jumlah     INT          NOT NULL DEFAULT 1,
    PRIMARY KEY (id_paket, nama_item),
    CONSTRAINT chk_item_jumlah CHECK (jumlah > 0),
    CONSTRAINT fk_item_paket FOREIGN KEY (id_paket)
        REFERENCES paket (id_paket) ON UPDATE CASCADE ON DELETE CASCADE
);

-- 8. TARIF_BAGI_HASIL (data temporal: ada masa berlaku)
CREATE TABLE tarif_bagi_hasil (
    id_tarif        VARCHAR(10)   PRIMARY KEY,
    sesi_min        INT           NOT NULL,
    sesi_max        INT,
    tarif_per_sesi  DECIMAL(10,2) NOT NULL,
    berlaku_mulai   DATE          NOT NULL,
    berlaku_sampai  DATE,
    CONSTRAINT uq_tarif_rentang UNIQUE (sesi_min, berlaku_mulai),
    CONSTRAINT chk_tarif_sesi_min CHECK (sesi_min >= 0),
    CONSTRAINT chk_tarif_sesi_max CHECK (sesi_max IS NULL OR sesi_max >= sesi_min),
    CONSTRAINT chk_tarif_nilai CHECK (tarif_per_sesi > 0),
    CONSTRAINT chk_tarif_masa CHECK (berlaku_sampai IS NULL OR berlaku_sampai >= berlaku_mulai)
);

-- 9. STAF (superclass, memiliki relasi rekursif id_pengawas)
CREATE TABLE staf (
    id_staf      VARCHAR(10)  PRIMARY KEY,
    nama         VARCHAR(100) NOT NULL,
    no_telepon   VARCHAR(15)  NOT NULL,
    jenis_staf   VARCHAR(10)  NOT NULL,
    id_pengawas  VARCHAR(10),
    CONSTRAINT chk_staf_jenis CHECK (jenis_staf IN ('Kru Tetap', 'Volunteer')),
    CONSTRAINT chk_staf_telepon CHECK (no_telepon ~ '^\+?[0-9]{10,14}$'),
    CONSTRAINT chk_staf_bukan_diri CHECK (id_pengawas IS NULL OR id_pengawas <> id_staf),
    CONSTRAINT fk_staf_pengawas FOREIGN KEY (id_pengawas)
        REFERENCES staf (id_staf) ON UPDATE CASCADE ON DELETE SET NULL
);

-- 10. KRU_TETAP (subclass)
CREATE TABLE kru_tetap (
    id_staf       VARCHAR(10)  PRIMARY KEY,
    divisi        VARCHAR(40)  NOT NULL,
    bidang_tugas  VARCHAR(100) NOT NULL,
    CONSTRAINT chk_kru_divisi CHECK (divisi IN
        ('BOD', 'Customer Care & Public Relation', 'Logistik & Operasional', 'Marketing')),
    CONSTRAINT fk_kru_tetap FOREIGN KEY (id_staf)
        REFERENCES staf (id_staf) ON UPDATE CASCADE ON DELETE CASCADE
);

-- 11. VOLUNTEER (subclass)
CREATE TABLE volunteer (
    id_staf        VARCHAR(10) PRIMARY KEY,
    tgl_bergabung  DATE        NOT NULL DEFAULT CURRENT_DATE,
    status_aktif   BOOLEAN     NOT NULL DEFAULT TRUE,
    CONSTRAINT fk_volunteer FOREIGN KEY (id_staf)
        REFERENCES staf (id_staf) ON UPDATE CASCADE ON DELETE CASCADE
);

-- 12. PERALATAN (termasuk armada)
CREATE TABLE peralatan (
    id_alat    VARCHAR(10)  PRIMARY KEY,
    nama_alat  VARCHAR(100) NOT NULL,
    kategori   VARCHAR(20)  NOT NULL,
    no_seri    VARCHAR(30)  NOT NULL,
    kondisi    VARCHAR(20)  NOT NULL DEFAULT 'Baik',
    CONSTRAINT uq_peralatan_no_seri UNIQUE (no_seri),
    CONSTRAINT chk_alat_kategori CHECK (kategori IN
        ('Photobox', 'Kamera', 'Printer', 'Jaringan', 'Pencahayaan', 'Armada')),
    CONSTRAINT chk_alat_kondisi CHECK (kondisi IN ('Baik', 'Perlu Servis', 'Rusak'))
);

-- 13. KONTRAK (entitas pusat)
CREATE TABLE kontrak (
    no_kontrak         VARCHAR(15)  PRIMARY KEY,
    id_klien           VARCHAR(10)  NOT NULL,
    id_layanan         VARCHAR(10)  NOT NULL,
    id_paket           VARCHAR(10),
    skema              VARCHAR(15)  NOT NULL,
    nama_event         VARCHAR(150) NOT NULL,
    tgl_event          DATE         NOT NULL,
    lokasi_venue       VARCHAR(150) NOT NULL,
    waktu_setup        TIME         NOT NULL,
    waktu_mulai        TIME         NOT NULL,
    waktu_selesai      TIME         NOT NULL,
    waktu_venue_tutup  TIME         NOT NULL,
    status_kini        VARCHAR(15)  NOT NULL DEFAULT 'Menunggu DP',
    CONSTRAINT chk_kontrak_skema CHECK (skema IN ('Sewa Langsung', 'Bagi Hasil')),
    CONSTRAINT chk_kontrak_status CHECK (status_kini IN
        ('Menunggu DP', 'Terkonfirmasi', 'Berlangsung', 'Selesai', 'Dibatalkan')),
    CONSTRAINT chk_kontrak_setup  CHECK (waktu_mulai >= waktu_setup + INTERVAL '60 minutes'),
    CONSTRAINT chk_kontrak_urutan CHECK (waktu_selesai > waktu_mulai),
    CONSTRAINT chk_kontrak_venue  CHECK (waktu_selesai <= waktu_venue_tutup),
    CONSTRAINT chk_kontrak_paket  CHECK (
        (skema = 'Sewa Langsung' AND id_paket IS NOT NULL) OR
        (skema = 'Bagi Hasil'    AND id_paket IS NULL)),
    CONSTRAINT fk_kontrak_klien FOREIGN KEY (id_klien)
        REFERENCES klien (id_klien) ON UPDATE CASCADE ON DELETE NO ACTION,
    CONSTRAINT fk_kontrak_layanan FOREIGN KEY (id_layanan)
        REFERENCES layanan (id_layanan) ON UPDATE CASCADE ON DELETE NO ACTION,
    CONSTRAINT fk_kontrak_paket FOREIGN KEY (id_paket)
        REFERENCES paket (id_paket) ON UPDATE CASCADE ON DELETE NO ACTION
);

-- 14. RIWAYAT_STATUS (entitas lemah, data temporal)
CREATE TABLE riwayat_status (
    no_kontrak       VARCHAR(15) NOT NULL,
    waktu_perubahan  TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status           VARCHAR(15) NOT NULL,
    PRIMARY KEY (no_kontrak, waktu_perubahan),
    CONSTRAINT chk_riwayat_status CHECK (status IN
        ('Menunggu DP', 'Terkonfirmasi', 'Berlangsung', 'Selesai', 'Dibatalkan')),
    CONSTRAINT fk_riwayat_kontrak FOREIGN KEY (no_kontrak)
        REFERENCES kontrak (no_kontrak) ON UPDATE CASCADE ON DELETE CASCADE
);

-- 15. KUSTOMISASI (entitas lemah)
CREATE TABLE kustomisasi (
    no_kontrak          VARCHAR(15)  NOT NULL,
    kode_desain         VARCHAR(10)  NOT NULL,
    id_desainer         VARCHAR(10)  NOT NULL,
    tema_warna          VARCHAR(50),
    file_url            VARCHAR(255),
    status_persetujuan  VARCHAR(10)  NOT NULL DEFAULT 'Draft',
    tgl_disetujui       DATE,
    PRIMARY KEY (no_kontrak, kode_desain),
    CONSTRAINT chk_kustom_status CHECK (status_persetujuan IN ('Draft', 'Revisi', 'Disetujui')),
    CONSTRAINT chk_kustom_tgl CHECK ((status_persetujuan = 'Disetujui') = (tgl_disetujui IS NOT NULL)),
    CONSTRAINT fk_kustom_kontrak FOREIGN KEY (no_kontrak)
        REFERENCES kontrak (no_kontrak) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_kustom_desainer FOREIGN KEY (id_desainer)
        REFERENCES staf (id_staf) ON UPDATE CASCADE ON DELETE NO ACTION
);

-- 16. PEMBAYARAN (entitas lemah)
CREATE TABLE pembayaran (
    no_kontrak       VARCHAR(15)   NOT NULL,
    no_bayar         VARCHAR(10)   NOT NULL,
    jenis            VARCHAR(15)   NOT NULL,
    jumlah           DECIMAL(12,2) NOT NULL,
    tgl_jatuh_tempo  DATE          NOT NULL,
    tgl_bayar        DATE,
    status           VARCHAR(15)   NOT NULL DEFAULT 'Belum Lunas',
    PRIMARY KEY (no_kontrak, no_bayar),
    CONSTRAINT chk_bayar_jenis  CHECK (jenis IN ('DP', 'Pelunasan', 'Komisi Mitra')),
    CONSTRAINT chk_bayar_jumlah CHECK (jumlah > 0),
    CONSTRAINT chk_bayar_status CHECK (status IN ('Belum Lunas', 'Lunas')),
    CONSTRAINT chk_bayar_tgl    CHECK ((status = 'Lunas') = (tgl_bayar IS NOT NULL)),
    CONSTRAINT fk_bayar_kontrak FOREIGN KEY (no_kontrak)
        REFERENCES kontrak (no_kontrak) ON UPDATE CASCADE ON DELETE CASCADE
);

-- 17. REKAP_SESI (entitas lemah, data temporal)
CREATE TABLE rekap_sesi (
    no_kontrak   VARCHAR(15) NOT NULL,
    no_rekap     VARCHAR(10) NOT NULL,
    id_tarif     VARCHAR(10),
    jumlah_sesi  INT         NOT NULL,
    waktu_catat  TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (no_kontrak, no_rekap),
    CONSTRAINT chk_rekap_sesi CHECK (jumlah_sesi >= 0),
    CONSTRAINT fk_rekap_kontrak FOREIGN KEY (no_kontrak)
        REFERENCES kontrak (no_kontrak) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_rekap_tarif FOREIGN KEY (id_tarif)
        REFERENCES tarif_bagi_hasil (id_tarif) ON UPDATE CASCADE ON DELETE NO ACTION
);

-- 18. PENUGASAN (hasil agregasi Staf-Kontrak)
CREATE TABLE penugasan (
    no_kontrak   VARCHAR(15) NOT NULL,
    id_staf      VARCHAR(10) NOT NULL,
    peran        VARCHAR(50) NOT NULL,
    jam_mulai    TIME        NOT NULL,
    jam_selesai  TIME        NOT NULL,
    PRIMARY KEY (no_kontrak, id_staf),
    CONSTRAINT chk_penugasan_jam CHECK (jam_selesai > jam_mulai),
    CONSTRAINT fk_penugasan_kontrak FOREIGN KEY (no_kontrak)
        REFERENCES kontrak (no_kontrak) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_penugasan_staf FOREIGN KEY (id_staf)
        REFERENCES staf (id_staf) ON UPDATE CASCADE ON DELETE NO ACTION
);

-- 19. PENUGASAN_ALAT (relasi "membawa": Penugasan - Peralatan)
CREATE TABLE penugasan_alat (
    no_kontrak  VARCHAR(15) NOT NULL,
    id_staf     VARCHAR(10) NOT NULL,
    id_alat     VARCHAR(10) NOT NULL,
    PRIMARY KEY (no_kontrak, id_staf, id_alat),
    CONSTRAINT fk_pa_penugasan FOREIGN KEY (no_kontrak, id_staf)
        REFERENCES penugasan (no_kontrak, id_staf) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_pa_alat FOREIGN KEY (id_alat)
        REFERENCES peralatan (id_alat) ON UPDATE CASCADE ON DELETE NO ACTION
);

-- ============================================================
-- INDEX (PostgreSQL otomatis membuat index untuk PK dan UNIQUE,
-- tetapi tidak untuk kolom FK, sehingga dibuat manual di sini)
-- ============================================================
CREATE INDEX idx_kontrak_klien       ON kontrak (id_klien);
CREATE INDEX idx_kontrak_layanan     ON kontrak (id_layanan);
CREATE INDEX idx_kontrak_paket       ON kontrak (id_paket);
CREATE INDEX idx_kontrak_tgl_status  ON kontrak (tgl_event, status_kini);
CREATE INDEX idx_kustomisasi_desainer ON kustomisasi (id_desainer);
CREATE INDEX idx_pembayaran_status_tempo ON pembayaran (status, tgl_jatuh_tempo);
CREATE INDEX idx_rekap_tarif         ON rekap_sesi (id_tarif);
CREATE INDEX idx_staf_pengawas       ON staf (id_pengawas);
CREATE INDEX idx_penugasan_staf      ON penugasan (id_staf);
CREATE INDEX idx_penugasan_alat_alat ON penugasan_alat (id_alat);

-- ============================================================
-- VIEW : rekap sesi terakhir per kontrak (dipakai query laporan)
-- ============================================================
CREATE VIEW v_rekap_akhir AS
SELECT r.no_kontrak, r.no_rekap, r.id_tarif, r.jumlah_sesi, r.waktu_catat
FROM rekap_sesi r
WHERE r.waktu_catat = (SELECT MAX(r2.waktu_catat)
                       FROM rekap_sesi r2
                       WHERE r2.no_kontrak = r.no_kontrak);

-- ============================================================
-- Tic Tac Shot - Fase 3 : File 03 - TRIGGER dan ROLE (keamanan)
-- Trigger menegakkan aturan bisnis lintas tabel dari Fase 1/2
-- yang tidak bisa ditangani CHECK pada satu tabel.
-- Membutuhkan PostgreSQL 11 ke atas.
-- ============================================================

-- A. Komisi mitra: jatuh tempo otomatis H+1 dari tgl_event
CREATE OR REPLACE FUNCTION fn_set_jatuh_tempo_h1() RETURNS TRIGGER AS $$
DECLARE
    v_tgl_event DATE;
    v_skema     VARCHAR(15);
BEGIN
    IF NEW.jenis = 'Komisi Mitra' THEN
        SELECT tgl_event, skema INTO v_tgl_event, v_skema
        FROM kontrak WHERE no_kontrak = NEW.no_kontrak;
        IF v_skema <> 'Bagi Hasil' THEN
            RAISE EXCEPTION 'Komisi Mitra hanya untuk kontrak skema Bagi Hasil (kontrak %).', NEW.no_kontrak;
        END IF;
        NEW.tgl_jatuh_tempo := v_tgl_event + 1;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_jatuh_tempo_h1
BEFORE INSERT OR UPDATE ON pembayaran
FOR EACH ROW EXECUTE FUNCTION fn_set_jatuh_tempo_h1();

-- B. Kustomisasi hanya boleh diproses jika DP lunas minimal 50% harga paket
CREATE OR REPLACE FUNCTION fn_cek_dp_kustomisasi() RETURNS TRIGGER AS $$
DECLARE
    v_skema VARCHAR(15);
    v_harga NUMERIC;
    v_dp    NUMERIC;
BEGIN
    SELECT k.skema, p.harga INTO v_skema, v_harga
    FROM kontrak k LEFT JOIN paket p ON p.id_paket = k.id_paket
    WHERE k.no_kontrak = NEW.no_kontrak;

    IF v_skema = 'Sewa Langsung' THEN
        SELECT COALESCE(SUM(jumlah), 0) INTO v_dp
        FROM pembayaran
        WHERE no_kontrak = NEW.no_kontrak AND jenis = 'DP' AND status = 'Lunas';
        IF v_dp < 0.5 * v_harga THEN
            RAISE EXCEPTION 'Kustomisasi ditolak: DP lunas % kurang dari 50%% harga paket % (kontrak %).',
                v_dp, v_harga, NEW.no_kontrak;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_cek_dp_kustomisasi
BEFORE INSERT ON kustomisasi
FOR EACH ROW EXECUTE FUNCTION fn_cek_dp_kustomisasi();

-- C. Satu alat/armada tidak boleh dipakai dua penugasan dengan jam bertumpuk
CREATE OR REPLACE FUNCTION fn_cek_bentrok_alat() RETURNS TRIGGER AS $$
DECLARE
    v_tgl     DATE;
    v_mulai   TIME;
    v_selesai TIME;
    v_bentrok INT;
BEGIN
    SELECT k.tgl_event, p.jam_mulai, p.jam_selesai INTO v_tgl, v_mulai, v_selesai
    FROM penugasan p JOIN kontrak k ON k.no_kontrak = p.no_kontrak
    WHERE p.no_kontrak = NEW.no_kontrak AND p.id_staf = NEW.id_staf;

    SELECT COUNT(*) INTO v_bentrok
    FROM penugasan_alat pa
    JOIN penugasan p2 ON p2.no_kontrak = pa.no_kontrak AND p2.id_staf = pa.id_staf
    JOIN kontrak k2   ON k2.no_kontrak = p2.no_kontrak
    WHERE pa.id_alat = NEW.id_alat
      AND k2.tgl_event = v_tgl
      AND k2.status_kini <> 'Dibatalkan'
      AND v_mulai < p2.jam_selesai
      AND v_selesai > p2.jam_mulai;

    IF v_bentrok > 0 THEN
        RAISE EXCEPTION 'Alat % sudah dialokasikan pada penugasan lain yang jamnya bertumpuk (tanggal %).',
            NEW.id_alat, v_tgl;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_cek_bentrok_alat
BEFORE INSERT ON penugasan_alat
FOR EACH ROW EXECUTE FUNCTION fn_cek_bentrok_alat();

-- D. Volunteer wajib punya pengawas yang berstatus Kru Tetap
CREATE OR REPLACE FUNCTION fn_cek_pengawas() RETURNS TRIGGER AS $$
DECLARE
    v_jenis VARCHAR(10);
BEGIN
    IF NEW.jenis_staf = 'Volunteer' THEN
        IF NEW.id_pengawas IS NULL THEN
            RAISE EXCEPTION 'Volunteer % wajib memiliki pengawas dari Kru Tetap.', NEW.id_staf;
        END IF;
        SELECT jenis_staf INTO v_jenis FROM staf WHERE id_staf = NEW.id_pengawas;
        IF v_jenis IS DISTINCT FROM 'Kru Tetap' THEN
            RAISE EXCEPTION 'Pengawas % bukan Kru Tetap.', NEW.id_pengawas;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_cek_pengawas
BEFORE INSERT OR UPDATE ON staf
FOR EACH ROW EXECUTE FUNCTION fn_cek_pengawas();

-- E. Perubahan status kontrak tercatat otomatis di RIWAYAT_STATUS
CREATE OR REPLACE FUNCTION fn_log_status_kontrak() RETURNS TRIGGER AS $$
BEGIN
    IF NEW.status_kini IS DISTINCT FROM OLD.status_kini THEN
        INSERT INTO riwayat_status (no_kontrak, waktu_perubahan, status)
        VALUES (NEW.no_kontrak, clock_timestamp(), NEW.status_kini);
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_log_status_kontrak
AFTER UPDATE OF status_kini ON kontrak
FOR EACH ROW EXECUTE FUNCTION fn_log_status_kontrak();

-- F. Subclass harus sesuai pembeda pada superclass (disjoint)
CREATE OR REPLACE FUNCTION fn_cek_subclass() RETURNS TRIGGER AS $$
DECLARE
    v_ada      VARCHAR(20);
    v_harapan  VARCHAR(20);
BEGIN
    IF TG_TABLE_NAME = 'kru_tetap' THEN
        SELECT jenis_staf INTO v_ada FROM staf WHERE id_staf = NEW.id_staf;
        v_harapan := 'Kru Tetap';
    ELSIF TG_TABLE_NAME = 'volunteer' THEN
        SELECT jenis_staf INTO v_ada FROM staf WHERE id_staf = NEW.id_staf;
        v_harapan := 'Volunteer';
    ELSE
        SELECT tipe_layanan INTO v_ada FROM layanan WHERE id_layanan = NEW.id_layanan;
        v_harapan := CASE TG_TABLE_NAME
                         WHEN 'layanan_event' THEN 'Event'
                         WHEN 'gerai_fotobox' THEN 'Fotobox'
                         ELSE 'Studio'
                     END;
    END IF;
    IF v_ada IS DISTINCT FROM v_harapan THEN
        RAISE EXCEPTION 'Data tidak sesuai: tabel % hanya untuk jenis %, sedangkan superclass bernilai %.',
            TG_TABLE_NAME, v_harapan, v_ada;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_sub_kru_tetap     BEFORE INSERT OR UPDATE ON kru_tetap
    FOR EACH ROW EXECUTE FUNCTION fn_cek_subclass();
CREATE TRIGGER trg_sub_volunteer     BEFORE INSERT OR UPDATE ON volunteer
    FOR EACH ROW EXECUTE FUNCTION fn_cek_subclass();
CREATE TRIGGER trg_sub_layanan_event BEFORE INSERT OR UPDATE ON layanan_event
    FOR EACH ROW EXECUTE FUNCTION fn_cek_subclass();
CREATE TRIGGER trg_sub_gerai_fotobox BEFORE INSERT OR UPDATE ON gerai_fotobox
    FOR EACH ROW EXECUTE FUNCTION fn_cek_subclass();
CREATE TRIGGER trg_sub_studio_foto   BEFORE INSERT OR UPDATE ON studio_foto
    FOR EACH ROW EXECUTE FUNCTION fn_cek_subclass();

-- ============================================================
-- KEAMANAN BERBASIS PERAN (sesuai Major User Views Fase 1)
-- Role dibuat bila belum ada, sehingga skrip aman dijalankan ulang
-- ============================================================
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_owner') THEN
        CREATE ROLE role_owner NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_operasional') THEN
        CREATE ROLE role_operasional NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_desainer') THEN
        CREATE ROLE role_desainer NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_relawan') THEN
        CREATE ROLE role_relawan NOLOGIN;
    END IF;
END
$$;

-- Owner: seluruh data
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO role_owner;

-- Operasional: melihat semua data, mengubah data operasional lapangan
GRANT SELECT ON ALL TABLES IN SCHEMA public TO role_operasional;
GRANT INSERT, UPDATE ON kontrak, riwayat_status, rekap_sesi, penugasan,
                        penugasan_alat, peralatan TO role_operasional;

-- Desainer: melihat kontrak/paket, mengelola kustomisasi frame
GRANT SELECT ON kontrak, klien, paket, item_paket, staf TO role_desainer;
GRANT SELECT, INSERT, UPDATE ON kustomisasi TO role_desainer;

-- Relawan: melihat tugasnya dan menginput rekap sesi
GRANT SELECT ON kontrak, penugasan, penugasan_alat, peralatan, staf TO role_relawan;
GRANT SELECT, INSERT ON rekap_sesi TO role_relawan;

-- ============================================================
-- Tic Tac Shot - Fase 3 : File 04 - INSERT data contoh
-- Jalankan SETELAH file 02 dan 03 (trigger ikut memvalidasi data).
-- Sumber data: harga/isi paket dari price list, tarif bagi hasil dan
-- struktur tim dari pemilik usaha; sisanya data simulasi.
-- Urutan insert mengikuti dependensi FK.
-- ============================================================

-- klien
INSERT INTO klien (id_klien, nama, kategori, no_telepon, email) VALUES
    ('KL-001', 'Sekolah Bisnis (SB) IPB', 'Fakultas/Sekolah', '081234560001', 'sb.ipb@example.com'),
    ('KL-002', 'SV Gizi IPB', 'Fakultas/Sekolah', '081234560002', 'sv.gizi@example.com'),
    ('KL-003', 'Sekolah Vokasi IPB', 'Fakultas/Sekolah', '081234560003', 'vokasi.ipb@example.com'),
    ('KL-004', 'Fakultas Peternakan (Fapet) IPB', 'Fakultas/Sekolah', '081234560004', 'fapet.ipb@example.com'),
    ('KL-005', 'Fakultas Ekonomi dan Manajemen (FEM) IPB', 'Fakultas/Sekolah', '081234560005', 'fem.ipb@example.com'),
    ('KL-006', 'PPKU IPB', 'Fakultas/Sekolah', '081234560006', 'ppku.ipb@example.com'),
    ('KL-007', 'Panitia Bazar Mahasiswa Dramaga', 'Organisasi Mahasiswa', '081234560007', 'bazar.dramaga@example.com'),
    ('KL-008', 'Kafe Mitra Dramaga', 'Mitra Venue', '081234560008', NULL),
    ('KL-009', 'Panitia Pensi Mahasiswa', 'Organisasi Mahasiswa', '081234560009', 'pensi.mhs@example.com');

-- layanan
INSERT INTO layanan (id_layanan, nama_layanan, tipe_layanan) VALUES
    ('LY-001', 'Photobox Event Wisuda', 'Event'),
    ('LY-002', 'Photobox Event Kampus', 'Event'),
    ('LY-003', 'Photobox Event Pensi', 'Event'),
    ('LY-004', 'Photobox Event Pernikahan', 'Event'),
    ('LY-005', 'Photobox Event Privat', 'Event'),
    ('LY-006', 'Gerai Photobox Kafe Mitra', 'Fotobox'),
    ('LY-007', 'Gerai Photobox Kampus Dramaga', 'Fotobox'),
    ('LY-008', 'Gerai Photobox Babakan Raya', 'Fotobox'),
    ('LY-009', 'Gerai Photobox Terminal Dramaga', 'Fotobox'),
    ('LY-010', 'Gerai Photobox Gerbang Kampus', 'Fotobox'),
    ('LY-011', 'Studio Foto Wisuda Individu', 'Studio'),
    ('LY-012', 'Studio Foto Wisuda Keluarga', 'Studio'),
    ('LY-013', 'Studio Foto Wisuda Kelompok', 'Studio'),
    ('LY-014', 'Studio Foto Wisuda Pasangan', 'Studio'),
    ('LY-015', 'Studio Foto Wisuda Fakultas', 'Studio');

-- layanan_event
INSERT INTO layanan_event (id_layanan, jenis_booth, butuh_armada) VALUES
    ('LY-001', 'Photobox Standar', TRUE),
    ('LY-002', 'Photobox Standar', TRUE),
    ('LY-003', 'Photobox Standar', TRUE),
    ('LY-004', 'Photobox Custom Frame', TRUE),
    ('LY-005', 'Photobox Custom Frame', FALSE);

-- gerai_fotobox
INSERT INTO gerai_fotobox (id_layanan, lokasi_gerai, jam_operasional) VALUES
    ('LY-006', 'Kafe Mitra, kawasan Dramaga', '10:00 - 22:00'),
    ('LY-007', 'Sekitar kampus IPB Dramaga', '09:00 - 21:00'),
    ('LY-008', 'Kawasan Babakan Raya, Dramaga', '10:00 - 21:00'),
    ('LY-009', 'Sekitar Terminal Dramaga', '09:00 - 20:00'),
    ('LY-010', 'Dekat gerbang kampus IPB Dramaga', '09:00 - 21:00');

-- studio_foto
INSERT INTO studio_foto (id_layanan, kapasitas_slot_harian, tipe_latar) VALUES
    ('LY-011', 12, 'Latar polos putih'),
    ('LY-012', 8, 'Latar toga dan bunga'),
    ('LY-013', 10, 'Latar polos abu-abu'),
    ('LY-014', 8, 'Latar bunga'),
    ('LY-015', 6, 'Latar logo fakultas');

-- paket
INSERT INTO paket (id_paket, nama_paket, harga, durasi_jam) VALUES
    ('PK-001', 'Gold', 2500000, 5.0),
    ('PK-002', 'Silver', 1500000, 3.5),
    ('PK-003', 'Bronze', 1000000, 2.0),
    ('PK-004', 'Reguler 4 Jam', 2000000, 4.0),
    ('PK-005', 'Reguler 6 Jam', 3000000, 6.0);

-- item_paket
INSERT INTO item_paket (id_paket, nama_item, jumlah) VALUES
    ('PK-001', 'Custom Frame', 1),
    ('PK-001', 'Custom Case', 1),
    ('PK-001', 'Background', 1),
    ('PK-001', 'Soft File', 1),
    ('PK-001', 'Unlimited Print', 1),
    ('PK-001', 'Gantungan Kunci', 25),
    ('PK-001', 'Frame Akrilik Mini', 25),
    ('PK-001', 'Frame Akrilik Plakat', 25),
    ('PK-001', 'Gift', 1),
    ('PK-001', 'Magnetic Paper', 25),
    ('PK-002', 'Custom Frame', 1),
    ('PK-002', 'Background', 1),
    ('PK-002', 'Soft File', 1),
    ('PK-002', 'Unlimited Print', 1),
    ('PK-002', 'Gantungan Kunci', 25),
    ('PK-002', 'Gift', 1),
    ('PK-002', 'Magnetic Paper', 25),
    ('PK-003', 'Custom Frame', 1),
    ('PK-003', 'Background', 1),
    ('PK-003', 'Soft File', 1),
    ('PK-003', 'Unlimited Print', 1),
    ('PK-003', 'Magnetic Paper', 15),
    ('PK-003', 'Gantungan Kunci', 10),
    ('PK-003', 'Gift', 1),
    ('PK-004', 'Custom Frame', 1),
    ('PK-004', 'Background', 1),
    ('PK-004', 'Soft File', 1),
    ('PK-004', 'Unlimited Print', 1),
    ('PK-005', 'Custom Frame', 1),
    ('PK-005', 'Background', 1),
    ('PK-005', 'Soft File', 1),
    ('PK-005', 'Unlimited Print', 1);

-- tarif_bagi_hasil
INSERT INTO tarif_bagi_hasil (id_tarif, sesi_min, sesi_max, tarif_per_sesi, berlaku_mulai, berlaku_sampai) VALUES
    ('TRF-01', 0, 15, 5000, '2026-08-01', NULL),
    ('TRF-02', 16, 25, 7500, '2026-08-01', NULL),
    ('TRF-03', 26, NULL, 10000, '2026-08-01', NULL),
    ('TRF-04', 0, 15, 4000, '2026-01-01', '2026-07-31'),
    ('TRF-05', 16, 25, 6000, '2026-01-01', '2026-07-31');

-- staf_kru
INSERT INTO staf (id_staf, nama, no_telepon, jenis_staf, id_pengawas) VALUES
    ('ST-001', 'Daru', '081234560101', 'Kru Tetap', NULL),
    ('ST-002', 'Sipa', '081234560102', 'Kru Tetap', NULL),
    ('ST-003', 'Laila', '081234560103', 'Kru Tetap', NULL),
    ('ST-004', 'Kiyu', '081234560104', 'Kru Tetap', NULL),
    ('ST-005', 'Sultan', '081234560105', 'Kru Tetap', NULL),
    ('ST-006', 'Nopal', '081234560106', 'Kru Tetap', NULL),
    ('ST-007', 'Aqil', '081234560107', 'Kru Tetap', NULL);

-- kru_tetap
INSERT INTO kru_tetap (id_staf, divisi, bidang_tugas) VALUES
    ('ST-001', 'BOD', 'General Manager'),
    ('ST-002', 'BOD', 'Legal'),
    ('ST-003', 'BOD', 'Bendahara'),
    ('ST-004', 'Logistik & Operasional', 'Chief Operating Officer'),
    ('ST-005', 'Marketing', 'Chief Marketing Officer'),
    ('ST-006', 'Customer Care & Public Relation', 'Staff Customer Care'),
    ('ST-007', 'Marketing', 'Staff Konten Kreator, Editing, dan Publikasi');

-- staf_vol
INSERT INTO staf (id_staf, nama, no_telepon, jenis_staf, id_pengawas) VALUES
    ('VL-001', 'Rafi', '081234560201', 'Volunteer', 'ST-001'),
    ('VL-002', 'Dinda', '081234560202', 'Volunteer', 'ST-001'),
    ('VL-003', 'Bayu', '081234560203', 'Volunteer', 'ST-001'),
    ('VL-004', 'Maya', '081234560204', 'Volunteer', 'ST-004'),
    ('VL-005', 'Fikri', '081234560205', 'Volunteer', 'ST-004');

-- volunteer
INSERT INTO volunteer (id_staf, tgl_bergabung, status_aktif) VALUES
    ('VL-001', '2026-08-10', TRUE),
    ('VL-002', '2026-08-10', TRUE),
    ('VL-003', '2026-09-01', TRUE),
    ('VL-004', '2026-09-15', TRUE),
    ('VL-005', '2026-10-01', TRUE);

-- peralatan
INSERT INTO peralatan (id_alat, nama_alat, kategori, no_seri, kondisi) VALUES
    ('ALT-001', 'Unit Photobox 1', 'Photobox', 'TT-PBX-001', 'Baik'),
    ('ALT-002', 'Kamera Mirrorless 1', 'Kamera', 'TT-KMR-001', 'Baik'),
    ('ALT-003', 'Printer Foto Thermal 1', 'Printer', 'TT-PRN-001', 'Baik'),
    ('ALT-004', 'Modem WiFi 4G 1', 'Jaringan', 'TT-MDM-001', 'Baik'),
    ('ALT-005', 'Lampu LED Studio 1', 'Pencahayaan', 'TT-LMP-001', 'Baik'),
    ('ALT-006', 'Mobil Operasional', 'Armada', 'F 1234 TT', 'Baik'),
    ('ALT-007', 'Printer Foto Thermal 2 (cadangan)', 'Printer', 'TT-PRN-002', 'Perlu Servis');

-- kontrak
INSERT INTO kontrak (no_kontrak, id_klien, id_layanan, id_paket, skema, nama_event, tgl_event, lokasi_venue, waktu_setup, waktu_mulai, waktu_selesai, waktu_venue_tutup, status_kini) VALUES
    ('KTR-2026-001', 'KL-001', 'LY-002', 'PK-005', 'Sewa Langsung', 'Dies Natalis Sekolah Bisnis', '2026-08-16', 'Auditorium Sekolah Bisnis IPB', '07:30:00', '09:00:00', '15:00:00', '15:30:00', 'Selesai'),
    ('KTR-2026-002', 'KL-007', 'LY-002', NULL, 'Bagi Hasil', 'Bazar Mahasiswa Dramaga', '2026-08-29', 'Area Kampus IPB Dramaga', '13:00:00', '15:00:00', '20:00:00', '20:30:00', 'Selesai'),
    ('KTR-2026-003', 'KL-002', 'LY-002', 'PK-004', 'Sewa Langsung', 'Seminar Gizi SV', '2026-09-06', 'Aula Sekolah Vokasi IPB', '07:30:00', '09:00:00', '13:00:00', '14:00:00', 'Selesai'),
    ('KTR-2026-004', 'KL-003', 'LY-001', 'PK-001', 'Sewa Langsung', 'Wisuda IPB Periode September', '2026-09-20', 'Graha Widya Wisuda IPB', '06:30:00', '08:00:00', '13:00:00', '13:30:00', 'Selesai'),
    ('KTR-2026-005', 'KL-008', 'LY-006', NULL, 'Bagi Hasil', 'Live Music Night', '2026-09-26', 'Kafe Mitra Dramaga', '16:00:00', '18:00:00', '22:00:00', '22:15:00', 'Selesai'),
    ('KTR-2026-006', 'KL-004', 'LY-002', 'PK-004', 'Sewa Langsung', 'Fapet Fair 2026', '2026-10-10', 'Fakultas Peternakan IPB', '12:30:00', '14:00:00', '18:00:00', '18:30:00', 'Selesai'),
    ('KTR-2026-007', 'KL-009', 'LY-003', NULL, 'Bagi Hasil', 'Pensi Mahasiswa', '2026-10-17', 'Lapangan Terbuka Kampus IPB Dramaga', '11:00:00', '13:00:00', '18:00:00', '18:30:00', 'Selesai'),
    ('KTR-2026-008', 'KL-005', 'LY-002', 'PK-002', 'Sewa Langsung', 'FEM Fest 2026', '2026-10-24', 'Gedung FEM IPB', '09:00:00', '10:30:00', '14:00:00', '14:15:00', 'Selesai'),
    ('KTR-2026-009', 'KL-006', 'LY-002', 'PK-005', 'Sewa Langsung', 'Malam Keakraban Mahasiswa PPKU', '2026-11-07', 'Gedung PPKU IPB', '11:30:00', '13:00:00', '19:00:00', '19:15:00', 'Selesai'),
    ('KTR-2026-010', 'KL-007', 'LY-002', NULL, 'Bagi Hasil', 'Bazar Akhir Tahun', '2026-11-08', 'Area Kampus IPB Dramaga', '12:00:00', '14:00:00', '21:00:00', '21:30:00', 'Selesai'),
    ('KTR-2026-011', 'KL-003', 'LY-001', 'PK-001', 'Sewa Langsung', 'Wisuda IPB Periode November', '2026-11-28', 'Graha Widya Wisuda IPB', '06:30:00', '08:00:00', '13:00:00', '13:30:00', 'Terkonfirmasi');

-- riwayat_status
INSERT INTO riwayat_status (no_kontrak, waktu_perubahan, status) VALUES
    ('KTR-2026-001', '2026-07-26 10:00:00', 'Menunggu DP'),
    ('KTR-2026-001', '2026-08-02 14:30:00', 'Terkonfirmasi'),
    ('KTR-2026-001', '2026-08-16 09:00:00', 'Berlangsung'),
    ('KTR-2026-001', '2026-08-16 15:00:00', 'Selesai'),
    ('KTR-2026-002', '2026-08-15 11:00:00', 'Terkonfirmasi'),
    ('KTR-2026-002', '2026-08-29 15:00:00', 'Berlangsung'),
    ('KTR-2026-002', '2026-08-29 20:00:00', 'Selesai'),
    ('KTR-2026-003', '2026-08-16 10:00:00', 'Menunggu DP'),
    ('KTR-2026-003', '2026-08-23 14:30:00', 'Terkonfirmasi'),
    ('KTR-2026-003', '2026-09-06 09:00:00', 'Berlangsung'),
    ('KTR-2026-003', '2026-09-06 13:00:00', 'Selesai'),
    ('KTR-2026-004', '2026-08-30 10:00:00', 'Menunggu DP'),
    ('KTR-2026-004', '2026-09-06 14:30:00', 'Terkonfirmasi'),
    ('KTR-2026-004', '2026-09-20 08:00:00', 'Berlangsung'),
    ('KTR-2026-004', '2026-09-20 13:00:00', 'Selesai'),
    ('KTR-2026-005', '2026-09-12 11:00:00', 'Terkonfirmasi'),
    ('KTR-2026-005', '2026-09-26 18:00:00', 'Berlangsung'),
    ('KTR-2026-005', '2026-09-26 22:00:00', 'Selesai'),
    ('KTR-2026-006', '2026-09-19 10:00:00', 'Menunggu DP'),
    ('KTR-2026-006', '2026-09-26 14:30:00', 'Terkonfirmasi'),
    ('KTR-2026-006', '2026-10-10 14:00:00', 'Berlangsung'),
    ('KTR-2026-006', '2026-10-10 18:00:00', 'Selesai'),
    ('KTR-2026-007', '2026-10-03 11:00:00', 'Terkonfirmasi'),
    ('KTR-2026-007', '2026-10-17 13:00:00', 'Berlangsung'),
    ('KTR-2026-007', '2026-10-17 18:00:00', 'Selesai'),
    ('KTR-2026-008', '2026-10-03 10:00:00', 'Menunggu DP'),
    ('KTR-2026-008', '2026-10-10 14:30:00', 'Terkonfirmasi'),
    ('KTR-2026-008', '2026-10-24 10:30:00', 'Berlangsung'),
    ('KTR-2026-008', '2026-10-24 14:00:00', 'Selesai'),
    ('KTR-2026-009', '2026-10-17 10:00:00', 'Menunggu DP'),
    ('KTR-2026-009', '2026-10-24 14:30:00', 'Terkonfirmasi'),
    ('KTR-2026-009', '2026-11-07 13:00:00', 'Berlangsung'),
    ('KTR-2026-009', '2026-11-07 19:00:00', 'Selesai'),
    ('KTR-2026-010', '2026-10-25 11:00:00', 'Terkonfirmasi'),
    ('KTR-2026-010', '2026-11-08 14:00:00', 'Berlangsung'),
    ('KTR-2026-010', '2026-11-08 21:00:00', 'Selesai'),
    ('KTR-2026-011', '2026-11-03 10:00:00', 'Menunggu DP'),
    ('KTR-2026-011', '2026-11-10 14:30:00', 'Terkonfirmasi');

-- pembayaran
INSERT INTO pembayaran (no_kontrak, no_bayar, jenis, jumlah, tgl_jatuh_tempo, tgl_bayar, status) VALUES
    ('KTR-2026-001', 'BYR-01', 'DP', 1500000.0, '2026-08-09', '2026-08-02', 'Lunas'),
    ('KTR-2026-001', 'BYR-02', 'Pelunasan', 1500000.0, '2026-08-16', '2026-08-16', 'Lunas'),
    ('KTR-2026-003', 'BYR-01', 'DP', 1000000.0, '2026-08-30', '2026-08-23', 'Lunas'),
    ('KTR-2026-003', 'BYR-02', 'Pelunasan', 1000000.0, '2026-09-06', '2026-09-06', 'Lunas'),
    ('KTR-2026-004', 'BYR-01', 'DP', 1250000.0, '2026-09-13', '2026-09-06', 'Lunas'),
    ('KTR-2026-004', 'BYR-02', 'Pelunasan', 1250000.0, '2026-09-20', '2026-09-20', 'Lunas'),
    ('KTR-2026-006', 'BYR-01', 'DP', 1000000.0, '2026-10-03', '2026-09-26', 'Lunas'),
    ('KTR-2026-006', 'BYR-02', 'Pelunasan', 1000000.0, '2026-10-10', '2026-10-10', 'Lunas'),
    ('KTR-2026-008', 'BYR-01', 'DP', 750000.0, '2026-10-17', '2026-10-10', 'Lunas'),
    ('KTR-2026-008', 'BYR-02', 'Pelunasan', 750000.0, '2026-10-24', '2026-10-24', 'Lunas'),
    ('KTR-2026-009', 'BYR-01', 'DP', 1500000.0, '2026-10-31', '2026-10-24', 'Lunas'),
    ('KTR-2026-009', 'BYR-02', 'Pelunasan', 1500000.0, '2026-11-07', '2026-11-07', 'Lunas'),
    ('KTR-2026-011', 'BYR-01', 'DP', 1250000.0, '2026-11-21', '2026-11-10', 'Lunas'),
    ('KTR-2026-011', 'BYR-02', 'Pelunasan', 1250000.0, '2026-11-28', NULL, 'Belum Lunas'),
    ('KTR-2026-002', 'BYR-01', 'Komisi Mitra', 60000, '2026-08-30', '2026-08-30', 'Lunas'),
    ('KTR-2026-005', 'BYR-01', 'Komisi Mitra', 165000, '2026-09-27', '2026-09-27', 'Lunas'),
    ('KTR-2026-007', 'BYR-01', 'Komisi Mitra', 120000, '2026-10-18', '2026-10-19', 'Lunas'),
    ('KTR-2026-010', 'BYR-01', 'Komisi Mitra', 300000, '2026-11-09', NULL, 'Belum Lunas');

-- kustomisasi
INSERT INTO kustomisasi (no_kontrak, kode_desain, id_desainer, tema_warna, file_url, status_persetujuan, tgl_disetujui) VALUES
    ('KTR-2026-001', 'DSN-01', 'ST-003', 'Biru tua dan emas', 'https://drive.google.com/tictacshot/frame/KTR-2026-001-DSN-01', 'Disetujui', '2026-08-08'),
    ('KTR-2026-003', 'DSN-01', 'ST-003', 'Hijau tosca', 'https://drive.google.com/tictacshot/frame/KTR-2026-003-DSN-01', 'Revisi', NULL),
    ('KTR-2026-003', 'DSN-02', 'ST-003', 'Hijau tosca dan putih', 'https://drive.google.com/tictacshot/frame/KTR-2026-003-DSN-02', 'Disetujui', '2026-08-31'),
    ('KTR-2026-004', 'DSN-01', 'ST-003', 'Hitam dan emas (wisuda)', 'https://drive.google.com/tictacshot/frame/KTR-2026-004-DSN-01', 'Disetujui', '2026-09-08'),
    ('KTR-2026-006', 'DSN-01', 'ST-003', 'Hijau dan krem', 'https://drive.google.com/tictacshot/frame/KTR-2026-006-DSN-01', 'Disetujui', '2026-10-01'),
    ('KTR-2026-008', 'DSN-01', 'ST-003', 'Oranye dan putih', 'https://drive.google.com/tictacshot/frame/KTR-2026-008-DSN-01', 'Disetujui', '2026-10-15'),
    ('KTR-2026-009', 'DSN-01', 'ST-003', 'Kuning dan biru muda', 'https://drive.google.com/tictacshot/frame/KTR-2026-009-DSN-01', 'Disetujui', '2026-10-30'),
    ('KTR-2026-011', 'DSN-01', 'ST-003', 'Hitam dan emas (wisuda)', 'https://drive.google.com/tictacshot/frame/KTR-2026-011-DSN-01', 'Draft', NULL);

-- rekap_sesi
INSERT INTO rekap_sesi (no_kontrak, no_rekap, id_tarif, jumlah_sesi, waktu_catat) VALUES
    ('KTR-2026-001', 'RKP-01', NULL, 58, '2026-08-16 15:05:00'),
    ('KTR-2026-002', 'RKP-01', 'TRF-01', 12, '2026-08-29 20:05:00'),
    ('KTR-2026-003', 'RKP-01', NULL, 40, '2026-09-06 13:05:00'),
    ('KTR-2026-004', 'RKP-01', NULL, 22, '2026-09-20 10:30:00'),
    ('KTR-2026-004', 'RKP-02', NULL, 52, '2026-09-20 13:05:00'),
    ('KTR-2026-005', 'RKP-01', 'TRF-02', 22, '2026-09-26 22:05:00'),
    ('KTR-2026-006', 'RKP-01', NULL, 36, '2026-10-10 18:05:00'),
    ('KTR-2026-007', 'RKP-01', 'TRF-02', 16, '2026-10-17 18:05:00'),
    ('KTR-2026-008', 'RKP-01', NULL, 34, '2026-10-24 14:05:00'),
    ('KTR-2026-009', 'RKP-01', NULL, 41, '2026-11-07 19:05:00'),
    ('KTR-2026-010', 'RKP-01', 'TRF-02', 18, '2026-11-08 17:30:00'),
    ('KTR-2026-010', 'RKP-02', 'TRF-03', 30, '2026-11-08 21:05:00');

-- penugasan
INSERT INTO penugasan (no_kontrak, id_staf, peran, jam_mulai, jam_selesai) VALUES
    ('KTR-2026-001', 'ST-001', 'Koordinator Lapangan dan Armada', '07:30:00', '15:30:00'),
    ('KTR-2026-001', 'VL-001', 'Operator Kamera dan Printer', '08:00:00', '15:30:00'),
    ('KTR-2026-001', 'VL-002', 'Operator Jaringan dan Lampu', '08:00:00', '15:30:00'),
    ('KTR-2026-002', 'ST-004', 'Koordinator Lapangan dan Armada', '13:00:00', '20:30:00'),
    ('KTR-2026-002', 'VL-003', 'Operator Kamera dan Printer', '13:30:00', '20:30:00'),
    ('KTR-2026-002', 'VL-004', 'Operator Jaringan dan Lampu', '13:30:00', '20:30:00'),
    ('KTR-2026-003', 'ST-001', 'Koordinator Lapangan dan Armada', '07:30:00', '14:00:00'),
    ('KTR-2026-003', 'VL-005', 'Operator Kamera dan Printer', '08:00:00', '13:30:00'),
    ('KTR-2026-003', 'VL-001', 'Operator Jaringan dan Lampu', '08:00:00', '13:30:00'),
    ('KTR-2026-004', 'ST-004', 'Koordinator Lapangan dan Armada', '06:30:00', '13:30:00'),
    ('KTR-2026-004', 'VL-002', 'Operator Kamera dan Printer', '07:00:00', '13:30:00'),
    ('KTR-2026-004', 'VL-003', 'Operator Jaringan dan Lampu', '07:00:00', '13:30:00'),
    ('KTR-2026-005', 'ST-001', 'Koordinator Lapangan dan Armada', '16:00:00', '22:15:00'),
    ('KTR-2026-005', 'VL-004', 'Operator Kamera dan Printer', '16:30:00', '22:15:00'),
    ('KTR-2026-005', 'VL-005', 'Operator Jaringan dan Lampu', '16:30:00', '22:15:00'),
    ('KTR-2026-006', 'ST-004', 'Koordinator Lapangan dan Armada', '12:30:00', '18:30:00'),
    ('KTR-2026-006', 'VL-001', 'Operator Kamera dan Printer', '13:00:00', '18:30:00'),
    ('KTR-2026-006', 'VL-002', 'Operator Jaringan dan Lampu', '13:00:00', '18:30:00'),
    ('KTR-2026-007', 'ST-001', 'Koordinator Lapangan dan Armada', '11:00:00', '18:30:00'),
    ('KTR-2026-007', 'VL-003', 'Operator Kamera dan Printer', '11:30:00', '18:30:00'),
    ('KTR-2026-007', 'VL-004', 'Operator Jaringan dan Lampu', '11:30:00', '18:30:00'),
    ('KTR-2026-008', 'ST-004', 'Koordinator Lapangan dan Armada', '09:00:00', '14:15:00'),
    ('KTR-2026-008', 'VL-005', 'Operator Kamera dan Printer', '09:30:00', '14:15:00'),
    ('KTR-2026-008', 'VL-001', 'Operator Jaringan dan Lampu', '09:30:00', '14:15:00'),
    ('KTR-2026-009', 'ST-001', 'Koordinator Lapangan dan Armada', '11:30:00', '19:15:00'),
    ('KTR-2026-009', 'VL-002', 'Operator Kamera dan Printer', '12:00:00', '19:15:00'),
    ('KTR-2026-009', 'VL-003', 'Operator Jaringan dan Lampu', '12:00:00', '19:15:00'),
    ('KTR-2026-010', 'ST-004', 'Koordinator Lapangan dan Armada', '12:00:00', '21:30:00'),
    ('KTR-2026-010', 'VL-004', 'Operator Kamera dan Printer', '12:30:00', '21:30:00'),
    ('KTR-2026-010', 'VL-005', 'Operator Jaringan dan Lampu', '12:30:00', '21:30:00'),
    ('KTR-2026-011', 'ST-001', 'Koordinator Lapangan dan Armada', '06:30:00', '13:30:00'),
    ('KTR-2026-011', 'VL-001', 'Operator Kamera dan Printer', '07:00:00', '13:30:00'),
    ('KTR-2026-011', 'VL-002', 'Operator Jaringan dan Lampu', '07:00:00', '13:30:00');

-- penugasan_alat
INSERT INTO penugasan_alat (no_kontrak, id_staf, id_alat) VALUES
    ('KTR-2026-001', 'ST-001', 'ALT-001'),
    ('KTR-2026-001', 'ST-001', 'ALT-006'),
    ('KTR-2026-001', 'VL-001', 'ALT-002'),
    ('KTR-2026-001', 'VL-001', 'ALT-003'),
    ('KTR-2026-001', 'VL-002', 'ALT-004'),
    ('KTR-2026-001', 'VL-002', 'ALT-005'),
    ('KTR-2026-002', 'ST-004', 'ALT-001'),
    ('KTR-2026-002', 'ST-004', 'ALT-006'),
    ('KTR-2026-002', 'VL-003', 'ALT-002'),
    ('KTR-2026-002', 'VL-003', 'ALT-003'),
    ('KTR-2026-002', 'VL-004', 'ALT-004'),
    ('KTR-2026-002', 'VL-004', 'ALT-005'),
    ('KTR-2026-003', 'ST-001', 'ALT-001'),
    ('KTR-2026-003', 'ST-001', 'ALT-006'),
    ('KTR-2026-003', 'VL-005', 'ALT-002'),
    ('KTR-2026-003', 'VL-005', 'ALT-003'),
    ('KTR-2026-003', 'VL-001', 'ALT-004'),
    ('KTR-2026-003', 'VL-001', 'ALT-005'),
    ('KTR-2026-004', 'ST-004', 'ALT-001'),
    ('KTR-2026-004', 'ST-004', 'ALT-006'),
    ('KTR-2026-004', 'VL-002', 'ALT-002'),
    ('KTR-2026-004', 'VL-002', 'ALT-003'),
    ('KTR-2026-004', 'VL-003', 'ALT-004'),
    ('KTR-2026-004', 'VL-003', 'ALT-005'),
    ('KTR-2026-005', 'ST-001', 'ALT-001'),
    ('KTR-2026-005', 'ST-001', 'ALT-006'),
    ('KTR-2026-005', 'VL-004', 'ALT-002'),
    ('KTR-2026-005', 'VL-004', 'ALT-003'),
    ('KTR-2026-005', 'VL-005', 'ALT-004'),
    ('KTR-2026-005', 'VL-005', 'ALT-005'),
    ('KTR-2026-006', 'ST-004', 'ALT-001'),
    ('KTR-2026-006', 'ST-004', 'ALT-006'),
    ('KTR-2026-006', 'VL-001', 'ALT-002'),
    ('KTR-2026-006', 'VL-001', 'ALT-003'),
    ('KTR-2026-006', 'VL-002', 'ALT-004'),
    ('KTR-2026-006', 'VL-002', 'ALT-005'),
    ('KTR-2026-007', 'ST-001', 'ALT-001'),
    ('KTR-2026-007', 'ST-001', 'ALT-006'),
    ('KTR-2026-007', 'VL-003', 'ALT-002'),
    ('KTR-2026-007', 'VL-003', 'ALT-003'),
    ('KTR-2026-007', 'VL-004', 'ALT-004'),
    ('KTR-2026-007', 'VL-004', 'ALT-005'),
    ('KTR-2026-008', 'ST-004', 'ALT-001'),
    ('KTR-2026-008', 'ST-004', 'ALT-006'),
    ('KTR-2026-008', 'VL-005', 'ALT-002'),
    ('KTR-2026-008', 'VL-005', 'ALT-003'),
    ('KTR-2026-008', 'VL-001', 'ALT-004'),
    ('KTR-2026-008', 'VL-001', 'ALT-005'),
    ('KTR-2026-009', 'ST-001', 'ALT-001'),
    ('KTR-2026-009', 'ST-001', 'ALT-006'),
    ('KTR-2026-009', 'VL-002', 'ALT-002'),
    ('KTR-2026-009', 'VL-002', 'ALT-003'),
    ('KTR-2026-009', 'VL-003', 'ALT-004'),
    ('KTR-2026-009', 'VL-003', 'ALT-005'),
    ('KTR-2026-010', 'ST-004', 'ALT-001'),
    ('KTR-2026-010', 'ST-004', 'ALT-006'),
    ('KTR-2026-010', 'VL-004', 'ALT-002'),
    ('KTR-2026-010', 'VL-004', 'ALT-003'),
    ('KTR-2026-010', 'VL-005', 'ALT-004'),
    ('KTR-2026-010', 'VL-005', 'ALT-005'),
    ('KTR-2026-011', 'ST-001', 'ALT-001'),
    ('KTR-2026-011', 'ST-001', 'ALT-006'),
    ('KTR-2026-011', 'VL-001', 'ALT-002'),
    ('KTR-2026-011', 'VL-001', 'ALT-003'),
    ('KTR-2026-011', 'VL-002', 'ALT-004'),
    ('KTR-2026-011', 'VL-002', 'ALT-005');

