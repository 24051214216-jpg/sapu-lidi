import {
  EXTERNAL_NEWS_CACHE_MINUTES,
  EXTERNAL_NEWS_DEFAULT_LIMIT,
  EXTERNAL_NEWS_FETCH_TIMEOUT_MS,
  EXTERNAL_NEWS_MAX_LIMIT,
  EXTERNAL_NEWS_RETENTION_DAYS,
  EXTERNAL_NEWS_RINGKASAN_MAX_LENGTH,
  EXTERNAL_NEWS_SOURCES,
} from '../constants/external_news.js';
import * as externalNewsRepository from '../repositories/external_news.repository.js';
import { AppError } from '../utils/app_error.js';

function escapeRegExp(value) {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

/** Mengubah entitas XML umum dan CDATA menjadi teks biasa. */
export function decodeXmlEntities(value) {
  if (typeof value !== 'string') return '';

  return value
    .replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, '$1')
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"')
    .replace(/&apos;/g, "'")
    .replace(/&nbsp;/g, ' ')
    .replace(/&amp;/g, '&')
    .replace(/&#x([0-9a-f]+);/gi, (match, hex) => {
      try {
        return String.fromCodePoint(Number.parseInt(hex, 16));
      } catch {
        return match;
      }
    })
    .replace(/&#(\d+);/g, (match, decimal) => {
      try {
        return String.fromCodePoint(Number.parseInt(decimal, 10));
      } catch {
        return match;
      }
    });
}

/** Membersihkan tag HTML dari ringkasan RSS. */
export function stripHtml(value) {
  // CDATA harus dibuka lebih dahulu; bila tidak, isinya dianggap tag HTML
  // dan ikut terhapus (mis. judul CNN Indonesia).
  const unwrapped = decodeXmlEntities(String(value));

  const withoutTags = unwrapped
    .replace(/<script\b[\s\S]*?<\/script>/gi, ' ')
    .replace(/<style\b[\s\S]*?<\/style>/gi, ' ')
    .replace(/<[^>]+>/g, ' ');

  return decodeXmlEntities(withoutTags)
    .replace(/\s+/g, ' ')
    .trim();
}

function extractTag(block, tagName) {
  const pattern = new RegExp(
    `<${escapeRegExp(tagName)}\\b[^>]*>([\\s\\S]*?)<\\/${escapeRegExp(tagName)}>`,
    'i',
  );
  const match = pattern.exec(block);

  return match ? match[1].trim() : null;
}

function extractAttribute(tag, attribute) {
  const pattern = new RegExp(
    `${escapeRegExp(attribute)}\\s*=\\s*("([^"]*)"|'([^']*)')`,
    'i',
  );
  const match = pattern.exec(tag);

  return match ? (match[2] ?? match[3] ?? '').trim() : null;
}

function extractImage(block) {
  const enclosures = block.match(/<enclosure\b[^>]*>/gi) ?? [];

  for (const enclosure of enclosures) {
    const url = extractAttribute(enclosure, 'url');
    const type = extractAttribute(enclosure, 'type');

    if (url && (!type || type.startsWith('image'))) {
      return decodeXmlEntities(url);
    }
  }

  for (const tagName of ['media:content', 'media:thumbnail']) {
    const tags = block.match(
      new RegExp(`<${escapeRegExp(tagName)}\\b[^>]*>`, 'gi'),
    ) ?? [];

    for (const tag of tags) {
      const url = extractAttribute(tag, 'url');
      if (url) return decodeXmlEntities(url);
    }
  }

  return null;
}

function truncate(value, maxLength) {
  if (!value || value.length <= maxLength) return value || null;

  const cut = value.slice(0, maxLength);
  const lastSpace = cut.lastIndexOf(' ');
  const safeCut = lastSpace > maxLength * 0.6 ? cut.slice(0, lastSpace) : cut;

  return `${safeCut.trimEnd()}...`;
}

function toDateOrNull(value) {
  if (!value) return null;

  const date = new Date(value);

  return Number.isNaN(date.getTime()) ? null : date;
}

/**
 * Mengurai satu kanal RSS menjadi daftar berita ternormalisasi.
 * Hanya metadata yang diambil; isi artikel tetap berada di situs penerbit.
 */
export function parseRssFeed(xml, source, fetchedAt = new Date()) {
  if (typeof xml !== 'string' || !xml.trim()) return [];

  const items = [];
  const pattern = /<item\b[^>]*>([\s\S]*?)<\/item>/gi;
  let match;

  while ((match = pattern.exec(xml)) !== null) {
    const block = match[1];
    const judul = stripHtml(extractTag(block, 'title') ?? '');
    const tautan = decodeXmlEntities(
      extractTag(block, 'link') ?? extractTag(block, 'guid') ?? '',
    ).trim();

    if (!judul || !tautan) continue;

    const ringkasan = truncate(
      stripHtml(extractTag(block, 'description') ?? ''),
      EXTERNAL_NEWS_RINGKASAN_MAX_LENGTH,
    );
    const kategori = truncate(
      stripHtml(extractTag(block, 'category') ?? ''),
      60,
    );

    items.push({
      sumber: source.nama,
      sumberUrl: source.situs,
      judul,
      ringkasan,
      gambarUrl: extractImage(block),
      tautan,
      kategori,
      terbitPada: toDateOrNull(
        decodeXmlEntities(extractTag(block, 'pubDate') ?? '').trim(),
      ),
      diambilPada: fetchedAt,
    });
  }

  return items;
}

