import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aegis_vault/app/app.dart';
import 'package:aegis_vault/core/security/auth_service.dart';
import 'package:aegis_vault/shared/models/vault_data.dart';
import 'package:aegis_vault/shared/models/credential_item.dart';
import 'package:aegis_vault/shared/models/card_item.dart';
import 'package:aegis_vault/shared/models/bank_account_item.dart';
import 'package:aegis_vault/shared/models/secure_note_item.dart';

class Demo extends AuthService {
  Demo({bool created = true, this.open = true}) {
    isInitialized = true;
    isVaultCreated = created;
  }
  bool open;
  @override
  bool get isUnlocked => open;
  VaultData data = VaultData(
    credentials: [
      CredentialItem(
        id: '1',
        title: 'Acorn Mail',
        category: 'Email',
        username: 'ada',
        password: 'hidden-phrase',
        website: 'mail.example',
        isFavorite: true,
        updatedAt: DateTime(2026, 12, 24),
      ),
      CredentialItem(
        id: '2',
        title: 'Arcade',
        category: 'Apps',
        username: 'ada',
        password: 'other',
        updatedAt: DateTime(2026, 10),
      ),
    ],
    bankAccounts: [
      BankAccountItem(
        id: 'b',
        bankName: 'Cedar Bank',
        accountHolderName: 'Ada',
        accountNumber: '1234567890',
        netBankingPassword: 'bank-pass',
        updatedAt: DateTime(2026, 12, 18),
      ),
    ],
    cards: [
      CardItem(
        id: 'c',
        bankName: 'Cedar Bank',
        cardNickname: 'Travel card',
        cardholderName: 'Ada',
        cardNumber: '4111111111111111',
        expirationMonth: '02',
        expirationYear: '31',
        updatedAt: DateTime(2026, 12, 23),
      ),
    ],
    notes: [
      SecureNoteItem(
        id: 'n',
        title: 'Home inventory',
        content: 'hidden-note',
        updatedAt: DateTime(2026, 12, 21),
      ),
    ],
  );
  @override
  VaultData? get vaultData => open ? data : null;
  @override
  void lockVault() {
    open = false;
    super.lockVault();
  }

  @override
  Future<void> update(VaultData Function(VaultData) change) async {
    data = change(data);
    notifyListeners();
  }

  @override
  Future<void> unlock(Access access, String text) async {
    throw StateError('denied');
  }
}

