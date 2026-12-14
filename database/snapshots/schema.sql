-- ============================================================================
-- SapuLidi - Skema database AKTUAL (PostgreSQL 14+)
-- Dibuat dari database pengembangan `sapulidi_db` pada 11 Desember 2026
-- dengan perintah:
--   pg_dump -d sapulidi_db --schema-only --no-owner --no-privileges \
--           --schema=public -f database/snapshots/schema.sql
--
-- 23 tabel domain dengan nama PascalCase: Asset, AssetLoan, Aspiration,
-- AspirationSupport, AspirationComment, AspirationStatusHistory, Attendance,
-- AuthLoginChallenge, AuthOtp, CashLedger, Event, ExternalNews, Guest, Invoice,
-- Letter, News, Notification, Payment, RewardContribution, RewardPointLedger,
-- UserBadge, SosRequest, dan User. Tabel _prisma_migrations adalah sisa alat
-- Prisma lama dan tidak dipakai backend.
--
-- Dokumentasi turunan skema ini:
--   - database/docs/data-dictionary.md  (kamus data per tabel/kolom)
--   - database/docs/naming-convention.md (konvensi penamaan)
--   - database/erd/README.md + sapulidi.dbml (ERD dan sumber gambar)
--
-- Cara memakai:
--   1. Buat database kosong:  createdb sapulidi_db
--   2. Jalankan:              psql -d sapulidi_db -f schema.sql
--   3. Data demo:             psql -d sapulidi_db -f seed-demo-data.sql
--
-- Catatan:
--   - Jalankan hanya pada database kosong. File ini berisi CREATE TYPE dan
--     CREATE TABLE tanpa DROP, sehingga gagal bila objek sudah ada.
--   - Desain lama 30 tabel snake_case diarsipkan di
--     database/legacy/schema-legacy.sql dan TIDAK dipakai backend.
-- ============================================================================
--
-- PostgreSQL database dump
--


-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: public; Type: SCHEMA; Schema: -; Owner: -
--

-- Skema public dibuat otomatis oleh createdb; baris CREATE SCHEMA dihilangkan.


--
-- Name: Role; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."Role" AS ENUM (
    'WARGA',
    'KOORDINATOR',
    'BENDAHARA',
    'KETUA_RT',
    'PETUGAS_KEAMANAN'
);


--
-- Name: UserStatus; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."UserStatus" AS ENUM (
    'PENDING',
    'AKTIF',
    'DITOLAK'
);


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: Asset; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Asset" (
    "namaAset" text NOT NULL,
    kondisi text DEFAULT 'BAIK'::text NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "deletedAt" timestamp(3) without time zone,
    kategori text NOT NULL,
    "stokTersedia" integer NOT NULL,
    "stokTotal" integer NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    id uuid NOT NULL
);


--
-- Name: AssetLoan; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."AssetLoan" (
    status text DEFAULT 'DIAJUKAN'::text NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "deletedAt" timestamp(3) without time zone,
    "jumlahPinjam" integer NOT NULL,
    "tanggalMulai" timestamp(3) without time zone NOT NULL,
    "tanggalSelesai" timestamp(3) without time zone NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    "userId" uuid NOT NULL,
    id uuid NOT NULL,
    "assetId" uuid NOT NULL
);


--
-- Name: Aspiration; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Aspiration" (
    id uuid NOT NULL,
    "userId" uuid NOT NULL,
    judul text NOT NULL,
    isi text NOT NULL,
    kategori text NOT NULL,
    status text DEFAULT 'DIAJUKAN'::text NOT NULL,
    "gambarUrl" text,
    "gambarCaption" text,
    tanggapan text,
    "tanggapanOleh" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    "deletedAt" timestamp(3) without time zone,
    CONSTRAINT "Aspiration_pkey" PRIMARY KEY (id)
);


CREATE TABLE public."AspirationSupport" (
    id uuid NOT NULL,
    "aspirationId" uuid NOT NULL,
    "userId" uuid NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT "AspirationSupport_pkey" PRIMARY KEY (id),
    CONSTRAINT "AspirationSupport_userId_aspirationId_key" UNIQUE ("userId", "aspirationId")
);


