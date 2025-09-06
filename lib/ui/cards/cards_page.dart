import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:admin/models/card_template.dart';
import 'package:admin/models/festival.dart';
import 'package:admin/services/cards_service.dart';
import 'package:admin/services/festival_service.dart';

class CardsPage extends StatefulWidget {
  const CardsPage({super.key});

  @override
  State<CardsPage> createState() => _CardsPageState();
}

class _CardsPageState extends State<CardsPage> {
  late Future<List<CardTemplate>> _future;
  Future<List<Festival>>? _festivalsFuture;
  String _festivalFilter = '';

  @override
  void initState() {
    super.initState();
    _festivalsFuture = FestivalService().fetchFestivals();
    _future = CardsService().fetchCards();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = CardsService().fetchCards(festivalId: _festivalFilter.isEmpty ? null : _festivalFilter);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cards'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'New card',
            onPressed: () async {
              final created = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => _CardForm(festivalsFuture: _festivalsFuture)),
              );
              if (created == true) _refresh();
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
            child: FutureBuilder<List<CardTemplate>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
                final data = snap.data ?? [];
                if (data.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView(children: const [SizedBox(height: 200), Center(child: Text('No cards'))]),
                  );
                }
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 4 / 5,
                    ),
                    itemCount: data.length,
                    itemBuilder: (context, i) => _CardTile(
                      item: data[i],
                      onEdit: () async {
                        final updated = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => _CardForm(existing: data[i], festivalsFuture: _festivalsFuture),
                          ),
                        );
                        if (updated == true) _refresh();
                      },
                      onDelete: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Delete card?'),
                            content: const Text('Are you sure you want to delete this card?'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
                            ],
                          ),
                        );
                        if (ok == true) {
                          await CardsService().deleteCard(data[i].id);
                          _refresh();
                        }
                      },
                      onTogglePublish: (val) async {
                        final updated = CardTemplate(
                          id: data[i].id,
                          festivalId: data[i].festivalId,
                          backgroundUrl: data[i].backgroundUrl,
                          isPublished: val,
                          createdAt: data[i].createdAt,
                        );
                        await CardsService().updateCard(updated);
                        _refresh();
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

class _CardTile extends StatelessWidget {
  final CardTemplate item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<bool> onTogglePublish;
  const _CardTile({required this.item, required this.onEdit, required this.onDelete, required this.onTogglePublish});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: item.backgroundUrl.isNotEmpty
                ? Image.network(
                    item.backgroundUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported),
                  )
                : const Center(child: Icon(Icons.image, size: 48)),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(child: Text('Published', style: Theme.of(context).textTheme.bodySmall)),
                Switch(value: item.isPublished, onChanged: onTogglePublish),
                IconButton(icon: const Icon(Icons.edit), onPressed: onEdit),
                IconButton(icon: const Icon(Icons.delete_outline), onPressed: onDelete),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardForm extends StatefulWidget {
  final CardTemplate? existing;
  final Future<List<Festival>>? festivalsFuture;
  const _CardForm({this.existing, this.festivalsFuture});

  @override
  State<_CardForm> createState() => _CardFormState();
}

class _CardFormState extends State<_CardForm> {
  final _form = GlobalKey<FormState>();
  String _festivalId = '';
  bool _published = false;
  String _url = '';
  Uint8List? _bytes;
  String? _fileName;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _festivalId = e.festivalId;
      _published = e.isPublished;
      _url = e.backgroundUrl;
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final x = await picker.pickImage(source: ImageSource.gallery, imageQuality: 90);
    if (x == null) return;
    _bytes = await x.readAsBytes();
    _fileName = x.name;
    setState(() {});
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      if (widget.existing == null) {
        await CardsService().createCard(
          festivalId: _festivalId,
          backgroundBytes: _bytes,
          fileName: _fileName,
          backgroundUrl: _bytes == null ? _url : null,
          isPublished: _published,
        );
      } else {
        final updated = CardTemplate(
          id: widget.existing!.id,
          festivalId: _festivalId,
          backgroundUrl: _bytes != null && _fileName != null
              ? (await CardsService()
                  .createCard(festivalId: _festivalId, backgroundBytes: _bytes, fileName: _fileName, isPublished: _published))
                  .backgroundUrl
              : _url,
          isPublished: _published,
          createdAt: widget.existing!.createdAt,
        );
        await CardsService().updateCard(updated);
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
    final preview = _bytes != null
        ? Image.memory(_bytes!, height: 160, fit: BoxFit.cover)
        : (_url.isNotEmpty
            ? Image.network(_url, height: 160, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported))
            : const Icon(Icons.image, size: 64));

    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'New Card' : 'Edit Card')),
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
                        items: [for (final f in items) DropdownMenuItem(value: f.id, child: Text(f.name))],
                        onChanged: (v) => setState(() => _festivalId = v ?? ''),
                        decoration: const InputDecoration(labelText: 'Festival'),
                        validator: (v) => (v == null || v.isEmpty) ? 'Select festival' : null,
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text('Published'),
                    value: _published,
                    onChanged: (v) => setState(() => _published = v),
                  ),
                  const SizedBox(height: 12),
                  Text('Background image', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  SizedBox(height: 160, child: Center(child: preview)),
                  const SizedBox(height: 8),
                  Row(children: [
                    ElevatedButton.icon(onPressed: _pickImage, icon: const Icon(Icons.photo_library), label: const Text('Pick image')),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        initialValue: _url,
                        decoration: const InputDecoration(labelText: 'or paste image URL'),
                        onChanged: (v) => _url = v,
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
