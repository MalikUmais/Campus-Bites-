import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../app/spacing.dart';
import '../../data/cafe_catalog.dart';
import '../../data/accounts.dart';
import '../../data/cafe.dart';
import '../../data/campus_api.dart';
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
  final _operatorUid = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  late bool _open = widget.cafe?.open ?? false;
  late bool _published = widget.cafe?.published ?? false;
  bool _saving = false;
  late final _name = TextEditingController(text: widget.cafe?.name);
  late final _location = TextEditingController(text: widget.cafe?.location);
  late final _minutes = TextEditingController(
    text: '${widget.cafe?.minutes ?? 0}',
  );

  @override
  void dispose() {
    _operatorUid.dispose();
    _name.dispose();
    _location.dispose();
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _assignment({required bool remove}) async {
    final identifier = _operatorUid.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    if (identifier.isEmpty || identifier.contains('/')) {
      showCafeMessage(messenger, 'Enter the operator’s email or account ID.');
      return;
    }
    setState(() => _saving = true);
    try {
      var uid = identifier;
      if (identifier.contains('@')) {
        final result = await ref
            .read(campusApiProvider)
            .request('/v1/admin/operator-lookup', body: {'email': identifier});
        if (!mounted) return;
        uid = result['uid'] as String;
      }
      if (remove) {
        await Accounts.removeOperator(uid, widget.cafe!.id);
      } else {
        await Accounts.assignOperator(uid, widget.cafe!.id);
      }
      if (mounted) {
        showCafeMessage(
          messenger,
          remove ? 'Assignment removed.' : 'Operator assigned.',
        );
      }
    } catch (error) {
      if (mounted) {
        showCafeMessage(
          messenger,
          error is ApiException ? error.message : 'Could not change this assignment. Check the operator and your admin access.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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
      final minutes = int.tryParse(_minutes.text.trim());
      final result = id == null
          ? await repo.add(
              name: name,
              location: location,
              open: _open,
              published: _published,
              minutes: minutes ?? 0,
            )
          : await repo.update(
              id,
              name: name,
              location: location,
              open: _open,
              published: _published,
              minutes: minutes,
            );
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
  Widget build(BuildContext context) {
    final access = ref.watch(accessProvider).asData?.value;
    final admin = access?.admin ?? false;
    if (!admin &&
        (widget.cafe == null || access?.canEdit(widget.cafe!.id) != true)) {
      return const Scaffold(
        body: Center(child: Text('Hut management access required.')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.cafe == null ? 'Add café' : 'Edit café'),
      ),
      body: Form(
        key: _formKey,
        child: ScreenBody(
          children: [
            TextFormField(
              readOnly: !admin,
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
              readOnly: !admin,
              controller: _location,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Campus location'),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? 'Enter a campus location'
                  : null,
              onFieldSubmitted: (_) => _save(),
            ),
            if (admin && apiBaseUrl.isNotEmpty) ...[
              const SizedBox(height: Gap.m),
              TextFormField(
                controller: _minutes,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Preparation time (minutes)',
                ),
                validator: (value) {
                  final minutes = int.tryParse(value?.trim() ?? '');
                  return minutes == null || minutes < 0 || minutes > 240
                      ? 'Enter 0 to 240 minutes'
                      : null;
                },
              ),
            ],
            if (admin)
              SwitchListTile(
                title: const Text('Published to customers'),
                value: _published,
                onChanged: _saving
                    ? null
                    : (v) => setState(() => _published = v),
              ),
            SwitchListTile(
              title: const Text('Open for pickup'),
              value: _open,
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _open = value),
            ),
            if (admin && widget.cafe != null) ...[
              const SizedBox(height: Gap.m),
              SelectableText('Hut ID: ${widget.cafe!.id}'),
              TextField(
                controller: _operatorUid,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: apiBaseUrl.isEmpty
                      ? 'Operator account ID'
                      : 'Operator email or account ID',
                  helperText: apiBaseUrl.isEmpty
                      ? 'Copy the UID from Firebase Authentication.'
                      : 'Use the operator’s verified sign-in email.',
                ),
              ),
              OutlinedButton(
                onPressed: _saving ? null : () => _assignment(remove: false),
                child: const Text('Assign operator'),
              ),
              TextButton(
                onPressed: _saving ? null : () => _assignment(remove: true),
                child: const Text('Remove assignment'),
              ),
            ],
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
}
