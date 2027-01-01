import 'dart:async';

import 'package:flutter/material.dart';

import '../models/cart_item.dart';
import '../models/menu_item.dart';
import '../models/transaction_record.dart';
import '../services/database_service.dart';
import '../services/export_service.dart';
import '../services/preferences_service.dart';
import '../services/qris_notification_service.dart';
import '../utils/currency_formatter.dart';
import '../utils/theme.dart';
import '../widgets/cart_panel.dart';
import '../widgets/qris_modals.dart';
import '../widgets/receipt_dialog.dart';
import 'history_screen.dart';
import 'manage_menu_screen.dart';
import 'pos_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  final _db = DatabaseService.instance;
  final _prefs = PreferencesService.instance;
  final _notifService = QrisNotificationService.instance;

  final _searchCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _cashCtrl = TextEditingController();

  StreamSubscription<IncomingPaymentNotification>? _notifSub;
  VoidCallback? _sheetRefresh;
  bool _paymentPopupOpen = false;
  bool _qrisDisplayOpen = false;
  bool _qrisSettingsOpen = false;
  bool _cartSheetOpen = false;
  bool _autoCompletingQris = false;

  bool _loading = true;
  int _activeTab = 0;

  List<MenuItemModel> _menus = [];
  List<CartItemModel> _cart = [];
  List<TransactionRecord> _todayTransactions = [];
  List<TransactionRecord> _filteredTransactions = [];

  String _selectedCategory = 'Semua';
  String _searchQuery = '';
  String _note = '';
  String _paymentMethod = 'Tunai';
  int _cashReceived = 0;
  bool _qrisConfirmed = false;
  bool _notifPermissionGranted = false;
  IncomingPaymentNotification? _matchedQrisNotif;
  String _paperSize = '58mm';
  late String _selectedDate;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _selectedDate = DateTimeUtils.todayDateString();
    if (kEnableNotifListener) {
      _notifService.startListening();
      _notifSub = _notifService.stream.listen(_handleIncomingNotification);
    }
    _loadInitialData();
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _searchCtrl.dispose();
    _noteCtrl.dispose();
    _cashCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshNotifPermission();
    }
  }

  Future<void> _refreshNotifPermission() async {
    if (!kEnableNotifListener) return;
    final granted = await _notifService.isPermissionGranted();
    if (!mounted) return;
    setState(() => _notifPermissionGranted = granted);
    _sheetRefresh?.call();
  }

  Future<void> _handleIncomingNotification(IncomingPaymentNotification notif) async {
    if (!mounted || !kEnableNotifListener) return;
    if (!notif.isLikelyIncoming || notif.parsedAmount == null) return;

    final total = _cartTotal;
    final matches = _cart.isNotEmpty && total > 0 && notif.parsedAmount == total;
    final shouldAutoComplete =
        matches && (_paymentMethod == 'QRIS' || _qrisDisplayOpen) && !_autoCompletingQris;

    if (shouldAutoComplete) {
      _autoCompletingQris = true;
      try {
        final record = await _saveTransactionRecord(
          method: 'QRIS',
          total: total,
          paid: total,
          changeAmount: 0,
        );
        await _refreshTransactions();
        _clearCart();

        // Tutup modal pengaturan/QRIS/keranjang yang sedang terbuka agar pop-up tampil bersih
        final nav = Navigator.of(context);
        if (_qrisSettingsOpen || _qrisDisplayOpen || _cartSheetOpen) {
          nav.popUntil((route) => route.isFirst);
          _qrisSettingsOpen = false;
          _qrisDisplayOpen = false;
          _cartSheetOpen = false;
        }

        if (!mounted || _paymentPopupOpen) return;
        _paymentPopupOpen = true;
        final wantReceipt = await showPaymentReceivedPopup(
          context: context,
          notification: notif,
          cartTotal: total,
          matchesCartTotal: true,
          completedTxNumber: record.txNumber,
        );
        _paymentPopupOpen = false;

        if (wantReceipt && mounted) {
          await showReceiptDialog(
            context: context,
            transaction: record,
            paperSize: _paperSize,
            onPaperSizeChanged: (size) async {
              await _prefs.setPaperSize(size);
              if (mounted) setState(() => _paperSize = size);
            },
          );
        }
      } finally {
        _autoCompletingQris = false;
      }
      return;
    }

    if (matches) {
      setState(() => _matchedQrisNotif = notif);
      _sheetRefresh?.call();
    }

    if (_paymentPopupOpen || !mounted) return;
    _paymentPopupOpen = true;
    await showPaymentReceivedPopup(
      context: context,
      notification: notif,
      cartTotal: total,
      matchesCartTotal: matches,
    );
    _paymentPopupOpen = false;
  }

  Future<void> _loadInitialData() async {
    final today = DateTimeUtils.todayDateString();
    final menus = await _db.getMenus();
    final todayTx = await _db.getTransactionsByDate(today);
    final paper = await _prefs.getPaperSize();
    final notifGranted = kEnableNotifListener ? await _notifService.isPermissionGranted() : false;

    if (!mounted) return;
    setState(() {
      _menus = menus;
      _todayTransactions = todayTx;
      _filteredTransactions = _selectedDate == today ? todayTx : _filteredTransactions;
      _paperSize = paper;
      _notifPermissionGranted = notifGranted;
      _loading = false;
    });
  }

  Future<void> _refreshTransactions() async {
    final today = DateTimeUtils.todayDateString();
    final todayTx = await _db.getTransactionsByDate(today);
    final selectedTx = _selectedDate == today
        ? todayTx
        : await _db.getTransactionsByDate(_selectedDate);
    if (!mounted) return;
    setState(() {
      _todayTransactions = todayTx;
      _filteredTransactions = selectedTx;
    });
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.danger : AppColors.jeilBlue,
          duration: const Duration(milliseconds: 2200),
        ),
      );
  }

  int get _cartTotal => _cart.fold(0, (sum, item) => sum + item.subtotal);
  int get _todayOmzet => _todayTransactions.fold(0, (sum, tx) => sum + tx.total);

  void _addMenuToCart(MenuItemModel menu) {
    setState(() {
      final idx = _cart.indexWhere((c) => c.menuId == menu.id);
      if (idx == -1) {
        _cart.add(CartItemModel.fromMenu(menu));
      } else {
        _cart[idx] = _cart[idx].copyWith(qty: _cart[idx].qty + 1);
      }
      _qrisConfirmed = false;
      _matchedQrisNotif = null;
    });
  }

  void _updateCartQty(String menuId, int delta) {
    setState(() {
      final idx = _cart.indexWhere((c) => c.menuId == menuId);
      if (idx == -1) return;
      final nextQty = _cart[idx].qty + delta;
      if (nextQty <= 0) {
        _cart.removeAt(idx);
      } else {
        _cart[idx] = _cart[idx].copyWith(qty: nextQty);
      }
      _qrisConfirmed = false;
      _matchedQrisNotif = null;
    });
  }

  void _removeCartItem(String menuId) {
    setState(() {
      _cart.removeWhere((c) => c.menuId == menuId);
      _qrisConfirmed = false;
      _matchedQrisNotif = null;
    });
  }

  void _clearCart() {
    setState(() {
      _cart = [];
      _note = '';
      _noteCtrl.clear();
      _cashReceived = 0;
      _cashCtrl.clear();
      _qrisConfirmed = false;
      _matchedQrisNotif = null;
    });
  }

  void _setCashAmount(int amount) {
    final formatted = amount > 0 ? CurrencyUtils.formatNumber(amount) : '';
    setState(() {
      _cashReceived = amount;
      _cashCtrl.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    });
  }

  void _clearCash() {
    setState(() {
      _cashReceived = 0;
      _cashCtrl.clear();
    });
  }

  Future<void> _openQrisSetup() async {
    if (!kEnableNotifListener) return;
    _qrisSettingsOpen = true;
    await showQrisSetupDialog(
      context: context,
      currentCartTotal: _cartTotal,
      onPermissionChanged: _refreshNotifPermission,
    );
    _qrisSettingsOpen = false;
    await _refreshNotifPermission();
  }

  Future<void> _openQrisDisplay() async {
    final total = _cartTotal;
    if (total <= 0) {
      _showMessage('Tambahkan pesanan terlebih dahulu.', isError: true);
      return;
    }
    _qrisDisplayOpen = true;
    final confirmed = await showQrisDisplayDialog(
      context: context,
      amount: total,
      initialNotifMatched: _matchedQrisNotif != null && _matchedQrisNotif!.parsedAmount == total,
      initialMatchedNotif: _matchedQrisNotif,
    );
    _qrisDisplayOpen = false;
    if (confirmed == true && mounted && _cart.isNotEmpty) {
      setState(() => _qrisConfirmed = true);
      _sheetRefresh?.call();
      _showMessage('Pembayaran QRIS ditandai sudah masuk.');
    }
  }

  Future<TransactionRecord> _saveTransactionRecord({
    required String method,
    required int total,
    required int paid,
    required int changeAmount,
  }) async {
    final today = DateTimeUtils.todayDateString();
    final txNumber = await _db.generateNextTxNumber(today);
    final txId = 'tx_${DateTime.now().millisecondsSinceEpoch}';
    final totalItems = _cart.fold(0, (sum, item) => sum + item.qty);

    final record = TransactionRecord(
      id: txId,
      txNumber: txNumber,
      date: today,
      time: DateTimeUtils.currentTimeWib(),
      method: method,
      note: _note.trim(),
      total: total,
      paid: paid,
      changeAmount: changeAmount,
      totalItems: totalItems,
      items: _cart
          .map(
            (c) => TransactionItemRecord(
              transactionId: txId,
              menuId: c.menuId,
              name: c.name,
              price: c.price,
              qty: c.qty,
            ),
          )
          .toList(),
    );

    await _db.insertTransaction(record);
    return record;
  }

  Future<void> _checkout({bool closeSheet = false}) async {
    final total = _cartTotal;
    if (_cart.isEmpty || total <= 0) {
      _showMessage('Keranjang masih kosong.', isError: true);
      return;
    }

    int paid = total;
    int changeAmount = 0;
    if (_paymentMethod == 'Tunai') {
      if (_cashReceived < total) {
        _showMessage('Uang yang diterima masih kurang.', isError: true);
        return;
      }
      paid = _cashReceived;
      changeAmount = _cashReceived - total;
    } else {
      if (!_qrisConfirmed) {
        _showMessage('Centang konfirmasi pembayaran QRIS terlebih dahulu.', isError: true);
        return;
      }
    }

    final record = await _saveTransactionRecord(
      method: _paymentMethod,
      total: total,
      paid: paid,
      changeAmount: changeAmount,
    );
    await _refreshTransactions();
    _clearCart();

    if (closeSheet && mounted) {
      Navigator.of(context).pop();
    }
    _showMessage('Transaksi #${record.txNumber} berhasil disimpan!');
    if (mounted) {
      await showReceiptDialog(
        context: context,
        transaction: record,
        paperSize: _paperSize,
        onPaperSizeChanged: (size) async {
          await _prefs.setPaperSize(size);
          if (mounted) setState(() => _paperSize = size);
        },
      );
    }
  }

  void _openMobileCartSheet() {
    _cartSheetOpen = true;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            _sheetRefresh = () {
              if (sheetContext.mounted) setSheetState(() {});
            };
            void syncBoth(VoidCallback action) {
              setState(action);
              if (sheetContext.mounted) {
                setSheetState(() {});
              }
            }

            final height = MediaQuery.of(ctx).size.height * 0.88;
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: SizedBox(
                height: height,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                  child: CartPanel(
                    cart: _cart,
                    note: _note,
                    paymentMethod: _paymentMethod,
                    cashReceived: _cashReceived,
                    qrisConfirmed: _qrisConfirmed,
                    notifPermissionGranted: _notifPermissionGranted,
                    matchedQrisNotif: _matchedQrisNotif,
                    noteController: _noteCtrl,
                    cashController: _cashCtrl,
                    onClose: () => Navigator.of(sheetContext).pop(),
                    onClearCart: () => syncBoth(_clearCart),
                    onUpdateQty: (id, delta) => syncBoth(() => _updateCartQty(id, delta)),
                    onRemoveItem: (id) => syncBoth(() => _removeCartItem(id)),
                    onNoteChanged: (val) => syncBoth(() => _note = val),
                    onPaymentMethodChanged: (m) => syncBoth(() {
                      _paymentMethod = m;
                      _qrisConfirmed = m == 'QRIS' && _matchedQrisNotif != null;
                    }),
                    onCashChanged: (amount) {
                      _setCashAmount(amount);
                      if (sheetContext.mounted) setSheetState(() {});
                    },
                    onClearCash: () => syncBoth(_clearCash),
                    onQrisConfirmedChanged: (v) => syncBoth(() => _qrisConfirmed = v),
                    onOpenQrisSetup: () async {
                      await _openQrisSetup();
                      if (sheetContext.mounted) setSheetState(() {});
                    },
                    onOpenQrisDisplay: () async {
                      await _openQrisDisplay();
                      if (sheetContext.mounted) setSheetState(() {});
                    },
                    onCheckout: () => _checkout(closeSheet: true),
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      _sheetRefresh = null;
      _cartSheetOpen = false;
    });
  }

  Future<void> _saveMenu(MenuItemModel menu) async {
    await _db.upsertMenu(menu);
    final menus = await _db.getMenus();
    if (!mounted) return;
    setState(() => _menus = menus);
    _showMessage('Menu "${menu.name}" tersimpan.');
  }

  Future<void> _deleteMenu(String id) async {
    await _db.deleteMenu(id);
    final menus = await _db.getMenus();
    if (!mounted) return;
    setState(() {
      _menus = menus;
      _cart.removeWhere((c) => c.menuId == id);
    });
    _showMessage('Menu berhasil dihapus.');
  }

  Future<void> _restoreDefaultMenus() async {
    await _db.restoreDefaultMenus();
    final menus = await _db.getMenus();
    if (!mounted) return;
    setState(() => _menus = menus);
    _showMessage('11 menu default berhasil dipulihkan.');
  }

  Future<void> _changeHistoryDate(String newDate) async {
    final list = await _db.getTransactionsByDate(newDate);
    if (!mounted) return;
    setState(() {
      _selectedDate = newDate;
      _filteredTransactions = list;
    });
  }

  Future<void> _deleteTransaction(String id) async {
    await _db.deleteTransaction(id);
    await _refreshTransactions();
    _showMessage('Transaksi dihapus.');
  }

  Future<void> _resetDailyHistory() async {
    final count = await _db.deleteTransactionsByDate(_selectedDate);
    await _refreshTransactions();
    _showMessage(
      count > 0
          ? '$count transaksi pada ${DateTimeUtils.formatDisplayDate(_selectedDate)} berhasil dihapus.'
          : 'Tidak ada transaksi yang dihapus.',
    );
  }

  Future<void> _exportDailyCsv() async {
    if (_filteredTransactions.isEmpty) {
      _showMessage('Belum ada transaksi pada tanggal ini untuk diunduh.', isError: true);
      return;
    }
    try {
      await ExportService.exportDailyCsv(
        transactions: _filteredTransactions,
        selectedDate: _selectedDate,
      );
      _showMessage('File CSV siap dibagikan/disimpan.');
    } catch (_) {
      _showMessage('Gagal mengekspor laporan CSV.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 680;
    return Scaffold(
      backgroundColor: AppColors.jeilBlue,
      bottomNavigationBar: wide ? null : _buildBottomNav(),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildTopHeader(),
            Expanded(
              child: Container(
                color: AppColors.background,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : IndexedStack(
                      index: _activeTab,
                      children: [
                        PosScreen(
                          menus: _menus,
                          cart: _cart,
                          selectedCategory: _selectedCategory,
                          searchQuery: _searchQuery,
                          note: _note,
                          paymentMethod: _paymentMethod,
                          cashReceived: _cashReceived,
                          qrisConfirmed: _qrisConfirmed,
                          notifPermissionGranted: _notifPermissionGranted,
                          matchedQrisNotif: _matchedQrisNotif,
                          searchController: _searchCtrl,
                          noteController: _noteCtrl,
                          cashController: _cashCtrl,
                          onCategoryChanged: (cat) => setState(() => _selectedCategory = cat),
                          onSearchChanged: (q) => setState(() => _searchQuery = q),
                          onAddMenu: _addMenuToCart,
                          onOpenMobileCart: _openMobileCartSheet,
                          onClearCart: _clearCart,
                          onUpdateQty: _updateCartQty,
                          onRemoveItem: _removeCartItem,
                          onNoteChanged: (v) => setState(() => _note = v),
                          onPaymentMethodChanged: (m) => setState(() {
                            _paymentMethod = m;
                            _qrisConfirmed = m == 'QRIS' && _matchedQrisNotif != null;
                          }),
                          onCashChanged: _setCashAmount,
                          onClearCash: _clearCash,
                          onQrisConfirmedChanged: (v) => setState(() => _qrisConfirmed = v),
                          onOpenQrisSetup: _openQrisSetup,
                          onOpenQrisDisplay: _openQrisDisplay,
                          onCheckout: () => _checkout(closeSheet: false),
                        ),
                        ManageMenuScreen(
                          menus: _menus,
                          onSaveMenu: _saveMenu,
                          onDeleteMenu: _deleteMenu,
                          onRestoreDefaults: _restoreDefaultMenus,
                        ),
                        HistoryScreen(
                          selectedDate: _selectedDate,
                          transactions: _filteredTransactions,
                          onDateChanged: _changeHistoryDate,
                          onPreviewReceipt: (tx) => showReceiptDialog(
                            context: context,
                            transaction: tx,
                            paperSize: _paperSize,
                            onPaperSizeChanged: (size) async {
                              await _prefs.setPaperSize(size);
                              if (mounted) setState(() => _paperSize = size);
                            },
                          ),
                          onDeleteTransaction: _deleteTransaction,
                          onExportCsv: _exportDailyCsv,
                          onResetDailyHistory: _resetDailyHistory,
                        ),
                      ],
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    final count = _todayTransactions.length;
    return NavigationBar(
      selectedIndex: _activeTab,
      height: 62,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.orange100,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      onDestinationSelected: (i) {
        setState(() => _activeTab = i);
        if (i == 2) _refreshTransactions();
      },
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.point_of_sale_outlined),
          selectedIcon: Icon(Icons.point_of_sale_rounded, color: AppColors.orange700),
          label: 'Kasir',
        ),
        const NavigationDestination(
          icon: Icon(Icons.restaurant_menu_outlined),
          selectedIcon: Icon(Icons.restaurant_menu_rounded, color: AppColors.orange700),
          label: 'Kelola Menu',
        ),
        NavigationDestination(
          icon: Badge(
            isLabelVisible: count > 0,
            label: Text('$count'),
            backgroundColor: AppColors.jeilOrange,
            child: const Icon(Icons.receipt_long_outlined),
          ),
          selectedIcon: Badge(
            isLabelVisible: count > 0,
            label: Text('$count'),
            backgroundColor: AppColors.jeilOrange,
            child: const Icon(Icons.receipt_long_rounded, color: AppColors.orange700),
          ),
          label: 'Riwayat',
        ),
      ],
    );
  }

  Widget _buildTopHeader() {
    return Container(
      color: AppColors.jeilBlue,
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 680;
          final brand = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  'assets/icon/logo.png',
                  width: 38,
                  height: 38,
                  semanticLabel: "Logo Kasir Jeil's",
                ),
              ),
              const SizedBox(width: 10),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Kasir Jeil's",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    'Soto Ayam dan Sapi',
                    style: TextStyle(
                      color: Color(0xFFBFDBFE),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          );

          final omzetChip = Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.blue800,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Omzet Hari Ini',
                  style: TextStyle(color: Color(0xFFBFDBFE), fontSize: 10, fontWeight: FontWeight.w600),
                ),
                Text(
                  CurrencyUtils.formatRupiah(_todayOmzet),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          );

          final tabs = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _NavTabButton(
                label: 'Kasir',
                icon: Icons.point_of_sale_rounded,
                active: _activeTab == 0,
                onTap: () => setState(() => _activeTab = 0),
              ),
              const SizedBox(width: 6),
              _NavTabButton(
                label: 'Kelola Menu',
                icon: Icons.restaurant_menu_rounded,
                active: _activeTab == 1,
                onTap: () => setState(() => _activeTab = 1),
              ),
              const SizedBox(width: 6),
              _NavTabButton(
                label: 'Riwayat',
                icon: Icons.receipt_long_rounded,
                badgeCount: _todayTransactions.length,
                active: _activeTab == 2,
                onTap: () {
                  setState(() => _activeTab = 2);
                  _refreshTransactions();
                },
              ),
            ],
          );

          if (wide) {
            return Row(
              children: [
                brand,
                const Spacer(),
                tabs,
                const SizedBox(width: 12),
                omzetChip,
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: brand),
              omzetChip,
            ],
          );
        },
      ),
    );
  }
}

class _NavTabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final int badgeCount;
  final bool active;
  final VoidCallback onTap;

  const _NavTabButton({
    required this.label,
    required this.icon,
    this.badgeCount = 0,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? AppColors.jeilOrange : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: active ? Colors.white : const Color(0xFFDBEAFE),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: active ? Colors.white : const Color(0xFFDBEAFE),
                ),
              ),
              if (badgeCount > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: active ? AppColors.jeilBlue : AppColors.jeilOrange,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
