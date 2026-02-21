import 'package:flutter/material.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import '../theme/app_colors.dart';
import 'dashed_border_container.dart';

/// File upload zone with drag-drop support
class FileUploadZone extends StatefulWidget {
  final ValueChanged<PlatformFile>? onFileSelected;
  final List<String> allowedExtensions;
  final String title;
  final String subtitle;

  const FileUploadZone({
    super.key,
    this.onFileSelected,
    this.allowedExtensions = const ['json'],
    this.title = 'Upload Mapping File',
    this.subtitle = 'Click or drag here to upload',
  });

  @override
  State<FileUploadZone> createState() => _FileUploadZoneState();
}

class _FileUploadZoneState extends State<FileUploadZone> {
  bool _isDragging = false;

  @override
  Widget build(BuildContext context) {
    return DropTarget(
      onDragEntered: (details) {
        setState(() => _isDragging = true);
      },
      onDragExited: (details) {
        setState(() => _isDragging = false);
      },
      onDragDone: (details) async {
        setState(() => _isDragging = false);

        if (details.files.isNotEmpty) {
          final xFile = details.files.first;
          final extension = xFile.name.split('.').last.toLowerCase();

          if (widget.allowedExtensions.contains(extension)) {
            final bytes = await xFile.readAsBytes();
            final platformFile = PlatformFile(
              name: xFile.name,
              size: bytes.length,
              bytes: bytes,
              path: kIsWeb ? null : xFile.path,
            );
            widget.onFileSelected?.call(platformFile);
          } else {
            _showError(
              'Invalid file type. Allowed: ${widget.allowedExtensions.join(", ")}',
            );
          }
        }
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: _pickFile,
          behavior: HitTestBehavior.opaque,
          child: InkWell(
            onTap: _pickFile,
            borderRadius: BorderRadius.circular(4),
            child: DashedBorderContainer(
              borderColor: _isDragging ? AppColors.accent : AppColors.border,
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _isDragging ? Icons.file_download : Icons.upload_file,
                    size: 48,
                    color: _isDragging
                        ? AppColors.accent
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _isDragging
                          ? AppColors.accent
                          : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Allowed: ${widget.allowedExtensions.join(", ").toUpperCase()}',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any, // Use any to avoid macOS greyed out issues
        allowMultiple: false,
        withData: true, // Required for Web and useful for Native
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        final extension = file.name.split('.').last.toLowerCase();

        if (widget.allowedExtensions.contains(extension)) {
          widget.onFileSelected?.call(file);
        } else {
          _showError(
            'Invalid file type. Allowed: ${widget.allowedExtensions.join(", ")}',
          );
        }
      }
    } catch (e) {
      _showError('Failed to pick file: $e');
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.error),
      );
    }
  }
}
