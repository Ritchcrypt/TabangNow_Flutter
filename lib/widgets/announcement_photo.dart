import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../services/announcement_service.dart';

class AnnouncementPhotoPicker extends StatelessWidget {
  const AnnouncementPhotoPicker({super.key, required this.photo, required this.enabled, required this.onChanged});
  final PlatformFile? photo;
  final bool enabled;
  final ValueChanged<PlatformFile?> onChanged;

  Future<void> _pick(BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'], withData: false);
      if (!context.mounted || result == null || result.files.isEmpty) return;
      final file = result.files.single;
      if (file.path == null || file.size <= 0 || file.size > 20 * 1024 * 1024) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Choose a readable JPG, PNG or WEBP photo up to 20 MB.')));
        return;
      }
      onChanged(file);
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unable to select photo.')));
    }
  }

  @override
  Widget build(BuildContext context) => Row(children: [
    Expanded(child: OutlinedButton.icon(onPressed: enabled ? () => _pick(context) : null, icon: const Icon(Icons.add_photo_alternate_outlined), label: Text(photo?.name ?? 'Select photo (optional)', overflow: TextOverflow.ellipsis))),
    if (photo != null) IconButton(tooltip: 'Remove selected photo', onPressed: enabled ? () => onChanged(null) : null, icon: const Icon(Icons.close)),
  ]);
}

class AnnouncementPhoto extends StatefulWidget {
  const AnnouncementPhoto({super.key, required this.service, required this.id, required this.revision});
  final AnnouncementService service;
  final int id;
  final String revision;

  @override
  State<AnnouncementPhoto> createState() => _AnnouncementPhotoState();
}

class _AnnouncementPhotoState extends State<AnnouncementPhoto> {
  late Future<Uint8List> _image;

  @override
  void initState() {
    super.initState();
    _image = widget.service.photo(widget.id);
  }

  @override
  void didUpdateWidget(covariant AnnouncementPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id || oldWidget.revision != widget.revision || oldWidget.service != widget.service) {
      _image = widget.service.photo(widget.id);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(future: _image, builder: (context, snapshot) {
    if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
    if (snapshot.hasError || !snapshot.hasData) return TextButton.icon(onPressed: () => setState(() => _image = widget.service.photo(widget.id)), icon: const Icon(Icons.refresh), label: const Text('Retry photo'));
    return ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(snapshot.data!, width: double.infinity, height: 220, fit: BoxFit.contain, cacheWidth: 1000, errorBuilder: (context, error, stackTrace) => const Text('Photo unavailable')));
  });
}
