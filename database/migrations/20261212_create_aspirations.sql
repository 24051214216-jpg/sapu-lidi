-- Tabel aspirasi warga beserta dukungan, komentar, dan jejak status.
-- Jalankan satu kali pada database sapulidi_db melalui DBeaver/psql.
-- Idempotent: tabel/indeks yang sudah ada tidak dibuat ulang, dan
-- constraint yang sudah ada dilewati melalui blok DO.

CREATE TABLE IF NOT EXISTS public."Aspiration" (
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

DO $$
BEGIN
  BEGIN
    ALTER TABLE ONLY public."Aspiration"
      ADD CONSTRAINT "Aspiration_userId_fkey"
      FOREIGN KEY ("userId") REFERENCES public."User"(id)
      ON UPDATE CASCADE ON DELETE RESTRICT;
  EXCEPTION WHEN duplicate_object THEN NULL;
  END;
END $$;

CREATE INDEX IF NOT EXISTS "Aspiration_status_createdAt_idx"
  ON public."Aspiration" (status, "createdAt" DESC);

CREATE TABLE IF NOT EXISTS public."AspirationSupport" (
  id uuid NOT NULL,
  "aspirationId" uuid NOT NULL,
  "userId" uuid NOT NULL,
  "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
  CONSTRAINT "AspirationSupport_pkey" PRIMARY KEY (id),
  CONSTRAINT "AspirationSupport_userId_aspirationId_key"
    UNIQUE ("userId", "aspirationId")
);

DO $$
BEGIN
  BEGIN
    ALTER TABLE ONLY public."AspirationSupport"
      ADD CONSTRAINT "AspirationSupport_aspirationId_fkey"
      FOREIGN KEY ("aspirationId") REFERENCES public."Aspiration"(id)
      ON UPDATE CASCADE ON DELETE CASCADE;
  EXCEPTION WHEN duplicate_object THEN NULL;
  END;
  BEGIN
    ALTER TABLE ONLY public."AspirationSupport"
      ADD CONSTRAINT "AspirationSupport_userId_fkey"
      FOREIGN KEY ("userId") REFERENCES public."User"(id)
      ON UPDATE CASCADE ON DELETE RESTRICT;
  EXCEPTION WHEN duplicate_object THEN NULL;
  END;
END $$;

CREATE INDEX IF NOT EXISTS "AspirationSupport_aspirationId_idx"
  ON public."AspirationSupport" ("aspirationId");

CREATE TABLE IF NOT EXISTS public."AspirationComment" (
  id uuid NOT NULL,
  "aspirationId" uuid NOT NULL,
  "userId" uuid NOT NULL,
  isi text NOT NULL,
  "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
  CONSTRAINT "AspirationComment_pkey" PRIMARY KEY (id)
);

DO $$
BEGIN
  BEGIN
    ALTER TABLE ONLY public."AspirationComment"
      ADD CONSTRAINT "AspirationComment_aspirationId_fkey"
      FOREIGN KEY ("aspirationId") REFERENCES public."Aspiration"(id)
      ON UPDATE CASCADE ON DELETE CASCADE;
  EXCEPTION WHEN duplicate_object THEN NULL;
  END;
  BEGIN
    ALTER TABLE ONLY public."AspirationComment"
      ADD CONSTRAINT "AspirationComment_userId_fkey"
      FOREIGN KEY ("userId") REFERENCES public."User"(id)
      ON UPDATE CASCADE ON DELETE RESTRICT;
  EXCEPTION WHEN duplicate_object THEN NULL;
  END;
END $$;

CREATE INDEX IF NOT EXISTS "AspirationComment_aspirationId_createdAt_idx"
  ON public."AspirationComment" ("aspirationId", "createdAt");

CREATE TABLE IF NOT EXISTS public."AspirationStatusHistory" (
  id uuid NOT NULL,
  "aspirationId" uuid NOT NULL,
  "fromStatus" text,
  "toStatus" text NOT NULL,
  "changedBy" uuid NOT NULL,
  alasan text,
  "createdAt" timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
  CONSTRAINT "AspirationStatusHistory_pkey" PRIMARY KEY (id)
);

DO $$
BEGIN
  BEGIN
    ALTER TABLE ONLY public."AspirationStatusHistory"
      ADD CONSTRAINT "AspirationStatusHistory_aspirationId_fkey"
      FOREIGN KEY ("aspirationId") REFERENCES public."Aspiration"(id)
      ON UPDATE CASCADE ON DELETE CASCADE;
  EXCEPTION WHEN duplicate_object THEN NULL;
  END;
  BEGIN
    ALTER TABLE ONLY public."AspirationStatusHistory"
      ADD CONSTRAINT "AspirationStatusHistory_changedBy_fkey"
      FOREIGN KEY ("changedBy") REFERENCES public."User"(id)
      ON UPDATE CASCADE ON DELETE RESTRICT;
  EXCEPTION WHEN duplicate_object THEN NULL;
  END;
END $$;
