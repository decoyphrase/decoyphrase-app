import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'terminal_button.dart';
import 'terminal_text_field.dart';

/// Bulk Decoy Editor Component
class BulkDecoyEditor extends StatefulWidget {
  final String initialValue;
  final ValueChanged<String>? onApply;
  final VoidCallback? onClear;
  final int expectedCount;

  const BulkDecoyEditor({
    super.key,
    this.initialValue = '',
    this.onApply,
    this.onClear,
    this.expectedCount = 0,
  });

  @override
  State<BulkDecoyEditor> createState() => _BulkDecoyEditorState();
}

class _BulkDecoyEditorState extends State<BulkDecoyEditor> {
  late TextEditingController _controller;
  int _lineCount = 0;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
    _updateLineCount();
    _controller.addListener(_updateLineCount);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(BulkDecoyEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialValue != widget.initialValue ||
        oldWidget.expectedCount != widget.expectedCount) {
      _controller.text = widget.initialValue;
      _updateLineCount();
    }
  }

  void _updateLineCount() {
    setState(() {
      _lineCount = _controller.text
          .split('\n')
          .where((s) => s.trim().isNotEmpty)
          .length;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Icon(Icons.edit_note, size: 16, color: AppColors.info),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'BULK EDIT DECOY VALUES',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Editor
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Enter one decoy per line:',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                TerminalTextField(
                  controller: _controller,
                  maxLines: 10,
                  hintText: 'apple\nbanana\ncherry\n...',
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TerminalButton(
                        label: 'Apply',
                        icon: Icons.check,
                        onPressed: _lineCount > 0
                            ? () => widget.onApply?.call(_controller.text)
                            : null,
                        backgroundColor: AppColors.background,
                      ),
                    ),
                    const SizedBox(width: 8),
                    TerminalButton(
                      label: 'Clear',
                      icon: Icons.clear,
                      isOutlined: true,
                      onPressed: () {
                        _controller.clear();
                        widget.onClear?.call();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
