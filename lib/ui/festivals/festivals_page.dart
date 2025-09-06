import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:admin/models/festival.dart';
import 'package:admin/services/festival_service.dart';
import 'package:admin/services/upload_service.dart';

class FestivalsPage extends StatefulWidget {
  const FestivalsPage({super.key});

  @override
  State<FestivalsPage> createState() => _FestivalsPageState();
}

class _FestivalsPageState extends State<FestivalsPage> {
  late Future<List<Festival>> _future;

  @override
  void initState() {
    super.initState();
    _future = FestivalService().fetchFestivals();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = FestivalService().fetchFestivals();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Festivals'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'New festival',
            onPressed: () async {
              final created = await Navigator.push<Festival?>(
                context,
                MaterialPageRoute(builder: (_) => const _FestivalForm()),
              );
              if (created != null) _refresh();
            },
          ),
        ],
      ),
      body: FutureBuilder<List<Festival>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}'));
          }
          final data = snap.data ?? [];
          if (data.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                children: const [SizedBox(height: 200), Center(child: Text('No festivals'))],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: data.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) => _FestivalTile(
                festival: data[i],
                onEdit: () async {
                  final updated = await Navigator.push<Festival?>(
                    context,
                    MaterialPageRoute(builder: (_) => _FestivalForm(existing: data[i])),
                  );
                  if (updated != null) _refresh();
                },
                onDelete: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Delete festival?'),
                      content: Text('Are you sure you want to delete "${data[i].name}"?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await FestivalService().deleteFestival(data[i].id);
                    _refresh();
                  }
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FestivalTile extends StatelessWidget {
  final Festival festival;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const _FestivalTile({required this.festival, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            width: 72,
            height: 48,
            child: Image.network(
              festival.heroImageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: Colors.grey[300],
                child: const Icon(Icons.image_not_supported),
              ),
            ),
          ),
        ),
        title: Text(festival.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(festival.description, maxLines: 2, overflow: TextOverflow.ellipsis),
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

class _FestivalForm extends StatefulWidget {
  final Festival? existing;
  const _FestivalForm({this.existing});

  @override
  State<_FestivalForm> createState() => _FestivalFormState();
}

class _FestivalFormState extends State<_FestivalForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _desc = TextEditingController();
  String _category = 'religious';
  DateTime? _date;
  bool _active = true;
  int _sort = 0;
  String _imageUrl = '';
  Uint8List? _pickedBytes;
  String? _pickedName;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _name.text = e.name;
      _desc.text = e.description;
      _category = e.category;
      _date = e.startDate;
      _active = e.isActive;
      _sort = e.sortOrder;
      _imageUrl = e.heroImageUrl;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final x = await picker.pickImage(source: ImageSource.gallery, imageQuality: 90);
    if (x == null) return;
    _pickedBytes = await x.readAsBytes();
    _pickedName = x.name;
    setState(() {});
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      String url = _imageUrl;
      if (_pickedBytes != null && _pickedName != null) {
        url = await UploadService().uploadBytes(bytes: _pickedBytes!, fileName: _pickedName!, folder: 'festivals');
      }
      final data = Festival(
        id: widget.existing?.id ?? '00000000-0000-0000-0000-000000000000', // will be ignored for insert
        name: _name.text.trim(),
        description: _desc.text.trim(),
        heroImageUrl: url,
        category: _category,
        startDate: _date,
        isActive: _active,
        sortOrder: _sort,
      );
      if (widget.existing == null) {
        await FestivalService().createFestival(data);
      } else {
        await FestivalService().updateFestival(data);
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
    final imagePreview = _pickedBytes != null
        ? Image.memory(_pickedBytes!, height: 120, fit: BoxFit.cover)
        : (_imageUrl.isNotEmpty
            ? Image.network(_imageUrl, height: 120, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported))
            : const Icon(Icons.image, size: 64));

    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'New Festival' : 'Edit Festival')),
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
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(labelText: 'Name'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _desc,
                    minLines: 2,
                    maxLines: 5,
                    decoration: const InputDecoration(labelText: 'Description'),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _category,
                        items: const [
                          DropdownMenuItem(value: 'religious', child: Text('Religious')),
                          DropdownMenuItem(value: 'national', child: Text('National')),
                          DropdownMenuItem(value: 'cultural', child: Text('Cultural')),
                          DropdownMenuItem(value: 'seasonal', child: Text('Seasonal')),
                        ],
                        onChanged: (v) => setState(() => _category = v ?? 'religious'),
                        decoration: const InputDecoration(labelText: 'Category'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final now = DateTime.now();
                          final picked = await showDatePicker(
                            context: context,
                            firstDate: DateTime(now.year - 5),
                            lastDate: DateTime(now.year + 5),
                            initialDate: _date ?? now,
                          );
                          if (picked != null) setState(() => _date = picked);
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(labelText: 'Start date'),
                          child: Text(_date != null ? _date!.toIso8601String().split('T').first : 'Tap to pick'),
                        ),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: TextFormField(
                        initialValue: _sort.toString(),
                        decoration: const InputDecoration(labelText: 'Sort order'),
                        keyboardType: TextInputType.number,
                        onChanged: (v) => _sort = int.tryParse(v) ?? 0,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SwitchListTile(
                        title: const Text('Active'),
                        value: _active,
                        onChanged: (v) => setState(() => _active = v),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  Text('Hero image', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  SizedBox(height: 120, child: Center(child: imagePreview)),
                  const SizedBox(height: 8),
                  Row(children: [
                    ElevatedButton.icon(onPressed: _pickImage, icon: const Icon(Icons.photo_library), label: const Text('Pick image')),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        initialValue: _imageUrl,
                        decoration: const InputDecoration(labelText: 'or paste image URL'),
                        onChanged: (v) => _imageUrl = v,
                      ),
                    ),
                  ]),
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
