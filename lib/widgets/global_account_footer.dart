import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/profile_service.dart';

class GlobalAccountFooter extends StatefulWidget {
  const GlobalAccountFooter({
    super.key,
    required this.user,
    required this.authService,
    required this.roleLabel,
    required this.initials,
    required this.onProfile,
    required this.onSessionAction,
    this.sessionActionLabel = 'Restart Dev Session',
    this.sessionActionBusy = false,
  });

  final Map<String, dynamic> user;
  final AuthService authService;
  final String roleLabel;
  final String initials;
  final Future<void> Function() onProfile;
  final Future<void> Function() onSessionAction;
  final String sessionActionLabel;
  final bool sessionActionBusy;

  @override
  State<GlobalAccountFooter> createState() => _GlobalAccountFooterState();
}

class _GlobalAccountFooterState extends State<GlobalAccountFooter> {
  late ProfileService _profileService;

  Uint8List? _photoBytes;
  bool _photoLoaded = false;

  int get _userId => int.tryParse(widget.user['id']?.toString() ?? '') ?? 0;

  String get _name {
    final value = widget.user['name']?.toString().trim();

    return value == null || value.isEmpty ? 'User' : value;
  }

  @override
  void initState() {
    super.initState();

    _profileService = ProfileService(authService: widget.authService);

    _loadPhoto();
  }

  @override
  void didUpdateWidget(covariant GlobalAccountFooter oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.authService != widget.authService) {
      _profileService = ProfileService(authService: widget.authService);
    }

    final oldId = int.tryParse(oldWidget.user['id']?.toString() ?? '') ?? 0;

    final oldPhotoVersion = oldWidget.user['profile_photo_version']?.toString();
    final newPhotoVersion = widget.user['profile_photo_version']?.toString();

    if (oldId != _userId ||
        oldWidget.user['name'] != widget.user['name'] ||
        oldPhotoVersion != newPhotoVersion) {
      _photoBytes = null;
      _photoLoaded = false;
      _loadPhoto();
    }
  }

  Future<void> _loadPhoto() async {
    if (_photoLoaded || _userId <= 0) {
      return;
    }

    _photoLoaded = true;

    try {
      final bytes = await _profileService.photoBytes();

      if (!mounted) {
        return;
      }

      setState(() {
        _photoBytes = bytes;
      });
    } catch (_) {
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopupMenuButton<_AccountMenuAction>(
      enabled: !widget.sessionActionBusy,
      tooltip: 'Account profile',
      position: PopupMenuPosition.under,
      constraints: const BoxConstraints(minWidth: 220, maxWidth: 270),
      onSelected: (action) async {
        if (action == _AccountMenuAction.profile) {
          await widget.onProfile();
        } else if (!widget.sessionActionBusy) {
          await widget.onSessionAction();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<_AccountMenuAction>(
          enabled: false,
          child: Row(children: [
            _AccountAvatar(bytes: _photoBytes, initials: widget.initials, size: 40),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_name, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: theme.colorScheme.onSurface, fontWeight: FontWeight.w700)),
              Text(widget.roleLabel, style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
            ])),
          ]),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(value: _AccountMenuAction.profile,
          child: Row(children: [Icon(Icons.person_outline), SizedBox(width: 12), Text('Profile')])),
        PopupMenuItem(value: _AccountMenuAction.session,
          child: Row(children: [const Icon(Icons.logout), const SizedBox(width: 12), Text(widget.sessionActionLabel)])),
      ],
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: theme.colorScheme.surface,
          border: Border.all(color: theme.dividerColor), borderRadius: BorderRadius.circular(10)),
        child: _AccountAvatar(bytes: _photoBytes, initials: widget.initials, size: 32),
      ),
    );
  }
}

enum _AccountMenuAction { profile, session }

class _AccountAvatar extends StatelessWidget {
  const _AccountAvatar({
    required this.bytes,
    required this.initials,
    required this.size,
  });

  final Uint8List? bytes;
  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    final data = bytes;

    if (data != null && data.isNotEmpty) {
      return ClipOval(
        child: Image.memory(
          data,
          width: size,
          height: size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (context, error, stackTrace) =>
              _InitialAvatar(initials: initials, size: size),
        ),
      );
    }

    return _InitialAvatar(initials: initials, size: size);
  }
}

class _InitialAvatar extends StatelessWidget {
  const _InitialAvatar({required this.initials, required this.size});

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Color(0xFF2563EB),
        shape: BoxShape.circle,
      ),
      child: Text(
        initials.isEmpty ? 'U' : initials,
        style: TextStyle(
          color: Colors.white,
          fontSize: size >= 44 ? 14 : 13,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
