import 'package:material_ui/material_ui.dart';

import '../api_client.dart';
import '../device_preview.dart';
import '../l10n.dart';
import '../layout.dart';
import '../theme.dart';

class PrejoinScreen extends StatefulWidget {
  const PrejoinScreen({super.key});

  @override
  State<PrejoinScreen> createState() => _PrejoinScreenState();
}

class _PrejoinScreenState extends State<PrejoinScreen> {
  late final TextEditingController name;
  late final TextEditingController passcode;
  bool busy = false;
  bool camera = false;
  bool microphone = false;
  bool leaving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: activeJoin?.displayName ?? 'Guest');
    passcode = TextEditingController(text: activeJoin?.passcode ?? '');
  }

  @override
  void dispose() {
    name.dispose();
    passcode.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final ctx = activeJoin;
    if (ctx == null || ctx.meetingId.isEmpty) {
      setState(
        () => error =
            'No meeting selected. Go back and enter a meeting link or ID.',
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final pwd = passcode.text.trim().isEmpty ? null : passcode.text.trim();
      final res = await api.joinMeeting(
        ctx.meetingId,
        name.text.trim(),
        passcode: pwd,
      );
      activeJoin = JoinContext(
        meetingId: ctx.meetingId,
        displayName: name.text.trim(),
        participantId: res.participantId,
        passcode: pwd,
        roomToken: res.roomToken,
        mediaMode: res.media.mode,
        mediaUrl: res.media.url,
        isHost: res.isHost,
        cameraOn: camera,
        microphoneOn: microphone,
      );
      if (!mounted) return;
      // The room needs the camera, so the preview lets go of it first.
      setState(() => leaving = true);
      await Navigator.pushNamed(
        context,
        res.state == 'admitted' ? '/room' : '/lobby',
      );
      if (mounted) setState(() => leaving = false);
    } catch (e) {
      setState(() {
        error = e is ApiException ? e.userMessage : e.toString();
      });
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pre-join')),
      body: PageBody(
        side: [
          TextField(
            controller: name,
            decoration: const InputDecoration(labelText: 'Display name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: passcode,
            decoration: const InputDecoration(
              labelText: 'Meeting passcode',
              hintText: 'From the invitation link or host',
            ),
            obscureText: true,
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(error!, style: const TextStyle(color: EkdColors.maroon)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: busy ? null : _join,
            child: Text(busy ? 'Joining…' : 'Join'),
          ),
        ],
        children: [
          Text(
            activeJoin?.meetingId.isNotEmpty == true
                ? 'Meeting: ${activeJoin!.meetingId}'
                : 'No meeting selected',
          ),
          const SizedBox(height: 12),
          DevicePreview(on: camera && !leaving),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(localeController.l10n.t('prejoin.camera')),
            value: camera,
            onChanged: (v) => setState(() => camera = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(localeController.l10n.t('prejoin.microphone')),
            value: microphone,
            onChanged: (v) => setState(() => microphone = v),
          ),
        ],
      ),
    );
  }
}
