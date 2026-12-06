import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../services/announcement_service.dart';
import '../widgets/announcement_photo.dart';

class AnnouncementEditScreen extends StatefulWidget {
  const AnnouncementEditScreen({super.key, required this.service, required this.announcement});
  final AnnouncementService service;
  final Map<String, dynamic> announcement;

  @override
  State<AnnouncementEditScreen> createState() => _AnnouncementEditScreenState();
}

class _AnnouncementEditScreenState extends State<AnnouncementEditScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _content;
  PlatformFile? _photo;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.announcement['title']?.toString() ?? '');
    _content = TextEditingController(text: widget.announcement['content']?.toString() ?? '');
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final id = int.tryParse(widget.announcement['id'].toString());
    if (id == null || id <= 0) return;
    setState(() => _saving = true);
    try {
      final result = await widget.service.update(id, title: _title.text, content: _content.text, photo: _photo);
      if (mounted) Navigator.pop(context, result['message']?.toString() ?? 'Announcement updated.');
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString().replaceFirst('AuthException: ', ''))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final revision = widget.announcement['photo_revision']?.toString();
    final id = int.tryParse(widget.announcement['id'].toString());
    return Scaffold(appBar: AppBar(title: const Text('Edit Published Announcement')), body: Form(key: _form, child: ListView(padding: const EdgeInsets.all(16), children: [
      TextFormField(controller: _title, enabled: !_saving, maxLength: 255, decoration: const InputDecoration(labelText: 'Announcement name'), validator: (value) => value == null || value.trim().isEmpty ? 'Title is required.' : null),
      const SizedBox(height: 12),
      TextFormField(controller: _content, enabled: !_saving, minLines: 5, maxLines: 10, maxLength: 5000, decoration: const InputDecoration(labelText: 'Message'), validator: (value) => value == null || value.trim().isEmpty ? 'Content is required.' : null),
      if (id != null && revision != null && revision.isNotEmpty) ...[
        const Text('Current photo'),
        AnnouncementPhoto(service: widget.service, id: id, revision: revision),
      ],
      const SizedBox(height: 12),
      AnnouncementPhotoPicker(photo: _photo, enabled: !_saving, onChanged: (file) => setState(() => _photo = file)),
      const SizedBox(height: 20),
      FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Saving...' : 'Save changes')),
    ])));
  }
}
