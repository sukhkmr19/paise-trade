import 'package:material_ui/material_ui.dart';
import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:paise_trade/core/theme/app_colors.dart';
import 'package:paise_trade/core/theme/app_spacing.dart';
import 'package:paise_trade/core/theme/app_typography.dart';
import 'package:paise_trade/features/watchlist/domain/watchlist.dart';

/// Name entry dialog for creating/renaming a watchlist, with quick
/// suggestion pills when creating a new list.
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
  static const _suggestions = ['IT Picks', 'Energy', 'Large Cap', 'Dividend'];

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

  void _applySuggestion(String name) {
    _controller.value = TextEditingValue(
      text: name,
      selection: TextSelection.collapsed(offset: name.length),
    );
    if (_error != null) setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final errorText = switch (_error) {
      WatchlistNameError.empty => l10n.watchlistNameEmpty,
      WatchlistNameError.duplicate => l10n.watchlistNameExists,
      null => null,
    };
    final isCreating = widget.initialName.isEmpty;

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primarySubtle,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(
              isCreating ? Icons.bookmark_add_outlined : Icons.edit_outlined,
              size: 18,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: AppSpace.sm + 2),
          Expanded(
            child: Text(
              widget.title,
              style: AppTypography.h2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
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
            if (isCreating) ...[
              const SizedBox(height: AppSpace.xs),
              Wrap(
                spacing: AppSpace.xs + 2,
                runSpacing: AppSpace.xs,
                children: [
                  for (final s in _suggestions)
                    ActionChip(
                      label: Text(s),
                      onPressed: () => _applySuggestion(s),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: widget.submitKey,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.onPrimary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
          onPressed: _busy ? null : _submit,
          child: Text(widget.actionLabel),
        ),
      ],
    );
  }
}
