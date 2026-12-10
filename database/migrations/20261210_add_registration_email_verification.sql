-- Verifikasi email untuk alur registrasi SapuLidi.
-- Jalankan satu kali pada database sapulidi_db melalui DBeaver.
-- Akun tetap dapat berstatus AKTIF tanpa persetujuan RT; kolom ini hanya
-- menandai apakah pemilik sudah membuktikan akses ke email melalui OTP.

ALTER TABLE public."User"
  ADD COLUMN IF NOT EXISTS "emailVerifiedAt" TIMESTAMPTZ;

-- AuthOtp.purpose biasanya VARCHAR/TEXT. Jika pada instalasi ini berupa ENUM,
-- tambahkan label REGISTRATION agar OTP pendaftaran dapat disimpan.
DO $$
DECLARE
  purpose_type_oid OID;
  purpose_type_kind "char";
BEGIN
  SELECT a.atttypid, t.typtype
    INTO purpose_type_oid, purpose_type_kind
  FROM pg_attribute AS a
  JOIN pg_class AS c ON c.oid = a.attrelid
  JOIN pg_namespace AS n ON n.oid = c.relnamespace
  JOIN pg_type AS t ON t.oid = a.atttypid
  WHERE n.nspname = 'public'
    AND c.relname = 'AuthOtp'
    AND a.attname = 'purpose'
    AND a.attnum > 0
    AND NOT a.attisdropped;

  IF purpose_type_oid IS NOT NULL AND purpose_type_kind = 'e' THEN
    IF NOT EXISTS (
      SELECT 1
      FROM pg_enum
      WHERE enumtypid = purpose_type_oid
        AND enumlabel = 'REGISTRATION'
    ) THEN
      EXECUTE format(
        'ALTER TYPE %s ADD VALUE %L',
        purpose_type_oid::regtype,
        'REGISTRATION'
      );
    END IF;
  END IF;
END $$;
