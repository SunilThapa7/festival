import 'package:flutter/material.dart';
import 'package:admin/models/wish.dart';
import 'package:admin/models/festival.dart';
import 'package:admin/services/wish_service.dart';
import 'package:admin/services/festival_service.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:convert';
import 'package:csv/csv.dart';

class WishesPage extends StatefulWidget {
  const WishesPage({super.key});

  @override
  State<WishesPage> createState() => _WishesPageState();
}

class _WishesPageState extends State<WishesPage> {
  late Future<List<Wish>> _future;
  Future<List<Festival>>? _festivalsFuture;
  String _festivalFilter = '';
  String _search = '';

  @override
  void initState() {
    super.initState();
    _festivalsFuture = FestivalService().fetchFestivals();
    _future = WishService().fetchWishes();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = WishService().fetchWishes(festivalId: _festivalFilter.isEmpty ? null : _festivalFilter);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wishes'),
        actions: [
          IconButton(
            tooltip: 'Export CSV',
            icon: const Icon(Icons.download),
            onPressed: () async {
              try {
                final list = await WishService().fetchWishes(festivalId: _festivalFilter.isEmpty ? null : _festivalFilter);
                final rows = <List<dynamic>>[];
                rows.add(['id', 'festival_id', 'language', 'title', 'message', 'created_at']);
                for (final w in list) {
                  rows.add([w.id, w.festivalId, w.language, w.title, w.message, w.createdAt.toIso8601String()]);
                }
                final csv = const ListToCsvConverter().convert(rows);
                // Use share or save to file; simplest: copy to clipboard-like dialog
                // Here we show a dialog with a TextField to allow copy. In a real app, integrate share/save.
                if (!mounted) return;
                await showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('CSV Export'),
                    content: SizedBox(
                      width: 600,
                      child: SingleChildScrollView(child: SelectableText(csv)),
                    ),
                    actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
                  ),
                );
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
                }
              }
            },
          ),
          IconButton(
            tooltip: 'Import CSV/JSON',
            icon: const Icon(Icons.upload_file),
            onPressed: () async {
              try {
                final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['csv', 'json']);
                if (result == null || result.files.isEmpty) return;
                final file = result.files.first;
                final bytes = file.bytes;
                if (bytes == null) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No file data')));
                  return;
                }
                final content = utf8.decode(bytes);
                List<Wish> parsed = [];
                if (file.extension?.toLowerCase() == 'csv') {
                  final rows = const CsvToListConverter().convert(content, shouldParseNumbers: false);
                  // Expect header in row 0
                  for (int i = 1; i < rows.length; i++) {
                    final r = rows[i];
                    if (r.length < 5) continue;
                    final festivalId = r[1]?.toString() ?? '';
                    final language = r[2]?.toString() ?? 'ne';
                    final title = r[3]?.toString() ?? '';
                    final message = r[4]?.toString() ?? '';
                    if (festivalId.isEmpty || title.isEmpty || message.isEmpty) continue;
                    parsed.add(Wish(
                      id: '00000000-0000-0000-0000-000000000000',
                      festivalId: festivalId,
                      language: language,
                      title: title,
                      message: message,
                      createdAt: DateTime.now(),
                    ));
                  }
                } else {
                  final data = jsonDecode(content);
                  if (data is List) {
                    for (final m in data) {
                      final mm = Map<String, dynamic>.from(m as Map);
                      final festivalId = (mm['festival_id'] ?? '').toString();
                      final language = (mm['language'] ?? 'ne').toString();
                      final title = (mm['title'] ?? '').toString();
                      final message = (mm['message'] ?? '').toString();
                      if (festivalId.isEmpty || title.isEmpty || message.isEmpty) continue;
                      parsed.add(Wish(
                        id: '00000000-0000-0000-0000-000000000000',
                        festivalId: festivalId,
                        language: language,
                        title: title,
                        message: message,
                        createdAt: DateTime.now(),
                      ));
                    }
                  }
                }
                if (parsed.isEmpty) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No valid rows found')));
                  }
                  return;
                }
                // Bulk insert sequentially (simple). Could use RPC/batch for performance.
                for (final w in parsed) {
                  await WishService().createWish(w);
                }
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Imported ${parsed.length} wishes')));
                }
                _refresh();
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Import failed: $e')));
                }
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'New wish',
            onPressed: () async {
              final created = await Navigator.push<Wish?>(
                context,
                MaterialPageRoute(builder: (_) => _WishForm(festivalsFuture: _festivalsFuture)),
              );
              if (created != null) _refresh();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search title/message...'),
                    onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
                  ),
                ),
                const SizedBox(width: 12),
                FutureBuilder<List<Festival>>(
                  future: _festivalsFuture,
                  builder: (context, snap) {
                    final items = snap.data ?? [];
                    return DropdownButton<String>(
                      value: _festivalFilter.isEmpty ? null : _festivalFilter,
                      hint: const Text('Filter by festival'),
                      items: [
                        const DropdownMenuItem(value: '', child: Text('All')),
                        for (final f in items) DropdownMenuItem(value: f.id, child: Text(f.name)),
                      ],
                      onChanged: (v) {
                        setState(() => _festivalFilter = v ?? '');
                        _refresh();
                      },
                    );
                  },
                )
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Wish>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
                var data = snap.data ?? [];
                if (_search.isNotEmpty) {
                  data = data.where((w) => w.title.toLowerCase().contains(_search) || w.message.toLowerCase().contains(_search)).toList();
                }
                if (data.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView(children: const [SizedBox(height: 200), Center(child: Text('No wishes'))]),
                  );
                }
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: data.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) => _WishTile(
                      wish: data[i],
                      onEdit: () async {
                        final updated = await Navigator.push<Wish?>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => _WishForm(existing: data[i], festivalsFuture: _festivalsFuture),
                          ),
                        );
                        if (updated != null) _refresh();
                      },
                      onDelete: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Delete wish?'),
                            content: Text('Are you sure you want to delete "${data[i].title}"?'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
                            ],
                          ),
                        );
                        if (ok == true) {
                          await WishService().deleteWish(data[i].id);
                          _refresh();
                        }
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _WishTile extends StatelessWidget {
  final Wish wish;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const _WishTile({required this.wish, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.message),
        title: Text(wish.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(wish.message, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(icon: const Icon(Icons.edit), onPressed: onEdit),
            IconButton(icon: const Icon(Icons.delete_outline), onPressed: onDelete),
          ],
        ),
      ),
    );
  }
}

