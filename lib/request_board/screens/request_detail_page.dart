import 'package:flutter/material.dart';
import 'package:savebite_mobile/request_board/data/dummy_requests.dart';
import 'package:savebite_mobile/request_board/models/food_request.dart';
import 'package:savebite_mobile/request_board/models/paginated_response.dart';
import 'package:savebite_mobile/request_board/models/request_offer.dart';
import 'package:savebite_mobile/request_board/services/request_board_service.dart';
import 'package:savebite_mobile/request_board/theme/request_board_tokens.dart';
import 'package:savebite_mobile/request_board/utils/request_formatters.dart';
import 'package:savebite_mobile/request_board/widgets/offer_card.dart';
import 'package:savebite_mobile/request_board/widgets/request_card.dart';
import 'package:savebite_mobile/request_board/widgets/savebite_board_components.dart';
import 'package:savebite_mobile/theme/savebite_theme.dart';
import 'package:savebite_mobile/widgets/savebite_chrome.dart';

/// Exception penanda bahwa backend menutup penawaran baru (`409 offers_closed`)
/// saat pengguna mencoba menawarkan bantuan.
class OffersClosedException implements Exception {
  final String message;

  const OffersClosedException([
    this.message = 'Penawaran untuk permintaan ini sudah ditutup.',
  ]);

  @override
  String toString() => message;
}

/// Hasil navigasi kembali dari [RequestDetailPage] agar halaman daftar dapat
/// langsung menyinkronkan perubahan atau penghapusan.
class RequestDetailResult {
  final FoodRequest? updatedRequest;
  final int? deletedRequestId;

  const RequestDetailResult({
    this.updatedRequest,
    this.deletedRequestId,
  });
}

/// Halaman detail sebuah [FoodRequest] beserta manajemen penawaran (`OfferCard`)
/// dan aksi berbasis kepemilikan serta status aktif permintaan.
class RequestDetailPage extends StatefulWidget {
  final FoodRequest request;
  final int? currentUserId;
  final List<RequestOffer>? initialOffers;
  final bool initialHasNextOffersPage;

  /// Callback opsional untuk integrasi REST API di Tahap 4.
  /// Jika tidak disediakan, halaman beroperasi dengan state lokal/dummy.
  final Future<FoodRequest?> Function(int requestId)? onRefreshDetail;
  final Future<PaginatedResponse<RequestOffer>?> Function(
    int requestId,
    int page,
  )? onLoadOffers;
  final Future<FoodRequest?> Function(int requestId)? onSubmitOffer;
  final Future<FoodRequest?> Function(int requestId, int offerId)? onSelectOffer;
  final Future<FoodRequest?> Function(int requestId)? onFulfillRequest;
  final Future<bool> Function(int requestId)? onDeleteRequest;
  final VoidCallback? onNavigateToLogin;
  final RequestBoardService? service;

  const RequestDetailPage({
    super.key,
    required this.request,
    this.currentUserId = dummyCurrentUserId,
    this.initialOffers,
    this.initialHasNextOffersPage = false,
    this.onRefreshDetail,
    this.onLoadOffers,
    this.onSubmitOffer,
    this.onSelectOffer,
    this.onFulfillRequest,
    this.onDeleteRequest,
    this.onNavigateToLogin,
    this.service,
  });

  @override
  State<RequestDetailPage> createState() => _RequestDetailPageState();
}

class _RequestDetailPageState extends State<RequestDetailPage> {
  late FoodRequest _request;
  List<RequestOffer> _offers = [];
  int _offersPage = 1;
  bool _hasNextOffersPage = false;
  bool _isLoadingDetail = false;
  bool _isLoadingOffers = false;
  bool _isActionInProgress = false;
  bool _offersClosedLocally = false;
  bool _hasChanges = false;

  /// Token generasi untuk mengabaikan respons asinkron lama saat sesi pengguna
  /// berubah (logout / ganti akun) atau `request.id` berganti.
  int _requestGeneration = 0;
  int? _effectiveCurrentUserId;

  bool get _isGuest => _effectiveCurrentUserId == null;
  bool get _isOwner =>
      _effectiveCurrentUserId != null &&
      _effectiveCurrentUserId == _request.owner.id;

