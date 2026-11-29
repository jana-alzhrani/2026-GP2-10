import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'app_design.dart';
import 'courier_tasks_page.dart';
import 'courier_more_page.dart';
import 'stats_refresher.dart';

class CourierHomePage extends StatefulWidget {
  final String userId;

  const CourierHomePage({super.key, required this.userId});

  @override
  State<CourierHomePage> createState() => _CourierHomePageState();
}

class _CourierHomePageState extends State<CourierHomePage> {
  int _bottomNavIndex = 0;
  String courierName = 'المندوب';
  int completedTasksCount = 0;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCourierData();
  }

  Future _loadCourierData() async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('Users')
          .doc(widget.userId)
          .get();

      final donationsSnapshot = await FirebaseFirestore.instance
          .collection('donations')
          .where('courierId', isEqualTo: widget.userId)
          .where('courierTaskStatus', isEqualTo: 'completed')
          .get();

      final requestsSnapshot = await FirebaseFirestore.instance
          .collection('requests')
          .where('courierId', isEqualTo: widget.userId)
          .where('courierTaskStatus', isEqualTo: 'completed')
          .get();

      if (!mounted) return;

      String fetchedName = 'المندوب';
      if (userDoc.exists) {
        final data = userDoc.data() ?? {};
        final firstName = (data['firstName'] ?? '').toString().trim();
        final lastName = (data['lastName'] ?? '').toString().trim();
        final fullName = ('$firstName $lastName').trim();
        if (fullName.isNotEmpty) {
          fetchedName = fullName;
        }
      }

      setState(() {
        courierName = fetchedName;
        completedTasksCount =
            donationsSnapshot.docs.length + requestsSnapshot.docs.length;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _launchWhatsApp(String phone, {String message = ''}) async {
    String formattedPhone = phone.trim().replaceAll(RegExp(r'[^0-9]'), '');
    if (formattedPhone.startsWith('0')) {
      formattedPhone = '966${formattedPhone.substring(1)}';
    }
    final url = Uri.parse(
      message.isEmpty
          ? 'https://wa.me/$formattedPhone'
          : 'https://wa.me/$formattedPhone?text=${Uri.encodeComponent(message)}',
    );
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      AppDesign.showErrorSnackBar(context, 'تعذر فتح تطبيق واتساب');
    }
  }

  String _addressText(dynamic address) {
    if (address is! Map) return '';

    final nationalAddress = (address['shortNationalAddress'] ?? '')
        .toString()
        .trim();
    final city = (address['city'] ?? '').toString().trim();
    final district = (address['district'] ?? '').toString().trim();

    final lines = <String>[];

    if (nationalAddress.isNotEmpty) {
      lines.add('العنوان الوطني المختصر: $nationalAddress');
    }

    final area = [city, district].where((part) => part.isNotEmpty).join(' - ');

    if (area.isNotEmpty) {
      lines.add('المدينة والحي: $area');
    }

    return lines.join('\n');
  }

  String _whatsAppMessage({
    required String name,
    required String intro,
    dynamic address,
  }) {
    final addressText = _addressText(address);

    return [
      name.isNotEmpty ? 'مرحبًا $name،' : 'مرحبًا،',
      intro,
      if (addressText.isNotEmpty) ...[
        '',
        'العنوان المسجل لدينا:',
        addressText,
        '',
        'نرجو تأكيد صحة العنوان.',
      ],
    ].join('\n');
  }

  Future<void> _showNoNotifications() async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'إغلاق',
      barrierColor: Colors.black.withOpacity(0.25),
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return SafeArea(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Align(
              alignment: Alignment.topCenter,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppDesign.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.10),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: AppDesign.secondary.withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.notifications_none_rounded,
                          color: AppDesign.primary,
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'الإشعارات',
                        style: AppDesign.h1Style.copyWith(
                          color: AppDesign.primary,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'لا توجد إشعارات جديدة حاليًا',
                        textAlign: TextAlign.center,
                        style: AppDesign.bodyStyle.copyWith(
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppDesign.primary,
                            foregroundColor: AppDesign.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                          },
                          child: const Text(
                            'حسنًا',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -0.25),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
          child: FadeTransition(opacity: animation, child: child),
        );
      },
    );
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> _notificationsStream() {
    return FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: widget.userId)
        .snapshots();
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _getUnreadNotifications(
    QuerySnapshot<Map<String, dynamic>>? snapshot,
  ) {
    if (snapshot == null) return [];

    final unread = snapshot.docs.where((doc) {
      return doc.data()['isRead'] != true;
    }).toList();

    unread.sort((a, b) {
      final aTime = a.data()['createdAt'] as Timestamp?;
      final bTime = b.data()['createdAt'] as Timestamp?;

      if (aTime == null && bTime == null) return 0;
      if (aTime == null) return 1;
      if (bTime == null) return -1;

      return bTime.compareTo(aTime);
    });

    return unread;
  }

  Future<void> _markNotificationAsRead(String notificationId) async {
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});
    } catch (e) {
      debugPrint("NOTIFICATION READ ERROR: $e");
    }
  }

  Future<void> _showNotification(
    QueryDocumentSnapshot<Map<String, dynamic>> notification,
  ) async {
    final data = notification.data();

    final type = (data['type'] ?? '').toString();

    final title = (data['title'] ?? 'إشعار جديد').toString();

    final message = (data['message'] ?? '').toString();

    final rejectionReason = (data['rejectionReason'] ?? '').toString().trim();

    final bool isApproved = type == 'beneficiary_approved';

    final bool isRejected = type == 'beneficiary_rejected';

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'إغلاق',
      barrierColor: Colors.black.withOpacity(0.25),
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return SafeArea(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Align(
              alignment: Alignment.topCenter,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppDesign.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.10),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: isApproved
                                  ? Colors.green.withOpacity(0.10)
                                  : isRejected
                                  ? Colors.red.withOpacity(0.08)
                                  : AppDesign.secondary.withOpacity(0.15),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isApproved
                                  ? Icons.check_rounded
                                  : isRejected
                                  ? Icons.close_rounded
                                  : Icons.notifications_none_rounded,
                              color: isApproved
                                  ? Colors.green.shade700
                                  : isRejected
                                  ? Colors.red.shade700
                                  : AppDesign.primary,
                              size: 26,
                            ),
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'إشعار جديد',
                                  style: AppDesign.bodyStyle.copyWith(
                                    color: Colors.grey.shade600,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  title,
                                  style: AppDesign.h1Style.copyWith(
                                    color: AppDesign.primary,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      if (message.isNotEmpty) ...[
                        const SizedBox(height: 16),

                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isApproved
                                ? Colors.green.withOpacity(0.06)
                                : isRejected
                                ? Colors.red.withOpacity(0.05)
                                : AppDesign.background,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            message,
                            style: AppDesign.bodyStyle.copyWith(height: 1.6),
                          ),
                        ),
                      ],

                      if (isRejected && rejectionReason.isNotEmpty) ...[
                        const SizedBox(height: 10),

                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppDesign.background,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'سبب الرفض',
                                style: AppDesign.bodyStyle.copyWith(
                                  color: AppDesign.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(rejectionReason, style: AppDesign.bodyStyle),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 18),

                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppDesign.primary,
                            foregroundColor: AppDesign.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () async {
                            await _markNotificationAsRead(notification.id);

                            if (!dialogContext.mounted) return;

                            Navigator.of(dialogContext).pop();
                          },
                          child: const Text(
                            'حسنًا',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -0.25),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
          child: FadeTransition(opacity: animation, child: child),
        );
      },
    );
  }

  Future _completeDonationTask(String donationId, String originalStatus) async {
    final confirm = await AppDesign.showAppDialog(
      context: context,
      title: 'إتمام التوصيل',
      message: 'هل أنت متأكد من إتمام وتأكيد تسليم الطلب؟',
      confirmText: 'تأكيد التسليم',
    );

    if (confirm != true) return;

    try {
      final batch = FirebaseFirestore.instance.batch();

      final boxesSnapshot = await FirebaseFirestore.instance
          .collection('donation_boxes')
          .where('donationId', isEqualTo: donationId)
          .get();

      final itemsSnapshot = await FirebaseFirestore.instance
          .collection('items')
          .where('donationId', isEqualTo: donationId)
          .get();

      for (var boxDoc in boxesSnapshot.docs) {
        batch.update(boxDoc.reference, {'status': 'available'});
      }

      for (final itemDoc in itemsSnapshot.docs) {
        batch.update(itemDoc.reference, {'status': 'available'});
      }

      final donationRef = FirebaseFirestore.instance
          .collection('donations')
          .doc(donationId);
      batch.update(donationRef, {
        'status': 'available',
        'courierTaskStatus': 'completed',
        'deliveredAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      if (!mounted) return;
      AppDesign.showSuccessSnackBar(context, 'تم تسجيل التسليم بنجاح');
      _loadCourierData();
    } catch (e) {
      if (!mounted) return;
      AppDesign.showErrorSnackBar(context, 'حدث خطأ أثناء تحديث الحالة: $e');
    }
  }

  Future<void> _completeRequestTask(String requestId) async {
    final confirm = await AppDesign.showAppDialog(
      context: context,
      title: 'إتمام التوصيل للمستفيد',
      message: 'هل أنت متأكد من تسليم الطلب بنجاح؟',
      confirmText: 'تأكيد التسليم',
    );

    if (confirm != true) return;

    try {
      final firestore = FirebaseFirestore.instance;

      final requestRef = firestore.collection('requests').doc(requestId);
      final requestDoc = await requestRef.get();

      if (!requestDoc.exists) {
        throw Exception('مستند طلب المستفيد غير موجود');
      }

      final itemsSnapshot = await firestore
          .collection('items')
          .where('requestId', isEqualTo: requestId)
          .get();

      if (itemsSnapshot.docs.isEmpty) {
        if (!mounted) return;

        AppDesign.showErrorSnackBar(
          context,
          'لم يتم العثور على قطع مرتبطة بالطلب',
        );
        return;
      }

      final donationIds = <String>{};

      for (final itemDoc in itemsSnapshot.docs) {
        final donationId = (itemDoc.data()['donationId'] ?? '')
            .toString()
            .trim();

        if (donationId.isNotEmpty) {
          donationIds.add(donationId);
        }
      }

      final Map<String, DocumentSnapshot> donationDocs = {};

      for (final donationId in donationIds) {
        final donationDoc = await firestore
            .collection('donations')
            .doc(donationId)
            .get();

        donationDocs[donationId] = donationDoc;

        if (!donationDoc.exists) {
          debugPrint('Missing donation document: $donationId');
        }
      }

      final batch = firestore.batch();

      for (final itemDoc in itemsSnapshot.docs) {
        batch.update(itemDoc.reference, {'status': 'delivered'});
      }

      batch.update(requestRef, {
        'status': 'completed',
        'courierTaskStatus': 'completed',
        'deliveredAt': FieldValue.serverTimestamp(),
      });

      final progressUpdates = <DocumentReference, Map<String, dynamic>>{};

      for (final donationId in donationIds) {
        final donationDoc = donationDocs[donationId]!;

        if (!donationDoc.exists) continue;

        final siblings = await firestore
            .collection('items')
            .where('donationId', isEqualTo: donationId)
            .get();

        final deliveredCount = siblings.docs.where((item) {
          final isPartOfCurrentRequest = itemsSnapshot.docs.any(
            (current) => current.id == item.id,
          );

          return isPartOfCurrentRequest || item.data()['status'] == 'delivered';
        }).length;

        final donationData =
            donationDoc.data() as Map<String, dynamic>? ?? <String, dynamic>{};
        final totalItems =
            (donationData['numberOfItems'] as num?)?.toInt() ?? 0;
        final previousCount =
            (donationData['deliveredItemsCount'] as num?)?.toInt() ?? 0;
        final newCount = deliveredCount > totalItems
            ? totalItems
            : deliveredCount;

        if (newCount < previousCount) continue;

        final allDelivered =
            totalItems > 0 &&
            deliveredCount == siblings.docs.length &&
            newCount == totalItems;

        progressUpdates[donationDoc.reference] = {
          'deliveredItemsCount': newCount,
          if (allDelivered) 'status': 'delivered',
          if (allDelivered) 'deliveredAt': FieldValue.serverTimestamp(),
        };
      }

      await batch.commit();

      StatsRefresher.refresh();

      for (final entry in progressUpdates.entries) {
        try {
          await entry.key.update(entry.value);
        } catch (e) {
          debugPrint('Donation progress update error: $e');
        }
      }

      if (!mounted) return;

      AppDesign.showSuccessSnackBar(
        context,
        'تم إتمام توصيل طلب المستفيد بنجاح',
      );

      _loadCourierData();
    } catch (e) {
      debugPrint('Complete request error: $e');

      if (!mounted) return;

      AppDesign.showErrorSnackBar(context, 'حدث خطأ أثناء تحديث الحالة: $e');
    }
  }

  Future<void> _releaseTask({
    required String collection,
    required String id,
  }) async {
    final confirm = await AppDesign.showAppDialog(
      context: context,
      title: 'التخلي عن المهمة',
      message:
          'هل أنت متأكد من رغبتك في التخلي عن هذه المهمة؟\nستظهر فوراً لباقي المناديب.',
      confirmText: 'تخلي عن المهمة',
    );
    if (confirm != true) return;

    try {
      final db = FirebaseFirestore.instance;
      final ref = db.collection(collection).doc(id);

      final boxes = collection == 'donations'
          ? await db
                .collection('donation_boxes')
                .where('donationId', isEqualTo: id)
                .get()
          : null;

      final released = await db.runTransaction<bool>((tx) async {
        final snap = await tx.get(ref);
        final data = snap.data();

        if (data?['courierId']?.toString() != widget.userId) return false;
        if (data?['courierTaskStatus'] == 'completed') return false;

        tx.update(ref, {
          'courierId': FieldValue.delete(),
          'courierTaskStatus': FieldValue.delete(),
          if (collection == 'donations')
            'updatedAt': FieldValue.serverTimestamp(),
        });

        if (boxes != null) {
          for (final b in boxes.docs) {
            tx.update(b.reference, {'courierId': FieldValue.delete()});
          }
        }
        return true;
      });

      if (!mounted) return;

      if (released) {
        AppDesign.showSuccessSnackBar(
          context,
          'تم التخلي عن المهمة وأصبحت متاحة للمناديب',
        );
      } else {
        AppDesign.showErrorSnackBar(context, 'تعذر التخلي عن هذه المهمة');
      }
    } catch (e) {
      debugPrint('Release task error: $e');
      if (!mounted) return;
      AppDesign.showErrorSnackBar(context, 'حدث خطأ أثناء التخلي عن المهمة');
    }
  }

  Future<DocumentSnapshot?> _userDoc(String id) async {
    if (id.isEmpty || id == '-') return null;
    return FirebaseFirestore.instance.collection('Users').doc(id).get();
  }

  Widget _whatsAppButton(String phone, {String message = ''}) {
    return InkWell(
      onTap: () => _launchWhatsApp(phone, message: message),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.green.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.chat, color: Colors.green, size: 18),
            SizedBox(width: 6),
            Text(
              'واتساب',
              style: TextStyle(
                color: Colors.green,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppDesign.warning.withOpacity(0.2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _releaseButton(String collection, String id) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => _releaseTask(collection: collection, id: id),
        icon: const Icon(Icons.undo_rounded, size: 18),
        label: const Text('تعذّر إتمام المهمة'),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.red.shade700,
          side: BorderSide(color: Colors.red.shade200),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      _buildHomeContent(),
      CourierTasksPage(userId: widget.userId),
      CourierMorePage(userId: widget.userId),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppDesign.background,
        body: pages[_bottomNavIndex],
        bottomNavigationBar: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          decoration: BoxDecoration(
            color: AppDesign.white,
            borderRadius: BorderRadius.circular(AppDesign.radiusXL),
            boxShadow: [
              BoxShadow(
                color: AppDesign.black.withOpacity(0.06),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: NavigationBar(
            height: 78,
            selectedIndex: _bottomNavIndex,
            backgroundColor: Colors.transparent,
            indicatorColor: AppDesign.secondary.withOpacity(0.16),
            surfaceTintColor: Colors.transparent,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            onDestinationSelected: (index) {
              setState(() {
                _bottomNavIndex = index;
              });
              if (index == 0) {
                _loadCourierData();
              }
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined, color: AppDesign.primary),
                selectedIcon: Icon(
                  Icons.home_rounded,
                  color: AppDesign.primary,
                ),
                label: 'الرئيسية',
              ),
              NavigationDestination(
                icon: Icon(
                  Icons.local_shipping_outlined,
                  color: AppDesign.primary,
                ),
                selectedIcon: Icon(
                  Icons.local_shipping_rounded,
                  color: AppDesign.primary,
                ),
                label: 'المهام',
              ),
              NavigationDestination(
                icon: Icon(Icons.more_horiz, color: AppDesign.primary),
                selectedIcon: Icon(Icons.more_horiz, color: AppDesign.primary),
                label: 'المزيد',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHomeContent() {
    final firstLetter = courierName.trim().isNotEmpty
        ? courierName.trim()[0]
        : 'م';

    return SafeArea(
      child: RefreshIndicator(
        color: AppDesign.primary,
        onRefresh: _loadCourierData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppPadding.screen.copyWith(top: 22, bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppDesign.primary,
                    child: Text(
                      firstLetter,
                      style: const TextStyle(
                        color: AppDesign.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  AppGap.wMD,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'مرحبًا بك',
                          style: AppDesign.bodyStyle.copyWith(
                            color: AppDesign.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          courierName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppDesign.h1Style.copyWith(
                            color: AppDesign.primary,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 6),

                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _notificationsStream(),
                    builder: (context, notificationSnapshot) {
                      final unread = _getUnreadNotifications(
                        notificationSnapshot.data,
                      );

                      final unreadCount = unread.length;

                      final latestNotification = unread.isNotEmpty
                          ? unread.first
                          : null;

                      return IconButton(
                        tooltip: 'الإشعارات',
                        onPressed: () {
                          if (latestNotification == null) {
                            _showNoNotifications();
                          } else {
                            _showNotification(latestNotification);
                          }
                        },
                        icon: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Icon(
                              Icons.notifications_none_rounded,
                              color: AppDesign.primary,
                              size: 28,
                            ),

                            if (unreadCount > 0)
                              Positioned(
                                top: -8,
                                right: -8,
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minWidth: 20,
                                    minHeight: 20,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 2,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFD84A4A),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppDesign.background,
                                      width: 2,
                                    ),
                                  ),
                                  child: Text(
                                    unreadCount > 9
                                        ? '9+'
                                        : unreadCount.toString(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppDesign.white,
                  borderRadius: BorderRadius.circular(AppDesign.radiusXL),
                  border: Border.all(color: AppDesign.border),
                  boxShadow: [
                    BoxShadow(
                      color: AppDesign.black.withOpacity(0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: AppDesign.secondary.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.done_all_rounded,
                        color: AppDesign.primary,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'المهام المكتملة',
                            style: AppDesign.bodyStyle.copyWith(
                              color: AppDesign.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$completedTasksCount',
                            style: AppDesign.h1Style.copyWith(
                              color: AppDesign.primary,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'الطلبات النشطة الحالية',
                style: AppDesign.h1Style.copyWith(
                  color: AppDesign.primary,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),

              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('donations')
                    .where('courierId', isEqualTo: widget.userId)
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, donationsSnap) {
                  return StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('requests')
                        .where('courierId', isEqualTo: widget.userId)
                        .orderBy('createdAt', descending: true)
                        .snapshots(),
                    builder: (context, requestsSnap) {
                      if (donationsSnap.connectionState ==
                              ConnectionState.waiting ||
                          requestsSnap.connectionState ==
                              ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (donationsSnap.hasError || requestsSnap.hasError) {
                        debugPrint(
                          'Home streams error: ${donationsSnap.error} | ${requestsSnap.error}',
                        );
                        return const Center(
                          child: Text('حدث خطأ في تحميل المهام'),
                        );
                      }

                      final donationDocs = donationsSnap.data?.docs ?? [];
                      final requestDocs = requestsSnap.data?.docs ?? [];

                      final activeDonations = donationDocs.where((doc) {
                        final data = doc.data() as Map;
                        final status = data['status'] ?? '';
                        return status != 'delivered' && status != 'available';
                      }).toList();

                      final activeRequests = requestDocs.where((doc) {
                        final data = doc.data() as Map;
                        final status = data['status'] ?? '';
                        return status != 'completed';
                      }).toList();

                      if (activeDonations.isEmpty && activeRequests.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                            child: Text(
                              'لا توجد طلبات نشطة حالياً',
                              style: AppDesign.bodySecondaryStyle,
                            ),
                          ),
                        );
                      }

                      final entries = <_TaskEntry>[
                        for (final d in activeDonations) _TaskEntry(true, d),
                        for (final r in activeRequests) _TaskEntry(false, r),
                      ]..sort((a, b) => b.time.compareTo(a.time));

                      return Column(
                        children: entries.map((entry) {
                          return entry.isDonation
                              ? _buildDonationCard(entry.doc)
                              : _buildRequestCard(entry.doc);
                        }).toList(),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDonationCard(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    final pickupAddressMap = data['pickupAddress'];
    final rawCity = pickupAddressMap is Map
        ? (pickupAddressMap['city'] ?? '').toString().trim()
        : (data['city'] ?? '').toString().trim();

    final rawDistrict = pickupAddressMap is Map
        ? (pickupAddressMap['district'] ?? '').toString().trim()
        : (data['district'] ?? '').toString().trim();

    final city = rawCity.isNotEmpty ? rawCity : 'لا يوجد';
    final district = rawDistrict.isNotEmpty ? rawDistrict : 'لا يوجد';

    final donorId = (data['donorId'] ?? '').toString();
    final originalStatus = (data['originalStatus'] ?? 'published').toString();

    final String pickupLocation = originalStatus == 'reserved'
        ? 'المستودع'
        : '$city - $district';
    final String deliveryLocation = originalStatus == 'reserved'
        ? '$city - $district'
        : 'المستودع';

    return FutureBuilder<DocumentSnapshot?>(
      future: _userDoc(donorId),
      builder: (context, userSnap) {
        String name = 'صاحب الطلب';
        String phone = '';
        String contactName = '';

        final userDoc = userSnap.data;
        if (userDoc != null && userDoc.exists) {
          final uData = userDoc.data() as Map<String, dynamic>? ?? {};
          name = '${uData['firstName'] ?? ''} ${uData['lastName'] ?? ''}'
              .trim();
          contactName = name;
          phone = (uData['phone'] ?? uData['phoneNumber'] ?? '').toString();
        }

        final whatsAppMessage = _whatsAppMessage(
          name: contactName,
          intro: 'معك مندوب منصة مدد، وسأقوم باستلام تبرعك.',
          address: pickupAddressMap,
        );

        return FutureBuilder<QuerySnapshot>(
          future: FirebaseFirestore.instance
              .collection('donation_boxes')
              .where('donationId', isEqualTo: doc.id)
              .get(),
          builder: (context, boxesSnap) {
            final boxesDocs = boxesSnap.data?.docs ?? [];
            final int boxesCount = boxesDocs.length;

            List<String> boxCodes = boxesDocs
                .map(
                  (b) =>
                      (b.data() as Map<String, dynamic>)['boxCode']
                          ?.toString() ??
                      'صندوق',
                )
                .toList();
            if (boxCodes.isEmpty) {
              boxCodes = ['لا توجد صناديق مضافة'];
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: AppDesign.primaryCardDecoration,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'طلب تبرع',
                        style: AppDesign.subtitleStyle.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      _statusBadge('قيد التوصيل للمستودع'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'موقع الاستلام: $pickupLocation',
                    style: AppDesign.bodySecondaryStyle,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'موقع التسليم: $deliveryLocation',
                    style: AppDesign.bodySecondaryStyle,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'صاحب الطلب: $name',
                    style: AppDesign.bodyStyle.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'الجوال: ${phone.isNotEmpty ? phone : 'غير متوفر'}',
                        style: AppDesign.bodySecondaryStyle,
                      ),
                      if (phone.isNotEmpty)
                        _whatsAppButton(phone, message: whatsAppMessage),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'عدد الصناديق: $boxesCount',
                    style: AppDesign.bodyStyle.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppDesign.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppDesign.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppDesign.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'الصناديق المرتبطة بالطلب:',
                          style: AppDesign.bodySecondaryStyle.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ...boxCodes.map(
                          (code) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.inventory_2_outlined,
                                  size: 16,
                                  color: AppDesign.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'رمز الصندوق: $code',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppDesign.success,
                      ),
                      onPressed: () =>
                          _completeDonationTask(doc.id, originalStatus),
                      child: const Text('تم التسليم'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _releaseButton('donations', doc.id),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRequestCard(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    final beneficiaryId = (data['beneficiaryId'] ?? data['beneficiaryID'] ?? '')
        .toString();

    final List itemIds = data['itemIds'] is List
        ? data['itemIds'] as List
        : const [];
    final int itemsCount = itemIds.length;

    final addressMap = data['deliveryAddress'];
    final warehouseName = addressMap is Map
        ? (addressMap['warehouseName'] ?? 'المستودع').toString()
        : 'المستودع';

    String deliveryAddressText = 'عنوان المستفيد';
    if (addressMap is Map) {
      final city = (addressMap['city'] ?? '').toString();
      final district = (addressMap['district'] ?? '').toString();

      final addressParts = <String>[];
      if (city.isNotEmpty) addressParts.add(city);
      if (district.isNotEmpty) addressParts.add(district);

      if (addressParts.isNotEmpty) {
        deliveryAddressText = addressParts.join(' - ');
      }
    }

    return FutureBuilder<DocumentSnapshot?>(
      future: _userDoc(beneficiaryId),
      builder: (context, userSnap) {
        String name = 'المستفيد';
        String phone = '';
        String contactName = '';

        final userDoc = userSnap.data;
        if (userDoc != null && userDoc.exists) {
          final uData = userDoc.data() as Map<String, dynamic>? ?? {};
          name = '${uData['firstName'] ?? ''} ${uData['lastName'] ?? ''}'
              .trim();
          contactName = name;
          phone = (uData['phone'] ?? uData['phoneNumber'] ?? '').toString();
        }

        final shortRequestId = doc.id.length > 8
            ? doc.id.substring(0, 8)
            : doc.id;

        final whatsAppMessage = _whatsAppMessage(
          name: contactName,
          intro: 'معك مندوب منصة مدد، وسأقوم بتوصيل طلبك رقم #$shortRequestId.',
          address: addressMap,
        );

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: AppDesign.primaryCardDecoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'طلب مستفيد',
                    style: AppDesign.subtitleStyle.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  _statusBadge('قيد التوصيل للمستفيد'),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'موقع الاستلام: $warehouseName',
                style: AppDesign.bodySecondaryStyle,
              ),
              const SizedBox(height: 4),
              Text(
                'موقع التسليم: $deliveryAddressText',
                style: AppDesign.bodySecondaryStyle,
              ),
              const SizedBox(height: 8),
              Text(
                'المستفيد: $name',
                style: AppDesign.bodyStyle.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'الجوال: ${phone.isNotEmpty ? phone : 'غير متوفر'}',
                    style: AppDesign.bodySecondaryStyle,
                  ),
                  if (phone.isNotEmpty)
                    _whatsAppButton(phone, message: whatsAppMessage),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'عدد القطع: $itemsCount',
                style: AppDesign.bodyStyle.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppDesign.primary,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppDesign.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppDesign.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.tag, size: 16, color: AppDesign.primary),
                    const SizedBox(width: 8),
                    Text(
                      'رقم الطلب: ',
                      style: AppDesign.bodySecondaryStyle.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    Expanded(
                      child: SelectableText(
                        '#${doc.id.length > 6 ? doc.id.substring(0, 8) : doc.id}',
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppDesign.success,
                  ),
                  onPressed: () => _completeRequestTask(doc.id),
                  child: const Text('تم التسليم'),
                ),
              ),
              const SizedBox(height: 8),
              _releaseButton('requests', doc.id),
            ],
          ),
        );
      },
    );
  }
}

class _TaskEntry {
  final bool isDonation;
  final QueryDocumentSnapshot doc;

  _TaskEntry(this.isDonation, this.doc);

  late final DateTime time = _createdAtOf(doc.data() as Map<String, dynamic>);
}

DateTime _createdAtOf(Map<String, dynamic> data) {
  final v = data['createdAt'];
  return v is Timestamp ? v.toDate() : DateTime.fromMillisecondsSinceEpoch(0);
}
