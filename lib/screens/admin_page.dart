import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'login_page.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  List<dynamic> _entries = [];
  bool _loading = true;
  final Set<int> _updating = {};

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  Future<void> _loadEntries() async {
    setState(() => _loading = true);
    try {
      final entries = await ApiService.semuaPendaftaran();
      if (mounted) setState(() => _entries = entries);
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _updateStatus(int id, String status) async {
    setState(() => _updating.add(id));
    try {
      await ApiService.ubahStatus(id, status);
      if (mounted) {
        _showMessage('Status berhasil diperbarui.');
        await _loadEntries();
      }
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _updating.remove(id));
    }
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  Future<void> _downloadDocument(
    Map<String, dynamic> entry,
    String kind,
  ) async {
    try {
      final bytes = await ApiService.unduhBerkas(entry['id'] as int, kind);
      final mime = entry['${kind}_mime'] as String? ?? 'image/jpeg';
      final extension = switch (mime) {
        'application/pdf' => 'pdf',
        'image/png' => 'png',
        _ => 'jpg',
      };
      final mimeType = switch (extension) {
        'pdf' => MimeType.pdf,
        'png' => MimeType.png,
        _ => MimeType.jpeg,
      };
      final name = (entry['nama_lengkap'] as String? ?? 'pendaftar').replaceAll(
        RegExp(r'[^a-zA-Z0-9_-]'),
        '_',
      );
      await FileSaver.instance.saveToDownloads(
        name: '${name}_$kind',
        bytes: bytes,
        fileExtension: extension,
        mimeType: mimeType,
      );
      if (mounted) _showMessage('Berkas berhasil disiapkan untuk diunduh.');
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (error) {
      if (mounted) _showMessage('Gagal mengunduh berkas: $error');
    }
  }

  void _showApplicantDetails(Map<String, dynamic> entry) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      builder: (context) => _ApplicantDetailsSheet(
        entry: entry,
        onDownload: (kind) => _downloadDocument(entry, kind),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final waiting = _entries
        .where((item) => (item as Map<String, dynamic>)['status'] == 'menunggu')
        .length;
    final accepted = _entries
        .where((item) => (item as Map<String, dynamic>)['status'] == 'diterima')
        .length;
    final rejected = _entries
        .where((item) => (item as Map<String, dynamic>)['status'] == 'ditolak')
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.grid_view_rounded, color: Color(0xFF168477), size: 21),
            SizedBox(width: 10),
            Text('Ruang Admin'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _loadEntries,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: RefreshIndicator(
            onRefresh: _loadEntries,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                _AdminWelcome(waiting: waiting),
                const SizedBox(height: 22),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth < 560 ? 2 : 4;
                    const spacing = 10.0;
                    final width =
                        (constraints.maxWidth - spacing * (columns - 1)) /
                        columns;
                    final metrics = [
                      _MetricCard(
                        label: 'Semua',
                        value: _entries.length,
                        icon: Icons.folder_open_rounded,
                        accent: const Color(0xFF527A9B),
                        tint: const Color(0xFFEDF3F8),
                      ),
                      _MetricCard(
                        label: 'Menunggu',
                        value: waiting,
                        icon: Icons.hourglass_top_rounded,
                        accent: const Color(0xFFB87924),
                        tint: const Color(0xFFFFF5E7),
                      ),
                      _MetricCard(
                        label: 'Diterima',
                        value: accepted,
                        icon: Icons.check_circle_outline_rounded,
                        accent: const Color(0xFF32806B),
                        tint: const Color(0xFFEBF6F0),
                      ),
                      _MetricCard(
                        label: 'Ditolak',
                        value: rejected,
                        icon: Icons.cancel_outlined,
                        accent: const Color(0xFFB96057),
                        tint: const Color(0xFFFCF0EE),
                      ),
                    ];
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: [
                        for (final metric in metrics)
                          SizedBox(width: width, child: metric),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Daftar pengajuan',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: const Color(0xFF183D3A),
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Tinjau data dan perbarui status pendaftar.',
                            style: TextStyle(color: Color(0xFF829089)),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: const Color(0xFFE7ECE8)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${_entries.length} data',
                        style: const TextStyle(
                          color: Color(0xFF52625A),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(36),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_entries.isEmpty)
                  const _EmptyApplicants()
                else
                  ..._entries.map((item) {
                    final entry = item as Map<String, dynamic>;
                    final id = entry['id'] as int;
                    final status = entry['status'] as String? ?? 'menunggu';
                    return _ApplicantCard(
                      entry: entry,
                      busy: _updating.contains(id),
                      onViewDetails: () => _showApplicantDetails(entry),
                      onAccept: status == 'menunggu'
                          ? () => _updateStatus(id, 'diterima')
                          : null,
                      onReject: status == 'menunggu'
                          ? () => _updateStatus(id, 'ditolak')
                          : null,
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminWelcome extends StatelessWidget {
  const _AdminWelcome({required this.waiting});

  final int waiting;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(23),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF183D3A), Color(0xFF28695B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(23),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'DASHBOARD ADMIN',
                  style: TextStyle(
                    color: Color(0xFFB9E4CD),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.15,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Selamat bertugas',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Kelola pendaftaran dengan mudah dan teratur.',
                  style: TextStyle(color: Color(0xFFD4E4DC), height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(21),
            ),
            child: const Icon(
              Icons.manage_accounts_outlined,
              color: Colors.white,
              size: 38,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    required this.tint,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color accent;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE7ECE8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 31,
                height: 31,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: accent),
              ),
              const Spacer(),
              Text(
                '$value',
                style: TextStyle(
                  color: accent,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF72807A),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ApplicantCard extends StatelessWidget {
  const _ApplicantCard({
    required this.entry,
    required this.busy,
    required this.onViewDetails,
    required this.onAccept,
    required this.onReject,
  });

  final Map<String, dynamic> entry;
  final bool busy;
  final VoidCallback onViewDetails;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;

  @override
  Widget build(BuildContext context) {
    final status = entry['status'] as String? ?? 'menunggu';
    final colors = switch (status) {
      'diterima' => (const Color(0xFFEBF6F0), const Color(0xFF32806B)),
      'ditolak' => (const Color(0xFFFCF0EE), const Color(0xFFB96057)),
      _ => (const Color(0xFFFFF5E7), const Color(0xFFB87924)),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFE7ECE8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF5F0),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  color: Color(0xFF168477),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry['nama_lengkap'] as String? ?? 'Tanpa nama',
                      style: const TextStyle(
                        color: Color(0xFF183D3A),
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      entry['email'] as String? ??
                          entry['nama_akun'] as String? ??
                          'Data pendaftar',
                      style: const TextStyle(
                        color: Color(0xFF829089),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: colors.$1,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    color: colors.$2,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 15),
            child: Divider(height: 1, color: Color(0xFFEEF1EF)),
          ),
          Wrap(
            spacing: 22,
            runSpacing: 10,
            children: [
              _DetailLine(
                icon: Icons.badge_outlined,
                text: 'NIK  ${entry['nik'] ?? '-'}',
              ),
              _DetailLine(
                icon: Icons.phone_outlined,
                text: 'HP  ${entry['no_hp'] ?? '-'}',
              ),
            ],
          ),
          const SizedBox(height: 10),
          _DetailLine(
            icon: Icons.location_on_outlined,
            text: entry['alamat'] as String? ?? '-',
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onViewDetails,
              icon: const Icon(Icons.description_outlined, size: 18),
              label: const Text('Lihat data lengkap & berkas'),
            ),
          ),
          if (busy) ...[
            const SizedBox(height: 18),
            const Center(child: CircularProgressIndicator()),
          ] else if (onAccept != null && onReject != null) ...[
            const SizedBox(height: 17),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onReject,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Tolak'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB96057),
                      side: const BorderSide(color: Color(0xFFEAD6D3)),
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onAccept,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Terima'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ApplicantDetailsSheet extends StatelessWidget {
  const _ApplicantDetailsSheet({required this.entry, required this.onDownload});

  final Map<String, dynamic> entry;
  final ValueChanged<String> onDownload;

  @override
  Widget build(BuildContext context) {
    final date = (entry['tanggal_lahir'] as String? ?? '').split('T').first;
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 30),
        children: [
          Text(
            'Data pendaftar',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: const Color(0xFF183D3A),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            entry['nama_lengkap'] as String? ?? '-',
            style: const TextStyle(color: Color(0xFF72807A)),
          ),
          const SizedBox(height: 20),
          const _DetailsHeading('Identitas'),
          _DataRow(label: 'NIK', value: entry['nik']),
          _DataRow(
            label: 'Tempat, tanggal lahir',
            value:
                '${entry['tempat_lahir'] ?? '-'}, ${date.isEmpty ? '-' : date}',
          ),
          _DataRow(label: 'Agama', value: entry['agama']),
          _DataRow(
            label: 'Anak',
            value:
                'Ke-${entry['anak_ke'] ?? '-'} dari '
                '${entry['jumlah_saudara'] ?? '-'} bersaudara',
          ),
          _DataRow(label: 'Alamat', value: entry['alamat']),
          _DataRow(label: 'Nomor HP', value: entry['no_hp']),
          const SizedBox(height: 16),
          const _DetailsHeading('Asal sekolah'),
          _DataRow(label: 'Nama sekolah', value: entry['asal_sekolah']),
          _DataRow(
            label: 'Alamat sekolah',
            value: entry['alamat_sekolah_asal'],
          ),
          const SizedBox(height: 16),
          const _DetailsHeading('Orang tua'),
          _DataRow(label: 'Nama ayah', value: entry['nama_ayah']),
          _DataRow(label: 'Pekerjaan ayah', value: entry['pekerjaan_ayah']),
          _DataRow(label: 'Penghasilan ayah', value: entry['penghasilan_ayah']),
          _DataRow(label: 'Nama ibu', value: entry['nama_ibu']),
          _DataRow(label: 'Pekerjaan ibu', value: entry['pekerjaan_ibu']),
          _DataRow(label: 'Penghasilan ibu', value: entry['penghasilan_ibu']),
          const SizedBox(height: 16),
          const _DetailsHeading('Berkas persyaratan'),
          for (final document in [
            ('kartu_keluarga', 'Kartu Keluarga'),
            ('ijazah', 'Ijazah terakhir'),
            ('foto', 'Pas foto'),
          ])
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                onPressed: _hasDocument(entry['has_${document.$1}'])
                    ? () => onDownload(document.$1)
                    : null,
                icon: Icon(
                  _hasDocument(entry['has_${document.$1}'])
                      ? Icons.download_rounded
                      : Icons.file_present_outlined,
                  size: 18,
                ),
                label: Text(
                  _hasDocument(entry['has_${document.$1}'])
                      ? 'Unduh ${document.$2}'
                      : '${document.$2} belum tersedia',
                ),
              ),
            ),
        ],
      ),
    );
  }

  bool _hasDocument(dynamic value) => value == true || value == 1;
}

class _DetailsHeading extends StatelessWidget {
  const _DetailsHeading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        title,
        style: const TextStyle(
          color: Color(0xFF168477),
          fontWeight: FontWeight.w800,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _DataRow extends StatelessWidget {
  const _DataRow({required this.label, required this.value});

  final String label;
  final dynamic value;

  @override
  Widget build(BuildContext context) {
    final text = value?.toString();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 145,
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF829089), fontSize: 12),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text == null || text.isEmpty ? '-' : text,
              style: const TextStyle(
                color: Color(0xFF344A41),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: const Color(0xFF829089)),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            text,
            style: const TextStyle(
              color: Color(0xFF52625A),
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyApplicants extends StatelessWidget {
  const _EmptyApplicants();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFE7ECE8)),
      ),
      child: const Column(
        children: [
          Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF168477)),
          SizedBox(height: 11),
          Text(
            'Belum ada pengajuan',
            style: TextStyle(
              color: Color(0xFF183D3A),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Data pendaftaran baru akan muncul di halaman ini.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF829089)),
          ),
        ],
      ),
    );
  }
}
