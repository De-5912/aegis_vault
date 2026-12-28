import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../app/theme.dart';
import '../core/security/auth_service.dart';
import '../core/crypto/password_generator.dart';
import '../shared/models/catalog.dart';
import '../shared/models/bank_account_item.dart';
import '../shared/models/card_item.dart';
import '../shared/widgets/common.dart';
import 'access.dart';

extension KindStyle on Kind {
  IconData get icon => switch (this) {
    Kind.login => Icons.key_outlined,
    Kind.bank => Icons.account_balance_outlined,
    Kind.card => Icons.credit_card,
    Kind.note => Icons.sticky_note_2_outlined,
  };
  Color get tint => switch (this) {
    Kind.login => pine,
    Kind.bank => const Color(0xff345774),
    Kind.card => const Color(0xff984829),
    Kind.note => const Color(0xff6b5279),
  };
}

class Field {
  const Field(
    this.key,
    this.label, {
    this.required = false,
    this.public = false,
    this.options = const [],
    this.long = false,
    this.number = false,
  });
  final String key, label;
  final bool required, public, long, number;
  final List<String> options;
}

const notes = Field('notes', 'Notes', long: true);
const schema = {
  Kind.login: [
    Field('title', 'Title', required: true, public: true),
    Field(
      'category',
      'Category',
      options: [
        'Websites',
        'Applications',
        'Banking',
        'Social',
        'Email',
        'Work',
        'Personal',
        'Other',
      ],
      public: true,
    ),
    Field('username', 'Username'),
    Field('password', 'Password', required: true),
    Field('website', 'Website'),
    notes,
  ],
  Kind.bank: [
    Field('bankName', 'Bank name', required: true, public: true),
    Field(
      'accountType',
      'Account type',
      options: ['Savings', 'Current', 'Salary', 'Fixed Deposit', 'Other'],
      public: true,
    ),
    Field('accountHolderName', 'Account holder', required: true),
    Field('accountNumber', 'Account number', required: true),
    Field('ifsc', 'IFSC'),
    Field('branch', 'Branch'),
    Field('customerId', 'Customer ID'),
    Field('netBankingUserId', 'NetBanking user ID'),
    Field('netBankingPassword', 'NetBanking password'),
    notes,
  ],
  Kind.card: [
    Field('cardNickname', 'Nickname', required: true, public: true),
    Field('bankName', 'Bank name', required: true, public: true),
    Field(
      'cardCategory',
      'Card type',
      options: ['Credit', 'Debit', 'Prepaid'],
      public: true,
    ),
    Field(
      'cardNetwork',
      'Network',
      options: ['Visa', 'Mastercard', 'Amex', 'RuPay', 'Other'],
      public: true,
    ),
    Field('cardholderName', 'Cardholder'),
    Field('cardNumber', 'Card number', required: true, number: true),
    Field('expirationMonth', 'Expiry month (MM)', required: true, number: true),
    Field(
      'expirationYear',
      'Expiry year (YY or YYYY)',
      required: true,
      number: true,
    ),
    notes,
  ],
  Kind.note: [
    Field('title', 'Title', required: true, public: true),
    Field('category', 'Category', public: true),
    Field('content', 'Note', long: true, required: true),
  ],
};

Future<String?> editRecord(BuildContext context, Kind kind, [Record? record]) =>
    Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => Sheet(
          '${record == null ? 'New' : 'Edit'} ${kind.label.toLowerCase()}',
          Editor(kind, record),
        ),
      ),
    );

class Editor extends StatefulWidget {
  const Editor(this.kind, this.record, {super.key});
  final Kind kind;
  final Record? record;
  @override
  State<Editor> createState() => _Editor();
}

