import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import 'login_page.dart';

class FormPendaftaranPage extends StatefulWidget {
  const FormPendaftaranPage({super.key});

  @override
  State<FormPendaftaranPage> createState() => _FormPendaftaranPageState();
}

class _FormPendaftaranPageState extends State<FormPendaftaranPage> {
  static const _agamaList = [
    'Islam',
    'Kristen Protestan',
    'Katolik',
    'Hindu',
    'Buddha',
    'Konghucu',
    'Lainnya',
  ];
  static const _documentTypes = <String, String>{
    'kartu_keluarga': 'Kartu Keluarga',
    'ijazah': 'Ijazah terakhir',
    'foto': 'Pas foto',
  };
  static const _maxDocumentSize = 5 * 1024 * 1024;

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _nik = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _birthPlace = TextEditingController();
  final _birthDate = TextEditingController();
  final _childOrder = TextEditingController();
  final _siblings = TextEditingController();
  final _school = TextEditingController();
  final _schoolAddress = TextEditingController();
  final _fatherName = TextEditingController();
  final _motherName = TextEditingController();
  final _fatherJob = TextEditingController();
  final _motherJob = TextEditingController();
  final _fatherIncome = TextEditingController();
  final _motherIncome = TextEditingController();
  final Map<String, UploadDocument> _documents = {};
  final Set<String> _pickingDocuments = {};
  List<dynamic> _history = [];
  bool _loadingHistory = true;
  bool _sending = false;
  String _greeting = '';
  String? _religion;
  DateTime? _dateOfBirth;

  List<TextEditingController> get _textControllers => [
    _name,
    _nik,
    _address,
    _phone,
    _birthPlace,
    _birthDate,
    _childOrder,
    _siblings,
    _school,
    _schoolAddress,
    _fatherName,
    _motherName,
    _fatherJob,
    _motherJob,
    _fatherIncome,
    _motherIncome,
  ];

  @override
  void initState() {
    super.initState();
    _loadGreeting();
    _loadHistory();
  }

  @override
  void dispose() {
    for (final controller in _textControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadGreeting() async {
    final preferences = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => _greeting = preferences.getString('nama') ?? '');
    }
  }

