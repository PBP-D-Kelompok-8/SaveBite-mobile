import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:savebite_mobile/request_board/models/food_request.dart';
import 'package:savebite_mobile/request_board/providers/request_board_provider.dart';
import 'package:savebite_mobile/request_board/screens/request_detail_page.dart';
import 'package:savebite_mobile/request_board/screens/request_form_page.dart';
import 'package:savebite_mobile/request_board/services/request_board_service.dart';
import 'package:savebite_mobile/request_board/theme/request_board_tokens.dart';
import 'package:savebite_mobile/request_board/widgets/request_card.dart';
import 'package:savebite_mobile/request_board/widgets/request_filter_bar.dart';
import 'package:savebite_mobile/request_board/widgets/savebite_board_components.dart';
import 'package:savebite_mobile/theme/savebite_theme.dart';
import 'package:savebite_mobile/widgets/left_drawer.dart';
import 'package:savebite_mobile/widgets/savebite_chrome.dart';

/// Halaman utama daftar permintaan bahan makanan pada modul Request Board.
class RequestBoardPage extends StatefulWidget {
  final RequestBoardProvider? provider;
  final RequestBoardService? service;
  final VoidCallback? onNavigateToLogin;

  const RequestBoardPage({
    super.key,
    this.provider,
    this.service,
    this.onNavigateToLogin,
  });

  @override
  State<RequestBoardPage> createState() => _RequestBoardPageState();
}

class _RequestBoardPageState extends State<RequestBoardPage> {
  final ScrollController _scrollController = ScrollController();

