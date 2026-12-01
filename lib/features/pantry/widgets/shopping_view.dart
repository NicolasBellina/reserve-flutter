import 'package:flutter/material.dart';

import '../controllers/pantry_controller.dart';
import 'pantry_feedback.dart';

class ShoppingView extends StatefulWidget {
  const ShoppingView({super.key, required this.controller});
  final PantryController controller;

  @override
  State<ShoppingView> createState() => _ShoppingViewState();
}

class _ShoppingViewState extends State<ShoppingView> {
  final _name = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final controller = widget.controller;
    if (controller.busy) return;
    final name = _name.text.trim();
    if (name.isEmpty || controller.needsBuying(name)) {
      setState(
        () => _error = name.isEmpty
            ? 'Saisissez un article à acheter.'
            : 'Cet article est déjà à acheter.',
      );
      return;
    }
    final ok = await controller.addToShopping(name);
    if (!mounted) return;
    if (ok) _name.clear();
    setState(() => _error = ok ? null : controller.error ?? 'Réessayez.');
  }

  Future<void> _change(Future<bool> action) async {
    if (!await action && mounted) {
      message(context, widget.controller.error ?? 'Réessayez.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final items = c.shoppingItems;
    return ListView(
      padding: const EdgeInsets.all(20),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        Text(
          'Liste de courses',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _name,
                readOnly: c.busy,
                maxLength: 80,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _add(),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                decoration: InputDecoration(
                  labelText: 'Article à acheter',
                  hintText: 'Ex. : Lentilles',
                  errorText: _error,
                  errorMaxLines: 3,
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Ajouter aux courses',
              onPressed: c.busy ? null : _add,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (items.isEmpty)
          const Text(
            'Votre liste est vide. Saisissez un article ou ajoutez-le depuis sa fiche aliment.',
          )
        else
          for (final bought in [false, true])
            if (items.any((item) => item.bought == bought)) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  bought ? 'Achetés' : 'À acheter',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              for (final item in items.where((i) => i.bought == bought))
                Row(
                  key: ValueKey(item.key),
                  children: [
                    Expanded(
                      child: CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(item.name),
                        value: item.bought,
                        onChanged: c.busy
                            ? null
                            : (value) => _change(c.setBought(item, value!)),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Retirer ${item.name} des courses',
                      onPressed: c.busy
                          ? null
                          : () => _change(c.removeShopping(item.key)),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
            ],
      ],
    );
  }
}