  @override
  void initState() {
    super.initState();
    _request = widget.request;
    _effectiveCurrentUserId =
        widget.currentUserId ?? widget.service?.sessionClient.currentUserId;
    widget.service?.sessionClient.addListener(_handleSessionClientChanged);

    if (widget.service != null &&
        widget.onRefreshDetail == null &&
        widget.initialOffers == null) {
      Future.microtask(() {
        if (mounted) {
          _refreshDetail();
        }
      });
    } else {
      _initOffersForCurrentSession();
    }
  }

  @override
  void dispose() {
    widget.service?.sessionClient.removeListener(_handleSessionClientChanged);
    super.dispose();
  }

  void _handleSessionClientChanged() {
    if (!mounted || widget.service == null) return;
    final nextUserId = widget.service!.sessionClient.currentUserId;
    if (nextUserId == _effectiveCurrentUserId) return;
    _applySessionOrRequestChange(
      requestChanged: false,
      sessionChanged: true,
      nextUserId: nextUserId,
    );
  }

  @override
  void didUpdateWidget(covariant RequestDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service) {
      oldWidget.service?.sessionClient
          .removeListener(_handleSessionClientChanged);
      widget.service?.sessionClient.addListener(_handleSessionClientChanged);
    }

    final requestChanged = widget.request.id != oldWidget.request.id;
    final nextUserId =
        widget.currentUserId ?? widget.service?.sessionClient.currentUserId;
    final sessionChanged = nextUserId != _effectiveCurrentUserId;

