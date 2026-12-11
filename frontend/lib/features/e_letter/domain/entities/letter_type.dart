/// Satu kategori surat dari `GET /letters/types`.
class LetterType {
  const LetterType({
    required this.jenisSurat,
    required this.deskripsi,
  });

  final String jenisSurat;
  final String deskripsi;
}
