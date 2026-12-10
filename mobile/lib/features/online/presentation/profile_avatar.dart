import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:si_te_pillara/shared/widgets/pillara_icons.dart';

import '../../../app/theme/pillara_theme.dart';
import '../data/online.dart';

class ProfileAvatar extends StatefulWidget {
  const ProfileAvatar({
    required this.name,
    this.repository,
    this.userId,
    this.hasAvatar = false,
    this.size = 70,
    super.key,
  });

  final OnlineRepository? repository;
  final String? userId;
  final String name;
  final bool hasAvatar;
  final double size;

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  Future<Uint8List?>? _photo;

  @override
  void initState() {
    super.initState();
    _readPhoto();
  }

  @override
  void didUpdateWidget(ProfileAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.userId != oldWidget.userId ||
        widget.hasAvatar != oldWidget.hasAvatar ||
        widget.repository != oldWidget.repository) {
      _readPhoto();
    }
  }

  void _readPhoto() {
    final id = widget.userId;
    _photo = id == null || !widget.hasAvatar
        ? null
        : widget.repository?.avatar(id);
  }

  @override
  Widget build(BuildContext context) {
    final initials = widget.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first.toUpperCase())
        .join();
    final fallback = initials.isEmpty
        ? const Icon(PillaraIcons.user)
        : Padding(
            padding: const EdgeInsets.all(6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                initials,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          );
    return ExcludeSemantics(
      child: Container(
        width: widget.size,
        height: widget.size,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: PillaraTokens.elevated,
          border: Border.all(color: PillaraTokens.pink.withValues(alpha: .46)),
        ),
        child: ClipOval(
          child: FutureBuilder<Uint8List?>(
            future: _photo,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.done &&
                  (snapshot.data != null)) {
                return Image.memory(
                  snapshot.data!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Center(child: fallback),
                );
              }
              return Center(child: fallback);
            },
          ),
        ),
      ),
    );
  }
}
