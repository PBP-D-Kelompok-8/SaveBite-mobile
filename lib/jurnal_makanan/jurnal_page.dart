import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:savebite_mobile/jurnal_makanan/models/food_log.dart';
import 'package:savebite_mobile/jurnal_makanan/services/food_log_service.dart';
import 'package:savebite_mobile/request_board/services/session_client.dart';
import 'package:savebite_mobile/widgets/left_drawer.dart';
import 'package:savebite_mobile/jurnal_makanan/food_log_form_page.dart';

class JurnalPage extends StatefulWidget {
  const JurnalPage({super.key});

  @override
  State<JurnalPage> createState() => _JurnalPageState();
}

class _JurnalPageState extends State<JurnalPage> {
  late final FoodLogService _service;
  final _searchCtrl = TextEditingController();

  final List<FoodLog> _logs = [];
  FoodLogSummary? _summary;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasNext = false;
  int _page = 1;
  String? _error;
  String _status = ''; // '' = semua
  String _query = '';

  @override
  void initState() {
    super.initState();
    _service = FoodLogService(context.read<SaveBiteSessionClient>());
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  /// Muat ulang dari halaman 1 (list + summary).
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _service.fetchLogs(page: 1, status: _status, query: _query),
        _service.fetchSummary(),
      ]);
      final page = results[0] as FoodLogPage;
      if (!mounted) return;
      setState(() {
        _logs
          ..clear()
          ..addAll(page.logs);
        _summary = results[1] as FoodLogSummary;
        _hasNext = page.hasNext;
        _page = 1;
        _loading = false;
      });
    } on FoodLogException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Terjadi kesalahan: $e';
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasNext) return;
    setState(() => _loadingMore = true);
    try {
      final page = await _service.fetchLogs(
        page: _page + 1,
        status: _status,
        query: _query,
      );
      if (!mounted) return;
      setState(() {
        _logs.addAll(page.logs);
        _hasNext = page.hasNext;
        _page += 1;
        _loadingMore = false;
      });
    } on FoodLogException catch (e) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  String _fmtDate(DateTime d) {
    final l = d.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(l.day)}/${two(l.month)}/${l.year} ${two(l.hour)}:${two(l.minute)}';
  }

  Future<void> _openForm([FoodLog? log]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => FoodLogFormPage(log: log)),
    );
    if (saved == true && mounted) {
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Catatan berhasil disimpan.')),
      );
    }
  }

    Future<void> _confirmDelete(FoodLog log) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus catatan?'),
        content: Text('Catatan "${log.foodName}" akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await _service.deleteLog(log.id);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Catatan berhasil dihapus.')),
      );
    } on FoodLogException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Jurnal Jejak Makanan'),
      ),
      drawer: const LeftDrawer(),
            floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 100),
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Center(
            child: ElevatedButton(
              onPressed: _load,
              child: const Text('Coba lagi'),
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_summary != null) _SummaryCard(summary: _summary!),
        const SizedBox(height: 16),
        _buildFilters(),
        const SizedBox(height: 12),
        if (_logs.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: Text('Belum ada catatan makanan.')),
          )
        else
          ..._logs.map(_buildLogTile),
        if (_hasNext)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Center(
              child: _loadingMore
                  ? const CircularProgressIndicator()
                  : OutlinedButton(
                      onPressed: _loadMore,
                      child: const Text('Muat lebih banyak'),
                    ),
            ),
          ),
      ],
    );
  }

  Widget _buildFilters() {
    return Column(
      children: [
        TextField(
          controller: _searchCtrl,
          decoration: const InputDecoration(
            hintText: 'Cari nama makanan',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
          textInputAction: TextInputAction.search,
          onSubmitted: (v) {
            _query = v.trim();
            _load();
          },
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final o in const [
              ['', 'Semua'],
              ['terselamatkan', 'Terselamatkan'],
              ['terbuang', 'Terbuang'],
            ])
              ChoiceChip(
                label: Text(o[1]),
                selected: _status == o[0],
                onSelected: (_) {
                  _status = o[0];
                  _load();
                },
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildLogTile(FoodLog log) {
    final color = log.isSaved ? Colors.green : Colors.red;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: () => _openForm(log),
        leading: Icon(
          log.isSaved ? Icons.check_circle : Icons.delete_forever,
          color: color,
        ),
        title: Text(
          log.foodName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${log.quantity} ${log.unitDisplay} • ${log.statusDisplay}\n'
          '${_fmtDate(log.completedAt)}'
          '${log.notes.isNotEmpty ? '\n${log.notes}' : ''}',
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          onSelected: (v) {
            if (v == 'edit') _openForm(log);
            if (v == 'delete') _confirmDelete(log);
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'delete', child: Text('Hapus')),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final FoodLogSummary summary;
  const _SummaryCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final pct = summary.savedPercentage.toDouble();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Success Rate',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              '${pct.toStringAsFixed(1)}% makanan terselamatkan',
              style: const TextStyle(fontSize: 22),
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: (pct / 100).clamp(0.0, 1.0),
              minHeight: 8,
            ),
            const SizedBox(height: 8),
            Text(
              'Terselamatkan: ${summary.savedCount}  •  '
              'Terbuang: ${summary.wastedCount}  •  '
              'Total: ${summary.totalCount}',
            ),
          ],
        ),
      ),
    );
  }
}