  RequestBoardProvider? _ownedProvider;
  RequestBoardProvider? _activeProvider;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final resolved = _resolveProvider();
    if (!identical(resolved, _activeProvider)) {
      _activeProvider = resolved;
      if (resolved.boardStatus == RequestBoardStatus.initial) {
        Future.microtask(() {
          if (mounted) {
            resolved.loadRequests();
          }
        });
      }
    }
  }

  RequestBoardProvider _resolveProvider() {
    if (widget.provider != null) {
      return widget.provider!;
    }

    if (widget.service != null) {
      return _ownedProvider ??= RequestBoardProvider(service: widget.service!);
    }

    final contextProvider = Provider.of<RequestBoardProvider?>(
      context,
      listen: false,
    );
    if (contextProvider != null) {
      return contextProvider;
    }

    return _ownedProvider ??= RequestBoardProvider(
      service: RequestBoardService(),
    );
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    _ownedProvider?.dispose();
    super.dispose();
  }

  void _handleScroll() {
    final provider = _activeProvider;
    if (provider == null || !_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200 &&
        provider.hasNextPage &&
        !provider.isLoadingMore &&
        !provider.isLoading) {
      provider.loadNextPage();
    }
  }

  PageRouteBuilder<T> _buildSmoothRoute<T>(Widget page) {
    return PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 240),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  Future<void> _openLogin(RequestBoardProvider provider) async {
    await openRequestBoardLogin(
      context,
      onNavigateToLogin: widget.onNavigateToLogin,
      sessionClient: provider.sessionClient,
    );
  }

  Future<void> _openRequestDetail(
    RequestBoardProvider provider,
    FoodRequest request,
  ) async {
    final result = await Navigator.of(context).push<RequestDetailResult>(
      _buildSmoothRoute(
        RequestDetailPage(
          request: request,
          currentUserId: provider.currentUserId,
          service: provider.service,
          onNavigateToLogin: widget.onNavigateToLogin,
        ),
      ),
    );

    if (!mounted || result == null) return;

    if (result.deletedRequestId != null) {
      provider.removeRequestById(result.deletedRequestId!);
      _showSnackBar('Permintaan berhasil dihapus.');
    } else if (result.updatedRequest != null) {
      provider.upsertRequest(result.updatedRequest!);
    }
  }

  Future<void> _openCreateForm(RequestBoardProvider provider) async {
    if (!provider.isAuthenticated) {
      await _openLogin(provider);
      return;
    }

    final created = await Navigator.of(context).push<FoodRequest>(
      _buildSmoothRoute(
        RequestFormPage(
          currentUserId: provider.currentUserId,
          currentUserDisplayName:
              provider.sessionClient.currentUsername ?? 'Pengguna SaveBite',
          service: provider.service,
        ),
      ),
    );

    if (!mounted || created == null) return;

    provider.upsertRequest(created);
    _showSnackBar('Permintaan "${created.title}" berhasil dibuat.');
  }

  void _showSnackBar(
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: (actionLabel != null && onAction != null)
              ? SnackBarAction(label: actionLabel, onPressed: onAction)
              : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final provider = _activeProvider ?? _resolveProvider();

    return ChangeNotifierProvider<RequestBoardProvider>.value(
      value: provider,
      child: Consumer<RequestBoardProvider>(
        builder: (context, board, _) {
          return Scaffold(
            backgroundColor: SaveBiteColors.paper,
            appBar: AppBar(
              title: const Text(
                'Request Board',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            drawer: const LeftDrawer(),
            body: Column(
              children: [
                if (board.isOfflineCached)
                  _BoardNoticeBanner(
                    icon: Icons.cloud_off_rounded,
                    message:
                        'Mode Offline — menampilkan data terakhir tersimpan',
                    backgroundColor: RequestBoardColors.warningSurface,
                    foregroundColor: RequestBoardColors.warningInk,
                    borderColor: SaveBiteColors.inkDark,
                    onRetry: board.refresh,
                  )
                else if (board.hasError && board.requests.isNotEmpty)
                  _BoardNoticeBanner(
                    icon: board.isForbiddenError
                        ? Icons.lock_outline_rounded
                        : Icons.error_outline_rounded,
                    message: board.errorMessage ??
                        'Gagal menyegarkan daftar permintaan.',
                    backgroundColor: SaveBiteColors.errorContainer,
                    foregroundColor: SaveBiteColors.onErrorContainer,
                    borderColor: SaveBiteColors.error,
                    onRetry: board.refresh,
                    onLogin: board.isForbiddenError
                        ? () => _openLogin(board)
                        : null,
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                  child: _BoardHeaderSection(
                    isAuthenticated: board.isAuthenticated,
                    onCreatePressed: () => _openCreateForm(board),
                    onLoginPressed: () => _openLogin(board),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: RequestFilterBar(
                    initialQuery: board.query,
                    resetVersion: board.filterResetVersion,
                    selectedStatus: board.selectedStatus,
                    mineOnly: board.mineOnly,
                    isAuthenticated: board.isAuthenticated,
                    selectedSort: board.selectedSort,
                    onSearchChanged: board.setSearchQuery,
                    onStatusChanged: board.setStatusFilter,
                    onMineChanged: board.setMineOnly,
                    onSortChanged: board.setSort,
                    onApplyFilters: (values) => board.applyFilters(
                      query: values.query,
                      status: values.status,
                      mineOnly: values.mineOnly,
                      sort: values.sort,
                    ),
                    onResetFilters: board.resetFilters,
                  ),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: _buildBodyState(context, board),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBodyState(BuildContext context, RequestBoardProvider board) {
    if (board.isLoading && board.requests.isEmpty) {
      return const Center(
        key: ValueKey('loading'),
        child: CircularProgressIndicator(
          color: SaveBiteColors.accentDarkGreen,
        ),
      );
    }

    if (board.hasError && board.requests.isEmpty) {
      return _ErrorBoardState(
        key: const ValueKey('error'),
        message: board.errorMessage ?? 'Gagal memuat daftar permintaan.',
        isForbidden: board.isForbiddenError,
        onRetry: board.refresh,
        onLogin: () => _openLogin(board),
      );
    }

    final requests = board.requests;
    if (requests.isEmpty) {
      return RefreshIndicator(
        key: const ValueKey('empty'),
        color: SaveBiteColors.accentDarkGreen,
        backgroundColor: SaveBiteColors.inkLight,
        onRefresh: board.refresh,
        child: _EmptyBoardState(
          hasActiveFilter: board.hasActiveFilter,
          onResetFilters: board.resetFilters,
        ),
      );
    }

    final hasFooter = board.hasNextPage || board.isLoadingMore;

    return RefreshIndicator(
      key: const ValueKey('list'),
      color: SaveBiteColors.accentDarkGreen,
      backgroundColor: SaveBiteColors.inkLight,
      onRefresh: board.refresh,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final textScale = MediaQuery.textScalerOf(context).scale(1.0);
          final useSingleColumn = constraints.maxWidth < 600 ||
              (constraints.maxWidth < 840 && textScale > 1.2);

          if (useSingleColumn) {
            return ListView.builder(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              itemCount: requests.length + 1 + (hasFooter ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: _BoardListSubheading(),
                  );
                }

                final requestIndex = index - 1;
                if (requestIndex >= requests.length) {
                  return _PaginationFooter(
                    isLoadingMore: board.isLoadingMore,
                    onLoadMore: board.loadNextPage,
                  );
                }

                final request = requests[requestIndex];
                final isOwner = board.currentUserId != null &&
                    request.owner.id == board.currentUserId;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: RequestCard(
                    request: request,
                    isOwnedByCurrentUser: isOwner,
                    onTap: () => _openRequestDetail(board, request),
                  ),
                );
              },
            );
          }

          final gridCardExtent =
              396.0 + (textScale > 1.0 ? (textScale - 1.0) * 190.0 : 0.0);

          return CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 10),
                sliver: SliverToBoxAdapter(
                  child: _BoardListSubheading(),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  hasFooter ? 12 : 28,
                ),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final request = requests[index];
                      final isOwner = board.currentUserId != null &&
                          request.owner.id == board.currentUserId;
                      return RequestCard(
                        request: request,
                        isOwnedByCurrentUser: isOwner,
                        onTap: () => _openRequestDetail(board, request),
                      );
                    },
                    childCount: requests.length,
                  ),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    mainAxisExtent: gridCardExtent,
                  ),
                ),
              ),
              if (hasFooter)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  sliver: SliverToBoxAdapter(
                    child: _PaginationFooter(
                      isLoadingMore: board.isLoadingMore,
                      onLoadMore: board.loadNextPage,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _BoardHeaderSection extends StatelessWidget {
  final bool isAuthenticated;
  final VoidCallback onCreatePressed;
  final VoidCallback onLoginPressed;

  const _BoardHeaderSection({
    required this.isAuthenticated,
    required this.onCreatePressed,
    required this.onLoginPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Food Rescue Request Board',
          style: TextStyle(
            color: SaveBiteColors.inkDark,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Ajukan kebutuhan bahan makanan atau bantu penuhi permintaan komunitas.',
          style: TextStyle(
            color: SaveBiteColors.inkDark.withValues(alpha: 0.8),
            fontSize: 13,
            fontWeight: FontWeight.w500,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 12),
        if (isAuthenticated)
          SaveBiteBoardGradientButton(
            label: 'Buat Permintaan',
            icon: Icons.add_rounded,
            onPressed: onCreatePressed,
          )
        else
          SizedBox(
            width: double.infinity,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: SaveBiteColors.primaryButtonGradient,
                borderRadius: RequestBoardRadii.controlBorder,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SaveBiteGradientButton(
                  label: 'Masuk untuk Buat Permintaan',
                  fontSize: 15,
                  onPressed: onLoginPressed,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _BoardListSubheading extends StatelessWidget {
  const _BoardListSubheading();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Daftar Permintaan',
      style: TextStyle(
        color: SaveBiteColors.inkDark,
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _BoardNoticeBanner extends StatelessWidget {
  final IconData icon;
  final String message;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;
  final Future<void> Function() onRetry;
  final VoidCallback? onLogin;

  const _BoardNoticeBanner({
    required this.icon,
    required this.message,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.borderColor,
    required this.onRetry,
    this.onLogin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          bottom: BorderSide(
            color: borderColor,
            width: 1.5,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: foregroundColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: foregroundColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(width: 6),
          if (onLogin != null)
            TextButton(
              onPressed: onLogin,
              style: TextButton.styleFrom(
                foregroundColor: foregroundColor,
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
              child: const Text('Masuk'),
            ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: foregroundColor,
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }
}

class _PaginationFooter extends StatelessWidget {
  final bool isLoadingMore;
  final Future<void> Function() onLoadMore;

  const _PaginationFooter({
    required this.isLoadingMore,
    required this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: isLoadingMore
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: SaveBiteColors.accentDarkGreen,
                ),
              )
            : SaveBiteOutlinedButton(
                label: 'Muat Lebih Banyak',
                icon: Icons.expand_more,
                onPressed: onLoadMore,
              ),
      ),
    );
  }
}

class _ErrorBoardState extends StatelessWidget {
  final String message;
  final bool isForbidden;
  final Future<void> Function() onRetry;
  final VoidCallback? onLogin;

  const _ErrorBoardState({
    super.key,
    required this.message,
    required this.isForbidden,
    required this.onRetry,
    this.onLogin,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 460),
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: SaveBiteColors.inkLight,
            borderRadius: RequestBoardRadii.cardBorder,
            border: Border.fromBorderSide(RequestBoardBorders.cardSide),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isForbidden
                    ? Icons.lock_outline_rounded
                    : Icons.error_outline_rounded,
                size: 52,
                color: SaveBiteColors.error,
              ),
              const SizedBox(height: 12),
              Text(
                isForbidden
                    ? 'Sesi diperlukan untuk melihat data ini'
                    : 'Gagal memuat Request Board',
                style: const TextStyle(
                  color: SaveBiteColors.inkDark,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                message,
                style: TextStyle(
                  color: SaveBiteColors.inkDark.withValues(alpha: 0.8),
                  fontSize: 14,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  SaveBiteSolidButton(
                    label: 'Coba Lagi',
                    icon: Icons.refresh,
                    fullWidth: false,
                    onPressed: onRetry,
                  ),
                  if (isForbidden && onLogin != null)
                    SaveBiteOutlinedButton(
                      label: 'Masuk',
                      icon: Icons.login,
                      onPressed: onLogin,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyBoardState extends StatelessWidget {
  final bool hasActiveFilter;
  final Future<void> Function() onResetFilters;

  const _EmptyBoardState({
    required this.hasActiveFilter,
    required this.onResetFilters,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxWidth: 460),
                  padding: const EdgeInsets.all(24),
                  decoration: const BoxDecoration(
                    color: SaveBiteColors.inkLight,
                    borderRadius: RequestBoardRadii.cardBorder,
                    border: Border.fromBorderSide(RequestBoardBorders.cardSide),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.inbox_outlined,
                        size: 52,
                        color: SaveBiteColors.line,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        hasActiveFilter
                            ? 'Tidak ada permintaan yang cocok'
                            : 'Belum ada permintaan bahan makanan',
                        style: const TextStyle(
                          color: SaveBiteColors.inkDark,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        hasActiveFilter
                            ? 'Coba ubah kata kunci pencarian atau filter status.'
                            : 'Permintaan bahan makanan yang dibuat komunitas akan muncul di sini.',
                        style: TextStyle(
                          color: SaveBiteColors.inkDark.withValues(alpha: 0.8),
                          fontSize: 14,
                          height: 1.4,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (hasActiveFilter) ...[
                        const SizedBox(height: 18),
                        SaveBiteOutlinedButton(
                          label: 'Reset Filter',
                          icon: Icons.filter_alt_off_outlined,
                          onPressed: onResetFilters,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
