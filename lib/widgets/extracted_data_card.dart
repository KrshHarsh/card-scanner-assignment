import 'package:flutter/material.dart';

class ExtractedDataCard extends StatelessWidget {
  final String title;
  final List<DataField> fields;
  final Widget? badge;

  const ExtractedDataCard({
    super.key,
    required this.title,
    required this.fields,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                ),
                ?badge,
              ],
            ),
            const Divider(height: 24),
            ...fields.map((field) => _FieldRow(field: field)),
          ],
        ),
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  final DataField field;

  const _FieldRow({required this.field});

  @override
  Widget build(BuildContext context) {
    final hasValue = field.value != null && field.value!.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              field.label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              hasValue ? field.value! : 'Not detected',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight:
                        hasValue ? FontWeight.w600 : FontWeight.normal,
                    color: hasValue ? Colors.black87 : Colors.grey[400],
                    fontStyle:
                        hasValue ? FontStyle.normal : FontStyle.italic,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class DataField {
  final String label;
  final String? value;

  const DataField({required this.label, this.value});
}

class ValidityBadge extends StatelessWidget {
  final bool isValid;

  const ValidityBadge({super.key, required this.isValid});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isValid ? Colors.green[50] : Colors.red[50],
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isValid ? Colors.green : Colors.red,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isValid ? Icons.check_circle_outline : Icons.cancel_outlined,
            size: 14,
            color: isValid ? Colors.green[700] : Colors.red[700],
          ),
          const SizedBox(width: 4),
          Text(
            isValid ? 'Valid' : 'Invalid',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isValid ? Colors.green[700] : Colors.red[700],
            ),
          ),
        ],
      ),
    );
  }
}

class ScanPlaceholder extends StatelessWidget {
  final String label;

  const ScanPlaceholder({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!, style: BorderStyle.solid),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_outlined, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(color: Colors.grey[500], fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class ErrorBanner extends StatelessWidget {
  final String message;

  const ErrorBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.orange[50],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.orange[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded,
              color: Colors.orange[700], size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: Colors.orange[800], fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
