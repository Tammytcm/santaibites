import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/layout.dart';

/// Shown when the database has no business settings yet (first run).
class SetupNotice extends StatelessWidget {
  const SetupNotice({super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: NoticeBox(
          tone: NoticeTone.warning,
          title: 'First-time setup needed',
          message: 'There are no business settings yet, so customers cannot order. '
              'Go to Settings and either load the demo data or fill in your real business details.',
          action: FilledButton(onPressed: () => context.go('/admin/settings'), child: const Text('Open settings')),
        ),
      );
}
