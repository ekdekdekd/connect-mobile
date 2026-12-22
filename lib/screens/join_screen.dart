import 'package:material_ui/material_ui.dart';

import '../api_client.dart';
import '../brand.dart';
import '../l10n.dart';
import '../layout.dart';
import '../theme.dart';

class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key});

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  final meeting = TextEditingController();
  final passcode = TextEditingController();
  String? error;

  @override
  void dispose() {
    meeting.dispose();
    passcode.dispose();
    super.dispose();
  }

  void _continue() {
    final id = parseMeetingId(meeting.text);
    if (id.isEmpty) {
      setState(() => error = localeController.l10n.t('join.needMeeting'));
      return;
    }
    activeJoin = JoinContext(
      meetingId: id,
      displayName: 'Guest',
      passcode: () {
        final fromField = passcode.text.trim();
        if (fromField.isNotEmpty) return fromField;
        final fromLink = parsePasscodeFromLink(meeting.text);
        return fromLink.isEmpty ? null : fromLink;
      }(),
    );
    Navigator.pushNamed(context, '/prejoin');
  }

  @override
  Widget build(BuildContext context) {
    final t = localeController.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(t.t('join.title'))),
      body: PageBody(
        children: [
          const EkdBrandMark(size: 48, centered: true),
          const SizedBox(height: 20),
          Text(t.t('join.lead'), textAlign: TextAlign.center),
          const SizedBox(height: 20),
          TextField(
            controller: meeting,
            decoration: InputDecoration(
              labelText: t.t('join.meeting'),
              hintText: 'https://connect.ekddigital.com/join?meeting=…',
            ),
            textInputAction: TextInputAction.next,
            onChanged: (_) {
              if (error != null) setState(() => error = null);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: passcode,
            decoration: InputDecoration(labelText: t.t('join.passcode')),
            obscureText: true,
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(error!, style: const TextStyle(color: EkdColors.maroon)),
          ],
          const SizedBox(height: 20),
          FilledButton(onPressed: _continue, child: Text(t.t('join.continue'))),
        ],
      ),
    );
  }
}
