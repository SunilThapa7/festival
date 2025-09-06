import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:admin/services/user_service.dart';
import 'package:admin/services/upload_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _displayName = TextEditingController();
  String? _avatarUrl;
  bool _saving = false;
  Future<Map<String, dynamic>?>? _profileFuture;
  Future<List<Map<String, dynamic>>>? _eventsFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _profileFuture = UserService().getMyProfile();
    _eventsFuture = UserService().fetchMyLoginEvents(limit: 25);
    setState(() {});
  }

  @override
  void dispose() {
    _displayName.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final x = await picker.pickImage(source: ImageSource.gallery, imageQuality: 90);
    if (x == null) return;
    final bytes = await x.readAsBytes();
    await _uploadAvatar(bytes, x.name);
  }

  Future<void> _uploadAvatar(Uint8List bytes, String fileName) async {
    setState(() => _saving = true);
    try {
      final url = await UploadService().uploadBytes(bytes: bytes, fileName: fileName, folder: 'avatars');
      await UserService().updateMyProfile(avatarUrl: url);
      _avatarUrl = url;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Avatar updated')));
      }
      _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to upload avatar: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await UserService().updateMyProfile(displayName: _displayName.text.trim().isEmpty ? null : _displayName.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile saved')));
      }
      _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to save profile: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _profileFuture,
        builder: (context, snap) {
          final profile = snap.data ?? const {};
          _displayName.text = _displayName.text.isEmpty ? (profile['display_name']?.toString() ?? '') : _displayName.text;
          _avatarUrl ??= profile['avatar_url']?.toString();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundImage: (_avatarUrl != null && _avatarUrl!.isNotEmpty)
                          ? NetworkImage(_avatarUrl!)
                          : null,
                      child: (_avatarUrl == null || _avatarUrl!.isEmpty)
                          ? const Icon(Icons.person, size: 36)
                          : null,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user?.email ?? '-', style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 4),
                          Text(user?.id ?? '-', style: Theme.of(context).textTheme.bodySmall),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: [
                              OutlinedButton.icon(onPressed: _saving ? null : _pickAvatar, icon: const Icon(Icons.photo), label: const Text('Change avatar')),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text('Display name', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 6),
                TextField(
                  controller: _displayName,
                  decoration: const InputDecoration(hintText: 'Enter your display name'),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(onPressed: _saving ? null : _save, icon: const Icon(Icons.save), label: Text(_saving ? 'Saving...' : 'Save')),
                const SizedBox(height: 24),
                Text('Recent logins', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                FutureBuilder<List<Map<String, dynamic>>>(
                  future: _eventsFuture,
                  builder: (context, esnap) {
                    final events = esnap.data ?? const [];
                    if (esnap.connectionState == ConnectionState.waiting) {
                      return const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()));
                    }
                    if (events.isEmpty) return const Text('No recent logins');
                    return ListView.separated(
                      physics: const NeverScrollableScrollPhysics(),
                      shrinkWrap: true,
                      itemCount: events.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final e = events[i];
                        return ListTile(
                          leading: const Icon(Icons.login),
                          title: Text(e['email']?.toString() ?? '-'),
                          subtitle: Text('${e['via'] ?? 'admin_app'} • ${e['logged_at'] ?? ''}'),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
