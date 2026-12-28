import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/security/auth_service.dart';
import '../../core/utilities/clipboard_service.dart';

void message(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

Future<void> copySecret(BuildContext context, String text) async {
  try {
    await ClipboardService.copyWithAutoClear(text);
    if (context.mounted) message(context, 'Copied · Auto-clear in 30 seconds');
  } catch (_) {
    if (context.mounted) message(context, 'Clipboard unavailable');
  }
}

Future<bool> confirm(
  BuildContext context,
  String title,
  String body,
  String action,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

class LockButton extends StatelessWidget {
  const LockButton({super.key});
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Lock vault',
    onPressed: context.read<AuthService>().lockVault,
    icon: const Icon(Icons.lock_outline),
  );
}

class Sheet extends StatelessWidget {
  const Sheet(
    this.title,
    this.child, {
    super.key,
    this.width = 560,
    this.lock = true,
  });
  final String title;
  final Widget child;
  final double width;
  final bool lock;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title), actions: [if (lock) const LockButton()]),
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width),
            child: child,
          ),
        ),
      ),
    ),
  );
}

class Entry extends StatefulWidget {
  const Entry(
    this.controller,
    this.label, {
    super.key,
    this.private = false,
    this.lines = 1,
    this.validate,
    this.onSubmit,
    this.type,
    this.changed,
    this.hint,
  });
  final TextEditingController controller;
  final String label;
  final String? hint;
  final int lines;
  final bool private;
  final String? Function(String?)? validate;
  final VoidCallback? onSubmit;
  final ValueChanged<String>? changed;
  final TextInputType? type;
  @override
  State<Entry> createState() => _Entry();
}

class _Entry extends State<Entry> {
  bool visible = false;
  @override
  Widget build(BuildContext context) {
    final hidden = widget.private && !visible;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextFormField(
        controller: widget.controller,
        validator: widget.validate,
        onChanged: widget.changed,
        keyboardType:
            widget.type ??
            (widget.lines > 1 ? TextInputType.multiline : TextInputType.text),
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
        smartDashesType: SmartDashesType.disabled,
        smartQuotesType: SmartQuotesType.disabled,
        textInputAction: widget.onSubmit != null
            ? TextInputAction.done
            : widget.lines == 1
            ? TextInputAction.next
            : TextInputAction.newline,
        onFieldSubmitted: widget.onSubmit == null
            ? null
            : (_) => widget.onSubmit!(),
        obscureText: hidden,
        maxLines: hidden ? 1 : widget.lines,
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.hint,
          alignLabelWithHint: true,
          suffixIcon: widget.private
              ? IconButton(
                  tooltip: '${visible ? 'Hide' : 'Show'} ${widget.label}',
                  icon: Icon(
                    visible
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () => setState(() => visible = !visible),
                )
              : null,
        ),
      ),
    );
  }
}

class SecretRow extends StatefulWidget {
  const SecretRow(
    this.label,
    this.value, {
    super.key,
    this.mask = '••••••••',
    this.secret = true,
  });
  final String label, value, mask;
  final bool secret;
  @override
  State<SecretRow> createState() => _SecretRow();
}

class _SecretRow extends State<SecretRow> {
  bool reveal = false;
  Timer? timer;
  @override
  void didUpdateWidget(SecretRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value || oldWidget.label != widget.label) {
      reveal = false;
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void toggle() {
    timer?.cancel();
    setState(() => reveal = !reveal);
    if (reveal) {
      timer = Timer(
        const Duration(seconds: 30),
        () => setState(() => reveal = false),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.label, style: caption),
              const SizedBox(height: 4),
              Text(
                widget.secret && !reveal ? widget.mask : widget.value,
                style: const TextStyle(fontSize: 16, height: 1.4, color: ink),
              ),
            ],
          ),
        ),
        if (widget.secret)
          IconButton(
            tooltip: '${reveal ? 'Hide' : 'Reveal'} ${widget.label}',
            onPressed: toggle,
            icon: Icon(
              reveal
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 20,
            ),
          ),
        IconButton(
          tooltip: 'Copy ${widget.label}',
          onPressed: () => copySecret(context, widget.value),
          icon: const Icon(Icons.copy_outlined, size: 19),
        ),
      ],
    ),
  );
}

class ActionButton extends StatelessWidget {
  const ActionButton(this.label, this.action, {super.key, this.busy = false});
  final String label;
  final VoidCallback? action;
  final bool busy;
  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: busy ? null : action,
    child: busy
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Text(label),
  );
}
