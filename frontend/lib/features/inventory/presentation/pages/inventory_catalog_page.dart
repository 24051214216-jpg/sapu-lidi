import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/datasources/inventory_remote_datasource.dart';
import '../../data/repositories/inventory_repository_impl.dart';
import '../../domain/entities/inventory_item.dart';
import '../../domain/repositories/inventory_repository.dart';
import '../../domain/usecases/get_inventory_items.dart';
import 'inventory_detail_page.dart';
import 'loan_form_page.dart';
import 'loan_history_page.dart';

class InventoryCatalogPage extends StatefulWidget {
  const InventoryCatalogPage({
    super.key,
    required this.user,
    this.repository,
  });

  final Map<String, dynamic> user;

  /// Dapat diisi saat pengujian agar halaman tidak memanggil jaringan.
  final InventoryRepository? repository;

  @override
  State<InventoryCatalogPage> createState() => _InventoryCatalogPageState();
}

class _InventoryCatalogPageState extends State<InventoryCatalogPage> {
  static const Color _green = Color(0xFF087A43);
  static const Color _greenSoft = Color(0xFFE5F5EB);
  static const Color _background = Color(0xFFF7F8F7);
  static const Color _text = Color(0xFF202A25);
  static const Color _muted = Color(0xFF77827C);
  static const Color _line = Color(0xFFE9EEEA);
  static const Color _orange = Color(0xFFB7791F);

  final TextEditingController _searchController = TextEditingController();

  late final InventoryRepository _repository;
  late final GetInventoryItems _getInventoryItems;

  List<InventoryItem> _items = const [];
  bool _loading = true;
  String? _error;
  String _selectedCategory = 'Semua';
  bool _onlyAvailable = false;
  bool _availableFirst = true;

  String get _role => widget.user['role']?.toString() ?? 'WARGA';

  bool get _canSubmit => _role == 'WARGA';

  bool get _isReviewer => _role == 'KETUA_RT' || _role == 'KOORDINATOR';

  List<String> get _categories {
    final values = <String>['Semua'];
    final seen = <String>{'Semua'};

    for (final item in _items) {
      final category = item.kategori.trim();
      if (category.isEmpty || !seen.add(category)) continue;
      values.add(category);
    }

    return values;
  }

  int get _totalInventory =>
      _items.fold(0, (sum, item) => sum + item.stokTotal);

  int get _availableInventory =>
      _items.fold(0, (sum, item) => sum + item.stokTersedia);

  int get _borrowedInventory =>
      _items.fold(0, (sum, item) => sum + item.stokDipinjam);

  List<InventoryItem> get _filteredItems {
    final query = _searchController.text.trim().toLowerCase();

    final result = _items.where((item) {
      final categoryMatches =
          _selectedCategory == 'Semua' || item.kategori == _selectedCategory;

      final queryMatches = query.isEmpty ||
          item.namaAset.toLowerCase().contains(query) ||
          item.kategori.toLowerCase().contains(query) ||
          item.kondisi.toLowerCase().contains(query);

      final availabilityMatches = !_onlyAvailable || item.isAvailable;

      return categoryMatches && queryMatches && availabilityMatches;
    }).toList();

    if (_availableFirst) {
      result.sort((a, b) {
        if (a.isAvailable == b.isAvailable) return 0;
        return a.isAvailable ? -1 : 1;
      });
    }

    return result;
  }

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ??
        InventoryRepositoryImpl(
          InventoryRemoteDataSource(DioClient.create()),
        );
    _getInventoryItems = GetInventoryItems(_repository);
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final items = await _getInventoryItems();

      if (!mounted) return;

