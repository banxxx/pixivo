import 'package:material_ui/material_ui.dart';

import 'blocking_management_page.dart';

/// Retains the existing standalone entry for local rules.
class HiddenRulesPage extends StatelessWidget {
  const HiddenRulesPage({this.embedded = false, super.key});
  final bool embedded;
  @override
  Widget build(BuildContext context) => const BlockingManagementPage();
}
