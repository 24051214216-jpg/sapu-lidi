-- ============================================================================
-- Community Rewards MVP: penanda Event layak poin, pengajuan kontribusi dari
-- Attendance, ledger poin append-only, dan badge warga.
--
-- Migrasi ini aman dijalankan ulang: hanya menambah kolom/tabel/index dan
-- mengklasifikasikan Event seed demo yang sudah diketahui jenisnya. Tidak ada
-- tabel/data yang dihapus.
--
-- Aturan yang ditegakkan schema:
-- - Satu Attendance hanya menghasilkan satu pengajuan kontribusi.
-- - Kontribusi terverifikasi selalu bernilai 2 poin; status selain VERIFIED
--   bernilai 0 poin.
-- - Ledger EARNED unik per kontribusi sehingga poin tidak dapat ganda.
-- - Setiap badge hanya diberikan satu kali per warga.
-- ============================================================================

BEGIN;

ALTER TABLE public."Event"
  ADD COLUMN IF NOT EXISTS "rewardsEligible" boolean NOT NULL DEFAULT false;

-- Klasifikasi hanya untuk UUID seed demo yang sudah ada di repository.
-- Event baru wajib ditandai sebelum kegiatan berlangsung melalui proses
-- pengelolaan Event/seed; rapat dan sosialisasi tetap false secara default.
UPDATE public."Event"
   SET "rewardsEligible" = true
 WHERE id IN (
   '51111111-1111-4111-8111-111111111101', -- Kerja Bakti Bulan Lalu
   '51111111-1111-4111-8111-111111111103', -- Kerja Bakti Bulanan
   '51111111-1111-4111-8111-111111111104'  -- Kerja Bakti Hari Ini (Demo)
 );

UPDATE public."Event"
   SET "rewardsEligible" = false
 WHERE id IN (
   '51111111-1111-4111-8111-111111111102', -- Rapat Evaluasi Keamanan
   '51111111-1111-4111-8111-111111111105'  -- Sosialisasi Program
 );

CREATE TABLE IF NOT EXISTS public."RewardContribution" (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  "attendanceId" uuid NOT NULL,
  "userId" uuid NOT NULL,
  "eventId" uuid NOT NULL,
  status text NOT NULL DEFAULT 'PENDING',
  "pointsAwarded" integer NOT NULL DEFAULT 0,
  "decisionReason" text,
  "verifiedBy" uuid,
  "verifiedAt" timestamp(3) without time zone,
  "createdAt" timestamp(3) without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updatedAt" timestamp(3) without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "RewardContribution_attendanceId_key" UNIQUE ("attendanceId"),
  CONSTRAINT "RewardContribution_attendanceId_fkey"
    FOREIGN KEY ("attendanceId") REFERENCES public."Attendance"(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT "RewardContribution_userId_fkey"
    FOREIGN KEY ("userId") REFERENCES public."User"(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT "RewardContribution_eventId_fkey"
    FOREIGN KEY ("eventId") REFERENCES public."Event"(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT "RewardContribution_verifiedBy_fkey"
    FOREIGN KEY ("verifiedBy") REFERENCES public."User"(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT "RewardContribution_status_check"
    CHECK (status IN ('PENDING', 'VERIFIED', 'REJECTED')),
  CONSTRAINT "RewardContribution_points_check"
    CHECK (
      (status = 'VERIFIED' AND "pointsAwarded" = 2)
      OR (status <> 'VERIFIED' AND "pointsAwarded" = 0)
    ),
  CONSTRAINT "RewardContribution_decision_audit_check"
    CHECK (
      (status = 'PENDING' AND "verifiedBy" IS NULL AND "verifiedAt" IS NULL)
      OR
      (status <> 'PENDING' AND "verifiedBy" IS NOT NULL AND "verifiedAt" IS NOT NULL)
    )
);

CREATE INDEX IF NOT EXISTS "RewardContribution_user_status_created_idx"
  ON public."RewardContribution" ("userId", status, "createdAt" DESC);

CREATE INDEX IF NOT EXISTS "RewardContribution_status_created_idx"
  ON public."RewardContribution" (status, "createdAt" ASC);

CREATE INDEX IF NOT EXISTS "RewardContribution_eventId_idx"
  ON public."RewardContribution" ("eventId");

CREATE TABLE IF NOT EXISTS public."RewardPointLedger" (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  "contributionId" uuid NOT NULL,
  "userId" uuid NOT NULL,
  "eventId" uuid NOT NULL,
  "entryType" text NOT NULL DEFAULT 'EARNED',
  points integer NOT NULL,
  description text NOT NULL,
  "createdAt" timestamp(3) without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "RewardPointLedger_contributionId_entryType_key"
    UNIQUE ("contributionId", "entryType"),
  CONSTRAINT "RewardPointLedger_contributionId_fkey"
    FOREIGN KEY ("contributionId") REFERENCES public."RewardContribution"(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT "RewardPointLedger_userId_fkey"
    FOREIGN KEY ("userId") REFERENCES public."User"(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT "RewardPointLedger_eventId_fkey"
    FOREIGN KEY ("eventId") REFERENCES public."Event"(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT "RewardPointLedger_entryType_check"
    CHECK ("entryType" IN ('EARNED')),
  CONSTRAINT "RewardPointLedger_points_check"
    CHECK (points > 0)
);

CREATE INDEX IF NOT EXISTS "RewardPointLedger_user_created_idx"
  ON public."RewardPointLedger" ("userId", "createdAt" DESC);

CREATE INDEX IF NOT EXISTS "RewardPointLedger_eventId_idx"
  ON public."RewardPointLedger" ("eventId");

CREATE TABLE IF NOT EXISTS public."UserBadge" (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  "userId" uuid NOT NULL,
  "badgeKey" text NOT NULL,
  "contributionId" uuid,
  "awardedAt" timestamp(3) without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "UserBadge_userId_badgeKey_key"
    UNIQUE ("userId", "badgeKey"),
  CONSTRAINT "UserBadge_userId_fkey"
    FOREIGN KEY ("userId") REFERENCES public."User"(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT "UserBadge_contributionId_fkey"
    FOREIGN KEY ("contributionId") REFERENCES public."RewardContribution"(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT "UserBadge_badgeKey_check"
    CHECK (
      "badgeKey" IN (
        'RELAWAN_AKTIF',
        'SAHABAT_LINGKUNGAN',
        'PAHLAWAN_GOTONG_ROYONG',
        'WARGA_KONSISTEN'
      )
    )
);

CREATE INDEX IF NOT EXISTS "UserBadge_user_awarded_idx"
  ON public."UserBadge" ("userId", "awardedAt" ASC);

COMMENT ON COLUMN public."Event"."rewardsEligible" IS
  'Penanda bahwa Event gotong royong fisik ini layak menghasilkan pengajuan kontribusi Rewards bila warga absen.';
COMMENT ON TABLE public."RewardContribution" IS
  'Satu pengajuan kontribusi per Attendance; poin hanya diberikan setelah VERIFIED.';
COMMENT ON TABLE public."RewardPointLedger" IS
  'Ledger append-only poin Rewards; entri EARNED unik per kontribusi.';
COMMENT ON TABLE public."UserBadge" IS
  'Badge pencapaian warga; unik per user dan badgeKey.';

COMMIT;
