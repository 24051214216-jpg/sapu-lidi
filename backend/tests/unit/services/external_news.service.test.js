import assert from 'node:assert/strict';
import test from 'node:test';

import {
  formatExternalNews,
  getExternalNews,
  parseRssFeed,
  refreshExternalNews,
  stripHtml,
} from '../../../src/services/external_news.service.js';

const SUMBER = Object.freeze({
  nama: 'Contoh Media',
  situs: 'https://contoh.test',
  url: 'https://contoh.test/rss',
});

const RSS_XML = `<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0">
  <channel>
    <title>Contoh Media</title>
    <item>
      <title><![CDATA[Judul Satu]]></title>
      <link>https://contoh.test/satu</link>
      <description><![CDATA[<p>Ringkasan &amp; info penting.</p>]]></description>
      <pubDate>Mon, 14 Dec 2026 06:00:00 +0700</pubDate>
      <enclosure type="image/jpeg" url="https://contoh.test/gambar.jpg?a=1&amp;b=2" />
    </item>
    <item>
      <title>Judul Dua</title>
      <guid>https://contoh.test/dua</guid>
      <description>Ringkasan dua tanpa HTML.</description>
      <category>Nasional</category>
    </item>
    <item>
      <title>Tanpa Tautan</title>
      <description>Item ini harus dilewati.</description>
    </item>
  </channel>
</rss>`;

function rssResponse(xml = RSS_XML) {
  return {
    ok: true,
    status: 200,
    text: async () => xml,
  };
}

function createRepository({ latest = null, rows = [] } = {}) {
  const state = {
    latest,
    rows,
    saved: [],
    pruned: 0,
  };

  return {
    state,
    latestFetchedAt: async () => state.latest,
    saveExternalNews: async (items) => {
      state.saved = items;
      state.latest = new Date('2026-12-14T07:00:00.000Z');
      state.rows = items.map((item, index) => ({
        id: `00000000-0000-4000-8000-00000000000${index}`,
        ...item,
      }));
      return items.length;
    },
    pruneExternalNews: async () => {
      state.pruned += 1;
      return 0;
    },
    findExternalNews: async () => state.rows,
  };
}

test('stripHtml membuka CDATA dan membersihkan tag', () => {
  assert.equal(
    stripHtml('<![CDATA[<p>Halo &amp; selamat pagi</p>]]>'),
    'Halo & selamat pagi',
  );
});

test('parseRssFeed menormalkan judul CDATA, guid, gambar, dan ringkasan', () => {
  const items = parseRssFeed(
    RSS_XML,
    SUMBER,
    new Date('2026-12-14T07:00:00.000Z'),
  );

  assert.equal(items.length, 2);
  assert.equal(items[0].judul, 'Judul Satu');
  assert.equal(items[0].tautan, 'https://contoh.test/satu');
  assert.equal(items[0].ringkasan, 'Ringkasan & info penting.');
  assert.equal(
    items[0].gambarUrl,
    'https://contoh.test/gambar.jpg?a=1&b=2',
  );
  assert.equal(items[0].sumber, 'Contoh Media');
  assert.ok(items[0].terbitPada instanceof Date);

  assert.equal(items[1].judul, 'Judul Dua');
  assert.equal(items[1].tautan, 'https://contoh.test/dua');
  assert.equal(items[1].kategori, 'Nasional');
  assert.equal(items[1].gambarUrl, null);
});

test('parseRssFeed mengembalikan daftar kosong untuk isi bukan RSS', () => {
  assert.deepEqual(parseRssFeed('<html><body>Blokir</body></html>', SUMBER), []);
  assert.deepEqual(parseRssFeed('', SUMBER), []);
});

test('refreshExternalNews menyimpan hasil dan melaporkan kanal gagal', async () => {
  const repository = createRepository();
  const fetcher = async (url) => {
    if (url.includes('gagal')) {
      throw new Error('Koneksi ditolak.');
    }
    return rssResponse();
  };

  const result = await refreshExternalNews({
    repository,
    fetcher,
    sources: [
      SUMBER,
      { ...SUMBER, nama: 'Media Gagal', url: 'https://gagal.test/rss' },
    ],
    now: () => new Date('2026-12-14T07:00:00.000Z'),
  });

  assert.equal(result.disimpan, 2);
  assert.equal(result.gagal.length, 1);
  assert.equal(result.gagal[0].sumber, 'Media Gagal');
  assert.equal(repository.state.pruned, 1);
  assert.equal(repository.state.saved.length, 2);
});

