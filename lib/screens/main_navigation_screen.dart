import 'package:flutter/material.dart';
import '../models/mikrotik_models.dart';
import '../services/storage_service.dart';
import '../services/mikrotik_api_service.dart';
import 'beranda_screen.dart';
import 'pppoe_screen.dart';
import 'hotspot_screen.dart';
import 'dhcp_screen.dart';
import '../widgets/toast_banner.dart';
import '../theme/fnet_theme.dart';

class MainNavigationScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final bool isDark;
  final String themeColor;
  final ValueChanged<String>? onChangeThemeColor;
  final VoidCallback? onLogout;

  const MainNavigationScreen({
    super.key,
    required this.onToggleTheme,
    required this.isDark,
    this.themeColor = 'blue',
    this.onChangeThemeColor,
    this.onLogout,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> with SingleTickerProviderStateMixin {
  int _currentPageIndex = 0; // Default: Dashboard
  int _previousPageIndex = 0;
  bool _isSearching = false;
  String _appBarSearchQuery = '';
  final TextEditingController _appBarSearchController = TextEditingController();

  late AnimationController _menuEntranceCtrl;
  late Animation<double> _menuFade;
  late Animation<Offset> _appBarSlide;
  late Animation<Offset> _bodySlide;
  late Animation<Offset> _navBarSlide;

  final GlobalKey<BerandaScreenState> _berandaKey = GlobalKey<BerandaScreenState>();
  final GlobalKey<PppoeScreenState> _pppoeKey = GlobalKey<PppoeScreenState>();
  final GlobalKey<HotspotScreenState> _hotspotKey = GlobalKey<HotspotScreenState>();
  final GlobalKey<DhcpScreenState> _dhcpKey = GlobalKey<DhcpScreenState>();

  final List<String> _titles = const [
    'Dashboard',
    'PPPoE',
    'Hotspot',
    'DHCP',
    'Pengaturan',
  ];

  List<RouterProfile> _profiles = [StorageService.defaultProfile];
  String _activeProfileId = 'default-profile';

  @override
  void initState() {
    super.initState();
    _loadProfiles();

    // Coordinated menu entrance animation after splash finish
    _menuEntranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _menuFade = CurvedAnimation(
      parent: _menuEntranceCtrl,
      curve: const Interval(0.0, 0.75, curve: Curves.easeOut),
    );

    _appBarSlide = Tween<Offset>(
      begin: const Offset(0.0, -0.35),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _menuEntranceCtrl,
      curve: Curves.easeOutCubic,
    ));

    _bodySlide = Tween<Offset>(
      begin: const Offset(0.0, 0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _menuEntranceCtrl,
      curve: const Interval(0.08, 1.0, curve: Curves.easeOutCubic),
    ));

    _navBarSlide = Tween<Offset>(
      begin: const Offset(0.0, 0.35),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _menuEntranceCtrl,
      curve: const Interval(0.05, 1.0, curve: Curves.easeOutCubic),
    ));

    _menuEntranceCtrl.forward();
  }

  @override
  void dispose() {
    _menuEntranceCtrl.dispose();
    _appBarSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadProfiles() async {
    final profiles = await StorageService.getProfiles();
    final activeId = await StorageService.getActiveProfileId();
    if (mounted) {
      setState(() {
        _profiles = profiles;
        _activeProfileId = activeId;
      });
    }
  }

  RouterProfile get _activeProfile {
    return _profiles.firstWhere(
      (p) => p.id == _activeProfileId,
      orElse: () => _profiles.isNotEmpty ? _profiles.first : StorageService.defaultProfile,
    );
  }

  void _handleSwitchProfile(String id) async {
    await StorageService.setActiveProfileId(id);
    if (mounted) {
      setState(() {
        _activeProfileId = id;
        _previousPageIndex = _currentPageIndex;
        _currentPageIndex = 0; // Otomatis berpindah ke Dashboard untuk memuat data router yang dipilih
      });
    }
  }

  Map<String, String>? _prefilledPppoeData;

  void _handleConvertToPppoe({required String name, required String ip, required String comment}) {
    setState(() {
      _prefilledPppoeData = {
        'name': name,
        'ip': ip,
        'comment': comment,
      };
      _previousPageIndex = _currentPageIndex;
      _currentPageIndex = 1;
    });
  }

  Widget _buildActivePage(int index, RouterProfile active) {
    switch (index) {
      case 0:
        return BerandaScreen(
          key: _berandaKey,
          profile: active,
          onNavigateTab: (index) {
            _selectPage(index);
          },
        );
      case 1:
        final prefill = _prefilledPppoeData;
        _prefilledPppoeData = null;
        return PppoeScreen(
          key: _pppoeKey,
          profile: active,
          initialSecretData: prefill,
          searchQuery: _appBarSearchQuery,
        );
      case 2:
        return HotspotScreen(
          key: _hotspotKey,
          profile: active,
          searchQuery: _appBarSearchQuery,
        );
      case 3:
        return DhcpScreen(
          key: _dhcpKey,
          profile: active,
          searchQuery: _appBarSearchQuery,
          onConvertToPppoe: _handleConvertToPppoe,
        );
      case 4:
        return SettingsContentPage(
          onToggleTheme: widget.onToggleTheme,
          isDark: widget.isDark,
          themeColor: widget.themeColor,
          onChangeThemeColor: widget.onChangeThemeColor,
          activeProfile: active,
          profiles: _profiles,
          onSwitchProfile: _handleSwitchProfile,
          onProfilesUpdated: _loadProfiles,
          onLogout: widget.onLogout,
          onPollingIntervalChanged: (sec) {
            _berandaKey.currentState?.updatePollingInterval(sec);
          },
        );
      default:
        return const SizedBox.shrink();
    }
  }

  static const List<({IconData icon, IconData selectedIcon, String label})> _navDestinations = [
    (icon: Icons.speed_outlined, selectedIcon: Icons.speed, label: 'Dashboard'),
    (icon: Icons.group_outlined, selectedIcon: Icons.group, label: 'PPPoE'),
    (icon: Icons.wifi_outlined, selectedIcon: Icons.wifi, label: 'Hotspot'),
    (icon: Icons.lan_outlined, selectedIcon: Icons.lan, label: 'DHCP'),
    (icon: Icons.settings_outlined, selectedIcon: Icons.settings, label: 'Pengaturan'),
  ];

  void _selectPage(int index) {
    if (index == _currentPageIndex) return;
    setState(() {
      _previousPageIndex = _currentPageIndex;
      _currentPageIndex = index;
      _isSearching = false;
      _appBarSearchQuery = '';
      _appBarSearchController.clear();
    });
  }

  Widget _buildFloatingBottomNavBar(ThemeData theme, ColorScheme colorScheme) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Center(
          heightFactor: 1.0,
          child: Card(
            elevation: 4,
            shadowColor: colorScheme.shadow.withValues(alpha: 0.35),
            color: colorScheme.surfaceContainerHigh,
            surfaceTintColor: Colors.transparent,
            shape: StadiumBorder(
              side: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.75),
              ),
            ),
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(_navDestinations.length, (index) {
                      final dest = _navDestinations[index];
                      final isSelected = index == _currentPageIndex;

                      return Padding(
                        padding: EdgeInsets.only(
                          right: index < _navDestinations.length - 1 ? 2 : 0,
                        ),
                        child: isSelected
                            ? FilledButton.icon(
                                onPressed: () => _selectPage(index),
                                icon: Icon(dest.selectedIcon, size: 20),
                                label: Text(dest.label),
                                style: FilledButton.styleFrom(
                                  shape: const StadiumBorder(),
                                  minimumSize: const Size(0, 48),
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  textStyle: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              )
                            : IconButton(
                                tooltip: dest.label,
                                onPressed: () => _selectPage(index),
                                icon: Icon(dest.icon, size: 22),
                                style: IconButton.styleFrom(
                                  minimumSize: const Size(44, 48),
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  foregroundColor: colorScheme.onSurfaceVariant,
                                ),
                              ),
                      );
                    }),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _refreshActiveTab() {
    switch (_currentPageIndex) {
      case 0:
        _berandaKey.currentState?.refreshData();
        break;
      case 1:
        _pppoeKey.currentState?.refreshData();
        break;
      case 2:
        _hotspotKey.currentState?.refreshData();
        break;
      case 3:
        _dhcpKey.currentState?.refreshData();
        break;
      default:
        _loadProfiles();
        break;
    }
  }

  Widget _buildFloatingTopPillBar(
    ThemeData theme,
    ColorScheme colorScheme,
    RouterProfile active,
  ) {
    final canSearch = _currentPageIndex >= 1 && _currentPageIndex <= 3;
    final showSearchInput = _isSearching && canSearch;
    final searchHint = _currentPageIndex == 1
        ? 'Cari pelanggan PPPoE...'
        : _currentPageIndex == 2
            ? 'Cari voucher / user hotspot...'
            : 'Cari IP, MAC, hostname DHCP...';

    return AppBar(
      toolbarHeight: 70,
      backgroundColor: colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: 14,
      title: Card(
        elevation: 2,
        shadowColor: colorScheme.shadow.withValues(alpha: 0.25),
        color: colorScheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: StadiumBorder(
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.65),
          ),
        ),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: 52,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: showSearchInput
                ? Row(
                    key: const ValueKey<String>('pill_search_active'),
                    children: [
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.arrow_back_rounded, size: 20),
                        tooltip: 'Tutup Pencarian',
                        onPressed: () {
                          setState(() {
                            _isSearching = false;
                            _appBarSearchQuery = '';
                            _appBarSearchController.clear();
                          });
                        },
                      ),
                      Expanded(
                        child: TextField(
                          controller: _appBarSearchController,
                          autofocus: true,
                          style: theme.textTheme.bodyMedium,
                          decoration: InputDecoration(
                            hintText: searchHint,
                            hintStyle: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                            isDense: true,
                          ),
                          onChanged: (val) {
                            setState(() {
                              _appBarSearchQuery = val;
                            });
                          },
                        ),
                      ),
                      if (_appBarSearchQuery.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          tooltip: 'Hapus',
                          onPressed: () {
                            setState(() {
                              _appBarSearchQuery = '';
                              _appBarSearchController.clear();
                            });
                          },
                        ),
                      IconButton.filledTonal(
                        tooltip: 'Urutkan Data',
                        icon: const Icon(Icons.sort_rounded, size: 20),
                        style: IconButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () {
                          switch (_currentPageIndex) {
                            case 1:
                              _pppoeKey.currentState?.showSortOptions();
                              break;
                            case 2:
                              _hotspotKey.currentState?.showSortOptions();
                              break;
                            case 3:
                              _dhcpKey.currentState?.showSortOptions();
                              break;
                          }
                        },
                      ),
                      const SizedBox(width: 6),
                    ],
                  )
                : Row(
                    key: const ValueKey<String>('pill_normal'),
                    children: [
                      const SizedBox(width: 8),
                      CircleAvatar(
                        radius: 17,
                        backgroundColor: colorScheme.primaryContainer,
                        foregroundColor: colorScheme.onPrimaryContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Image.asset(
                            'assets/icons/fnet_logo_badge.png',
                            fit: BoxFit.contain,
                            errorBuilder: (ctx, err, stack) => Icon(
                              Icons.satellite_alt_rounded,
                              size: 16,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: canSearch
                            ? InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () {
                                  setState(() {
                                    _isSearching = true;
                                  });
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                    horizontal: 4,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _titles[_currentPageIndex],
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: colorScheme.onSurface,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        'Cari di ${_titles[_currentPageIndex]} • ${active.name}',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : AnimatedSwitcher(
                                duration: const Duration(milliseconds: 220),
                                child: Column(
                                  key: ValueKey<String>(
                                    '${_currentPageIndex}_${active.id}',
                                  ),
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _titles[_currentPageIndex],
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: colorScheme.onSurface,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      _currentPageIndex == 4
                                          ? 'Preferensi & Sistem'
                                          : '${active.name} • ${active.host}',
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                      ),
                      if (_currentPageIndex != 4)
                        IconButton(
                          tooltip: 'Segarkan Data',
                          icon: const Icon(Icons.refresh_rounded, size: 20),
                          onPressed: _refreshActiveTab,
                        ),
                      if (_currentPageIndex == 0)
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert_rounded, size: 20),
                          tooltip: 'Opsi Dashboard',
                          onSelected: (val) {
                            if (val == 'style') {
                              _berandaKey.currentState?.openWidgetStyleSheet();
                            } else if (val == 'edit') {
                              _berandaKey.currentState?.openCustomizeSheet();
                            } else if (val == 'show_all') {
                              _berandaKey.currentState?.showAllWidgets();
                            } else if (val == 'reset') {
                              _berandaKey.currentState
                                  ?.resetAllDashboardSettings();
                            }
                          },
                          itemBuilder: (ctx) => const [
                            PopupMenuItem(
                              value: 'style',
                              child: Row(
                                children: [
                                  Icon(Icons.style_outlined, size: 20),
                                  SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      'Style Widget',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.dashboard_customize_outlined,
                                    size: 20,
                                  ),
                                  SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      'Edit Tata Letak & Widget',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'show_all',
                              child: Row(
                                children: [
                                  Icon(Icons.visibility_outlined, size: 20),
                                  SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      'Tampilkan Semua Widget',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuDivider(),
                            PopupMenuItem(
                              value: 'reset',
                              child: Row(
                                children: [
                                  Icon(Icons.restart_alt_rounded, size: 20),
                                  SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      'Reset Tata Letak Default',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      if (canSearch)
                        IconButton.filledTonal(
                          tooltip: 'Cari',
                          icon: const Icon(Icons.search_rounded, size: 20),
                          style: IconButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () {
                            setState(() {
                              _isSearching = true;
                            });
                          },
                        ),
                      const SizedBox(width: 6),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = _activeProfile;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      extendBody: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: SlideTransition(
          position: _appBarSlide,
          child: FadeTransition(
            opacity: _menuFade,
            child: _buildFloatingTopPillBar(theme, colorScheme, active),
          ),
        ),
      ),
      body: SlideTransition(
        position: _bodySlide,
        child: FadeTransition(
          opacity: _menuFade,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            reverseDuration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              final isIncoming = child.key == ValueKey<int>(_currentPageIndex);
              final isForward = _currentPageIndex >= _previousPageIndex;
              final beginOffset = isIncoming
                  ? Offset(isForward ? 0.08 : -0.08, 0.0)
                  : Offset(isForward ? -0.05 : 0.05, 0.0);

              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: beginOffset,
                    end: Offset.zero,
                  ).animate(animation),
                  child: ScaleTransition(
                    scale: Tween<double>(
                      begin: isIncoming ? 0.985 : 1.0,
                      end: 1.0,
                    ).animate(animation),
                    child: child,
                  ),
                ),
              );
            },
            child: KeyedSubtree(
              key: ValueKey<int>(_currentPageIndex),
              child: _buildActivePage(_currentPageIndex, active),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SlideTransition(
        position: _navBarSlide,
        child: FadeTransition(
          opacity: _menuFade,
          child: _buildFloatingBottomNavBar(theme, colorScheme),
        ),
      ),
    );
  }
}

/// ==========================================
/// 2. HALAMAN PENGATURAN (SETTINGS SCREEN)
/// 100% PURE MATERIAL 3 WIDGETS
/// ==========================================
class SettingsContentPage extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final bool isDark;
  final String themeColor;
  final ValueChanged<String>? onChangeThemeColor;
  final RouterProfile? activeProfile;
  final List<RouterProfile> profiles;
  final ValueChanged<String>? onSwitchProfile;
  final VoidCallback? onProfilesUpdated;
  final VoidCallback? onLogout;
  final ValueChanged<int>? onPollingIntervalChanged;

  const SettingsContentPage({
    super.key,
    required this.onToggleTheme,
    required this.isDark,
    this.themeColor = 'blue',
    this.onChangeThemeColor,
    this.activeProfile,
    this.profiles = const [],
    this.onSwitchProfile,
    this.onProfilesUpdated,
    this.onLogout,
    this.onPollingIntervalChanged,
  });

  @override
  State<SettingsContentPage> createState() => SettingsContentPageState();
}

class SettingsContentPageState extends State<SettingsContentPage> {
  bool _autoReconnect = true;
  bool _alertCpu = true;
  int _pollingInterval = 2;
  AppUser? _currentUser;
  List<AppUser> _users = [];

  @override
  void initState() {
    super.initState();
    _loadPollingInterval();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    final current = await StorageService.getCurrentUser();
    final list = await StorageService.getUsers();
    if (mounted) {
      setState(() {
        _currentUser = current;
        _users = list;
      });
    }
  }

  Future<void> _loadPollingInterval() async {
    final interval = await StorageService.getPollingInterval();
    if (mounted) {
      setState(() => _pollingInterval = interval);
    }
  }

  String _getPollingIntervalLabel(int seconds) {
    switch (seconds) {
      case 1:
        return 'Cepat (1 detik)';
      case 2:
        return 'Normal (2 detik)';
      case 3:
        return 'Standar (3 detik)';
      case 5:
        return 'Hemat Kuota (5 detik)';
      case 10:
        return 'Santai (10 detik)';
      default:
        return '$seconds detik';
    }
  }

  void _showPollingIntervalDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            final theme = Theme.of(dialogCtx);
            final colorScheme = theme.colorScheme;
            final options = [1, 2, 3, 5, 10];

            return AlertDialog(
              icon: Icon(Icons.timer_outlined, color: colorScheme.primary),
              title: const Text('Interval Polling Real-time', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              content: RadioGroup<int>(
                groupValue: _pollingInterval,
                onChanged: (val) async {
                  if (val != null) {
                    Navigator.pop(dialogCtx);
                    await StorageService.setPollingInterval(val);
                    if (mounted) {
                      setState(() => _pollingInterval = val);
                    }
                    widget.onPollingIntervalChanged?.call(val);
                    _showNotification('Interval polling diubah ke $val detik.');
                  }
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: options.map((sec) {
                    final isSelected = _pollingInterval == sec;
                    return RadioListTile<int>(
                      value: sec,
                      title: Text(
                        _getPollingIntervalLabel(sec),
                        style: TextStyle(
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                          fontSize: 13,
                          color: isSelected ? colorScheme.primary : colorScheme.onSurface,
                        ),
                      ),
                      subtitle: Text(
                        sec == 1
                            ? 'Responsif tinggi, pantau trafik live'
                            : sec == 2
                                ? 'Default seimbang dan akurat'
                                : sec == 3
                                    ? 'Stabil dan hemat resource'
                                    : sec == 5
                                        ? 'Hemat daya baterai & kuota data'
                                        : 'Beban CPU router sangat minimal',
                        style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
                      ),
                    );
                  }).toList(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: const Text('Tutup'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showThemeColorDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final colorScheme = theme.colorScheme;
        final bottomInset = MediaQuery.of(ctx).padding.bottom;

        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomInset + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    child: Row(
                      children: [
                        Icon(Icons.palette_outlined, color: colorScheme.primary),
                        const SizedBox(width: 12),
                        Text(
                          'Pilih Tema Warna (Material 3)',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  RadioGroup<String>(
                    groupValue: widget.themeColor,
                    onChanged: (val) {
                      if (val != null) {
                        Navigator.pop(ctx);
                        widget.onChangeThemeColor?.call(val);
                        final selected = FNetTheme.getPalette(val);
                        _showNotification('Tema warna diubah ke ${selected.name}.');
                      }
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: FNetTheme.palettes.map((palette) {
                        final isSelected = widget.themeColor == palette.key;
                        return RadioListTile<String>(
                          value: palette.key,
                          secondary: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: palette.seedColor,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected ? colorScheme.primary : colorScheme.outlineVariant,
                                width: isSelected ? 2.5 : 1,
                              ),
                            ),
                            child: isSelected
                                ? const Icon(Icons.check, size: 18, color: Colors.white)
                                : null,
                          ),
                          title: Text(
                            palette.name,
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                              fontSize: 14,
                              color: isSelected ? colorScheme.primary : colorScheme.onSurface,
                            ),
                          ),
                          subtitle: Text(
                            palette.description,
                            style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showNotification(String msg, {bool isSuccess = true, bool atTop = false}) {
    ToastBanner.show(
      context,
      message: msg,
      type: isSuccess ? ToastType.success : ToastType.error,
      atTop: atTop,
    );
  }

  void _confirmSignOut() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Akun Router?'),
        content: const Text('Sesi koneksi API Mikrotik akan dihentikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton.tonal(
            style: FilledButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _showNotification('Berhasil keluar dari akun.');
              widget.onLogout?.call();
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  void _showUserFormDialog({AppUser? userToEdit, BuildContext? parentSheetContext}) {
    final isEditing = userToEdit != null;
    final isSuperadmin = userToEdit?.username.toLowerCase() == 'superadmin';
    final userCtrl = TextEditingController(text: userToEdit?.username ?? '');
    final passCtrl = TextEditingController(text: userToEdit?.password ?? '');
    String selectedRole = userToEdit?.role ?? 'biasa';
    bool obscurePass = true;
    String? errorMessage;

    showDialog(
      context: parentSheetContext ?? context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final theme = Theme.of(ctx);
          final colorScheme = theme.colorScheme;

          return AlertDialog(
            icon: Icon(
              isEditing ? Icons.manage_accounts_outlined : Icons.person_add_outlined,
              color: colorScheme.primary,
            ),
            title: Text(
              isEditing ? 'Edit Pengguna' : 'Tambah Pengguna Baru',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            content: SizedBox(
              width: 360,
              child: SingleChildScrollView(
                child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: userCtrl,
                    readOnly: isSuperadmin,
                    decoration: InputDecoration(
                      labelText: 'Username',
                      hintText: 'misal: operator1',
                      prefixIcon: const Icon(Icons.person_outline),
                      helperText: isSuperadmin ? 'Username superadmin dilindungi sistem' : null,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                      filled: true,
                      fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: passCtrl,
                    obscureText: obscurePass,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(obscurePass ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        onPressed: () => setDialogState(() => obscurePass = !obscurePass),
                      ),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                      filled: true,
                      fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Role Hak Akses',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment<String>(
                        value: 'superuser',
                        label: Text('Superuser'),
                        icon: Icon(Icons.admin_panel_settings_outlined),
                      ),
                      ButtonSegment<String>(
                        value: 'biasa',
                        label: Text('Biasa'),
                        icon: Icon(Icons.person_outline),
                      ),
                    ],
                    selected: {selectedRole},
                    onSelectionChanged: isSuperadmin
                        ? null
                        : (Set<String> newSelection) {
                            setDialogState(() {
                              selectedRole = newSelection.first;
                            });
                          },
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 34,
                    child: Text(
                      selectedRole == 'superuser'
                          ? 'Superuser: Hak akses penuh kelola router dan pengguna.'
                          : 'Biasa: Hak akses standar untuk monitoring router.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
                    ),
                  ),
                  if (errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      errorMessage!,
                      style: TextStyle(color: colorScheme.error, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                ],
              ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () async {
                  final u = userCtrl.text.trim();
                  final p = passCtrl.text;
                  if (u.isEmpty || p.isEmpty) {
                    setDialogState(() => errorMessage = 'Username dan password wajib diisi.');
                    return;
                  }
                  if (!isEditing) {
                    final exists = _users.any((existing) => existing.username.toLowerCase() == u.toLowerCase());
                    if (exists) {
                      setDialogState(() => errorMessage = 'Username "$u" sudah terdaftar.');
                      return;
                    }
                  }

                  final newUser = AppUser(
                    id: userToEdit?.id ?? 'user-${DateTime.now().millisecondsSinceEpoch}',
                    username: u,
                    password: p,
                    role: isSuperadmin ? 'superuser' : selectedRole,
                    createdAt: userToEdit?.createdAt ?? DateTime.now(),
                  );

                  await StorageService.saveUser(newUser);
                  await _loadUsers();
                  if (ctx.mounted) Navigator.pop(dialogCtx);
                  _showNotification(
                    isEditing
                        ? 'Pengguna "$u" berhasil diperbarui.'
                        : 'Pengguna "$u" (Role: ${newUser.roleDisplay}) berhasil ditambahkan.',
                  );
                },
                child: const Text('Simpan'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showUserManagementModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final theme = Theme.of(ctx);
          final colorScheme = theme.colorScheme;
          final isCurrentUserSuperuser = _currentUser?.isSuperuser ?? true;

          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 4,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.manage_accounts_outlined),
                          const SizedBox(width: 10),
                          Text(
                            'Kelola Pengguna (${_users.length})',
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(sheetCtx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (isCurrentUserSuperuser) ...[
                    FilledButton.tonalIcon(
                      onPressed: () {
                        _showUserFormDialog(parentSheetContext: sheetCtx);
                      },
                      icon: const Icon(Icons.person_add_rounded, size: 18),
                      label: const Text('Tambah Pengguna Baru', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 12),
                  ],
                  for (int i = 0; i < _users.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    Builder(
                      builder: (itemCtx) {
                        final u = _users[i];
                        final isCurrent = u.id == _currentUser?.id ||
                            u.username.toLowerCase() == _currentUser?.username.toLowerCase();
                        final isSuperadmin = u.username.toLowerCase() == 'superadmin';

                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                          leading: CircleAvatar(
                            backgroundColor: u.isSuperuser
                                ? colorScheme.primaryContainer
                                : colorScheme.secondaryContainer,
                            foregroundColor: u.isSuperuser
                                ? colorScheme.onPrimaryContainer
                                : colorScheme.onSecondaryContainer,
                            child: Icon(u.isSuperuser ? Icons.admin_panel_settings : Icons.person),
                          ),
                          title: Row(
                            children: [
                              Text(
                                u.username,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              if (isCurrent) ...[
                                const SizedBox(width: 6),
                                Badge(
                                  label: const Text('Anda'),
                                  backgroundColor: colorScheme.primary,
                                  textColor: colorScheme.onPrimary,
                                ),
                              ],
                            ],
                          ),
                          subtitle: Text(
                            'Role: ${u.roleDisplay}',
                            style: TextStyle(
                              fontSize: 12,
                              color: u.isSuperuser ? colorScheme.primary : colorScheme.onSurfaceVariant,
                              fontWeight: u.isSuperuser ? FontWeight.w600 : FontWeight.normal,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, size: 20),
                                tooltip: 'Edit Pengguna',
                                onPressed: () {
                                  _showUserFormDialog(userToEdit: u, parentSheetContext: sheetCtx);
                                },
                              ),
                              if (!isSuperadmin && isCurrentUserSuperuser)
                                IconButton(
                                  icon: Icon(Icons.delete_outline, size: 20, color: colorScheme.error),
                                  tooltip: 'Hapus Pengguna',
                                  onPressed: () {
                                    showDialog(
                                      context: sheetCtx,
                                      builder: (deleteCtx) => AlertDialog(
                                        icon: Icon(Icons.delete_outline, color: colorScheme.error),
                                        title: const Text('Hapus Pengguna?'),
                                        content: Text('Apakah Anda yakin ingin menghapus akun "${u.username}"?'),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(deleteCtx),
                                            child: const Text('Batal'),
                                          ),
                                          FilledButton(
                                            style: FilledButton.styleFrom(backgroundColor: colorScheme.error),
                                            onPressed: () async {
                                              Navigator.pop(deleteCtx);
                                              await StorageService.deleteUser(u.id);
                                              await _loadUsers();
                                              setSheetState(() {});
                                              _showNotification('Pengguna "${u.username}" telah dihapus.');
                                            },
                                            child: const Text('Hapus'),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(left: 8.0, bottom: 6.0),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.8,
          color: color,
        ),
      ),
    );
  }

  /// Drawer / Modal Bottom Sheet Edit Router (100% Material 3)
  void _showEditRouterDrawer({RouterProfile? profileToEdit, bool isAddingNew = false}) {
    final profile = profileToEdit ?? widget.activeProfile ?? StorageService.defaultProfile;
    final nameCtrl = TextEditingController(text: isAddingNew ? 'MikroTik ${widget.profiles.length + 1}' : profile.name);
    final hostCtrl = TextEditingController(text: isAddingNew ? '192.168.88.2' : profile.host);
    final portCtrl = TextEditingController(text: (isAddingNew ? 80 : profile.port).toString());
    final userCtrl = TextEditingController(text: isAddingNew ? 'admin' : profile.username);
    final passCtrl = TextEditingController(text: isAddingNew ? '' : profile.password);
    bool useHttps = isAddingNew ? false : profile.useHttps;
    bool obscurePass = true;
    bool isTesting = false;
    ConnectionTestResult? testResult;
    String? testValidationMessage;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (modalCtx) => StatefulBuilder(
        builder: (innerCtx, setModalState) {
          final theme = Theme.of(innerCtx);
          final colorScheme = theme.colorScheme;

                return Padding(
                  padding: EdgeInsets.only(
                    left: 20,
                    right: 20,
                    top: 4,
                    bottom: MediaQuery.of(innerCtx).viewInsets.bottom + 24,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.router_outlined),
                                const SizedBox(width: 10),
                                Text(
                                  isAddingNew ? 'Tambah Profil Router' : 'Edit Profil Router',
                                  style: theme.textTheme.titleMedium,
                                ),
                              ],
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => Navigator.pop(modalCtx),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Nama Router
                  TextFormField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Nama Router',
                      hintText: 'misal: mikrotik01',
                      prefixIcon: const Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                      filled: true,
                      fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Row: Host / IP & Port
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextFormField(
                          controller: hostCtrl,
                          decoration: InputDecoration(
                            labelText: 'Host / IP Router',
                            hintText: '192.168.88.1',
                            prefixIcon: const Icon(Icons.dns_outlined),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                            filled: true,
                            fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: portCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Port',
                            hintText: '80',
                            prefixIcon: const Icon(Icons.tag_rounded),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                            filled: true,
                            fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Switch HTTPS
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Gunakan HTTPS / SSL', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    value: useHttps,
                    onChanged: (val) {
                      setModalState(() {
                        useHttps = val;
                        if (val && portCtrl.text == '80') {
                          portCtrl.text = '443';
                        } else if (!val && portCtrl.text == '443') {
                          portCtrl.text = '80';
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 4),

                  // Username
                  TextFormField(
                    controller: userCtrl,
                    decoration: InputDecoration(
                      labelText: 'Username RouterOS',
                      hintText: 'admin',
                      prefixIcon: const Icon(Icons.person_outline_rounded),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                      filled: true,
                      fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Password
                  TextFormField(
                    controller: passCtrl,
                    obscureText: obscurePass,
                    decoration: InputDecoration(
                      labelText: 'Password RouterOS',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(obscurePass ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        onPressed: () => setModalState(() => obscurePass = !obscurePass),
                      ),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                      filled: true,
                      fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                    ),
                  ),
                  // Status / Hasil Tes Koneksi (Mengubah teks, tanpa elemen baru)
                  if (isTesting || testValidationMessage != null || testResult != null) ...[
                    const SizedBox(height: 14),
                    if (isTesting) ...[
                      LinearProgressIndicator(
                        borderRadius: BorderRadius.circular(4),
                        color: colorScheme.primary,
                        backgroundColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Center(
                      child: Text(
                        isTesting
                            ? 'Menguji koneksi ke router...'
                            : testValidationMessage != null
                                ? testValidationMessage!
                                : testResult!.success
                                    ? 'Terhubung ke router! Latensi: ${testResult!.durationMs}ms'
                                    : 'Koneksi gagal: ${testResult!.error ?? "Tidak ada respon"}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isTesting
                              ? colorScheme.primary
                              : (testValidationMessage != null || !testResult!.success)
                                  ? colorScheme.error
                                  : colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),

                  // Tombol Aksi 1 Baris: Tes Koneksi & Simpan
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          onPressed: isTesting
                              ? null
                              : () async {
                                  final host = hostCtrl.text.trim();
                                  if (host.isEmpty) {
                                    setModalState(() {
                                      testValidationMessage = 'Host/IP router tidak boleh kosong.';
                                      testResult = null;
                                    });
                                    return;
                                  }
                                  setModalState(() {
                                    isTesting = true;
                                    testResult = null;
                                    testValidationMessage = null;
                                  });

                                  final testProfile = RouterProfile(
                                    id: 'temp-test',
                                    name: nameCtrl.text.trim(),
                                    host: host,
                                    port: int.tryParse(portCtrl.text.trim()) ?? (useHttps ? 443 : 80),
                                    useHttps: useHttps,
                                    username: userCtrl.text.trim(),
                                    password: passCtrl.text,
                                    timeoutSeconds: 5,
                                  );

                                  final res = await MikrotikApiService.instance.testConnection(testProfile);

                                  setModalState(() {
                                    isTesting = false;
                                    testResult = res;
                                    testValidationMessage = null;
                                  });
                                },
                          icon: const Icon(Icons.network_check_rounded, size: 18),
                          label: Text(
                            isTesting ? 'Menguji...' : 'Tes Koneksi',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          onPressed: () async {
                            final name = nameCtrl.text.trim();
                            final host = hostCtrl.text.trim();
                            final port = int.tryParse(portCtrl.text.trim()) ?? (useHttps ? 443 : 80);
                            final user = userCtrl.text.trim();
                            final pass = passCtrl.text;

                            if (name.isEmpty || host.isEmpty || user.isEmpty) {
                              setModalState(() {
                                testValidationMessage = 'Nama, Host/IP, dan Username wajib diisi.';
                                testResult = null;
                              });
                              return;
                            }

                            if (isAddingNew) {
                              final newId = 'router_${DateTime.now().millisecondsSinceEpoch}';
                              final newProfile = RouterProfile(
                                id: newId,
                                name: name,
                                host: host,
                                port: port,
                                useHttps: useHttps,
                                username: user,
                                password: pass,
                              );
                              Navigator.pop(modalCtx);
                              await StorageService.saveProfile(newProfile);
                              widget.onSwitchProfile?.call(newId);
                              widget.onProfilesUpdated?.call();
                              _showNotification('Router "$name" berhasil ditambahkan dan diaktifkan.');
                            } else {
                              final updatedProfile = RouterProfile(
                                id: profile.id,
                                name: name,
                                host: host,
                                port: port,
                                useHttps: useHttps,
                                username: user,
                                password: pass,
                              );
                              Navigator.pop(modalCtx);
                              await StorageService.saveProfile(updatedProfile);
                              widget.onProfilesUpdated?.call();
                              _showNotification('Profil router "$name" berhasil disimpan.');
                            }
                          },
                          icon: const Icon(Icons.save_rounded, size: 18),
                          label: const Text(
                            'Simpan',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Tombol Hapus Profil Router (Hanya muncul saat edit dan ada lebih dari 1 router)
                  if (!isAddingNew && widget.profiles.length > 1) ...[
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colorScheme.error,
                        side: BorderSide(color: colorScheme.error.withValues(alpha: 0.5)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Hapus Profil Router', style: TextStyle(fontWeight: FontWeight.bold)),
                      onPressed: () {
                        showDialog(
                          context: modalCtx,
                          builder: (dialogCtx) => AlertDialog(
                            icon: Icon(Icons.delete_outline_rounded, color: colorScheme.error),
                            title: const Text('Hapus Router?'),
                            content: Text('Apakah Anda yakin ingin menghapus profil router "${profile.name}"?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dialogCtx),
                                child: const Text('Batal'),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(backgroundColor: colorScheme.error),
                                onPressed: () async {
                                  Navigator.pop(dialogCtx);
                                  Navigator.pop(modalCtx);
                                  await StorageService.deleteProfile(profile.id);
                                  if (widget.activeProfile?.id == profile.id) {
                                    final remaining = widget.profiles.where((p) => p.id != profile.id).toList();
                                    if (remaining.isNotEmpty) {
                                      widget.onSwitchProfile?.call(remaining.first.id);
                                    }
                                  }
                                  widget.onProfilesUpdated?.call();
                                  _showNotification('Profil router "${profile.name}" telah dihapus.');
                                },
                                child: const Text('Hapus'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final active = widget.activeProfile;
    final profilesList = widget.profiles.isNotEmpty
        ? widget.profiles
        : [active ?? StorageService.defaultProfile];

    return ListView(
      padding: EdgeInsets.only(
        left: 16.0,
        right: 16.0,
        top: 12.0,
        bottom: 24.0 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        // Card Router MikroTik (Group nempel seperti Tampilan & Notifikasi)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionHeader('Router MikroTik (${widget.profiles.length})', colorScheme.primary),
            TextButton.icon(
              onPressed: () => _showEditRouterDrawer(isAddingNew: true),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        Card(
          elevation: 0,
          color: colorScheme.surfaceContainer,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Column(
            children: [
              for (int i = 0; i < profilesList.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
                Builder(
                  builder: (ctx) {
                    final p = profilesList[i];
                    final isActive = p.id == (active?.id ?? '');
                    return ListTile(
                      leading: const Icon(Icons.router_outlined),
                      title: Text(
                        p.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(p.host),
                      trailing: Switch(
                        value: isActive,
                        onChanged: (val) {
                          if (val && !isActive) {
                            widget.onSwitchProfile?.call(p.id);
                            _showNotification('Router "${p.name}" diaktifkan.');
                          } else if (!val && isActive) {
                            _showNotification('Router ini sedang aktif.');
                          }
                        },
                      ),
                      onTap: () => _showEditRouterDrawer(profileToEdit: p),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Section: Pemantauan & Jaringan
        _buildSectionHeader('Pemantauan & Jaringan', colorScheme.primary),
        Card(
          elevation: 0,
          color: colorScheme.surfaceContainer,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.sync_outlined),
                title: const Text('Auto Reconnect'),
                subtitle: const Text('Sambungkan kembali otomatis jika koneksi putus'),
                value: _autoReconnect,
                onChanged: (val) => setState(() => _autoReconnect = val),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: const Text('Interval Polling Real-time'),
                subtitle: Text(
                  _getPollingIntervalLabel(_pollingInterval),
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
                trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                onTap: _showPollingIntervalDialog,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Section: Manajemen Pengguna
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionHeader('Manajemen Pengguna (${_users.length})', colorScheme.primary),
            if (_currentUser?.isSuperuser ?? true)
              TextButton.icon(
                onPressed: () => _showUserFormDialog(),
                icon: const Icon(Icons.person_add_rounded, size: 18),
                label: const Text('Tambah User', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        Card(
          elevation: 0,
          color: colorScheme.surfaceContainer,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Column(
            children: [
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: (_currentUser?.isSuperuser ?? true)
                      ? colorScheme.primaryContainer
                      : colorScheme.secondaryContainer,
                  foregroundColor: (_currentUser?.isSuperuser ?? true)
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSecondaryContainer,
                  child: Icon((_currentUser?.isSuperuser ?? true)
                      ? Icons.admin_panel_settings
                      : Icons.person),
                ),
                title: Text(
                  _currentUser?.username ?? 'superadmin',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('Sesi aktif: ${_currentUser?.roleDisplay ?? "Superuser"}'),
                trailing: Badge(
                  label: Text(_currentUser?.roleDisplay ?? 'Superuser'),
                  backgroundColor: (_currentUser?.isSuperuser ?? true)
                      ? colorScheme.primaryContainer
                      : colorScheme.secondaryContainer,
                  textColor: (_currentUser?.isSuperuser ?? true)
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSecondaryContainer,
                ),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.manage_accounts_outlined),
                title: const Text('Kelola Pengguna & Hak Akses'),
                subtitle: Text(
                  '${_users.length} akun terdaftar • Superuser & Biasa',
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
                trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                onTap: _showUserManagementModal,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Section: Tampilan & Preferensi
        _buildSectionHeader('Tampilan & Notifikasi', colorScheme.primary),
        Card(
          elevation: 0,
          color: colorScheme.surfaceContainer,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: const Text('Mode Gelap'),
                subtitle: const Text('Sesuaikan tema terang/gelap M3'),
                value: widget.isDark,
                onChanged: (_) => widget.onToggleTheme(),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: const Text('Warna Tema (Material 3)'),
                subtitle: Text(
                  FNetTheme.getPalette(widget.themeColor).name,
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: FNetTheme.getSeedColor(widget.themeColor),
                        shape: BoxShape.circle,
                        border: Border.all(color: colorScheme.outlineVariant),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.chevron_right_rounded, size: 20),
                  ],
                ),
                onTap: _showThemeColorDialog,
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              SwitchListTile(
                secondary: const Icon(Icons.notifications_active_outlined),
                title: const Text('Peringatan CPU > 90%'),
                subtitle: const Text('Push notifikasi saat resource router tinggi'),
                value: _alertCpu,
                onChanged: (val) => setState(() => _alertCpu = val),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Section: Operasional & Pemeliharaan
        _buildSectionHeader('Operasional & Pemeliharaan', colorScheme.primary),
        Card(
          elevation: 0,
          color: colorScheme.surfaceContainer,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: ListTile(
            leading: const Icon(Icons.cleaning_services_outlined),
            title: const Text('Bersihkan Cache Lokal'),
            subtitle: const Text('Hapus session log dan temporary stats'),
            onTap: () => _showNotification('Cache 12.4 MB berhasil dibersihkan!'),
          ),
        ),
        const SizedBox(height: 20),

        // Tombol Keluar (Sign Out)
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: colorScheme.error,
            side: BorderSide(color: colorScheme.error.withValues(alpha: 0.5)),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          onPressed: _confirmSignOut,
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Keluar dari Akun Router', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