CREATE TABLE public."AspirationComment" (
    id uuid NOT NULL,
    "aspirationId" uuid NOT NULL,
    "userId" uuid NOT NULL,
    isi text NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT "AspirationComment_pkey" PRIMARY KEY (id)
);


CREATE TABLE public."AspirationStatusHistory" (
    id uuid NOT NULL,
    "aspirationId" uuid NOT NULL,
    "fromStatus" text,
    "toStatus" text NOT NULL,
    "changedBy" uuid NOT NULL,
    alasan text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT "AspirationStatusHistory_pkey" PRIMARY KEY (id)
);


CREATE INDEX "Aspiration_status_createdAt_idx"
  ON public."Aspiration" (status, "createdAt" DESC);


CREATE INDEX "AspirationSupport_aspirationId_idx"
  ON public."AspirationSupport" ("aspirationId");


CREATE INDEX "AspirationComment_aspirationId_createdAt_idx"
  ON public."AspirationComment" ("aspirationId", "createdAt");


ALTER TABLE ONLY public."Aspiration"
    ADD CONSTRAINT "Aspiration_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


ALTER TABLE ONLY public."AspirationSupport"
    ADD CONSTRAINT "AspirationSupport_aspirationId_fkey" FOREIGN KEY ("aspirationId") REFERENCES public."Aspiration"(id) ON UPDATE CASCADE ON DELETE CASCADE;


ALTER TABLE ONLY public."AspirationSupport"
    ADD CONSTRAINT "AspirationSupport_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


ALTER TABLE ONLY public."AspirationComment"
    ADD CONSTRAINT "AspirationComment_aspirationId_fkey" FOREIGN KEY ("aspirationId") REFERENCES public."Aspiration"(id) ON UPDATE CASCADE ON DELETE CASCADE;


ALTER TABLE ONLY public."AspirationComment"
    ADD CONSTRAINT "AspirationComment_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


ALTER TABLE ONLY public."AspirationStatusHistory"
    ADD CONSTRAINT "AspirationStatusHistory_aspirationId_fkey" FOREIGN KEY ("aspirationId") REFERENCES public."Aspiration"(id) ON UPDATE CASCADE ON DELETE CASCADE;


ALTER TABLE ONLY public."AspirationStatusHistory"
    ADD CONSTRAINT "AspirationStatusHistory_changedBy_fkey" FOREIGN KEY ("changedBy") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: Attendance; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Attendance" (
    "waktuAbsen" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "fotoSelfie" text NOT NULL,
    "isMocked" boolean DEFAULT false NOT NULL,
    latitude double precision NOT NULL,
    longitude double precision NOT NULL,
    id uuid NOT NULL,
    "eventId" uuid NOT NULL,
    "userId" uuid NOT NULL
);


--
-- Name: AuthLoginChallenge; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."AuthLoginChallenge" (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    "userId" uuid NOT NULL,
    "noHp" text NOT NULL,
    "expiresAt" timestamp without time zone NOT NULL,
    "consumedAt" timestamp without time zone,
    "createdAt" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: AuthOtp; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."AuthOtp" (
    id uuid NOT NULL,
    "noHp" text NOT NULL,
    purpose character varying(30) NOT NULL,
    "otpHash" text NOT NULL,
    "expiresAt" timestamp(3) without time zone NOT NULL,
    "consumedAt" timestamp(3) without time zone,
    attempts integer DEFAULT 0 NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "challengeId" uuid
);


--
-- Name: CashLedger; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."CashLedger" (
    tanggal timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    jumlah numeric(12,2) NOT NULL,
    keterangan text NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "deletedAt" timestamp(3) without time zone,
    id uuid NOT NULL,
    tipe text NOT NULL
);


--
-- Name: Event; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Event" (
    judul text NOT NULL,
    deskripsi text NOT NULL,
    "mulaiAt" timestamp(3) without time zone NOT NULL,
    "selesaiAt" timestamp(3) without time zone NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    "deletedAt" timestamp(3) without time zone,
    latitude double precision,
    lokasi text NOT NULL,
    longitude double precision,
    "rewardsEligible" boolean DEFAULT false NOT NULL,
    id uuid NOT NULL
);


