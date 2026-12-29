import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/images/image_request_config.dart';
import '../../../shared/theme/settings_theme.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_segmented_control.dart';
import '../../../shared/widgets/app_surface.dart';
import '../application/image_source_editor_controller.dart';

/// Sensitive controllers exist only for this route; no restoration IDs,
/// provider-state values, diagnostics, autofill or text suggestions.
class ImageSourceRequestPanel extends StatefulWidget {
  const ImageSourceRequestPanel({
    required this.controller,
    required this.state,
    super.key,
  });
  final ImageSourceEditorController controller;
  final ImageSourceEditorState state;
  @override
  State<ImageSourceRequestPanel> createState() => _RequestPanelState();
}

class _RequestPanelState extends State<ImageSourceRequestPanel>
    with WidgetsBindingObserver {
  bool _expanded = false;
  final _fields = <String, TextEditingController>{};
  final _revealed = <String>{};
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && mounted) {
      setState(_revealed.clear);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final c in _fields.values) {
      c.clear();
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n, colors = Theme.of(context).colorScheme;
    final controller = widget.controller,
        state = widget.state,
        draft = controller.requestDraft;
    final disabled = state.running || state.saving || !state.requestReady;
    final issues = controller.requestIssues;
    final small = TextStyle(
      fontSize: 12,
      height: 18 / 12,
      color: colors.onSurfaceVariant,
    );
    final labelStyle = TextStyle(
      fontSize: 13,
      height: 19 / 13,
      color: colors.onSurfaceVariant,
    );
    final modes = {
      ImageAuthentication.none: s.mirrorAuthNone,
      ImageAuthentication.bearer: 'Bearer',
      ImageAuthentication.basic: 'Basic',
      ImageAuthentication.apiKey: 'API Key',
    };
    Widget error(String key) => issues[key] == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(switch (issues[key]!) {
              ImageRequestIssue.required => s.mirrorRequestRequired,
              ImageRequestIssue.invalid => s.mirrorRequestInvalid,
              ImageRequestIssue.forbidden => s.mirrorRequestForbidden,
              ImageRequestIssue.duplicate => s.mirrorRequestDuplicate,
              ImageRequestIssue.limit => s.mirrorRequestLimit,
              ImageRequestIssue.binding => s.mirrorRequestBinding,
            }, style: small.copyWith(color: colors.error)),
          );
    Widget input(
      String key,
      String value,
      ValueChanged<String> change, {
      String? label,
      bool secret = false,
      double height = 48,
    }) {
      final field = _fields.putIfAbsent(
        key,
        () => TextEditingController(text: value),
      );
      if (field.text != value) field.text = value;
      final hidden = secret && !_revealed.contains(key);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (label != null) ...[
            Text(label, style: labelStyle),
            const SizedBox(height: 8),
          ],
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: Opacity(
              opacity: disabled ? .6 : 1,
              child: TextField(
                key: ValueKey('mirror-$key'),
                controller: field,
                readOnly: disabled,
                obscureText: hidden,
                obscuringCharacter: '•',
                autocorrect: false,
                maxLength: key.endsWith('-name') || key == 'apiName'
                    ? 128
                    : 4096,
                enableIMEPersonalizedLearning: false,
                enableSuggestions: false,
                autofillHints: null,
                keyboardType: secret
                    ? TextInputType.visiblePassword
                    : TextInputType.text,
                style: TextStyle(
                  fontSize: 13,
                  height: 20 / 13,
                  fontFamily: hidden ? 'Noto Sans SC' : 'Inter',
                ),
                cursorColor: AppActionColors.of(context).onSoft,
                decoration:
                    SettingsTheme.field(
                      context,
                      mirror: true,
                      inset: key.startsWith('header-'),
                      height: height,
                    ).copyWith(
                      counterText: '',
                      suffixIcon: secret
                          ? IconButton(
                              tooltip: hidden
                                  ? s.mirrorShowValue
                                  : s.mirrorHideValue,
                              onPressed: disabled
                                  ? null
                                  : () => setState(() {
                                      hidden
                                          ? _revealed.add(key)
                                          : _revealed.remove(key);
                                    }),
                              icon: AppGlyphIcon(
                                AppGlyph.eyeOffOutline,
                                size: 18,
                                color: _revealed.contains(key)
                                    ? AppActionColors.of(context).onSoft
                                    : colors.brightness == Brightness.light
                                    ? const Color(0xFFA7ADB7)
                                    : colors.outline,
                              ),
                            )
                          : null,
                      suffixIconConstraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 48,
                      ),
                    ),
                onChanged: change,
              ),
            ),
          ),
          if (value.isNotEmpty || issues[key] != ImageRequestIssue.required)
            error(key),
        ],
      );
    }

    Widget action(String text, VoidCallback? onPressed, String key) =>
        TextButton(
          key: ValueKey(key),
          onPressed: onPressed,
          style: TextButton.styleFrom(
            minimumSize: const Size(44, 48),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: EdgeInsets.zero,
          ),
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              height: 19 / 13,
              fontWeight: FontWeight.w400,
            ),
          ),
        );
    final children = <Widget>[
      Opacity(
        opacity: !_expanded && disabled ? .6 : 1,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.mirrorAdvanced,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 22 / 15,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  if (!_expanded) ...[
                    const SizedBox(height: 4),
                    Text(
                      s.mirrorRequestSummary(
                        modes[draft.mode]!,
                        draft.headers.length,
                      ),
                      style: small,
                    ),
                  ],
                ],
              ),
            ),
            if (_expanded)
              action(
                s.mirrorCollapse,
                () => setState(() => _expanded = false),
                'mirror-advanced-toggle',
              )
            else
              IconButton(
                key: const ValueKey('mirror-advanced-toggle'),
                alignment: AlignmentDirectional.centerEnd,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: s.mirrorExpand,
                onPressed: () => setState(() => _expanded = true),
                icon: AppGlyphIcon(
                  AppGlyph.chevronDown,
                  size: 18,
                  color: colors.outline,
                ),
              ),
          ],
        ),
      ),
      if (_expanded) ...[
        if (!state.requestReady) ...[
          Text(s.mirrorRequestLoad, style: small),
          action(s.retry, controller.initializeRequest, 'mirror-request-retry'),
        ],
        const SizedBox(height: 10),
        Text(s.mirrorAuthMethod, style: labelStyle.copyWith(height: 20 / 13)),
        const SizedBox(height: 6),
        AppSegmentedControl<ImageAuthentication>(
          key: const ValueKey('mirror-auth-mode'),
          compact: true,
          outlinedSelection: true,
          compactTrackHeight: 40,
          options: modes,
          value: draft.mode,
          onChanged: disabled
              ? null
              : (m) => controller.updateRequest(draft.copyWith(mode: m)),
        ),
        SizedBox(height: draft.mode == ImageAuthentication.apiKey ? 2 : 6),
        if (draft.mode == ImageAuthentication.bearer)
          input(
            'bearer',
            draft.bearer,
            (v) => controller.updateRequest(draft.copyWith(bearer: v)),
            label: s.mirrorBearer,
            secret: true,
          ),
        if (draft.mode == ImageAuthentication.basic) ...[
          input(
            'username',
            draft.username,
            (v) => controller.updateRequest(draft.copyWith(username: v)),
            label: s.mirrorBasicUser,
          ),
          const SizedBox(height: 10),
          input(
            'password',
            draft.password,
            (v) => controller.updateRequest(draft.copyWith(password: v)),
            label: s.mirrorBasicPassword,
            secret: true,
          ),
        ],
        if (draft.mode == ImageAuthentication.apiKey) ...[
          AppSegmentedControl<ImageApiKeyLocation>(
            key: const ValueKey('mirror-api-location'),
            compact: true,
            outlinedSelection: true,
            compactTrackHeight: 40,
            options: {
              ImageApiKeyLocation.header: s.mirrorApiHeader,
              ImageApiKeyLocation.query: s.mirrorApiQuery,
            },
            value: draft.location,
            onChanged: disabled
                ? null
                : (v) => controller.updateRequest(draft.copyWith(location: v)),
          ),
          const SizedBox(height: 6),
          input(
            'apiName',
            draft.apiName,
            (v) => controller.updateRequest(draft.copyWith(apiName: v)),
            label: s.mirrorApiName,
          ),
          const SizedBox(height: 10),
          input(
            'apiValue',
            draft.apiValue,
            (v) => controller.updateRequest(draft.copyWith(apiValue: v)),
            label: s.mirrorApiValue,
            secret: true,
          ),
        ],
        if (draft.mode != ImageAuthentication.none) const SizedBox(height: 10),
        Text(s.mirrorAuthScope, style: small),
        if (issues.containsKey('binding')) ...[
          error('binding'),
          action(
            s.mirrorRebind,
            disabled || state.draft.mapping == null
                ? null
                : controller.rebindRequest,
            'mirror-rebind',
          ),
        ],
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 28),
          child: Row(
            children: [
              Expanded(child: Text(s.mirrorHeaders, style: labelStyle)),
              Text('${draft.headers.length} / 8', style: small),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < draft.headers.length; i++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: input('header-$i-name', draft.headers[i].name, (v) {
                  final headers = [...draft.headers];
                  headers[i] = ImageRequestHeader(v, headers[i].value);
                  controller.updateRequest(draft.copyWith(headers: headers));
                }, height: 44),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 44,
                child: action(
                  s.mirrorHeaderRemove,
                  disabled
                      ? null
                      : () {
                          final headers = [...draft.headers]..removeAt(i);
                          _revealed.clear();
                          controller.updateRequest(
                            draft.copyWith(headers: headers),
                          );
                        },
                  'mirror-header-$i-remove',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          input(
            'header-$i-value',
            draft.headers[i].value,
            (v) {
              final headers = [...draft.headers];
              headers[i] = ImageRequestHeader(headers[i].name, v);
              controller.updateRequest(draft.copyWith(headers: headers));
            },
            secret:
                !(draft.headers[i].name.toLowerCase() == 'referer' &&
                    draft.headers[i].value == 'https://www.pixiv.net/'),
          ),
          const SizedBox(height: 10),
        ],
        action(
          s.mirrorHeaderAdd,
          disabled || draft.headers.length >= 8
              ? null
              : () => controller.updateRequest(
                  draft.copyWith(
                    headers: [
                      ...draft.headers,
                      const ImageRequestHeader('', ''),
                    ],
                  ),
                ),
          'mirror-header-add',
        ),
        error('headers'),
        const SizedBox(height: 10),
        Text(s.mirrorHeadersHint, style: small),
      ],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSurface.frosted(
          key: const ValueKey('mirror-advanced'),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 20,
              vertical: _expanded ? 16 : 12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
        if (_expanded) ...[
          const SizedBox(height: 20),
          Text(s.mirrorCompatibility, style: small),
        ],
      ],
    );
  }
}