test('getExternalNews memakai cache yang masih segar tanpa menarik ulang', async () => {
  const repository = createRepository({
    latest: new Date('2026-12-14T06:50:00.000Z'),
    rows: [
      {
        id: '00000000-0000-4000-8000-000000000001',
        sumber: 'Contoh Media',
        sumberUrl: 'https://contoh.test',
        judul: 'Judul Satu',
        ringkasan: 'Ringkasan.',
        gambarUrl: null,
        tautan: 'https://contoh.test/satu',
        kategori: null,
        terbitPada: new Date('2026-12-14T06:00:00.000Z'),
        diambilPada: new Date('2026-12-14T06:50:00.000Z'),
      },
    ],
  });

  let fetchCalls = 0;
  const result = await getExternalNews(
    { limit: 10 },
    {
      repository,
      fetcher: async () => {
        fetchCalls += 1;
        return rssResponse();
      },
      sources: [SUMBER],
      now: () => new Date('2026-12-14T07:00:00.000Z'),
    },
  );

  assert.equal(fetchCalls, 0);
  assert.equal(result.total, 1);
  assert.equal(result.cache.segar, true);
  assert.equal(result.cache.disegarkan, false);
  assert.equal(result.news[0].judul, 'Judul Satu');
  assert.equal(result.news[0].terbitPada, '2026-12-14T06:00:00.000Z');
});

test('getExternalNews menyegarkan cache kedaluwarsa', async () => {
  const repository = createRepository({
    latest: new Date('2026-12-14T05:00:00.000Z'),
  });

  const result = await getExternalNews(
    {},
    {
      repository,
      fetcher: async () => rssResponse(),
      sources: [SUMBER],
      now: () => new Date('2026-12-14T07:00:00.000Z'),
    },
  );

  assert.equal(result.total, 2);
  assert.equal(result.cache.segar, true);
  assert.equal(result.cache.disegarkan, true);
  assert.equal(result.cache.gagal.length, 0);
});

test('getExternalNews menyajikan cache lama saat seluruh kanal gagal', async () => {
  const repository = createRepository({
    latest: new Date('2026-12-14T05:00:00.000Z'),
    rows: [
      {
        id: '00000000-0000-4000-8000-000000000001',
        sumber: 'Contoh Media',
        sumberUrl: 'https://contoh.test',
        judul: 'Judul Lama',
        ringkasan: null,
        gambarUrl: null,
        tautan: 'https://contoh.test/lama',
        kategori: null,
        terbitPada: null,
        diambilPada: new Date('2026-12-14T05:00:00.000Z'),
      },
    ],
  });

  const result = await getExternalNews(
    {},
    {
      repository,
      fetcher: async () => {
        throw new Error('Jaringan mati.');
      },
      sources: [SUMBER],
      now: () => new Date('2026-12-14T07:00:00.000Z'),
    },
  );

  assert.equal(result.total, 1);
  assert.equal(result.cache.segar, false);
  assert.equal(result.cache.disegarkan, false);
  assert.equal(result.cache.gagal[0].sumber, 'Contoh Media');
  assert.equal(result.news[0].judul, 'Judul Lama');
});

test('getExternalNews memberi 503 bila cache kosong dan kanal gagal', async () => {
  const repository = createRepository();

  await assert.rejects(
    () =>
      getExternalNews(
        {},
        {
          repository,
          fetcher: async () => {
            throw new Error('Jaringan mati.');
          },
          sources: [SUMBER],
          now: () => new Date('2026-12-14T07:00:00.000Z'),
        },
      ),
    (error) => {
      assert.equal(error.statusCode, 503);
      return true;
    },
  );
});

test('formatExternalNews mengubah waktu menjadi ISO dan null dengan aman', () => {
  const formatted = formatExternalNews({
    id: 'id-1',
    sumber: 'Contoh Media',
    sumberUrl: 'https://contoh.test',
    judul: 'Judul',
    ringkasan: null,
    gambarUrl: null,
    tautan: 'https://contoh.test/judul',
    kategori: null,
    terbitPada: new Date('2026-12-14T06:00:00.000Z'),
    diambilPada: 'bukan-tanggal',
  });

  assert.equal(formatted.terbitPada, '2026-12-14T06:00:00.000Z');
  assert.equal(formatted.diambilPada, null);
  assert.equal(formatted.ringkasan, null);
});
