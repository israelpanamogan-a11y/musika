import 'package:flutter/material.dart';

import 'musika_widgets.dart';

/// The photo preview plus its upload / remove controls.
///
/// Lives in core because both the musician profile page and the dashboard
/// (where clients and recruiters manage their own photo) need it.
class PhotoRow extends StatelessWidget {
  final String? photoUrl;
  final String name;
  final bool busy;
  final VoidCallback onUpload;
  final VoidCallback? onRemove;

  const PhotoRow({
    super.key,
    required this.photoUrl,
    required this.name,
    required this.busy,
    required this.onUpload,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        UserAvatar(photoUrl: photoUrl, name: name, radius: 34),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    key: const Key('photoUpload'),
                    onPressed: busy ? null : onUpload,
                    icon: const Icon(Icons.photo_camera_outlined, size: 17),
                    label: Text(photoUrl == null ? 'Upload photo' : 'Change photo'),
                  ),
                  if (onRemove != null)
                    TextButton(
                      key: const Key('photoRemove'),
                      onPressed: busy ? null : onRemove,
                      child: const Text('Remove'),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                photoUrl == null
                    ? 'Add a photo so people recognise you.'
                    : 'JPEG, PNG or WebP · up to 2 MB.',
                style: const TextStyle(color: Color(0xFF8B9691), fontSize: 12.5),
              ),
            ],
          ),
        ),
        if (busy)
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF00E5A0)),
          ),
      ],
    );
  }
}
