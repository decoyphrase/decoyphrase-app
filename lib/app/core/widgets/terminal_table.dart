import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Terminal-style data table component
class TerminalTable extends StatelessWidget {
  final List<String> headers;
  final List<List<Widget>> rows;
  final List<double>? columnWidths;

  const TerminalTable({
    super.key,
    required this.headers,
    required this.rows,
    this.columnWidths,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Header
          Container(
            decoration: const BoxDecoration(
              color: AppColors.inputBg,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(4),
              ),
            ),
            child: _buildRow(
              headers
                  .map(
                    (h) => Text(
                      h,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                  )
                  .toList(),
              isHeader: true,
            ),
          ),
          const Divider(height: 1),
          // Rows
          Expanded(
            child: ListView.separated(
              itemCount: rows.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                return Container(
                  color: index.isEven
                      ? Colors.transparent
                      : AppColors.inputBg.withValues(alpha: 0.3),
                  child: _buildRow(rows[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(List<Widget> cells, {bool isHeader = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: List.generate(cells.length, (index) {
          final width = columnWidths != null && index < columnWidths!.length
              ? columnWidths![index]
              : null;

          return width != null
              ? SizedBox(width: width, child: cells[index])
              : Expanded(child: cells[index]);
        }),
      ),
    );
  }
}
