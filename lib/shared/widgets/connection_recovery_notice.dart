import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'app_glyph.dart';

class ConnectionRecoveryNotice extends StatelessWidget {
  const ConnectionRecoveryNotice({
    required this.busy,
    required this.onTap,
    this.buttonKey,
    super.key,
  });

  final bool busy;
  final VoidCallback onTap;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Material(
      color: const Color(0xFF1F2430),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: buttonKey,
        borderRadius: BorderRadius.circular(12),
        onTap: busy ? null : onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                const AppGlyphIcon(
                  AppGlyph.wifi,
                  size: 16,
                  color: Colors.white,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.l10n.homeConnectionRetry,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 19 / 12,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