const capture = bool.fromEnvironment('CAPTURE');
const root = ValueKey('render');
Future<void> render(
  WidgetTester t,
  Demo service,
  Size size, {
  double scale = 1,
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(() {
    t.view.resetPhysicalSize();
    t.view.resetDevicePixelRatio();
    t.platformDispatcher.clearTextScaleFactorTestValue();
  });
  await t.pumpWidget(
    RepaintBoundary(
      key: root,
      child: AegisVaultApp(service: service),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> snap(WidgetTester t, String name) async {
  if (!capture) return;
  final target = t.renderObject<RenderRepaintBoundary>(find.byKey(root));
  await t.runAsync(() async {
    final image = await target.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await Directory('build/screens').create(recursive: true);
    await File('build/screens/$name.png')
        .writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await t.pumpAndSettle();
  await t.tap(f.first);
  await t.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    if (capture) {
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      for (final name in ['Roboto', 'Segoe UI', 'Ahem']) {
        await (FontLoader(name)..addFont(
              File('C:/Windows/Fonts/segoeui.ttf')
                  .readAsBytes()
                  .then((b) => ByteData.view(b.buffer)),
            ))
            .load();
      }
    }
  });
  testWidgets('compact onboarding, validation and restore', (t) async {
    await render(
      t,
      Demo(open: false, created: false),
      const Size(320, 568),
      scale: 1.3,
    );
    await snap(t, 'welcome');
    await tap(t, find.text('Create vault'));
    await tap(t, find.widgetWithText(FilledButton, 'Create vault'));
    expect(find.text('Required'), findsWidgets);
    await snap(t, 'validation');
    await t.pageBack();
    await t.pumpAndSettle();
    await tap(t, find.text('Restore from backup'));
    expect(find.text('Choose .aegis file'), findsOneWidget);
    await snap(t, 'restore');
  });
  testWidgets('desktop auth errors are visible', (t) async {
    await render(t, Demo(open: false), const Size(1100, 660));
    await t.enterText(find.byType(TextFormField), '000000');
    await tap(t, find.text('Unlock'));
    expect(find.textContaining('Could not verify'), findsOneWidget);
    await snap(t, 'unlock');
    await tap(t, find.text('Recover previous version'));
    expect(find.text('Restore vault'), findsOneWidget);
  });
  testWidgets(
    'phone opens masked details, reveals deliberately and locks over an editor',
    (t) async {
      final demo = Demo();
      await render(t, demo, const Size(390, 780));
      await snap(t, 'phone');
      await tap(t, find.text('Acorn Mail'));
      expect(find.text('hidden-phrase'), findsNothing);
      await tap(t, find.byTooltip('Reveal Password'));
      expect(find.text('hidden-phrase'), findsOneWidget);
      await t.pump(const Duration(seconds: 31));
      expect(find.text('hidden-phrase'), findsNothing);
      await tap(t, find.byTooltip('Edit'));
      expect(find.text('Edit password'), findsOneWidget);
      await t.pump(const Duration(minutes: 6));
      await t.pumpAndSettle();
      expect(find.text('Edit password'), findsNothing);
      expect(find.text('Unlock'), findsOneWidget);
    },
  );
  testWidgets(
    'desktop inspection, search, keyboard focus and lock over deletion dialog',
    (t) async {
      await render(t, Demo(), const Size(1180, 720));
      await snap(t, 'desktop');
      for (final title in ['Travel card', 'Cedar Bank', 'Home inventory']) {
        await tap(t, find.text(title));
        await snap(t, title.split(' ').first);
      }
      expect(find.text('hidden-note'), findsNothing);
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.keyF);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await t.pumpAndSettle();
      expect(
        t.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
        isTrue,
      );
      await t.enterText(find.byType(TextField), 'missing');
      await t.pumpAndSettle();
      expect(find.text('No matches'), findsOneWidget);
      await snap(t, 'empty');
      await tap(t, find.text('Clear filters'));
      await tap(t, find.text('Delete record'));
      await snap(t, 'confirm');
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.keyL);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Unlock'), findsOneWidget);
    },
  );
  testWidgets(
    'phone adds, edits, stars and deletes a login without changing its password',
    (t) async {
      final service = Demo();
      await render(t, service, const Size(390, 780));
      await tap(t, find.byTooltip('New item'));
      await tap(t, find.text('Password'));
      Future<void> fill(String id, String text) async {
        final input = find.descendant(
          of: find.byKey(ValueKey(id)),
          matching: find.byType(TextField),
        );
        await t.ensureVisible(input);
        await t.enterText(input, text);
      }

      await fill('title', 'Test login');
      await fill('password', '  deliberate spaces  ');
      await tap(t, find.text('Save'));
      expect(service.data.credentials.last.password, '  deliberate spaces  ');
      await tap(t, find.text('Test login'));
      await tap(t, find.byTooltip('Add favorite'));
      expect(service.data.credentials.last.isFavorite, isTrue);
      await tap(t, find.byTooltip('Edit'));
      await fill('title', 'Changed login');
      await tap(t, find.text('Save'));
      expect(find.text('Changed login'), findsOneWidget);
      expect(service.data.credentials.last.password, '  deliberate spaces  ');
      await tap(t, find.text('Delete record'));
      await tap(t, find.text('Delete'));
      expect(service.data.credentials, hasLength(2));
      expect(find.text('Changed login'), findsNothing);
    },
  );
  testWidgets(
    'keyboard leaves phone search available and background clears routes',
    (t) async {
      await render(t, Demo(), const Size(320, 568));
      t.view.viewInsets = const FakeViewPadding(bottom: 310);
      addTearDown(t.view.resetViewInsets);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'Travel');
      await t.pumpAndSettle();
      expect(find.text('Travel card'), findsOneWidget);
      t.view.resetViewInsets();
      await t.pumpAndSettle();
      await tap(t, find.text('Travel card'));
      await tap(t, find.byTooltip('Reveal Card number'));
      expect(find.text('4111111111111111'), findsOneWidget);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await t.pumpAndSettle();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(find.text('4111111111111111'), findsNothing);
      expect(find.text('Unlock'), findsOneWidget);
    },
  );
  testWidgets('narrow phone and enlarged text tools and forms', (t) async {
    await render(t, Demo(), const Size(320, 600), scale: 1.35);
    await tap(t, find.text('Generator'));
    await snap(t, 'generator');
    await tap(t, find.text('Settings'));
    await snap(t, 'settings');
    await tap(t, find.text('PIN and device verification'));
    await t.pageBack();
    await t.pumpAndSettle();
    await tap(t, find.text('Vault'));
    await tap(t, find.byTooltip('New item'));
    await tap(t, find.text('Payment card'));
    await tap(t, find.text('Save'));
    expect(find.text('Required'), findsWidgets);
    await t.pageBack();
    await t.pumpAndSettle();
    await tap(t, find.text('Notes'));
    await tap(t, find.text('Home inventory'));
    expect(find.byTooltip('Reveal Note'), findsOneWidget);
  });
}