  Future<void> _loadHistory() async {
    setState(() => _loadingHistory = true);
    try {
      final history = await ApiService.pendaftaranSaya();
      if (mounted) setState(() => _history = history);
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  Future<void> _selectDateOfBirth() async {
    final today = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate:
          _dateOfBirth ?? DateTime(today.year - 10, today.month, today.day),
      firstDate: DateTime(1920),
      lastDate: today,
      helpText: 'Pilih tanggal lahir',
      cancelText: 'BATAL',
      confirmText: 'PILIH',
    );
    if (selected == null || !mounted) return;
    setState(() {
      _dateOfBirth = selected;
      _birthDate.text = _formatDate(selected);
    });
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  Future<void> _pickDocument(String field) async {
    final imagesOnly = field == 'foto';
    setState(() => _pickingDocuments.add(field));
    try {
      final selected = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: imagesOnly
            ? ['jpg', 'jpeg', 'png']
            : ['pdf', 'jpg', 'jpeg', 'png'],
      );
      if (selected == null || !mounted) return;
      final selectedSize = await selected.length();
      if (selectedSize == null) {
        _showMessage('Ukuran berkas tidak dapat dibaca. Silakan pilih ulang.');
        return;
      }
      if (selectedSize > _maxDocumentSize) {
        _showMessage('Ukuran ${_documentTypes[field]} maksimal 5 MB.');
        return;
      }
      final bytes = await selected.readAsBytes();
      if (bytes.length > _maxDocumentSize) {
        _showMessage('Ukuran ${_documentTypes[field]} maksimal 5 MB.');
        return;
      }
      setState(() {
        _documents[field] = UploadDocument(
          name: selected.name,
          size: bytes.length,
          bytes: bytes,
        );
      });
    } catch (error) {
      if (mounted) _showMessage('Gagal memilih berkas: $error');
    } finally {
      if (mounted) {
        setState(() => _pickingDocuments.remove(field));
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_documents.length != _documentTypes.length) {
      _showMessage(
        'Unggah Kartu Keluarga, ijazah, dan pas foto terlebih dahulu.',
      );
      return;
    }
    setState(() => _sending = true);
    try {
      await ApiService.kirimPendaftaranLengkap(
        data: {
          'nama_lengkap': _name.text.trim(),
          'nik': _nik.text.trim(),
          'alamat': _address.text.trim(),
          'no_hp': _phone.text.trim(),
          'tempat_lahir': _birthPlace.text.trim(),
          'tanggal_lahir':
              '${_dateOfBirth!.year.toString().padLeft(4, '0')}-'
              '${_dateOfBirth!.month.toString().padLeft(2, '0')}-'
              '${_dateOfBirth!.day.toString().padLeft(2, '0')}',
          'agama': _religion!,
          'anak_ke': _childOrder.text.trim(),
          'jumlah_saudara': _siblings.text.trim(),
          'asal_sekolah': _school.text.trim(),
          'alamat_sekolah_asal': _schoolAddress.text.trim(),
          'nama_ayah': _fatherName.text.trim(),
          'nama_ibu': _motherName.text.trim(),
          'pekerjaan_ayah': _fatherJob.text.trim(),
          'pekerjaan_ibu': _motherJob.text.trim(),
          'penghasilan_ayah': _fatherIncome.text.trim(),
          'penghasilan_ibu': _motherIncome.text.trim(),
        },
        documents: _documents,
      );
      if (!mounted) return;
      _showMessage('Pendaftaran beserta berkas berhasil dikirim.');
      _formKey.currentState!.reset();
      for (final controller in _textControllers) {
        controller.clear();
      }
      setState(() {
        _dateOfBirth = null;
        _religion = null;
        _documents.clear();
      });
      await _loadHistory();
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _sending = false);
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

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String? _required(String? value) =>
      (value?.trim().isEmpty ?? true) ? 'Bagian ini wajib diisi' : null;

  String? _validateChildOrder(String? value) {
    final order = int.tryParse(value ?? '');
    final siblings = int.tryParse(_siblings.text);
    if (order == null || order < 1 || siblings == null || order > siblings) {
      return 'Masukkan urutan anak yang sesuai jumlah bersaudara';
    }
    return null;
  }

  String? _validateSiblingCount(String? value) {
    final count = int.tryParse(value ?? '');
    if (count == null || count < 1 || count > 30) {
      return 'Masukkan jumlah 1 sampai 30 orang';
    }
    final order = int.tryParse(_childOrder.text);
    if (order != null && order > count) {
      return 'Jumlah total tidak boleh lebih kecil dari urutan anak';
    }
    return null;
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    int maxLines = 1,
    int? maxLength,
    String? hint,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      maxLines: maxLines,
      maxLength: maxLength,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        alignLabelWithHint: maxLines > 1,
        counterText: maxLength == null ? null : '',
      ),
      validator: validator ?? _required,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(
              Icons.assignment_turned_in_rounded,
              color: Color(0xFF168477),
              size: 23,
            ),
            SizedBox(width: 9),
            Text('DAFTAR.ID'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: RefreshIndicator(
            onRefresh: _loadHistory,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                _welcomeCard(),
                const SizedBox(height: 27),
                _SectionHeading(
                  title: 'Formulir pendaftaran',
                  subtitle: 'Lengkapi semua data dan dokumen yang diperlukan.',
                  icon: Icons.edit_note_rounded,
                ),
                const SizedBox(height: 14),
                _formCard(),
                const SizedBox(height: 29),
                Row(
                  children: [
                    Expanded(
                      child: _SectionHeading(
                        title: 'Riwayat pendaftaran',
                        subtitle: 'Pantau perkembangan pengajuan Anda.',
                        icon: Icons.history_rounded,
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Muat ulang',
                      onPressed: _loadHistory,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_loadingHistory)
                  const Padding(
                    padding: EdgeInsets.all(28),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_history.isEmpty)
                  const _EmptyHistory()
                else
                  ..._history.map((item) {
                    final entry = item as Map<String, dynamic>;
                    return _HistoryCard(entry: entry);
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _welcomeCard() {
    return Container(
      padding: const EdgeInsets.all(24),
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
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'PORTAL PENDAFTARAN',
                    style: TextStyle(
                      color: Color(0xFFB9E4CD),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  _greeting.isEmpty ? 'Selamat datang!' : 'Halo, $_greeting',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Lengkapi formulir untuk memulai pengajuan Anda.',
                  style: TextStyle(color: Color(0xFFD4E4DC), height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.assignment_outlined,
              color: Colors.white,
              size: 30,
            ),
          ),
        ],
      ),
    );
  }

  Widget _formCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: const Color(0xFFE7ECE8)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08183D3A),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _FormGroupTitle(
              title: 'Data pribadi',
              subtitle: 'Informasi identitas calon pendaftar.',
            ),
            const SizedBox(height: 14),
            _textField(
              controller: _name,
              label: 'Nama lengkap',
              icon: Icons.person_outline_rounded,
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 13),
            _textField(
              controller: _nik,
              label: 'NIK (16 digit)',
              icon: Icons.badge_outlined,
              keyboardType: TextInputType.number,
              maxLength: 16,
              validator: (value) =>
                  RegExp(r'^\d{16}$').hasMatch(value?.trim() ?? '')
                  ? null
                  : 'NIK harus terdiri dari 16 angka',
            ),
            const SizedBox(height: 13),
            _textField(
              controller: _birthPlace,
              label: 'Tempat lahir',
              icon: Icons.location_city_outlined,
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 13),
            TextFormField(
              controller: _birthDate,
              readOnly: true,
              onTap: _selectDateOfBirth,
              decoration: const InputDecoration(
                labelText: 'Tanggal lahir',
                prefixIcon: Icon(Icons.calendar_month_outlined),
                hintText: 'Pilih tanggal lahir',
              ),
              validator: (_) =>
                  _dateOfBirth == null ? 'Tanggal lahir wajib dipilih' : null,
            ),
            const SizedBox(height: 13),
            DropdownButtonFormField<String>(
              initialValue: _religion,
              decoration: const InputDecoration(
                labelText: 'Agama',
                prefixIcon: Icon(Icons.volunteer_activism_outlined),
              ),
              items: [
                for (final agama in _agamaList)
                  DropdownMenuItem(value: agama, child: Text(agama)),
              ],
              onChanged: (value) => setState(() => _religion = value),
              validator: (value) => value == null ? 'Pilih agama' : null,
            ),
            const SizedBox(height: 13),
            _formColumns(
              _textField(
                controller: _childOrder,
                label: 'Anak ke-',
                icon: Icons.format_list_numbered_rounded,
                keyboardType: TextInputType.number,
                validator: _validateChildOrder,
              ),
              _textField(
                controller: _siblings,
                label: 'Total bersaudara',
                icon: Icons.people_outline_rounded,
                keyboardType: TextInputType.number,
                validator: _validateSiblingCount,
              ),
            ),
            const SizedBox(height: 8),
            _textField(
              controller: _address,
              label: 'Alamat tempat tinggal',
              icon: Icons.home_outlined,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 13),
            _textField(
              controller: _phone,
              label: 'Nomor HP',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: (value) =>
                  RegExp(r'^[0-9+]{8,15}$')
                      .hasMatch((value ?? '').replaceAll(' ', ''))
                  ? null
                  : 'Masukkan nomor HP yang valid',
            ),
            const SizedBox(height: 23),
            const Divider(height: 1, color: Color(0xFFEEF1EF)),
            const SizedBox(height: 20),
            const _FormGroupTitle(
              title: 'Asal sekolah',
              subtitle: 'Informasi sekolah terakhir.',
            ),
            const SizedBox(height: 14),
            _textField(
              controller: _school,
              label: 'Nama sekolah asal',
              icon: Icons.school_outlined,
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 13),
            _textField(
              controller: _schoolAddress,
              label: 'Alamat sekolah asal',
              icon: Icons.location_on_outlined,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 23),
            const Divider(height: 1, color: Color(0xFFEEF1EF)),
            const SizedBox(height: 20),
            const _FormGroupTitle(
              title: 'Data orang tua',
              subtitle: 'Nama, pekerjaan, dan penghasilan orang tua.',
            ),
            const SizedBox(height: 14),
            _textField(
              controller: _fatherName,
              label: 'Nama ayah',
              icon: Icons.person_outline_rounded,
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 13),
            _formColumns(
              _textField(
                controller: _fatherJob,
                label: 'Pekerjaan ayah',
                icon: Icons.work_outline_rounded,
                textCapitalization: TextCapitalization.words,
              ),
              _textField(
                controller: _fatherIncome,
                label: 'Penghasilan ayah',
                icon: Icons.payments_outlined,
                hint: 'Contoh: Rp3.000.000/bulan',
              ),
            ),
            const SizedBox(height: 13),
            _textField(
              controller: _motherName,
              label: 'Nama ibu',
              icon: Icons.person_outline_rounded,
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 13),
            _formColumns(
              _textField(
                controller: _motherJob,
                label: 'Pekerjaan ibu',
                icon: Icons.work_outline_rounded,
                textCapitalization: TextCapitalization.words,
              ),
              _textField(
                controller: _motherIncome,
                label: 'Penghasilan ibu',
                icon: Icons.payments_outlined,
                hint: 'Contoh: Rp3.000.000/bulan',
              ),
            ),
            const SizedBox(height: 23),
            const Divider(height: 1, color: Color(0xFFEEF1EF)),
            const SizedBox(height: 20),
            const _FormGroupTitle(
              title: 'Berkas persyaratan',
              subtitle: 'Format PDF, JPG, atau PNG; maksimal 5 MB per berkas.',
            ),
            const SizedBox(height: 13),
            for (final entry in _documentTypes.entries) ...[
              _DocumentPickerCard(
                title: entry.value,
                file: _documents[entry.key],
                isPhoto: entry.key == 'foto',
                loading: _pickingDocuments.contains(entry.key),
                onPressed: _sending ? null : () => _pickDocument(entry.key),
                onRemove: _sending || !_documents.containsKey(entry.key)
                    ? null
                    : () => setState(() => _documents.remove(entry.key)),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 7),
            ElevatedButton.icon(
              onPressed: _sending ? null : _submit,
              icon: _sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 19),
              label: Text(
                _sending ? 'Mengirim pendaftaran...' : 'Kirim pendaftaran',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _formColumns(Widget first, Widget second) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 480) {
          return Column(children: [first, const SizedBox(height: 13), second]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: 12),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}

class _FormGroupTitle extends StatelessWidget {
  const _FormGroupTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: const Color(0xFF183D3A),
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(color: Color(0xFF829089), fontSize: 12),
        ),
      ],
    );
  }
}

class _DocumentPickerCard extends StatelessWidget {
  const _DocumentPickerCard({
    required this.title,
    required this.file,
    required this.isPhoto,
    required this.loading,
    required this.onPressed,
    required this.onRemove,
  });

  final String title;
  final UploadDocument? file;
  final bool isPhoto;
  final bool loading;
  final VoidCallback? onPressed;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final ready = file != null;
    final size = file == null ? '' : _formatSize(file!.size);
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FBF9),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: ready ? const Color(0xFFB8DCCB) : const Color(0xFFE7ECE8),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF5F0),
              borderRadius: BorderRadius.circular(12),
            ),
            child: isPhoto && file != null
                ? Image.memory(file!.bytes, fit: BoxFit.cover)
                : Icon(
                    ready ? Icons.task_alt_rounded : Icons.upload_file_rounded,
                    color: const Color(0xFF168477),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF183D3A),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  ready ? '${file!.name} • $size' : 'Belum ada berkas dipilih',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF829089),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(10),
              child: SizedBox(
                width: 19,
                height: 19,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else if (ready)
            IconButton(
              tooltip: 'Hapus berkas',
              onPressed: onRemove,
              icon: const Icon(Icons.close_rounded),
              color: const Color(0xFFB96057),
            )
          else
            TextButton(onPressed: onPressed, child: const Text('Pilih')),
        ],
      ),
    );
  }

  String _formatSize(int bytes) {
    if (bytes < 1024 * 1024) return '${(bytes / 1024).ceil()} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF5F0),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: const Color(0xFF168477), size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: const Color(0xFF183D3A),
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(color: Color(0xFF829089), fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.entry});

  final Map<String, dynamic> entry;

  @override
  Widget build(BuildContext context) {
    final status = entry['status'] as String? ?? 'menunggu';
    final colors = switch (status) {
      'diterima' => (Colors.green.shade50, Colors.green.shade800),
      'ditolak' => (Colors.red.shade50, Colors.red.shade800),
      _ => (Colors.orange.shade50, Colors.orange.shade900),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE7ECE8)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF5F0),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.description_outlined,
              color: Color(0xFF168477),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry['nama_lengkap'] as String? ?? 'Pendaftaran',
                  style: const TextStyle(
                    color: Color(0xFF183D3A),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'NIK: ${entry['nik'] ?? '-'}',
                  style: const TextStyle(
                    color: Color(0xFF829089),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: colors.$1,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              status.toUpperCase(),
              style: TextStyle(
                color: colors.$2,
                fontSize: 10,
                letterSpacing: 0.3,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(25),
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
            'Belum ada riwayat pendaftaran',
            style: TextStyle(
              color: Color(0xFF183D3A),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Pendaftaran Anda akan ditampilkan di sini.',
            style: TextStyle(color: Color(0xFF829089)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