class _Editor extends State<Editor> {
  final form = GlobalKey<FormState>();
  final inputs = <String, TextEditingController>{};
  late bool favorite, extra;
  String? link;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    final fields = widget.record?.fields ?? {};
    for (final f in schema[widget.kind]!) {
      inputs[f.key] = TextEditingController(
        text:
            fields[f.key] ??
            f.options.firstOrNull ??
            (widget.kind == Kind.note && f.key == 'category' ? 'General' : ''),
      );
    }
    favorite = widget.record?.favorite ?? false;
    extra = widget.record?.protected ?? false;
    link = fields['linkedCredentialId'];
  }

  @override
  void dispose() {
    for (final c in inputs.values) {
      c.dispose();
    }
    super.dispose();
  }

  String? validate(Field f, String? raw) {
    final v = raw!.trim();
    if (f.required && v.isEmpty) return 'Required';
    // Let owners update a legacy record without changing unrelated imported values.
    if (widget.record != null && widget.record!.fields[f.key] == raw) {
      return null;
    }
    if (f.key == 'cardNumber' && !validCard(v)) {
      return 'Check the card number and digits';
    }
    if (f.key == 'expirationMonth' &&
        !RegExp(r'^(0?[1-9]|1[0-2])$').hasMatch(v)) {
      return 'Use a month from 01 to 12';
    }
    if (f.key == 'expirationYear' &&
        !RegExp(r'^(\d{2}|20\d{2})$').hasMatch(v)) {
      return 'Use YY or YYYY';
    }
    if (f.key == 'ifsc' &&
        v.isNotEmpty &&
        !RegExp(r'^[a-zA-Z]{4}0[0-9a-zA-Z]{6}$').hasMatch(v)) {
      return 'Check the 11-character IFSC';
    }
    return null;
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    final auth = context.read<AuthService>();
    final kind = widget.kind;
    final old = widget.record;
    final fields = <String, dynamic>{
      ...?old?.fields,
      'id': old?.id ?? const Uuid().v4(),
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
      'isFavorite': favorite,
      if (kind == Kind.note) 'requiresExtraAuth': extra,
      if (kind == Kind.bank) 'linkedCredentialId': link,
      for (final f in schema[kind]!)
        f.key: f.long || f.key.toLowerCase().contains('password')
            ? inputs[f.key]!.text
            : inputs[f.key]!.text.trim(),
    };
    if (kind == Kind.card) {
      fields['cardNumber'] = (fields['cardNumber'] as String).replaceAll(
        RegExp('[ -]'),
        '',
      );
    }
    if (kind == Kind.note && fields['category'] == '') {
      fields['category'] = 'General';
    }
    setState(() => busy = true);
    try {
      if (kind == Kind.login &&
          auth.vaultData!.credentials.any(
            (c) =>
                c.id != old?.id &&
                c.username == fields['username'] &&
                c.title.toLowerCase() ==
                    fields['title'].toString().toLowerCase(),
          )) {
        if (!await confirm(
              context,
              'Similar login exists',
              'A login with this title and username already exists. Keep both records?',
              'Keep both',
            ) ||
            !mounted) {
          return;
        }
      }
      await auth.update((data) => applyRecord(data, kind, fields));
      if (mounted) Navigator.pop(context, '${kind.name}/${fields["id"]}');
    } catch (_) {
      if (mounted) {
        message(
          context,
          'Save failed. Check storage and reopen if another window changed the vault.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final logins = context.read<AuthService>().vaultData?.credentials ?? [];
    return Form(
      key: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final f in schema[widget.kind]!) ...[
            if (f.options.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: DropdownButtonFormField<String>(
                  initialValue: inputs[f.key]!.text,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: f.label),
                  items: [
                    for (final v in {...f.options, inputs[f.key]!.text})
                      DropdownMenuItem(value: v, child: Text(v)),
                  ],
                  onChanged: (v) => inputs[f.key]!.text = v!,
                ),
              )
            else
              Entry(
                inputs[f.key]!,
                f.label,
                key: ValueKey(f.key),
                private: !f.public,
                type: f.number ? TextInputType.number : null,
                validate: (v) => validate(f, v),
                lines: f.long ? 6 : 1,
              ),
            if (f.key.toLowerCase().contains('password')) ...[
              ValueListenableBuilder(
                valueListenable: inputs[f.key]!,
                builder: (context, v, _) => Text(
                  v.text.isEmpty
                      ? ''
                      : v.text.length < 12
                      ? 'Short password'
                      : v.text.split('').toSet().length < 6
                      ? 'Limited variety'
                      : '${v.text.length} characters · Use a unique password',
                  style: caption,
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  icon: const Icon(Icons.autorenew),
                  label: const Text('Generate password'),
                  onPressed: () {
                    inputs[f.key]!.text = PasswordGenerator.generatePassword(
                      const PasswordGeneratorOptions(length: 22),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
          if (widget.kind == Kind.bank)
            DropdownButtonFormField<String>(
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Linked login'),
              initialValue: link ?? '',
              items: [
                const DropdownMenuItem(value: '', child: Text('None')),
                for (final c in logins)
                  DropdownMenuItem(value: c.id, child: Text(c.title)),
                if (link != null && !logins.any((c) => c.id == link))
                  DropdownMenuItem(
                    value: link,
                    child: const Text('Missing login'),
                  ),
              ],
              onChanged: (v) => link = v == '' ? null : v,
            ),
          if (widget.kind == Kind.note)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Verify before opening'),
              subtitle: const Text('Also exclude note contents from search.'),
              value: extra,
              onChanged: (v) => setState(() => extra = v),
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Favorite'),
            value: favorite,
            onChanged: (v) => setState(() => favorite = v),
          ),
          const SizedBox(height: 12),
          ActionButton('Save', save, busy: busy),
        ],
      ),
    );
  }
}

class Inspector extends StatefulWidget {
  const Inspector(this.record, {super.key, required this.reused});
  final Record record;
  final bool reused;
  @override
  State<Inspector> createState() => _Inspector();
}

class _Inspector extends State<Inspector> {
  bool verified = false;
  Future<void> change(bool remove) async {
    final r = widget.record;
    final auth = context.read<AuthService>();
    if (remove &&
        !await confirm(
          context,
          'Delete this record?',
          'This removes the record from your vault. Older encrypted versions may still contain it.',
          'Delete',
        )) {
      return;
    }
    if (!mounted) return;
    try {
      await auth.update((d) {
        final current = Catalog(d).byKey[r.key];
        if (current == null) throw StateError('Missing record');
        return applyRecord(
          d,
          r.kind,
          current.fields..['isFavorite'] = !current.favorite,
          remove: remove,
        );
      });
      if (remove && mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) message(context, 'Could not save this change.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.record;
    final fields = r.fields;
    final linked = fields['linkedCredentialId'] == null
        ? null
        : context
              .read<AuthService>()
              .vaultData
              ?.credentials
              .where((c) => c.id == fields['linkedCredentialId'])
              .firstOrNull;
    if (r.protected && !verified) {
      return Center(
        child: FilledButton.icon(
          icon: const Icon(Icons.lock_outline),
          label: const Text('Verify to open note'),
          onPressed: () async {
            if (await openAccess(context, Mode.verify) == true && mounted) {
              setState(() => verified = true);
            }
          },
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 36),
      children: [
        Row(
          children: [
            Expanded(child: Text(r.kind.label.toUpperCase(), style: eyebrow)),
            IconButton(
              tooltip: r.favorite ? 'Remove favorite' : 'Add favorite',
              onPressed: () => change(false),
              icon: Icon(
                r.favorite ? Icons.star : Icons.star_border,
                color: brass,
              ),
            ),
            IconButton(
              tooltip: 'Edit',
              onPressed: () => editRecord(context, r.kind, r),
              icon: const Icon(Icons.edit_outlined),
            ),
          ],
        ),
        Text(r.title, style: heading),
        const SizedBox(height: 6),
        Text(
          'Updated ${r.updated.toLocal().toString().split(" ").first}',
          style: caption,
        ),
        if (widget.reused)
          const Text(
            'Password reused in this vault',
            style: TextStyle(color: danger),
          ),
        const SizedBox(height: 22),
        const Divider(),
        for (final f in schema[r.kind]!.skip(1))
          if ((fields[f.key] ?? '').isNotEmpty) ...[
            SecretRow(
              f.label,
              fields[f.key],
              secret: !f.public,
              mask: switch (f.key) {
                'accountNumber' =>
                  (r.item as BankAccountItem).maskedAccountNumber,
                'cardNumber' => (r.item as CardItem).maskedCardNumber,
                _ => '••••••••',
              },
            ),
            const Divider(),
          ],
        if (linked != null) SecretRow('Linked login', linked.title),
        const SizedBox(height: 24),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: danger),
            onPressed: () => change(true),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete record'),
          ),
        ),
      ],
    );
  }
}