--
-- Name: Guest; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Guest" (
    id uuid NOT NULL,
    "userId" uuid NOT NULL,
    "namaTamu" text NOT NULL,
    "nikTamu" text NOT NULL,
    hubungan text NOT NULL,
    "tglMulai" timestamp(3) without time zone NOT NULL,
    "tglSelesai" timestamp(3) without time zone NOT NULL,
    status text DEFAULT 'MENGINAP'::text NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "deletedAt" timestamp(3) without time zone
);


--
-- Name: Invoice; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Invoice" (
    status text DEFAULT 'BELUM_BAYAR'::text NOT NULL,
    bulan integer NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "deletedAt" timestamp(3) without time zone,
    tahun integer NOT NULL,
    "totalTagihan" numeric(12,2) NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    "userId" uuid NOT NULL,
    id uuid NOT NULL
);


--
-- Name: Letter; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Letter" (
    id uuid NOT NULL,
    "userId" uuid NOT NULL,
    "jenisSurat" text NOT NULL,
    keperluan text NOT NULL,
    status text DEFAULT 'PENDING'::text NOT NULL,
    "qrToken" text,
    "filePdf" text,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    "deletedAt" timestamp(3) without time zone
);


--
-- Name: News; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."News" (
    id uuid NOT NULL,
    "authorId" uuid NOT NULL,
    judul text NOT NULL,
    konten text NOT NULL,
    kategori text NOT NULL,
    "gambarUrl" text,
    status text DEFAULT 'TERBIT'::text NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    "deletedAt" timestamp(3) without time zone
);


--
-- Name: ExternalNews; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."ExternalNews" (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    sumber text NOT NULL,
    "sumberUrl" text NOT NULL,
    judul text NOT NULL,
    ringkasan text,
    "gambarUrl" text,
    tautan text NOT NULL,
    kategori text,
    "terbitPada" timestamp with time zone,
    "diambilPada" timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "createdAt" timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE ONLY public."ExternalNews"
    ADD CONSTRAINT "ExternalNews_pkey" PRIMARY KEY (id);


ALTER TABLE ONLY public."ExternalNews"
    ADD CONSTRAINT "ExternalNews_tautan_key" UNIQUE (tautan);


--
-- Name: Notification; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Notification" (
    judul text NOT NULL,
    pesan text NOT NULL,
    "isRead" boolean DEFAULT false NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    id uuid NOT NULL,
    "userId" uuid NOT NULL
);


--
-- Name: Payment; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."Payment" (
    status text DEFAULT 'PENDING'::text NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "buktiTransfer" text NOT NULL,
    "deletedAt" timestamp(3) without time zone,
    jumlah numeric(12,2) NOT NULL,
    id uuid NOT NULL,
    "invoiceId" uuid NOT NULL,
    "userId" uuid NOT NULL
);