    if (requestChanged || sessionChanged) {
      _applySessionOrRequestChange(
        requestChanged: requestChanged,
        sessionChanged: sessionChanged,
        nextUserId: nextUserId,
      );
    }
  }

  void _applySessionOrRequestChange({
    required bool requestChanged,
    required bool sessionChanged,
    required int? nextUserId,
  }) {
    // Batalkan/abaikan seluruh respons dari sesi atau request sebelumnya.
    _requestGeneration++;
    _effectiveCurrentUserId = nextUserId;
    _offers = [];
    _offersPage = 1;
    _hasNextOffersPage = false;
    _isLoadingDetail = false;
    _isLoadingOffers = false;
    _isActionInProgress = false;

    if (requestChanged) {
      _offersClosedLocally = false;
      _request = widget.request;
    } else if (sessionChanged && nextUserId == null) {
      // Saat logout ke mode tamu, bersihkan field privat.
      _request = FoodRequest(
        id: _request.id,
        owner: _request.owner,
        title: _request.title,
        foodItem: _request.foodItem,
        quantity: _request.quantity,
        unit: _request.unit,
        description: _request.description,
        location: _request.location,
        status: _request.status,
        effectiveStatus: _request.effectiveStatus,
        expiresAt: _request.expiresAt,
        offerCount: _request.offerCount,
        hasOffered: false,
        selectedOfferId: null,
        createdAt: _request.createdAt,
        updatedAt: _request.updatedAt,
      );
    }

    if (widget.onRefreshDetail != null || widget.service != null) {
      _refreshDetail();
    } else {
      _initOffersForCurrentSession();
    }
  }

  void _initOffersForCurrentSession() {
    if (!_isOwner) {
      _offers = [];
      _offersPage = 1;
      _hasNextOffersPage = false;
      return;
    }

    if (widget.initialOffers != null) {
      _offers = List<RequestOffer>.from(widget.initialOffers!);
      _offersPage = 1;
      _hasNextOffersPage = widget.initialHasNextOffersPage;
    } else if (widget.onLoadOffers != null || widget.service != null) {
      _loadOffers(page: 1, replace: true);
    } else {
      _offers = getDummyOffersForRequest(_request.id);
      _offersPage = 1;
      _hasNextOffersPage = false;
    }
  }

  void _popParentDeleted([String? message]) {
    if (!mounted) return;
    _showSnackBar(
      message ?? 'Permintaan ini sudah tidak tersedia atau telah dihapus.',
    );
    Navigator.of(context).pop(
      RequestDetailResult(deletedRequestId: _request.id),
    );
  }

  /// Mengecek `GET /api/v1/requests/<id>/` sekali saat menerima `404` ambigu
  /// dari `GET /offers/` atau `PATCH /selection/`.
  Future<void> _handleAmbiguous404({
    required int generation,
    required String whenParentAliveMessage,
  }) async {
    final fetcher = widget.onRefreshDetail ?? widget.service?.fetchRequestDetail;
    if (fetcher == null) {
      _popParentDeleted();
      return;
    }

    try {
      final latest = await fetcher(_request.id);
      if (!mounted || generation != _requestGeneration) return;

      if (latest == null) {
        _popParentDeleted();
        return;
      }

      setState(() {
        _request = latest;
        _hasChanges = true;
        _isActionInProgress = false;
        _isLoadingOffers = false;
      });
      _showSnackBar(whenParentAliveMessage);
      if (_isOwner) {
        await _loadOffers(page: 1, replace: true, allow404Recovery: false);
      }
    } on RequestBoardNotFoundException {
      if (!mounted || generation != _requestGeneration) return;
      _popParentDeleted();
    } catch (e) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _isActionInProgress = false;
        _isLoadingOffers = false;
      });
      _showSnackBar('Gagal memeriksa status permintaan: $e');
    }
  }

  bool _isRequestDifferent(FoodRequest a, FoodRequest b) {
    return a.title != b.title ||
        a.foodItem != b.foodItem ||
        a.quantity != b.quantity ||
        a.unit != b.unit ||
        a.description != b.description ||
        a.location != b.location ||
        a.status != b.status ||
        a.effectiveStatus != b.effectiveStatus ||
        a.expiresAt != b.expiresAt ||
        a.offerCount != b.offerCount ||
        a.hasOffered != b.hasOffered ||
        a.selectedOfferId != b.selectedOfferId ||
        a.updatedAt != b.updatedAt;
  }

  Future<void> _refreshDetail() async {
    final fetcher = widget.onRefreshDetail ?? widget.service?.fetchRequestDetail;
    if (fetcher == null) {
      _initOffersForCurrentSession();
      return;
    }

    final generation = _requestGeneration;
    setState(() => _isLoadingDetail = true);

    try {
      final latest = await fetcher(_request.id);
      if (!mounted || generation != _requestGeneration) return;

      if (latest != null) {
        final changed = _isRequestDifferent(_request, latest);
        setState(() {
          _request = latest;
          if (changed) _hasChanges = true;
          _isLoadingDetail = false;
        });
      } else {
        setState(() => _isLoadingDetail = false);
      }

      if (_isOwner && (widget.onLoadOffers != null || widget.service != null)) {
        await _loadOffers(page: 1, replace: true);
      } else if (!_isOwner) {
        setState(() {
          _offers = [];
          _offersPage = 1;
          _hasNextOffersPage = false;
        });
      }
    } on RequestBoardNotFoundException {
      if (!mounted || generation != _requestGeneration) return;
      _popParentDeleted();
    } on RequestBoardForbiddenException catch (e) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() => _isLoadingDetail = false);
      _showForbiddenSnackBar(e.message);
    } catch (e) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() => _isLoadingDetail = false);
      _showSnackBar('Gagal menyegarkan detail: $e');
    }
  }

  Future<void> _loadOffers({
    required int page,
    bool replace = false,
    bool allow404Recovery = true,
  }) async {
    if (!_isOwner ||
        (widget.onLoadOffers == null && widget.service == null)) {
      return;
    }

    final generation = _requestGeneration;
    setState(() => _isLoadingOffers = true);

    try {
      final response = widget.onLoadOffers != null
          ? await widget.onLoadOffers!(_request.id, page)
          : await widget.service!.fetchOffers(_request.id, page: page);
      if (!mounted || generation != _requestGeneration) return;

      if (response == null) {
        setState(() => _isLoadingOffers = false);
        return;
      }

      setState(() {
        _offers = replace
            ? List<RequestOffer>.from(response.results)
            : [..._offers, ...response.results];
        _offersPage = response.page;
        _hasNextOffersPage = response.hasNextPage;
        _isLoadingOffers = false;
      });
    } on RequestBoardNotFoundException {
      if (!mounted || generation != _requestGeneration) return;
      if (allow404Recovery) {
        await _handleAmbiguous404(
          generation: generation,
          whenParentAliveMessage:
              'Halaman daftar penawar diperbarui dari awal.',
        );
      } else {
        setState(() => _isLoadingOffers = false);
      }
    } on RequestBoardForbiddenException catch (e) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() => _isLoadingOffers = false);
      _showForbiddenSnackBar(e.message);
    } catch (e) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() => _isLoadingOffers = false);
      _showSnackBar('Gagal memuat daftar penawar: $e');
    }
  }

  Future<void> _handleSubmitOffer() async {
    if (_isGuest || _isOwner || !_request.isActive || _request.hasOffered) {
      return;
    }
    if (_offersClosedLocally || _isActionInProgress) return;

    final generation = _requestGeneration;
    setState(() => _isActionInProgress = true);

    try {
      if (widget.onSubmitOffer != null) {
        final updated = await widget.onSubmitOffer!(_request.id);
        if (!mounted || generation != _requestGeneration) return;
        setState(() {
          if (updated != null) {
            _request = updated;
          } else {
            _request = _copyRequestWith(
              hasOffered: true,
              offerCount: _request.offerCount + 1,
              status: _request.status == 'pending' ? 'offered' : _request.status,
              effectiveStatus: _request.effectiveStatus == 'pending'
                  ? 'offered'
                  : _request.effectiveStatus,
            );
          }
          _hasChanges = true;
          _isActionInProgress = false;
        });
      } else if (widget.service != null) {
        await widget.service!.submitOffer(_request.id);
        if (!mounted || generation != _requestGeneration) return;
        final latest = await widget.service!.fetchRequestDetail(_request.id);
        if (!mounted || generation != _requestGeneration) return;
        setState(() {
          _request = latest;
          _hasChanges = true;
          _isActionInProgress = false;
        });
      } else {
        // Mode lokal Tahap 3 sebelum integrasi API.
        setState(() {
          _request = _copyRequestWith(
            hasOffered: true,
            offerCount: _request.offerCount + 1,
            status: _request.status == 'pending' ? 'offered' : _request.status,
            effectiveStatus: _request.effectiveStatus == 'pending'
                ? 'offered'
                : _request.effectiveStatus,
          );
          _hasChanges = true;
          _isActionInProgress = false;
        });
      }
      _showSnackBar('Penawaran bantuan berhasil dikirim.');
    } on OffersClosedException {
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _offersClosedLocally = true;
        _isActionInProgress = false;
      });
      _showSnackBar('Penawaran ditutup oleh pemilik permintaan.');
    } on RequestBoardConflictException catch (e) {
      if (!mounted || generation != _requestGeneration) return;
      if (e.code == 'offers_closed') {
        setState(() {
          _offersClosedLocally = true;
          _isActionInProgress = false;
        });
        _showSnackBar('Penawaran ditutup oleh pemilik permintaan.');
      } else {
        setState(() => _isActionInProgress = false);
        _showSnackBar(e.message);
        if (e.code == 'request_expired' || e.code == 'request_fulfilled') {
          await _refreshDetail();
        }
      }
    } on RequestBoardNotFoundException {
      if (!mounted || generation != _requestGeneration) return;
      _popParentDeleted();
    } on RequestBoardForbiddenException catch (e) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() => _isActionInProgress = false);
      _showForbiddenSnackBar(e.message);
    } catch (e) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() => _isActionInProgress = false);
      _showSnackBar('Gagal mengirim penawaran: $e');
    }
  }

  Future<void> _handleSelectOffer(RequestOffer offer) async {
    if (!_isOwner || !_request.isActive || _isActionInProgress) return;

    final generation = _requestGeneration;
    setState(() => _isActionInProgress = true);

    try {
      final selector = widget.onSelectOffer ?? widget.service?.selectOffer;
      if (selector != null) {
        final updated = await selector(_request.id, offer.id);
        if (!mounted || generation != _requestGeneration) return;
        setState(() {
          _request = updated ?? _copyRequestWith(selectedOfferId: offer.id);
          _hasChanges = true;
          _isActionInProgress = false;
        });
      } else {
        setState(() {
          _request = _copyRequestWith(selectedOfferId: offer.id);
          _hasChanges = true;
          _isActionInProgress = false;
        });
      }
      _showSnackBar(
        'Penawar "${offer.offeredBy.displayName}" dipilih.',
      );
    } on RequestBoardNotFoundException {
      if (!mounted || generation != _requestGeneration) return;
      await _handleAmbiguous404(
        generation: generation,
        whenParentAliveMessage:
            'Penawar yang dipilih sudah tidak tersedia. Daftar penawar disegarkan.',
      );
    } on RequestBoardConflictException catch (e) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() => _isActionInProgress = false);
      _showSnackBar(e.message);
      if (e.code == 'request_expired' || e.code == 'request_fulfilled') {
        await _refreshDetail();
      }
    } on RequestBoardForbiddenException catch (e) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() => _isActionInProgress = false);
      _showForbiddenSnackBar(e.message);
    } catch (e) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() => _isActionInProgress = false);
      _showSnackBar('Gagal memilih penawar: $e');
    }
  }

  Future<void> _handleFulfillRequest() async {
    if (!_isOwner ||
        !_request.isActive ||
        _request.selectedOfferId == null ||
        _isActionInProgress) {
      return;
    }

    final generation = _requestGeneration;
    setState(() => _isActionInProgress = true);

    try {
      final fulfiller =
          widget.onFulfillRequest ?? widget.service?.fulfillRequest;
      if (fulfiller != null) {
        final updated = await fulfiller(_request.id);
        if (!mounted || generation != _requestGeneration) return;
        setState(() {
          _request = updated ??
              _copyRequestWith(
                status: 'fulfilled',
                effectiveStatus: 'fulfilled',
              );
          _hasChanges = true;
          _isActionInProgress = false;
        });
      } else {
        setState(() {
          _request = _copyRequestWith(
            status: 'fulfilled',
            effectiveStatus: 'fulfilled',
          );
          _hasChanges = true;
          _isActionInProgress = false;
        });
      }
      _showSnackBar('Permintaan ditandai terpenuhi.');
    } on RequestBoardNotFoundException {
      if (!mounted || generation != _requestGeneration) return;
      _popParentDeleted();
    } on RequestBoardConflictException catch (e) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() => _isActionInProgress = false);
      _showSnackBar(e.message);
      if (e.code == 'request_expired' || e.code == 'request_fulfilled') {
        await _refreshDetail();
      }
    } on RequestBoardForbiddenException catch (e) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() => _isActionInProgress = false);
      _showForbiddenSnackBar(e.message);
    } catch (e) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() => _isActionInProgress = false);
      _showSnackBar('Gagal menandai terpenuhi: $e');
    }
  }

  Future<void> _openLogin() async {
    await openRequestBoardLogin(
      context,
      onNavigateToLogin: widget.onNavigateToLogin,
      sessionClient: widget.service?.sessionClient,
    );
  }

  Future<void> _handleDeleteRequest() async {
    if (!_isOwner || _isActionInProgress) return;

    final confirmed = await showSaveBiteDeleteDialog(
      context,
      title: 'Hapus Permintaan?',
      message:
          'Permintaan "${_request.title}" akan dihapus permanen dan tidak '
          'dapat dipulihkan.',
    );

    if (!confirmed || !mounted) return;

    final generation = _requestGeneration;
    setState(() => _isActionInProgress = true);

    try {
      bool deleted = true;
      if (widget.onDeleteRequest != null) {
        deleted = await widget.onDeleteRequest!(_request.id);
      } else if (widget.service != null) {
        await widget.service!.deleteRequest(_request.id);
      }
      if (!mounted || generation != _requestGeneration) return;

      if (deleted) {
        Navigator.of(context).pop(
          RequestDetailResult(deletedRequestId: _request.id),
        );
      } else {
        setState(() => _isActionInProgress = false);
      }
    } on RequestBoardNotFoundException {
      if (!mounted || generation != _requestGeneration) return;
      _popParentDeleted('Permintaan sudah tidak tersedia.');
    } on RequestBoardForbiddenException catch (e) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() => _isActionInProgress = false);
      _showForbiddenSnackBar(e.message);
    } catch (e) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() => _isActionInProgress = false);
      _showSnackBar('Gagal menghapus permintaan: $e');
    }
  }

  void _showForbiddenSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(
            label: 'Masuk',
            onPressed: _openLogin,
          ),
        ),
      );
  }

  FoodRequest _copyRequestWith({
    String? status,
    String? effectiveStatus,
    int? offerCount,
    bool? hasOffered,
    int? selectedOfferId,
  }) {
    return FoodRequest(
      id: _request.id,
      owner: _request.owner,
      title: _request.title,
      foodItem: _request.foodItem,
      quantity: _request.quantity,
      unit: _request.unit,
      description: _request.description,
      location: _request.location,
      status: status ?? _request.status,
      effectiveStatus: effectiveStatus ?? _request.effectiveStatus,
      expiresAt: _request.expiresAt,
      offerCount: offerCount ?? _request.offerCount,
      hasOffered: hasOffered ?? _request.hasOffered,
      selectedOfferId: selectedOfferId ?? _request.selectedOfferId,
      createdAt: _request.createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.of(context).pop(
          _hasChanges ? RequestDetailResult(updatedRequest: _request) : null,
        );
      },
      child: Scaffold(
        backgroundColor: SaveBiteColors.paper,
        appBar: AppBar(
          title: const Text(
            'Detail Permintaan',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            if (widget.onRefreshDetail != null || widget.service != null)
              IconButton(
                tooltip: 'Segarkan',
                onPressed: _isLoadingDetail ? null : _refreshDetail,
                icon: _isLoadingDetail
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: SaveBiteColors.inkLight,
                        ),
                      )
                    : const Icon(Icons.refresh),
              ),
          ],
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(1.0);
              final isTabletWide =
                  constraints.maxWidth >= 720 && textScale <= 1.25;
              final isTablet = constraints.maxWidth >= 600;

              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  isTablet ? 24 : 16,
                  16,
                  isTablet ? 24 : 16,
                  72,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 880),
                    child: isTabletWide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 6,
                                child: _buildDetailCard(context),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                flex: 5,
                                child: _buildRoleSection(context),
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildDetailCard(context),
                              const SizedBox(height: 16),
                              _buildRoleSection(context),
                            ],
                          ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildDetailCard(BuildContext context) {
    final description = _request.description.trim();

    return Container(
      decoration: const BoxDecoration(
        color: SaveBiteColors.line,
        borderRadius: RequestBoardRadii.cardBorder,
        border: Border.fromBorderSide(RequestBoardBorders.cardSide),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isOwner) ...[
            const Text(
              'PERMINTAAN ANDA',
              style: TextStyle(
                color: SaveBiteColors.accentGreen,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Hero(
            tag: requestCardHeroTag(_request.id),
            flightShuttleBuilder: (
              flightContext,
              animation,
              flightDirection,
              fromHeroContext,
              toHeroContext,
            ) {
              return SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: toHeroContext.widget,
              );
            },
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SaveBiteStatusBadge(
                    effectiveStatus: _request.effectiveStatus,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _request.title,
                    style: const TextStyle(
                      color: SaveBiteColors.inkLight,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          _DetailInfoRow(
            label: 'Bahan',
            value: _request.foodItem,
          ),
          _DetailInfoRow(
            label: 'Jumlah',
            value:
                '${formatRequestQuantity(_request.quantity)} ${_request.unit}',
          ),
          _DetailInfoRow(
            label: 'Penawaran',
            value: '${_request.offerCount} penawaran',
          ),
          _DetailInfoRow(
            label: 'Pemohon',
            value: _isOwner
                ? '${_request.owner.displayName} (Anda)'
                : _request.owner.displayName,
          ),
          _DetailInfoRow(
            label: 'Lokasi',
            value: _request.location.trim().isNotEmpty
                ? _request.location
                : 'Lokasi belum ditentukan',
          ),
          _DetailInfoRow(
            label: 'Tenggat Waktu',
            value: formatRequestExpiresAt(_request.expiresAt),
          ),
          _DetailInfoRow(
            label: 'Dibuat Pada',
            value: formatRequestDateTime(_request.createdAt),
            showDivider: false,
          ),
          const SizedBox(height: 14),
          Divider(
            height: 1,
            thickness: RequestBoardBorders.dividerWidth,
            color: SaveBiteColors.inkLight.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 14),
          const Text(
            'Deskripsi',
            style: TextStyle(
              color: SaveBiteColors.inkLight,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description.isNotEmpty
                ? _request.description
                : 'Tidak ada deskripsi tambahan.',
            style: TextStyle(
              color: description.isNotEmpty
                  ? SaveBiteColors.inkLight
                  : SaveBiteColors.inkLight.withValues(alpha: 0.78),
              fontSize: 14,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleSection(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: _isGuest
          ? _buildGuestSection(context)
          : _isOwner
              ? _buildOwnerSection(context)
              : _buildNonOwnerSection(context),
    );
  }

  Widget _buildGuestSection(BuildContext context) {
    return Container(
      key: const ValueKey('guest-section'),
      decoration: const BoxDecoration(
        color: SaveBiteColors.inkLight,
        borderRadius: RequestBoardRadii.cardBorder,
        border: Border.fromBorderSide(RequestBoardBorders.cardSide),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.lock_outline_rounded,
                color: SaveBiteColors.accentDarkGreen,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Mode Tamu',
                  style: TextStyle(
                    color: SaveBiteColors.inkDark,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Masuk ke akun SaveBite untuk menawarkan bantuan pada permintaan '
            'ini atau mengelola penawaran.',
            style: TextStyle(
              color: SaveBiteColors.inkDark.withValues(alpha: 0.8),
              fontSize: 14,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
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
                  label: 'Masuk untuk Menawarkan Bantuan',
                  fontSize: 15,
                  onPressed: _openLogin,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNonOwnerSection(BuildContext context) {
    final canOffer = _request.isActive &&
        !_request.hasOffered &&
        !_offersClosedLocally &&
        !_isActionInProgress;

    String statusNotice;
    IconData noticeIcon;
    Color noticeBg;
    Color noticeFg;

    if (_offersClosedLocally) {
      statusNotice = 'Penawaran ditutup';
      noticeIcon = Icons.block_outlined;
      noticeBg = SaveBiteColors.errorContainer;
      noticeFg = SaveBiteColors.onErrorContainer;
    } else if (_request.hasOffered) {
      statusNotice = 'Anda sudah menawarkan bantuan untuk permintaan ini.';
      noticeIcon = Icons.check_circle_outline;
      noticeBg = SaveBiteColors.paper;
      noticeFg = SaveBiteColors.accentDarkGreen;
    } else if (!_request.isActive) {
      statusNotice = _request.effectiveStatus == 'fulfilled'
          ? 'Permintaan ini sudah terpenuhi.'
          : 'Permintaan ini sudah kedaluwarsa.';
      noticeIcon = Icons.info_outline;
      noticeBg = RequestBoardColors.expiredSurface;
      noticeFg = RequestBoardColors.expiredInk;
    } else {
      statusNotice =
          'Anda dapat menawarkan bantuan untuk memenuhi permintaan bahan ini.';
      noticeIcon = Icons.volunteer_activism_outlined;
      noticeBg = RequestBoardColors.warningSurface;
      noticeFg = RequestBoardColors.warningInk;
    }

    return Container(
      key: ValueKey(
        'non-owner-${_request.effectiveStatus}-${_request.hasOffered}-$_offersClosedLocally',
      ),
      decoration: const BoxDecoration(
        color: SaveBiteColors.inkLight,
        borderRadius: RequestBoardRadii.cardBorder,
        border: Border.fromBorderSide(RequestBoardBorders.cardSide),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: noticeBg,
              borderRadius: RequestBoardRadii.controlBorder,
              border: Border.all(
                color: SaveBiteColors.inkDark,
                width: 1.5,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(noticeIcon, color: noticeFg, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    statusNotice,
                    style: TextStyle(
                      color: noticeFg,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SaveBiteBoardGradientButton(
            label: _offersClosedLocally
                ? 'Penawaran ditutup'
                : _request.hasOffered
                    ? 'Sudah Menawarkan'
                    : 'Tawarkan Bantuan',
            icon: Icons.volunteer_activism_outlined,
            isLoading: _isActionInProgress,
            onPressed: canOffer ? _handleSubmitOffer : null,
          ),
        ],
      ),
    );
  }

  Widget _buildOwnerSection(BuildContext context) {
    final canFulfill = _request.isActive &&
        _request.selectedOfferId != null &&
        !_isActionInProgress;
    final canDelete = !_isActionInProgress;
    final isFulfilled = _request.effectiveStatus == 'fulfilled';
    final isExpired = _request.effectiveStatus == 'expired';

    return Column(
      key: ValueKey(
        'owner-${_request.effectiveStatus}-${_request.selectedOfferId}-${_offers.length}',
      ),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: const BoxDecoration(
            color: SaveBiteColors.inkLight,
            borderRadius: RequestBoardRadii.cardBorder,
            border: Border.fromBorderSide(RequestBoardBorders.cardSide),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Kelola Permintaan',
                style: TextStyle(
                  color: SaveBiteColors.inkDark,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (isFulfilled || isExpired) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isFulfilled
                        ? SaveBiteColors.paper
                        : RequestBoardColors.expiredSurface,
                    borderRadius: RequestBoardRadii.controlBorder,
                    border: Border.all(
                      color: SaveBiteColors.inkDark,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        isFulfilled
                            ? Icons.check_circle_outline_rounded
                            : Icons.event_busy_outlined,
                        size: 18,
                        color: isFulfilled
                            ? SaveBiteColors.accentDarkGreen
                            : RequestBoardColors.expiredInk,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isFulfilled
                              ? 'Permintaan ini sudah terpenuhi. Pemilihan penawar telah dikunci.'
                              : 'Permintaan ini telah kedaluwarsa dan tidak menerima penawaran baru.',
                          style: TextStyle(
                            color: isFulfilled
                                ? SaveBiteColors.accentDarkGreen
                                : RequestBoardColors.expiredInk,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              SaveBiteSolidButton(
                label: 'Tandai Terpenuhi',
                icon: Icons.task_alt_outlined,
                onPressed: canFulfill ? _handleFulfillRequest : null,
              ),
              const SizedBox(height: 10),
              SaveBiteDangerButton(
                label: 'Hapus',
                icon: Icons.delete_outline,
                fullWidth: true,
                onPressed: canDelete ? _handleDeleteRequest : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: Text(
                'Semua penawaran (${_request.offerCount})',
                style: const TextStyle(
                  color: SaveBiteColors.inkDark,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (_isLoadingOffers && _offers.isNotEmpty)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: SaveBiteColors.accentDarkGreen,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_isLoadingOffers && _offers.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: CircularProgressIndicator(
                color: SaveBiteColors.accentDarkGreen,
              ),
            ),
          )
        else if (_offers.isEmpty)
          Container(
            decoration: const BoxDecoration(
              color: SaveBiteColors.inkLight,
              borderRadius: RequestBoardRadii.cardBorder,
              border: Border.fromBorderSide(RequestBoardBorders.cardSide),
            ),
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                const Icon(
                  Icons.inbox_outlined,
                  size: 40,
                  color: SaveBiteColors.line,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Belum ada penawaran masuk',
                  style: TextStyle(
                    color: SaveBiteColors.inkDark,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  isExpired
                      ? 'Permintaan ini telah melewati tenggat waktu tanpa penawaran.'
                      : 'Penawaran bantuan dari komunitas akan muncul di sini.',
                  style: TextStyle(
                    color: SaveBiteColors.inkDark.withValues(alpha: 0.78),
                    fontSize: 13,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          Column(
            children: [
              for (var i = 0; i < _offers.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                OfferCard(
                  offer: _offers[i],
                  // Penanda terpilih wajib berasal dari selectedOfferId.
                  isSelected: _offers[i].id == _request.selectedOfferId,
                  hasAnySelectedOffer: _request.selectedOfferId != null,
                  canSelect: _request.isActive && !_isActionInProgress,
                  isSubmitting: _isActionInProgress,
                  onSelect: () => _handleSelectOffer(_offers[i]),
                ),
              ],
            ],
          ),
        if (_hasNextOffersPage) ...[
          const SizedBox(height: 14),
          SaveBiteOutlinedButton(
            label: 'Muat Penawar Berikutnya',
            icon: Icons.expand_more,
            fullWidth: true,
            onPressed:
                _isLoadingOffers ? null : () => _loadOffers(page: _offersPage + 1),
          ),
        ],
      ],
    );
  }
}

class _DetailInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool showDivider;

  const _DetailInfoRow({
    required this.label,
    required this.value,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: showDivider
          ? BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: SaveBiteColors.inkLight.withValues(alpha: 0.25),
                  width: RequestBoardBorders.dividerWidth,
                ),
              ),
            )
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: SaveBiteColors.inkLight.withValues(alpha: 0.85),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: SaveBiteColors.inkLight,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
