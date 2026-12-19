
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/waste.dart';

class SubmissionService {
  final SupabaseClient _client = Supabase.instance.client;

  static const _bucket = 'submission-images';

  Future<void> createSubmission(
      String item,
      String? imagePath,
      ) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in first.');
    }

    if (item.trim().isEmpty || imagePath == null) {
      throw Exception('Please add an item name and photo.');
    }

    final file = File(imagePath);

    if (!await file.exists()) {
      throw Exception('The selected photo cannot be found.');
    }

    if (await file.length() > 10 * 1024 * 1024) {
      throw Exception('Photo must be smaller than 10 MB.');
    }

    final extension = imagePath.split('.').last.toLowerCase();

    const formats = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
    };

    final contentType = formats[extension];

    if (contentType == null) {
      throw Exception('Please select a JPEG, PNG or WebP photo.');
    }

    final fileName = '${const Uuid().v4()}.$extension';
    final storagePath = '${user.id}/$fileName';

    await _client.storage.from(_bucket).upload(
      storagePath,
      file,
      fileOptions: FileOptions(
        contentType: contentType,
        upsert: false,
      ),
    );

    await _client.from('submissions').insert({
      'user_id': user.id,
      'item_name': item.trim(),
      'image_path': storagePath,
    });
  }

  Future<String> reportRecycled(String id, String material) async {
    final date = await _client.rpc<String>(
      'report_recycled',
      params: {'target_submission_id': id, 'item_material': material},
    ).timeout(const Duration(seconds: 15));
    return date;
  }

  Future<List<Submission>> fetchSubmissions() async {
    final user = _client.auth.currentUser;

    if (user == null) return [];

    final rows = await _client
        .from('submissions')
        .select()
        .eq('user_id', user.id)
        .order('submitted_at', ascending: false);

    final results = <Submission>[];

    for (final row in rows) {
      final status = row['status'] as String;
      final reviewed = status != 'pending';

      String statusLabel;

      switch (status) {
        case 'suitable':
          statusLabel = 'Suitable for Recycling';
          break;
        case 'not_suitable':
          statusLabel = 'Not Suitable for Recycling';
          break;
        default:
          statusLabel = 'Pending';
      }

      String? imageUrl;

      try {
        imageUrl = await _client.storage
            .from(_bucket)
            .createSignedUrl(
          row['image_path'] as String,
          3600,
        );
      } catch (_) {
        imageUrl = null;
      }

      results.add(
        Submission(
          row['item_name'] as String,
          statusLabel,
          row['admin_comment'] as String? ??
              (reviewed
                  ? 'Review completed.'
                  : 'Our recycling team will review your item shortly.'),
          reviewed,
          id: row['id'].toString(),
          canReportRecycling: status == 'suitable',
          recycledOn: row['recycled_on'] as String?,
          imagePath: imageUrl,
          submittedAt: DateTime.parse(
            row['submitted_at'] as String,
          ).toLocal(),
        ),
      );
    }

    return results;
  }
}
