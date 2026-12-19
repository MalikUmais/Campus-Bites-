import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../app/spacing.dart';
import '../../data/cafe_catalog.dart';
import '../../data/sample_data.dart';
import '../widgets/primary_button.dart';
import '../widgets/cafe_feedback.dart';
import '../widgets/screen_body.dart';

class CafeFormScreen extends ConsumerStatefulWidget {
  const CafeFormScreen({super.key, this.cafe});
  final Cafe? cafe;

  @override
  ConsumerState<CafeFormScreen> createState() => _CafeFormScreenState();
}

class _CafeFormScreenState extends ConsumerState<CafeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late bool _open = widget.cafe?.open ?? false;
  bool _saving = false;
  late final _name = TextEditingController(text: widget.cafe?.name);
  late final _location = TextEditingController(text: widget.cafe?.location);

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final id = widget.cafe?.id;
    final name = _name.text;
    final location = _location.text;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      final repo = await ref.read(cafeRepositoryProvider.future);
      final result = id == null
          ? await repo.add(name: name, location: location, open: _open)
          : await repo.update(id, name: name, location: location, open: _open);
      showCafeWriteResult(
        messenger,
        result,
        saved: 'Saved',
        failed: 'Could not save',
      );
      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else if (id != null) {
        context.goNamed(AppRoute.menu.name, pathParameters: {'cafeId': id});
      } else {
        context.goNamed(AppRoute.home.name);
      }
    } catch (error) {
      showCafeMessage(messenger, 'Could not save. ${cafeErrorMessage(error)}');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.cafe == null ? 'Add café' : 'Edit café')),
    body: Form(
      key: _formKey,
      child: ScreenBody(
        children: [
          TextFormField(
            controller: _name,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            maxLength: 48,
            decoration: const InputDecoration(labelText: 'Café name'),
            validator: (value) =>
                (value ?? '').trim().isEmpty ? 'Enter a café name' : null,
          ),
          const SizedBox(height: Gap.m),
          TextFormField(
            controller: _location,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 100,
            decoration: const InputDecoration(labelText: 'Campus location'),
            validator: (value) =>
                (value ?? '').trim().isEmpty ? 'Enter a campus location' : null,
            onFieldSubmitted: (_) => _save(),
          ),
          SwitchListTile(
            title: const Text('Open for pickup'),
            value: _open,
            onChanged: _saving
                ? null
                : (value) => setState(() => _open = value),
          ),
          const SizedBox(height: Gap.l),
          PrimaryButton(
            label: _saving ? 'Saving…' : 'Save',
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
    ),
  );
}
