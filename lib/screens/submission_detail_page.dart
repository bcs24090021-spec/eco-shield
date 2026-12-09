import 'dart:io';

import 'package:flutter/material.dart';
import '../models/waste.dart';
import '../theme.dart';

class SubmissionDetailPage extends StatelessWidget {
  const SubmissionDetailPage({super.key, required this.submission});
  final Submission submission;

  @override
  Widget build(BuildContext context) {
    final hasImage = submission.imagePath != null && File(submission.imagePath!).existsSync();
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
              child: hasImage
                  ? Image.file(File(submission.imagePath!), fit: BoxFit.cover, width: double.infinity)
                  : const Center(child: Icon(Icons.inventory_2_outlined, size: 80, color: green)),
            ),
          ),
          const SizedBox(height: 24),
          Text(submission.item, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: ink)),
          const SizedBox(height: 8),
          Text('Submitted ${_dateLabel(submission.submittedAt)}', style: const TextStyle(color: muted)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: statusColor.withValues(alpha: .12), borderRadius: BorderRadius.circular(16)),
            child: Row(children: [Icon(submission.reviewed ? Icons.verified_outlined : Icons.schedule_outlined, color: statusColor), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Status', style: TextStyle(color: muted)), Text(submission.status, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: statusColor))]))]),
          ),
          const SizedBox(height: 20),
          const Text('Review comment', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink)),
          const SizedBox(height: 8),
          Text(submission.note, style: const TextStyle(fontSize: 16, height: 1.45)),
          if (!submission.reviewed) ...[const SizedBox(height: 12), const Text('Your item is waiting for review.', style: TextStyle(color: muted))],
        ],
      ),
    );
  }

  String _dateLabel(DateTime date) => '${date.day}/${date.month}/${date.year}';
}
