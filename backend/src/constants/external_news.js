// Sumber warta terkini berupa kanal RSS resmi media. Tidak memerlukan API
// key maupun biaya, sehingga aman dipakai untuk demo tanpa tagihan kuota.
export const EXTERNAL_NEWS_SOURCES = Object.freeze([
  Object.freeze({
    nama: 'Antara News',
    situs: 'https://www.antaranews.com',
    url: 'https://www.antaranews.com/rss/terkini.xml',
  }),
  Object.freeze({
    nama: 'CNN Indonesia',
    situs: 'https://www.cnnindonesia.com',
    url: 'https://www.cnnindonesia.com/rss',
  }),
  Object.freeze({
    nama: 'Tempo',
    situs: 'https://www.tempo.co',
    url: 'https://rss.tempo.co/nasional',
  }),
]);

// Cache disegarkan paling sering satu jam sekali agar kanal RSS tidak
// dipanggil berulang pada setiap permintaan pengguna.
export const EXTERNAL_NEWS_CACHE_MINUTES = 60;
export const EXTERNAL_NEWS_FETCH_TIMEOUT_MS = 8000;
export const EXTERNAL_NEWS_DEFAULT_LIMIT = 30;
export const EXTERNAL_NEWS_MAX_LIMIT = 60;
// Cache berita lama dibersihkan agar tabel tidak tumbuh tanpa batas.
export const EXTERNAL_NEWS_RETENTION_DAYS = 14;
export const EXTERNAL_NEWS_RINGKASAN_MAX_LENGTH = 280;