--
-- Name: RewardContribution; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."RewardContribution" (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    "attendanceId" uuid NOT NULL,
    "userId" uuid NOT NULL,
    "eventId" uuid NOT NULL,
    status text DEFAULT 'PENDING'::text NOT NULL,
    "pointsAwarded" integer DEFAULT 0 NOT NULL,
    "decisionReason" text,
    "verifiedBy" uuid,
    "verifiedAt" timestamp(3) without time zone,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: RewardPointLedger; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."RewardPointLedger" (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    "contributionId" uuid NOT NULL,
    "userId" uuid NOT NULL,
    "eventId" uuid NOT NULL,
    "entryType" text DEFAULT 'EARNED'::text NOT NULL,
    points integer NOT NULL,
    description text NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: UserBadge; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."UserBadge" (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    "userId" uuid NOT NULL,
    "badgeKey" text NOT NULL,
    "contributionId" uuid,
    "awardedAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: SosRequest; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."SosRequest" (
    id uuid NOT NULL,
    "userId" uuid NOT NULL,
    kategori text NOT NULL,
    latitude double precision NOT NULL,
    longitude double precision NOT NULL,
    status text DEFAULT 'MENUNGGU'::text NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL
);


--
-- Name: User; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public."User" (
    nama text NOT NULL,
    "noHp" text NOT NULL,
    password text NOT NULL,
    role public."Role" DEFAULT 'WARGA'::public."Role" NOT NULL,
    status public."UserStatus" DEFAULT 'PENDING'::public."UserStatus" NOT NULL,
    "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "updatedAt" timestamp(3) without time zone NOT NULL,
    "blokRumah" text,
    "deletedAt" timestamp(3) without time zone,
    "fotoProfil" text,
    nik character varying(16),
    "noRumah" text,
    rt text DEFAULT '05'::text,
    rw text DEFAULT '08'::text,
    id uuid NOT NULL,
    email text,
    "emailVerifiedAt" timestamp with time zone
);


--
-- Name: _prisma_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public._prisma_migrations (
    id character varying(36) NOT NULL,
    checksum character varying(64) NOT NULL,
    finished_at timestamp with time zone,
    migration_name character varying(255) NOT NULL,
    logs text,
    rolled_back_at timestamp with time zone,
    started_at timestamp with time zone DEFAULT now() NOT NULL,
    applied_steps_count integer DEFAULT 0 NOT NULL
);


--
-- Name: AssetLoan AssetLoan_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AssetLoan"
    ADD CONSTRAINT "AssetLoan_pkey" PRIMARY KEY (id);


--
-- Name: Asset Asset_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Asset"
    ADD CONSTRAINT "Asset_pkey" PRIMARY KEY (id);


--
-- Name: Attendance Attendance_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Attendance"
    ADD CONSTRAINT "Attendance_pkey" PRIMARY KEY (id);


--
-- Name: AuthLoginChallenge AuthLoginChallenge_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AuthLoginChallenge"
    ADD CONSTRAINT "AuthLoginChallenge_pkey" PRIMARY KEY (id);


--
-- Name: AuthOtp AuthOtp_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AuthOtp"
    ADD CONSTRAINT "AuthOtp_pkey" PRIMARY KEY (id);


--
-- Name: CashLedger CashLedger_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."CashLedger"
    ADD CONSTRAINT "CashLedger_pkey" PRIMARY KEY (id);


--
-- Name: Event Event_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Event"
    ADD CONSTRAINT "Event_pkey" PRIMARY KEY (id);


--
-- Name: Guest Guest_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Guest"
    ADD CONSTRAINT "Guest_pkey" PRIMARY KEY (id);


--
-- Name: Invoice Invoice_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Invoice"
    ADD CONSTRAINT "Invoice_pkey" PRIMARY KEY (id);


--
-- Name: Letter Letter_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Letter"
    ADD CONSTRAINT "Letter_pkey" PRIMARY KEY (id);


--
-- Name: News News_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."News"
    ADD CONSTRAINT "News_pkey" PRIMARY KEY (id);


--
-- Name: Notification Notification_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Notification"
    ADD CONSTRAINT "Notification_pkey" PRIMARY KEY (id);


--
-- Name: Payment Payment_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Payment"
    ADD CONSTRAINT "Payment_pkey" PRIMARY KEY (id);


--
-- Name: RewardContribution RewardContribution_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."RewardContribution"
    ADD CONSTRAINT "RewardContribution_pkey" PRIMARY KEY (id);


--
-- Name: RewardPointLedger RewardPointLedger_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."RewardPointLedger"
    ADD CONSTRAINT "RewardPointLedger_pkey" PRIMARY KEY (id);


--
-- Name: UserBadge UserBadge_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."UserBadge"
    ADD CONSTRAINT "UserBadge_pkey" PRIMARY KEY (id);


ALTER TABLE ONLY public."RewardContribution"
    ADD CONSTRAINT "RewardContribution_status_check" CHECK (status IN ('PENDING', 'VERIFIED', 'REJECTED')),
    ADD CONSTRAINT "RewardContribution_points_check" CHECK (((status = 'VERIFIED'::text) AND ("pointsAwarded" = 2)) OR ((status <> 'VERIFIED'::text) AND ("pointsAwarded" = 0))),
    ADD CONSTRAINT "RewardContribution_decision_audit_check" CHECK ((((status = 'PENDING'::text) AND ("verifiedBy" IS NULL) AND ("verifiedAt" IS NULL)) OR ((status <> 'PENDING'::text) AND ("verifiedBy" IS NOT NULL) AND ("verifiedAt" IS NOT NULL))));

ALTER TABLE ONLY public."RewardPointLedger"
    ADD CONSTRAINT "RewardPointLedger_entryType_check" CHECK ("entryType" IN ('EARNED')),
    ADD CONSTRAINT "RewardPointLedger_points_check" CHECK (points > 0);

ALTER TABLE ONLY public."UserBadge"
    ADD CONSTRAINT "UserBadge_badgeKey_check" CHECK ("badgeKey" IN ('RELAWAN_AKTIF', 'SAHABAT_LINGKUNGAN', 'PAHLAWAN_GOTONG_ROYONG', 'WARGA_KONSISTEN'));


--
-- Name: SosRequest SosRequest_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SosRequest"
    ADD CONSTRAINT "SosRequest_pkey" PRIMARY KEY (id);


--
-- Name: User User_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."User"
    ADD CONSTRAINT "User_pkey" PRIMARY KEY (id);


--
-- Name: _prisma_migrations _prisma_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public._prisma_migrations
    ADD CONSTRAINT _prisma_migrations_pkey PRIMARY KEY (id);


--
-- Name: Attendance_userId_eventId_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "Attendance_userId_eventId_key" ON public."Attendance" USING btree ("userId", "eventId");


--
-- Name: AuthOtp_expiresAt_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "AuthOtp_expiresAt_idx" ON public."AuthOtp" USING btree ("expiresAt");


--
-- Name: AuthOtp_noHp_purpose_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "AuthOtp_noHp_purpose_idx" ON public."AuthOtp" USING btree ("noHp", purpose);


--
-- Name: Letter_qrToken_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "Letter_qrToken_key" ON public."Letter" USING btree ("qrToken");


--
-- Name: User_email_lower_unique_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "User_email_lower_unique_idx" ON public."User" USING btree (lower(btrim(email))) WHERE ((email IS NOT NULL) AND (btrim(email) <> ''::text));


--
-- Name: User_nik_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "User_nik_key" ON public."User" USING btree (nik);


--
-- Name: User_noHp_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "User_noHp_key" ON public."User" USING btree ("noHp");


--
-- Name: RewardContribution_attendanceId_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "RewardContribution_attendanceId_key" ON public."RewardContribution" USING btree ("attendanceId");


--
-- Name: RewardContribution_user_status_created_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "RewardContribution_user_status_created_idx" ON public."RewardContribution" USING btree ("userId", status, "createdAt" DESC);


--
-- Name: RewardContribution_status_created_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "RewardContribution_status_created_idx" ON public."RewardContribution" USING btree (status, "createdAt" ASC);


--
-- Name: RewardContribution_eventId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "RewardContribution_eventId_idx" ON public."RewardContribution" USING btree ("eventId");


--
-- Name: RewardPointLedger_contributionId_entryType_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "RewardPointLedger_contributionId_entryType_key" ON public."RewardPointLedger" USING btree ("contributionId", "entryType");


--
-- Name: RewardPointLedger_user_created_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "RewardPointLedger_user_created_idx" ON public."RewardPointLedger" USING btree ("userId", "createdAt" DESC);


--
-- Name: RewardPointLedger_eventId_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "RewardPointLedger_eventId_idx" ON public."RewardPointLedger" USING btree ("eventId");


--
-- Name: UserBadge_userId_badgeKey_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX "UserBadge_userId_badgeKey_key" ON public."UserBadge" USING btree ("userId", "badgeKey");


--
-- Name: UserBadge_user_awarded_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX "UserBadge_user_awarded_idx" ON public."UserBadge" USING btree ("userId", "awardedAt" ASC);


--
-- Name: idx_auth_login_challenge_expiry; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_auth_login_challenge_expiry ON public."AuthLoginChallenge" USING btree ("expiresAt");


--
-- Name: idx_auth_otp_challenge; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_auth_otp_challenge ON public."AuthOtp" USING btree ("challengeId");
CREATE INDEX "ExternalNews_terbitPada_idx" ON public."ExternalNews" USING btree ("terbitPada" DESC);
CREATE INDEX "ExternalNews_sumber_idx" ON public."ExternalNews" USING btree (sumber);


--
-- Name: AssetLoan AssetLoan_assetId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AssetLoan"
    ADD CONSTRAINT "AssetLoan_assetId_fkey" FOREIGN KEY ("assetId") REFERENCES public."Asset"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: AssetLoan AssetLoan_userId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."AssetLoan"
    ADD CONSTRAINT "AssetLoan_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: Attendance Attendance_eventId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Attendance"
    ADD CONSTRAINT "Attendance_eventId_fkey" FOREIGN KEY ("eventId") REFERENCES public."Event"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: Attendance Attendance_userId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Attendance"
    ADD CONSTRAINT "Attendance_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: Guest Guest_userId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Guest"
    ADD CONSTRAINT "Guest_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: Invoice Invoice_userId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Invoice"
    ADD CONSTRAINT "Invoice_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: Letter Letter_userId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Letter"
    ADD CONSTRAINT "Letter_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: News News_authorId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."News"
    ADD CONSTRAINT "News_authorId_fkey" FOREIGN KEY ("authorId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: Notification Notification_userId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Notification"
    ADD CONSTRAINT "Notification_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: Payment Payment_invoiceId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Payment"
    ADD CONSTRAINT "Payment_invoiceId_fkey" FOREIGN KEY ("invoiceId") REFERENCES public."Invoice"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: Payment Payment_userId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."Payment"
    ADD CONSTRAINT "Payment_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: RewardContribution RewardContribution_attendanceId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."RewardContribution"
    ADD CONSTRAINT "RewardContribution_attendanceId_fkey" FOREIGN KEY ("attendanceId") REFERENCES public."Attendance"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: RewardContribution RewardContribution_userId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."RewardContribution"
    ADD CONSTRAINT "RewardContribution_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: RewardContribution RewardContribution_eventId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."RewardContribution"
    ADD CONSTRAINT "RewardContribution_eventId_fkey" FOREIGN KEY ("eventId") REFERENCES public."Event"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: RewardContribution RewardContribution_verifiedBy_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."RewardContribution"
    ADD CONSTRAINT "RewardContribution_verifiedBy_fkey" FOREIGN KEY ("verifiedBy") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: RewardPointLedger RewardPointLedger_contributionId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."RewardPointLedger"
    ADD CONSTRAINT "RewardPointLedger_contributionId_fkey" FOREIGN KEY ("contributionId") REFERENCES public."RewardContribution"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: RewardPointLedger RewardPointLedger_userId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."RewardPointLedger"
    ADD CONSTRAINT "RewardPointLedger_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: RewardPointLedger RewardPointLedger_eventId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."RewardPointLedger"
    ADD CONSTRAINT "RewardPointLedger_eventId_fkey" FOREIGN KEY ("eventId") REFERENCES public."Event"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: UserBadge UserBadge_userId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."UserBadge"
    ADD CONSTRAINT "UserBadge_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: UserBadge UserBadge_contributionId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."UserBadge"
    ADD CONSTRAINT "UserBadge_contributionId_fkey" FOREIGN KEY ("contributionId") REFERENCES public."RewardContribution"(id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: SosRequest SosRequest_userId_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public."SosRequest"
    ADD CONSTRAINT "SosRequest_userId_fkey" FOREIGN KEY ("userId") REFERENCES public."User"(id) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- PostgreSQL database dump complete
--


