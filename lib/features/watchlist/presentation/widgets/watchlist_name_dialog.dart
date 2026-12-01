import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';

/// Name entry dialog for creating/renaming a watchlist.
class WatchlistNameDialog extends StatefulWidget {
  final String title;
  final String actionLabel;
  final String initialName;
  final Key? inputKey;
  final Key? submitKey;

  /// Returns null on success, or why the name was rejected.
  final Future<WatchlistNameError?> Function(String name) onSubmit;

  const WatchlistNameDialog({
    super.key,
    required this.title,
    required this.actionLabel,
    required this.onSubmit,
    this.initialName = '',
    this.inputKey,
    this.submitKey,
  });

  @override
  State<WatchlistNameDialog> createState() => _WatchlistNameDialogState();
}

class _WatchlistNameDialogState extends State<WatchlistNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );
  WatchlistNameError? _error;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);
    final error = await widget.onSubmit(_controller.text);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _error = error;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final errorText = switch (_error) {
      WatchlistNameError.empty => l10n.watchlistNameEmpty,
      WatchlistNameError.duplicate => l10n.watchlistNameExists,
      null => null,
    };
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: widget.inputKey,
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        decoration: InputDecoration(
          hintText: l10n.watchlistNameHint,
          errorText: errorText,
          errorMaxLines: 2,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: widget.submitKey,
          onPressed: _busy ? null : _submit,
          child: Text(widget.actionLabel),
        ),
      ],
    );
  }
}
