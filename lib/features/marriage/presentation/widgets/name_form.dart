import 'package:flutter/material.dart';
import 'package:my_portfolio/features/marriage/presentation/marriage_colors.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/felt_button.dart';

/// Asks a guest for the name the table will know them by.
class NameForm extends StatefulWidget {
  const NameForm({
    required this.initialName,
    required this.action,
    required this.onSubmit,
    this.isBusy = false,
    super.key,
  });

  static const int longestName = 16;

  final String initialName;
  final String action;
  final ValueChanged<String> onSubmit;
  final bool isBusy;

  @override
  State<NameForm> createState() => _NameFormState();
}

class _NameFormState extends State<NameForm> {
  late final TextEditingController _name = TextEditingController(
    text: widget.initialName,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (widget.isBusy || name.isEmpty) return;
    widget.onSubmit(name);
  }

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 320),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _name,
          maxLength: NameForm.longestName,
          textInputAction: TextInputAction.go,
          onSubmitted: (_) => _submit(),
          style: const TextStyle(fontSize: 18, color: MarriageColors.onFelt),
          cursorColor: MarriageColors.gold,
          decoration: const InputDecoration(
            labelText: 'Your name',
            filled: true,
            fillColor: MarriageColors.feltDeep,
            labelStyle: TextStyle(color: MarriageColors.onFeltMuted),
            counterStyle: TextStyle(color: MarriageColors.onFeltMuted),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: MarriageColors.feltLine),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: MarriageColors.gold, width: 2),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ListenableBuilder(
          listenable: _name,
          builder: (context, _) => FeltButton(
            label: widget.action,
            isPrimary: true,
            onPressed: widget.isBusy || _name.text.trim().isEmpty
                ? null
                : _submit,
          ),
        ),
      ],
    ),
  );
}
