-- Cache berita eksternal dari kanal RSS resmi media (Antara, CNN Indonesia,
-- Tempo). Berita/pengumuman RT tetap berada di public."News" agar berita
-- media tidak tercampur dengan pengumuman resmi lingkungan.
--
-- Isi artikel tidak disimpan; hanya judul, ringkasan pendek, gambar, sumber,
-- dan tautan ke artikel asli untuk menghormati hak cipta penerbit.

CREATE TABLE IF NOT EXISTS public."ExternalNews" (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    sumber text NOT NULL,
    "sumberUrl" text NOT NULL,
    judul text NOT NULL,
    ringkasan text,
    "gambarUrl" text,
    tautan text NOT NULL,
    kategori text,
    "terbitPada" timestamp with time zone,
    "diambilPada" timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "createdAt" timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "ExternalNews_pkey" PRIMARY KEY (id),
    CONSTRAINT "ExternalNews_tautan_key" UNIQUE (tautan)
);

CREATE INDEX IF NOT EXISTS "ExternalNews_terbitPada_idx"
  ON public."ExternalNews" USING btree ("terbitPada" DESC);

CREATE INDEX IF NOT EXISTS "ExternalNews_sumber_idx"
  ON public."ExternalNews" USING btree (sumber);
