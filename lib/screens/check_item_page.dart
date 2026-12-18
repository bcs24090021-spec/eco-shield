import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../theme.dart';

class CheckItemPage extends StatefulWidget {
  const CheckItemPage({super.key, required this.onSubmitted});
  final Future<void> Function(String item, String? imagePath) onSubmitted;
  @override State<CheckItemPage> createState() => _CheckItemPageState();
}
class _CheckItemPageState extends State<CheckItemPage> {
  final _controller = TextEditingController();
  bool _photoAttached = false;
  bool _submitting = false;
  XFile? _image;
  @override void dispose() { _controller.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Check my item')), body: ListView(padding: const EdgeInsets.all(20), children: [const Text('Not sure what to do with it?', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800, color: ink)), const SizedBox(height: 8), const Text('Send a name and photo. Our team will review it.'), const SizedBox(height: 26), TextField(controller: _controller, decoration: const InputDecoration(labelText: 'What is the item?', hintText: 'e.g. takeaway container', border: OutlineInputBorder())), const SizedBox(height: 18), InkWell(onTap: _chooseImage, borderRadius: BorderRadius.circular(18), child: Container(height: 180, decoration: BoxDecoration(color: _photoAttached ? const Color(0xFFE0F2E6) : Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _photoAttached ? green : Colors.black26, width: 1.5)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(_photoAttached ? Icons.check_circle : Icons.add_a_photo_outlined, size: 40, color: green), const SizedBox(height: 9), Text(_photoAttached ? 'Photo attached' : 'Take a photo or choose from gallery', style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 4), Text(_photoAttached ? 'Tap to change it' : 'A clear photo helps us identify the item', style: const TextStyle(fontSize: 12, color: Colors.black54))]))), const SizedBox(height: 22), SizedBox(height: 50, child: FilledButton(onPressed: _submitting ? null : _submit, child: Text(
    _submitting ? 'Submitting...' : 'Submit for review',
  )))]));
  Future<void> _chooseImage() async { final source = await showModalBottomSheet<ImageSource>(context: context, builder: (context) => SafeArea(child: Wrap(children: [ListTile(leading: const Icon(Icons.camera_alt), title: const Text('Take photo'), onTap: () => Navigator.pop(context, ImageSource.camera)), ListTile(leading: const Icon(Icons.photo_library), title: const Text('Choose from gallery'), onTap: () => Navigator.pop(context, ImageSource.gallery))]))); if (source == null) return; final image = await ImagePicker().pickImage(source: source, imageQuality: 80); if (image != null) setState(() { _image = image; _photoAttached = true; }); }

  Future<void> _submit() async {
    if (_submitting) return;

    if (_controller.text.trim().isEmpty || _image == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add an item name and photo.'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);

    try {
      await widget.onSubmitted(
        _controller.text.trim(),
        _image!.path,
      );

      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);

      Navigator.pop(context);

      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Submitted! We will let you know once reviewed.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Submission failed: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }
}