function isoOrNull(value) {
  if (!value) return null;

  const date = value instanceof Date ? value : new Date(value);

  return Number.isNaN(date.getTime()) ? null : date.toISOString();
}

export function formatExternalNews(row) {
  return {
    id: row.id,
    sumber: row.sumber,
    sumberUrl: row.sumberUrl,
    judul: row.judul,
    ringkasan: row.ringkasan ?? null,
    gambarUrl: row.gambarUrl ?? null,
    tautan: row.tautan,
    kategori: row.kategori ?? null,
    terbitPada: isoOrNull(row.terbitPada),
    diambilPada: isoOrNull(row.diambilPada),
  };
}

function resolveDependencies(dependencies = {}) {
  return {
    repository: dependencies.repository ?? externalNewsRepository,
    fetcher: dependencies.fetcher ?? globalThis.fetch,
    sources: dependencies.sources ?? EXTERNAL_NEWS_SOURCES,
    now: dependencies.now ?? (() => new Date()),
  };
}

async function fetchSource(source, fetcher) {
  if (typeof fetcher !== 'function') {
    throw new Error('Pengambil data RSS tidak tersedia.');
  }

  const signal = typeof AbortSignal !== 'undefined' &&
      typeof AbortSignal.timeout === 'function'
    ? AbortSignal.timeout(EXTERNAL_NEWS_FETCH_TIMEOUT_MS)
    : undefined;

  const response = await fetcher(source.url, {
    headers: {
      Accept: 'application/rss+xml, application/xml, text/xml',
      'User-Agent': 'SapuLidi/1.0 (RSS reader untuk aplikasi RT/RW)',
    },
    signal,
  });

  if (!response?.ok) {
    throw new Error(`HTTP ${response?.status ?? 'tidak dikenal'}`);
  }

  return response.text();
}

/**
 * Menarik seluruh kanal RSS, menyimpan hasilnya ke cache, lalu membersihkan
 * cache lama. Kegagalan satu kanal tidak menggagalkan kanal lain.
 */
export async function refreshExternalNews(dependencies = {}) {
  const { repository, fetcher, sources, now } = resolveDependencies(dependencies);
  const fetchedAt = now();

  const results = await Promise.allSettled(
    sources.map(async (source) => {
      const xml = await fetchSource(source, fetcher);
      return parseRssFeed(xml, source, fetchedAt);
    }),
  );

  const byTautan = new Map();
  const gagal = [];

  results.forEach((result, index) => {
    const source = sources[index];

    if (result.status === 'rejected') {
      gagal.push({
        sumber: source.nama,
        pesan: String(result.reason?.message ?? result.reason).slice(0, 200),
      });
      return;
    }

    if (result.value.length === 0) {
      gagal.push({
        sumber: source.nama,
        pesan: 'Kanal RSS tidak mengembalikan berita.',
      });
      return;
    }

    for (const item of result.value) {
      byTautan.set(item.tautan, item);
    }
  });

  const items = [...byTautan.values()];
  let disimpan = 0;

  if (items.length > 0) {
    disimpan = await repository.saveExternalNews(items);
    await repository.pruneExternalNews(EXTERNAL_NEWS_RETENTION_DAYS);
  }

  return {
    disimpan,
    gagal,
    diambilPada: fetchedAt.toISOString(),
  };
}

function cacheIsStale(latest, current, cacheMinutes) {
  if (!latest) return true;

  const lastFetched = latest instanceof Date ? latest : new Date(latest);

  if (Number.isNaN(lastFetched.getTime())) return true;

  return current.getTime() - lastFetched.getTime() >
    cacheMinutes * 60 * 1000;
}

/**
 * Warta terkini dari cache. Cache disegarkan bila sudah melewati batas
 * waktu; bila seluruh kanal gagal, cache lama tetap disajikan agar halaman
 * tidak kosong saat jaringan bermasalah.
 */
export async function getExternalNews(
  { limit = EXTERNAL_NEWS_DEFAULT_LIMIT, sumber = null, q = null } = {},
  dependencies = {},
) {
  const { repository, now } = resolveDependencies(dependencies);
  const current = now();
  const cacheMinutes =
    dependencies.cacheMinutes ?? EXTERNAL_NEWS_CACHE_MINUTES;

  let latest = await repository.latestFetchedAt();
  let refreshed = false;
  let gagal = [];

  if (cacheIsStale(latest, current, cacheMinutes)) {
    try {
      const result = await refreshExternalNews(dependencies);
      refreshed = result.disimpan > 0;
      gagal = result.gagal;
      latest = await repository.latestFetchedAt();
    } catch (error) {
      gagal = [{ sumber: 'Semua sumber', pesan: error.message }];
    }
  }

  const safeLimit = Math.min(
    Math.max(Number(limit) || EXTERNAL_NEWS_DEFAULT_LIMIT, 1),
    EXTERNAL_NEWS_MAX_LIMIT,
  );

  const rows = await repository.findExternalNews({
    sumber,
    q,
    limit: safeLimit,
  });

  if (rows.length === 0 && !latest) {
    throw new AppError(
      'Warta terkini belum tersedia. Periksa koneksi internet server lalu coba lagi.',
      503,
    );
  }

  return {
    news: rows.map(formatExternalNews),
    total: rows.length,
    sumberTersedia: EXTERNAL_NEWS_SOURCES.map((source) => ({
      nama: source.nama,
      situs: source.situs,
    })),
    cache: {
      diperbaruiPada: isoOrNull(latest),
      segar: !cacheIsStale(latest, current, cacheMinutes),
      disegarkan: refreshed,
      gagal,
    },
  };
}
