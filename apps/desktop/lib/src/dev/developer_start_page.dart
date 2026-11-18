import 'package:interpreter_localization/interpreter_localization.dart';
import 'package:flutter/material.dart';

import '../web_page_url.dart';

class DeveloperStartPage extends StatefulWidget {
  const DeveloperStartPage({
    super.key,
    required this.onEnter,
    this.busy = false,
    this.errorText,
    this.onOpenLogs,
    this.onLoadUrl,
  });
  final VoidCallback? onOpenLogs;
  final ValueChanged<String?> onEnter;
  final ValueChanged<String>? onLoadUrl;
  final bool busy;
  final String? errorText;
  @override
  State<DeveloperStartPage> createState() => _DeveloperStartPageState();
}

class _DeveloperStartPageState extends State<DeveloperStartPage> {
  final directory = TextEditingController();
  final url = TextEditingController();
  final urlForm = GlobalKey<FormState>();

  void loadUrl() {
    if (widget.busy || widget.onLoadUrl == null) return;
    if (urlForm.currentState!.validate()) {
      widget.onLoadUrl!(url.text.trim());
    }
  }

  @override
  void dispose() {
    directory.dispose();
    url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        AppBranding.inText(
          Translations.of(context).developer.title,
          Translations.of(context).appTitle,
        ),
      ),
    ),
    body: Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.developer_mode, size: 48),
                const SizedBox(height: 16),
                Text(
                  Translations.of(context).developer.heading,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(Translations.of(context).developer.description),
                const SizedBox(height: 24),
                TextField(
                  key: const ValueKey('html-directory'),
                  controller: directory,
                  enabled: !widget.busy,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: Translations.of(context).developer.directory,
                    hintText: Translations.of(context).developer.directoryHint,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  key: const ValueKey('enter-business-app'),
                  onPressed: widget.busy
                      ? null
                      : () => widget.onEnter(
                          directory.text.trim().isEmpty
                              ? null
                              : directory.text.trim(),
                        ),
                  icon: widget.busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.arrow_forward),
                  label: Text(
                    widget.busy
                        ? Translations.of(context).developer.starting
                        : Translations.of(context).developer.start,
                  ),
                ),
                if (widget.onLoadUrl != null) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Divider(),
                  ),
                  Form(
                    key: urlForm,
                    child: TextFormField(
                      key: const ValueKey('web-url'),
                      controller: url,
                      enabled: !widget.busy,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.go,
                      autocorrect: false,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: Translations.of(context).developer.url,
                        hintText: Translations.of(context).developer.urlHint,
                      ),
                      validator: (value) {
                        try {
                          parseWebPageUrl(value ?? '');
                          return null;
                        } on FormatException {
                          return Translations.of(context).developer.invalidUrl;
                        }
                      },
                      onFieldSubmitted: (_) => loadUrl(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    key: const ValueKey('load-web-url'),
                    onPressed: widget.busy ? null : loadUrl,
                    icon: const Icon(Icons.language),
                    label: Text(Translations.of(context).developer.loadUrl),
                  ),
                ],
                if (widget.errorText != null) ...[
                  const SizedBox(height: 12),
                  SelectableText(
                    widget.errorText!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                if (widget.onOpenLogs != null)
                  TextButton.icon(
                    onPressed: widget.onOpenLogs,
                    icon: const Icon(Icons.article_outlined),
                    label: Text(Translations.of(context).common.openLogs),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
