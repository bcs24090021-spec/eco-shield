
import 'package:flutter/material.dart';
import '../models/waste.dart';
import '../theme.dart';
import 'submission_detail_page.dart';

class SubmissionsPage extends StatelessWidget {
  const SubmissionsPage({
    super.key,
    required this.signedIn,
    required this.submissions,
    required this.onSignIn,
    required this.onCheckItem,
    required this.onReportRecycled,
  });
  final bool signedIn;
  final List<Submission> submissions;
  final VoidCallback onSignIn;
  final VoidCallback onCheckItem;
  final Future<String> Function(String id, String material) onReportRecycled;

  @override
  Widget build(BuildContext context) {
    if (!signedIn) return _signInPrompt();
    if (submissions.isEmpty) return _emptyState(context);
    return ListView(padding: const EdgeInsets.all(20), children: [_header(), const SizedBox(height: 10), Text('${submissions.length} item${submissions.length == 1 ? '' : 's'} submitted', style: const TextStyle(color: muted)), const SizedBox(height: 18), ...submissions.map((submission) => _submissionCard(context, submission))]);
  }

  Widget _header() => SizedBox(height: 166, child: Stack(children: [Positioned(right: -8, bottom: -13, child: Image.asset('assets/images/Eco submissions folder with clock and checkmark.png', width: 187, height: 178, fit: BoxFit.contain)), const Positioned(left: 0, top: 15, right: 158, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.update_rounded, color: green, size: 18), SizedBox(width: 5), Text('YOUR UPDATES', style: TextStyle(color: green, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: .65))]), SizedBox(height: 10), Text('My Submissions', style: TextStyle(color: ink, fontSize: 26, fontWeight: FontWeight.w800, height: 1.05)), SizedBox(height: 8), Text('Follow pending reviews and see completed recycling decisions.', style: TextStyle(color: muted, fontSize: 13, height: 1.32))]))]));

  Widget _signInPrompt() => Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.lock_outline, size: 52, color: green), const SizedBox(height: 16), const Text('Your submissions live here', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: ink)), const SizedBox(height: 8), const Text('Sign in to submit an item and see its review status.', textAlign: TextAlign.center), const SizedBox(height: 16), FilledButton(onPressed: onSignIn, child: const Text('Sign in'))])));

  Widget _emptyState(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/images/Empty recycling submission tray.png', height: 230, fit: BoxFit.contain),
            const SizedBox(height: 22),
            const Text('No submissions yet', textAlign: TextAlign.center, style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: ink)),
            const SizedBox(height: 9),
            const Text('Submit an item to find out whether it is suitable for recycling.', textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 16, height: 1.4)),
            const SizedBox(height: 22),
            FilledButton.icon(onPressed: onCheckItem, icon: const Icon(Icons.camera_alt_outlined), label: const Text('Check My Item')),
          ],
        ),
      ),
    );
  }

  Widget _submissionCard(BuildContext context, Submission submission) {
    final hasImage = submission.imagePath != null;
    final statusColor = submission.reviewed ? green : const Color(0xFFE19A16);
    return Card(color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 12), child: InkWell(borderRadius: BorderRadius.circular(12), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SubmissionDetailPage(
      submission: submission,
      onReportRecycled: (material) => onReportRecycled(submission.id, material),
    ))), child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [ClipRRect(borderRadius: BorderRadius.circular(12), child: Container(width: 68, height: 68, color: const Color(0xFFE8F2EA), child: hasImage ?
    Image.network(
      submission.imagePath!,
      fit: BoxFit.cover,
      width: double.infinity,
      errorBuilder: (context, error, stackTrace) =>
      const Center(
        child: Icon(
          Icons.inventory_2_outlined,
          size: 80,
          color: green,
        ),
      ),
    )
        : const Icon(Icons.inventory_2_outlined, color: green))), const SizedBox(width: 13), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(submission.item, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)), const SizedBox(height: 4), Text('Submitted ${submission.submittedAt.day}/${submission.submittedAt.month}/${submission.submittedAt.year}', style: const TextStyle(fontSize: 12, color: muted)), const SizedBox(height: 8), Row(children: [Icon(submission.reviewed ? Icons.verified_outlined : Icons.schedule_outlined, color: statusColor, size: 17), const SizedBox(width: 5), Expanded(child: Text(submission.status, style: TextStyle(fontWeight: FontWeight.w700, color: statusColor)))]),])), const Icon(Icons.chevron_right, color: muted)]))));
  }
}
