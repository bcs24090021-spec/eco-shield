import 'package:flutter/material.dart';

import '../models/waste.dart';
import '../theme.dart';

class SubmissionDetailPage extends StatefulWidget {
  const SubmissionDetailPage({
    super.key,
    required this.submission,
    required this.onReportRecycled,
  });

  final Submission submission;
  final Future<String> Function(String material) onReportRecycled;

  @override
  State<SubmissionDetailPage> createState() => _SubmissionDetailPageState();
}

class _SubmissionDetailPageState extends State<SubmissionDetailPage> {
  static const _materials = [
    'Plastic',
    'Paper',
    'Metal',
    'Glass',
    'Electronics',
    'Textiles',
    'Other',
    'Not sure',
  ];

  Submission get submission => widget.submission;
  late String? _recycledOn = submission.recycledOn;
  String? _material;
  String? _error;
  bool _saving = false;

  Future<void> _report() async {
    final material = _material;
    if (_saving || material == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final recycledOn = await widget.onReportRecycled(material);
      if (mounted) setState(() => _recycledOn = recycledOn);
    } catch (error) {
      debugPrint('Recycling report failed: $error');
      if (mounted) {
        setState(
          () => _error = 'Could not save your recycling report. Try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const placeholder = Center(
      child: Icon(Icons.inventory_2_outlined, size: 80, color: green),
    );
    final statusColor = submission.reviewed ? green : const Color(0xFFE19A16);
    return Scaffold(
      appBar: AppBar(title: const Text('Submission details')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Container(
              height: 250,
              color: const Color(0xFFE8F2EA),
              child: submission.imagePath == null
                  ? placeholder
                  : Image.network(
                      submission.imagePath!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      errorBuilder: (_, _, _) => placeholder,
                    ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            submission.item,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Submitted ${_dateLabel(submission.submittedAt)}',
            style: const TextStyle(color: muted),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(
                  submission.reviewed
                      ? Icons.verified_outlined
                      : Icons.schedule_outlined,
                  color: statusColor,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Status', style: TextStyle(color: muted)),
                      Text(
                        submission.status,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Review comment',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            submission.note,
            style: const TextStyle(fontSize: 16, height: 1.45),
          ),
          if (!submission.reviewed) ...[
            const SizedBox(height: 12),
            const Text(
              'Your item is waiting for review.',
              style: TextStyle(color: muted),
            ),
          ],
          if (_recycledOn case final date?) ...[
            const SizedBox(height: 24),
            ListTile(
              leading: const Icon(Icons.check_circle_outline, color: green),
              title: const Text('Recycling recorded'),
              subtitle: Text('$date (Malaysia time)'),
            ),
          ] else if (submission.canReportRecycling) ...[
            const SizedBox(height: 24),
            const Text('Report only after you have recycled this item.'),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: 'Material'),
              items: [
                for (final material in _materials)
                  DropdownMenuItem(value: material, child: Text(material)),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _material = value),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _saving || _material == null ? null : _report,
              icon: const Icon(Icons.recycling),
              label: Text(_saving ? 'Saving…' : 'I recycled this'),
            ),
            if (_error case final error?)
              Text(error, style: const TextStyle(color: errorRed)),
          ],
        ],
      ),
    );
  }

  String _dateLabel(DateTime date) => '${date.day}/${date.month}/${date.year}';
}
