-- Status publikasi berita untuk alur verifikasi kabar warga.
-- Jalankan satu kali pada database sapulidi_db melalui DBeaver/psql.
-- Berita lama langsung berstatus TERBIT agar tetap tampil;
-- kabar baru dari warga berstatus MENUNGGU sampai diverifikasi pengurus.

ALTER TABLE public."News"
  ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT 'TERBIT';

CREATE INDEX IF NOT EXISTS "News_status_createdAt_idx"
  ON public."News" (status, "createdAt" DESC);