class _WishForm extends StatefulWidget {
  final Wish? existing;
  final Future<List<Festival>>? festivalsFuture;
  const _WishForm({this.existing, this.festivalsFuture});

  @override
  State<_WishForm> createState() => _WishFormState();
}

class _WishFormState extends State<_WishForm> {
  final _form = GlobalKey<FormState>();
  String _festivalId = '';
  String _language = 'ne';
  final _title = TextEditingController();
  final _message = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _festivalId = e.festivalId;
      _language = e.language;
      _title.text = e.title;
      _message.text = e.message;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final data = Wish(
        id: widget.existing?.id ?? '00000000-0000-0000-0000-000000000000',
        festivalId: _festivalId,
        language: _language,
        title: _title.text.trim(),
        message: _message.text.trim(),
        createdAt: DateTime.now(),
      );
      if (widget.existing == null) {
        await WishService().createWish(data);
      } else {
        await WishService().updateWish(data);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'New Wish' : 'Edit Wish')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FutureBuilder<List<Festival>>(
                    future: widget.festivalsFuture ?? FestivalService().fetchFestivals(),
                    builder: (context, snap) {
                      final items = snap.data ?? [];
                      return DropdownButtonFormField<String>(
                        value: _festivalId.isEmpty && items.isNotEmpty ? items.first.id : (_festivalId.isEmpty ? null : _festivalId),
                        items: [
                          for (final f in items) DropdownMenuItem(value: f.id, child: Text(f.name)),
                        ],
                        onChanged: (v) => setState(() => _festivalId = v ?? ''),
                        decoration: const InputDecoration(labelText: 'Festival'),
                        validator: (v) => (v == null || v.isEmpty) ? 'Select festival' : null,
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _language,
                    items: const [
                      DropdownMenuItem(value: 'ne', child: Text('Nepali')),
                      DropdownMenuItem(value: 'en', child: Text('English')),
                    ],
                    onChanged: (v) => setState(() => _language = v ?? 'ne'),
                    decoration: const InputDecoration(labelText: 'Language'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _title,
                    decoration: const InputDecoration(labelText: 'Title'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _message,
                    minLines: 3,
                    maxLines: 6,
                    decoration: const InputDecoration(labelText: 'Message'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: const Icon(Icons.save),
                    label: Text(_saving ? 'Saving...' : 'Save'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