      setState(() {
        _items = items;
        _loading = false;

        if (!_categories.contains(_selectedCategory)) {
          _selectedCategory = 'Semua';
        }
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = _errorMessage(error);
      });
    }
  }

  String _errorMessage(Object error) {
    if (error is DioException) {
      final statusCode = error.response?.statusCode;
      final data = error.response?.data;
      final serverMessage = data is Map ? data['message']?.toString() : null;

      if (statusCode == 401) {
        return 'Sesi kamu sudah berakhir. Silakan login kembali.';
      }

      if (serverMessage != null && serverMessage.isNotEmpty) {
        return serverMessage;
      }

      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.connectionError) {
        return 'Tidak dapat terhubung ke server SapuLidi. '
            'Pastikan backend berjalan lalu coba lagi.';
      }
    }

    return 'Katalog inventaris belum dapat dimuat. Silakan coba lagi.';
  }

  Future<void> _openHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LoanHistoryPage(
          repository: _repository,
          viewerRole: _role,
          isStaffView: _isReviewer,
          title: _isReviewer
              ? 'Permohonan Peminjaman Warga'
              : 'Riwayat Peminjaman Saya',
        ),
      ),
    );

    if (mounted) {
      _load();
    }
  }

  Future<void> _openLoanForm(InventoryItem item) async {
    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => LoanFormPage(
          item: item,
          repository: _repository,
        ),
      ),
    );

    if (submitted == true && mounted) {
      _load();
    }
  }

  Future<void> _openDetail(InventoryItem item) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InventoryDetailPage(
          repository: _repository,
          assetId: item.id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _background,
      child: RefreshIndicator(
        onRefresh: _load,
        color: _green,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 28),
          children: [
            _buildInventorySummary(),
            const SizedBox(height: 13),
            if (_loading && _items.isEmpty)
              _buildLoadingState()
            else if (_error != null && _items.isEmpty)
              _buildErrorState()
            else ...[
              _buildSearchBar(),
              const SizedBox(height: 10),
              _buildCategoryChips(),
              const SizedBox(height: 17),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Katalog Sarana RT',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _text,
                      ),
                    ),
                  ),
                  Text(
                    '${_filteredItems.length} Barang',
                    style: GoogleFonts.inter(fontSize: 9, color: _muted),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              if (_error != null)
                _buildInlineError()
              else if (_filteredItems.isEmpty)
                _buildEmptyState()
              else
                ..._filteredItems.map(_buildInventoryCard),
              const SizedBox(height: 8),
              _buildBorrowingRules(),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'DATA INVENTARIS TERSINKRON DENGAN SERVER SAPULIDI',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    letterSpacing: 0.6,
                    fontWeight: FontWeight.w700,
                    color: _muted,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 42, 20, 42),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line),
      ),
      child: Column(
        children: [
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: _green),
          ),
          const SizedBox(height: 14),
          Text(
            'Memuat katalog inventaris...',
            style: GoogleFonts.inter(fontSize: 11, color: _muted),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 34, 20, 30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_rounded, size: 42, color: _orange),
          const SizedBox(height: 12),
          Text(
            'Inventaris belum dapat dimuat',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              color: _text,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _error ?? 'Silakan coba lagi.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: _muted,
              fontSize: 10,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }

  Widget _buildInlineError() {
    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFF3D9B0)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: _orange, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _error ?? 'Data terakhir gagal diperbarui.',
              style: GoogleFonts.inter(fontSize: 9, color: _orange),
            ),
          ),
          TextButton(
            onPressed: _load,
            child: const Text('Muat ulang'),
          ),
        ],
      ),
    );
  }

  Widget _buildInventorySummary() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF087A43), Color(0xFF075A35)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: _green.withValues(alpha: 0.16),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.inventory_2_rounded,
                color: Colors.white,
                size: 21,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'INVENTARIS SARANA RT',
                  style: GoogleFonts.inter(
                    color: const Color(0xFFC9F5D8),
                    fontSize: 9,
                    letterSpacing: 0.6,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Material(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: _openHistory,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.history_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _isReviewer ? 'Permohonan' : 'Riwayat',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '$_totalInventory Item',
            style: GoogleFonts.plusJakartaSans(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            '${_items.length} jenis inventaris tercatat',
            style: GoogleFonts.inter(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _summaryValue('Tersedia', '$_availableInventory'),
              const SizedBox(width: 22),
              _summaryValue('Dipinjam', '$_borrowedInventory'),
              const SizedBox(width: 22),
              _summaryValue('Total', '$_totalInventory'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryValue(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.inter(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 9,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 43,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _line),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              style: GoogleFonts.inter(fontSize: 11, color: _text),
              decoration: InputDecoration(
                hintText: 'Cari tenda, kursi, alat kerja...',
                hintStyle: GoogleFonts.inter(fontSize: 10, color: _muted),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 19,
                  color: _muted,
                ),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded, size: 16),
                      ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: _showFilterSheet,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _line),
              ),
              child: const Icon(Icons.tune_rounded, color: _text, size: 19),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryChips() {
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 7),
        itemBuilder: (context, index) {
          final category = _categories[index];
          final selected = _selectedCategory == category;

          return ChoiceChip(
            label: Text(category),
            selected: selected,
            onSelected: (_) => setState(() {
              _selectedCategory = category;
            }),
            showCheckmark: false,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            labelStyle: GoogleFonts.inter(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : const Color(0xFF65716A),
            ),
            selectedColor: _green,
            backgroundColor: Colors.white,
            side: BorderSide(color: selected ? _green : _line),
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 7),
          );
        },
      ),
    );
  }

  Widget _buildInventoryCard(InventoryItem item) {
    final available = item.isAvailable;

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFF0F2F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildItemIcon(item),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: _buildStatusBadge(item)),
                        const SizedBox(width: 4),
                        Icon(_iconForCategory(item.kategori),
                            size: 17, color: _muted),
                      ],
                    ),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: () => _openDetail(item),
                      child: Text(
                        item.namaAset,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          color: _text,
                          fontSize: 12,
                          height: 1.18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.verified_rounded,
                          color: _green,
                          size: 12,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            item.kondisiLabel,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              color: _muted,
                              fontSize: 9,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _buildRuleLine(item),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(height: 1, color: const Color(0xFFF1F3F1)),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                color: _muted,
                size: 14,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${item.kategori} • ${item.stokDipinjam} sedang dipinjam',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(fontSize: 9, color: _muted),
                ),
              ),
              const SizedBox(width: 6),
              if (available && _canSubmit)
                SizedBox(
                  height: 34,
                  child: FilledButton(
                    onPressed: () => _openLoanForm(item),
                    style: FilledButton.styleFrom(
                      backgroundColor: _green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      shape: const StadiumBorder(),
                      elevation: 0,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Pinjam Alat',
                          style: GoogleFonts.inter(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Icon(Icons.arrow_forward_rounded, size: 14),
                      ],
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: available ? _greenSoft : const Color(0xFFFFF2DB),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    available ? 'Stok Tersedia' : 'Stok Habis',
                    style: GoogleFonts.inter(
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                      color: available ? _green : _orange,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildItemIcon(InventoryItem item) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: Container(
        width: 94,
        height: 96,
        color: const Color(0xFFEAF0EB),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Icon(_iconForCategory(item.kategori), color: _green, size: 34),
            Positioned(
              right: 5,
              bottom: 5,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  '${item.stokTersedia}/${item.stokTotal}',
                  style: GoogleFonts.inter(
                    color: _text,
                    fontSize: 7,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(InventoryItem item) {
    final available = item.isAvailable;

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: available ? const Color(0xFFE8F7ED) : const Color(0xFFFFF2DB),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          available ? 'Tersedia ${item.stokTersedia}' : 'Stok Habis',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            color: available ? _green : _orange,
            fontSize: 7,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _buildRuleLine(InventoryItem item) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.rule_rounded, color: _green, size: 12),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            'Jumlah mengikuti stok tersedia',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              color: _green,
              fontSize: 8,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '• Maks. 3 hari',
          style: GoogleFonts.inter(fontSize: 8, color: _muted),
        ),
      ],
    );
  }

  IconData _iconForCategory(String category) {
    switch (category.toLowerCase()) {
      case 'perlengkapan acara':
        return Icons.chair_alt_rounded;
      case 'elektronik':
        return Icons.speaker_rounded;
      case 'peralatan kerja':
        return Icons.agriculture_rounded;
      case 'tenda & panggung':
        return Icons.campaign_rounded;
      case 'kebersihan':
        return Icons.cleaning_services_rounded;
      default:
        return Icons.inventory_2_rounded;
    }
  }

  Widget _buildEmptyState() {
    final hasInventory = _items.isEmpty;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 30, 20, 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line),
      ),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: const BoxDecoration(
              color: _greenSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              hasInventory
                  ? Icons.inventory_2_outlined
                  : Icons.search_off_rounded,
              color: _green,
              size: 27,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            hasInventory ? 'Belum Ada Aset' : 'Barang tidak ditemukan',
            style: GoogleFonts.plusJakartaSans(
              color: _text,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            hasInventory
                ? 'Katalog akan muncul setelah pengurus menambahkan aset '
                    'inventaris.'
                : 'Coba kata kunci lain atau ubah kategori pencarian.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: _muted,
              fontSize: 10,
              height: 1.5,
            ),
          ),
          if (!hasInventory) ...[
            const SizedBox(height: 13),
            TextButton(
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _selectedCategory = 'Semua';
                  _onlyAvailable = false;
                });
              },
              child: Text(
                'Reset Pencarian',
                style: GoogleFonts.inter(
                  color: _green,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBorrowingRules() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F1FF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 31,
            height: 31,
            decoration: const BoxDecoration(
              color: Color(0xFFE0E4FF),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.badge_outlined,
              color: Color(0xFF5366A5),
              size: 17,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aturan Peminjaman Sarana RT',
                  style: GoogleFonts.plusJakartaSans(
                    color: _text,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Peminjaman bebas biaya untuk warga terdaftar. '
                  'Masa pinjam maksimal 3 hari berturut-turut. '
                  'Jumlah barang mengikuti stok tersedia.',
                  style: GoogleFonts.inter(
                    color: const Color(0xFF626B7C),
                    fontSize: 9,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    _ruleTag('Sesuai Stok'),
                    _ruleTag('Tanpa Uang Jaminan'),
                    _ruleTag('Maks. 3 Hari'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ruleTag(String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.check_circle_rounded, color: _green, size: 11),
        const SizedBox(width: 3),
        Text(
          label,
          style: GoogleFonts.inter(
            color: _green,
            fontSize: 8,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Future<void> _showFilterSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, sheetSetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFDDE3DE),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Filter Katalog',
                      style: GoogleFonts.plusJakartaSans(
                        color: _text,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: _green,
                      title: Text(
                        'Tampilkan barang tersedia saja',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        'Sembunyikan barang yang stoknya habis',
                        style: GoogleFonts.inter(fontSize: 10, color: _muted),
                      ),
                      value: _onlyAvailable,
                      onChanged: (value) {
                        setState(() => _onlyAvailable = value);
                        sheetSetState(() {});
                      },
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: _green,
                      title: Text(
                        'Prioritaskan barang tersedia',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        'Barang tersedia ditampilkan lebih dahulu',
                        style: GoogleFonts.inter(fontSize: 10, color: _muted),
                      ),
                      value: _availableFirst,
                      onChanged: (value) {
                        setState(() => _availableFirst = value);
                        sheetSetState(() {});
                      },
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        style: FilledButton.styleFrom(
                          backgroundColor: _green,
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          'Terapkan Filter',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
