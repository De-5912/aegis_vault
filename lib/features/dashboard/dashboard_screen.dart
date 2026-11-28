import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/tokens.dart';
import '../../core/security/auth_service.dart';
import '../../shared/widgets/responsive_layout.dart';
import '../../shared/widgets/security_status_card.dart';

import '../passwords/password_list_screen.dart';
import '../cards/card_list_screen.dart';
import '../banking/bank_list_screen.dart';
import '../notes/note_list_screen.dart';
import '../generator/generator_screen.dart';
import '../backup/backup_restore_screen.dart';
import '../settings/settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;
  String _selectedSubFilter = 'All';

  final List<String> _titles = [
    'Aegis Vault Command Center',
    'Credentials Vault',
    'Payment Cards',
    'Bank Accounts',
    'Secure Notes',
    'Password Generator',
    'Backup & Recovery',
    'Settings',
  ];

  @override
  Widget build(BuildContext context) {
    final isDesktop = ResponsiveLayout.isDesktop(context) || ResponsiveLayout.isTablet(context);

    return Scaffold(
      appBar: isDesktop ? _buildDesktopAppBar() : _buildMobileAppBar(),
      body: SafeArea(
        child: isDesktop ? _buildMultiRegionDesktopLayout() : _buildMobileBody(),
      ),
      bottomNavigationBar: isDesktop ? null : _buildBottomNavBar(),
    );
  }

  PreferredSizeWidget _buildDesktopAppBar() {
    final authService = context.watch<AuthService>();
    return AppBar(
      title: Row(
        children: [
          const Icon(Icons.shield_outlined, color: ObsidianTokens.imperialViolet, size: 24),
          const SizedBox(width: 12),
          Text(
            _titles[_selectedIndex],
            style: const TextStyle(fontWeight: FontWeight.w900, color: ObsidianTokens.platinum, letterSpacing: 1.0),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.password_outlined, color: ObsidianTokens.imperialViolet, size: 22),
          onPressed: () => setState(() => _selectedIndex = 5),
          tooltip: 'Password Generator',
        ),
        IconButton(
          icon: const Icon(Icons.file_download_outlined, color: ObsidianTokens.antiqueGold, size: 22),
          onPressed: () => setState(() => _selectedIndex = 6),
          tooltip: 'Export .aegis Backup',
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: ObsidianTokens.emeraldSuccess.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ObsidianTokens.emeraldSuccess.withValues(alpha: 0.4)),
          ),
          child: const Row(
            children: [
              Icon(Icons.lock, size: 12, color: ObsidianTokens.emeraldSuccess),
              SizedBox(width: 4),
              Text('ENCRYPTED', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: ObsidianTokens.emeraldSuccess, letterSpacing: 1.0)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        IconButton(
          icon: const Icon(Icons.lock_clock_outlined, color: ObsidianTokens.amberWarning),
          onPressed: () => authService.lockVault(),
          tooltip: 'Lock Vault Now',
        ),
        const SizedBox(width: 12),
      ],
    );
  }

  PreferredSizeWidget _buildMobileAppBar() {
    final authService = context.watch<AuthService>();
    return AppBar(
      title: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.shield_outlined, color: ObsidianTokens.imperialViolet, size: 22),
          SizedBox(width: 8),
          Text(
            'Aegis Vault',
            style: TextStyle(fontWeight: FontWeight.w900, color: ObsidianTokens.platinum, letterSpacing: 1.0, fontSize: 18),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.lock_clock_outlined, color: ObsidianTokens.amberWarning),
          onPressed: () => authService.lockVault(),
          tooltip: 'Lock Vault Now',
        ),
        PopupMenuButton<int>(
          icon: const Icon(Icons.more_vert, color: ObsidianTokens.mutedSilver),
          color: ObsidianTokens.midnight,
          onSelected: (value) {
            setState(() {
              _selectedIndex = value;
              _selectedSubFilter = 'All';
            });
          },
          itemBuilder: (context) => const [
            PopupMenuItem(value: 5, child: Row(children: [Icon(Icons.password_outlined, color: ObsidianTokens.imperialViolet, size: 20), SizedBox(width: 12), Text('Password Generator', style: TextStyle(color: ObsidianTokens.platinum))])),
            PopupMenuItem(value: 6, child: Row(children: [Icon(Icons.file_download_outlined, color: ObsidianTokens.antiqueGold, size: 20), SizedBox(width: 12), Text('Export Backup', style: TextStyle(color: ObsidianTokens.platinum))])),
            PopupMenuItem(value: 7, child: Row(children: [Icon(Icons.settings_outlined, color: ObsidianTokens.emeraldSuccess, size: 20), SizedBox(width: 12), Text('Settings', style: TextStyle(color: ObsidianTokens.platinum))])),
          ],
        ),
      ],
    );
  }

  Widget _buildMultiRegionDesktopLayout() {
    return Row(
      children: [
        // Compact Navigation Rail
        NavigationRail(
          backgroundColor: ObsidianTokens.midnight,
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            setState(() {
              _selectedIndex = index;
              _selectedSubFilter = 'All'; // Reset sub-filter when switching main sections
            });
          },
          labelType: NavigationRailLabelType.all,
          selectedIconTheme: const IconThemeData(color: ObsidianTokens.imperialViolet, size: 26),
          selectedLabelTextStyle: const TextStyle(color: ObsidianTokens.imperialViolet, fontWeight: FontWeight.w800, fontSize: 12),
          unselectedIconTheme: const IconThemeData(color: ObsidianTokens.mutedSilver, size: 22),
          unselectedLabelTextStyle: const TextStyle(color: ObsidianTokens.mutedSilver, fontSize: 11),
          destinations: const [
            NavigationRailDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: Text('Overview')),
            NavigationRailDestination(icon: Icon(Icons.vpn_key_outlined), selectedIcon: Icon(Icons.vpn_key), label: Text('Passwords')),
            NavigationRailDestination(icon: Icon(Icons.credit_card_outlined), selectedIcon: Icon(Icons.credit_card), label: Text('Cards')),
            NavigationRailDestination(icon: Icon(Icons.account_balance_outlined), selectedIcon: Icon(Icons.account_balance), label: Text('Banks')),
            NavigationRailDestination(icon: Icon(Icons.note_alt_outlined), selectedIcon: Icon(Icons.note_alt), label: Text('Notes')),
            NavigationRailDestination(icon: Icon(Icons.password_outlined), selectedIcon: Icon(Icons.password), label: Text('Generator')),
            NavigationRailDestination(icon: Icon(Icons.backup_outlined), selectedIcon: Icon(Icons.backup), label: Text('Backup')),
            NavigationRailDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: Text('Settings')),
          ],
        ),
        const VerticalDivider(thickness: 1, width: 1, color: ObsidianTokens.slateBorder),

        // Contextual Sidebar for Filtering (Replacing horizontal chips)
        if (_hasContextualSubNav()) _buildContextualSubNavPanel(),

        // Main Workspace
        Expanded(
          child: _getSelectedWidget(),
        ),
      ],
    );
  }

  bool _hasContextualSubNav() {
    return _selectedIndex == 1 || _selectedIndex == 2 || _selectedIndex == 3 || _selectedIndex == 4;
  }

  Widget _buildContextualSubNavPanel() {
    List<String> subItems = ['All'];
    if (_selectedIndex == 1) subItems = ['All', 'Websites', 'Applications', 'Banking', 'Email', 'Social', 'Other'];
    if (_selectedIndex == 2) subItems = ['All', 'Credit', 'Debit', 'Prepaid'];
    if (_selectedIndex == 3) subItems = ['All', 'Savings', 'Current', 'Salary', 'Fixed Deposit'];
    if (_selectedIndex == 4) subItems = ['All', 'General', 'Personal', 'Work', 'Crypto'];

    return Container(
      width: 180,
      color: ObsidianTokens.graphite,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 20, 16, 12),
            child: Text(
              'CATEGORIES',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: ObsidianTokens.mutedSilver, letterSpacing: 1.2),
            ),
          ),
          const Divider(height: 1, color: ObsidianTokens.slateBorder),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: subItems.length,
              itemBuilder: (context, index) {
                final item = subItems[index];
                final isSelected = item.toLowerCase() == _selectedSubFilter.toLowerCase();

                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedSubFilter = item;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? ObsidianTokens.imperialViolet.withValues(alpha: 0.15) : Colors.transparent,
                      border: Border(
                        left: BorderSide(
                          color: isSelected ? ObsidianTokens.imperialViolet : Colors.transparent,
                          width: 3,
                        ),
                      ),
                    ),
                    child: Text(
                      item,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        color: isSelected ? ObsidianTokens.imperialViolet : ObsidianTokens.platinum,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileBody() {
    return _getSelectedWidget();
  }

  Widget _buildBottomNavBar() {
    return BottomNavigationBar(
      backgroundColor: ObsidianTokens.midnight,
      currentIndex: _selectedIndex > 4 ? 4 : _selectedIndex,
      selectedItemColor: ObsidianTokens.imperialViolet,
      unselectedItemColor: ObsidianTokens.mutedSilver,
      onTap: (index) {
        if (index == 4) {
          // Trigger More Menu or show Note list depending on design.
          // Since BottomNavigationBar max is 5 items, index 4 is 'More'
          // We can map it directly to Notes or a generic "More" view.
          // Let's map it to Settings or just a list of the rest.
        }
        setState(() {
          _selectedIndex = index;
          _selectedSubFilter = 'All';
        });
      },
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), activeIcon: Icon(Icons.dashboard), label: 'Overview'),
        BottomNavigationBarItem(icon: Icon(Icons.vpn_key_outlined), activeIcon: Icon(Icons.vpn_key), label: 'Passwords'),
        BottomNavigationBarItem(icon: Icon(Icons.credit_card_outlined), activeIcon: Icon(Icons.credit_card), label: 'Cards'),
        BottomNavigationBarItem(icon: Icon(Icons.account_balance_outlined), activeIcon: Icon(Icons.account_balance), label: 'Banks'),
        BottomNavigationBarItem(icon: Icon(Icons.more_horiz), label: 'More'),
      ],
    );
  }

  Widget _getSelectedWidget() {
    switch (_selectedIndex) {
      case 0:
        return _buildReconstructedDashboard();
      case 1:
        return PasswordListScreen(categoryFilter: _selectedSubFilter);
      case 2:
        return CardListScreen(categoryFilter: _selectedSubFilter);
      case 3:
        return BankListScreen(categoryFilter: _selectedSubFilter);
      case 4:
        return ResponsiveLayout.isDesktop(context) || ResponsiveLayout.isTablet(context)
            ? const NoteListScreen()
            : _buildMoreMenuMobile();
      case 5:
        return const GeneratorScreen();
      case 6:
        return const BackupRestoreScreen();
      case 7:
        return const SettingsScreen();
      default:
        return _buildReconstructedDashboard();
    }
  }

  Widget _buildReconstructedDashboard() {
    final authService = context.watch<AuthService>();
    final data = authService.vaultData;

    final credCount = data?.credentials.length ?? 0;
    final cardCount = data?.cards.length ?? 0;
    final bankCount = data?.bankAccounts.length ?? 0;
    final noteCount = data?.notes.length ?? 0;
    final totalItems = credCount + cardCount + bankCount + noteCount;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SecurityStatusCard(
            totalItems: totalItems,
            isUnlocked: authService.isUnlocked,
            biometricsEnabled: authService.biometricEnabled,
            onLockTap: () => authService.lockVault(),
          ),
          const SizedBox(height: 24), 

          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth > 900) {
                // Desktop Three-Region Workspace
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Primary Workspace (Credentials & Notes)
                    Expanded(
                      flex: 60,
                      child: Column(
                        children: [
                          _buildRichCredentialPreviewCard(data),
                          const SizedBox(height: 16),
                          _buildRichNotesPreviewCard(data),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Financial Workspace (Cards & Banks)
                    Expanded(
                      flex: 40,
                      child: Column(
                        children: [
                          _buildRichCardPreviewCard(data),
                          const SizedBox(height: 16),
                          _buildRichBankPreviewCard(data),
                        ],
                      ),
                    ),
                  ],
                );
              } else {
                // Mobile compact stacking
                return Column(
                  children: [
                    _buildRichCredentialPreviewCard(data),
                    const SizedBox(height: 14),
                    _buildRichCardPreviewCard(data),
                    const SizedBox(height: 14),
                    _buildRichBankPreviewCard(data),
                    const SizedBox(height: 14),
                    _buildRichNotesPreviewCard(data),
                  ],
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRichCredentialPreviewCard(dynamic data) {
    final credentials = (data?.credentials as List? ?? []).cast<dynamic>();
    final count = credentials.length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ObsidianTokens.midnight,
        borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
        border: Border.all(color: ObsidianTokens.slateBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: ObsidianTokens.imperialViolet.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                      border: Border.all(color: ObsidianTokens.imperialViolet.withValues(alpha: 0.4)),
                    ),
                    child: const Icon(Icons.vpn_key_outlined, color: ObsidianTokens.imperialViolet, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Credentials Vault', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ObsidianTokens.platinum)),
                      Text('$count logins encrypted', style: const TextStyle(fontSize: 12, color: ObsidianTokens.mutedSilver)),
                    ],
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.arrow_forward_ios, size: 16, color: ObsidianTokens.imperialViolet),
                onPressed: () => setState(() {
                  _selectedIndex = 1;
                  _selectedSubFilter = 'All';
                }),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: ObsidianTokens.slateBorder),
          const SizedBox(height: 14),
          if (credentials.isEmpty)
            const Text('No credentials saved yet', style: TextStyle(fontSize: 13, color: ObsidianTokens.mutedSilver))
          else
            ...credentials.take(4).map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: ObsidianTokens.imperialViolet.withValues(alpha: 0.1),
                        child: Text((c.title as String)[0].toUpperCase(), style: const TextStyle(color: ObsidianTokens.imperialViolet, fontSize: 12, fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.title as String, style: const TextStyle(fontWeight: FontWeight.w700, color: ObsidianTokens.platinum, fontSize: 13)),
                            Text('${c.username as String} • ${c.category as String}', style: const TextStyle(fontSize: 11, color: ObsidianTokens.mutedSilver), overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
        ],
      ),
    );
  }

  Widget _buildRichCardPreviewCard(dynamic data) {
    final cards = (data?.cards as List? ?? []).cast<dynamic>();
    final count = cards.length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ObsidianTokens.midnight,
        borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
        border: Border.all(color: ObsidianTokens.slateBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: ObsidianTokens.royalViolet.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                      border: Border.all(color: ObsidianTokens.royalViolet.withValues(alpha: 0.4)),
                    ),
                    child: const Icon(Icons.credit_card_outlined, color: ObsidianTokens.royalViolet, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Payment Cards', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ObsidianTokens.platinum)),
                      Text('$count cards stored', style: const TextStyle(fontSize: 12, color: ObsidianTokens.mutedSilver)),
                    ],
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.arrow_forward_ios, size: 16, color: ObsidianTokens.royalViolet),
                onPressed: () => setState(() {
                  _selectedIndex = 2;
                  _selectedSubFilter = 'All';
                }),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: ObsidianTokens.slateBorder),
          const SizedBox(height: 14),
          if (cards.isEmpty)
            const Text('No cards saved yet', style: TextStyle(fontSize: 13, color: ObsidianTokens.mutedSilver))
          else
            ...cards.take(2).map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  // Realistic card representation preview
                  child: AspectRatio(
                    aspectRatio: 1.586,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF1E2330), Color(0xFF0F1219)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: ObsidianTokens.slateBorder),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4)),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text((c.bankName as String).toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: ObsidianTokens.antiqueGold)),
                              Text((c.cardNetwork as String).toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: ObsidianTokens.platinum)),
                            ],
                          ),
                          Text(c.maskedCardNumber as String, style: const TextStyle(fontFamily: 'monospace', fontSize: 13, letterSpacing: 2.0, color: ObsidianTokens.platinum)),
                          Text((c.cardholderName as String).toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: ObsidianTokens.mutedSilver)),
                        ],
                      ),
                    ),
                  ),
                )),
        ],
      ),
    );
  }

  Widget _buildRichBankPreviewCard(dynamic data) {
    final banks = (data?.bankAccounts as List? ?? []).cast<dynamic>();
    final count = banks.length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ObsidianTokens.midnight,
        borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
        border: Border.all(color: ObsidianTokens.slateBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: ObsidianTokens.emeraldSuccess.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                      border: Border.all(color: ObsidianTokens.emeraldSuccess.withValues(alpha: 0.4)),
                    ),
                    child: const Icon(Icons.account_balance_outlined, color: ObsidianTokens.emeraldSuccess, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Bank Accounts', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ObsidianTokens.platinum)),
                      Text('$count accounts linked', style: const TextStyle(fontSize: 12, color: ObsidianTokens.mutedSilver)),
                    ],
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.arrow_forward_ios, size: 16, color: ObsidianTokens.emeraldSuccess),
                onPressed: () => setState(() {
                  _selectedIndex = 3;
                  _selectedSubFilter = 'All';
                }),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: ObsidianTokens.slateBorder),
          const SizedBox(height: 14),
          if (banks.isEmpty)
            const Text('No bank accounts saved yet', style: TextStyle(fontSize: 13, color: ObsidianTokens.mutedSilver))
          else
            ...banks.take(3).map((b) => Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ObsidianTokens.graphite,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: ObsidianTokens.slateBorder),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b.bankName as String, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: ObsidianTokens.platinum)),
                            Text(b.accountType as String, style: const TextStyle(fontSize: 11, color: ObsidianTokens.mutedSilver)),
                          ],
                        ),
                        Text(b.maskedAccountNumber as String, style: const TextStyle(fontFamily: 'monospace', fontSize: 13, color: ObsidianTokens.emeraldSuccess)),
                      ],
                    ),
                  ),
                )),
        ],
      ),
    );
  }

  Widget _buildRichNotesPreviewCard(dynamic data) {
    final notes = (data?.notes as List? ?? []).cast<dynamic>();
    final count = notes.length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ObsidianTokens.midnight,
        borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
        border: Border.all(color: ObsidianTokens.slateBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: ObsidianTokens.antiqueGold.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                      border: Border.all(color: ObsidianTokens.antiqueGold.withValues(alpha: 0.4)),
                    ),
                    child: const Icon(Icons.note_alt_outlined, color: ObsidianTokens.antiqueGold, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Secure Notes', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ObsidianTokens.platinum)),
                      Text('$count encrypted notes', style: const TextStyle(fontSize: 12, color: ObsidianTokens.mutedSilver)),
                    ],
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.arrow_forward_ios, size: 16, color: ObsidianTokens.antiqueGold),
                onPressed: () => setState(() {
                  _selectedIndex = 4;
                  _selectedSubFilter = 'All';
                }),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: ObsidianTokens.slateBorder),
          const SizedBox(height: 14),
          if (notes.isEmpty)
            const Text('No secure notes saved yet', style: TextStyle(fontSize: 13, color: ObsidianTokens.mutedSilver))
          else
            ...notes.take(3).map((n) => Padding(
                  padding: const EdgeInsets.only(bottom: 10.0),
                  child: Row(
                    children: [
                      const Icon(Icons.sticky_note_2_outlined, size: 16, color: ObsidianTokens.antiqueGold),
                      const SizedBox(width: 10),
                      Text(n.title as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: ObsidianTokens.platinum)),
                    ],
                  ),
                )),
        ],
      ),
    );
  }

  Widget _buildMoreMenuMobile() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          leading: const Icon(Icons.note_alt_outlined, color: ObsidianTokens.antiqueGold),
          title: const Text('Secure Notes', style: TextStyle(color: ObsidianTokens.platinum, fontWeight: FontWeight.w700)),
          trailing: const Icon(Icons.chevron_right, color: ObsidianTokens.mutedSilver),
          onTap: () {
            setState(() {
              _selectedIndex = 4;
            });
          },
        ),
        const Divider(color: ObsidianTokens.slateBorder),
        ListTile(
          leading: const Icon(Icons.password_outlined, color: ObsidianTokens.imperialViolet),
          title: const Text('Password Generator', style: TextStyle(color: ObsidianTokens.platinum, fontWeight: FontWeight.w700)),
          trailing: const Icon(Icons.chevron_right, color: ObsidianTokens.mutedSilver),
          onTap: () {
            setState(() {
              _selectedIndex = 5;
            });
          },
        ),
        const Divider(color: ObsidianTokens.slateBorder),
        ListTile(
          leading: const Icon(Icons.backup_outlined, color: ObsidianTokens.royalViolet),
          title: const Text('Backup & Recovery', style: TextStyle(color: ObsidianTokens.platinum, fontWeight: FontWeight.w700)),
          trailing: const Icon(Icons.chevron_right, color: ObsidianTokens.mutedSilver),
          onTap: () {
            setState(() {
              _selectedIndex = 6;
            });
          },
        ),
        const Divider(color: ObsidianTokens.slateBorder),
        ListTile(
          leading: const Icon(Icons.settings_outlined, color: ObsidianTokens.emeraldSuccess),
          title: const Text('Settings', style: TextStyle(color: ObsidianTokens.platinum, fontWeight: FontWeight.w700)),
          trailing: const Icon(Icons.chevron_right, color: ObsidianTokens.mutedSilver),
          onTap: () {
            setState(() {
              _selectedIndex = 7;
            });
          },
        ),
      ],
    );
  }
}
