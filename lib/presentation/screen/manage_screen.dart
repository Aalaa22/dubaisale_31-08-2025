import 'package:advertising_app/data/model/my_ad_model.dart';
import 'package:advertising_app/presentation/providers/manage_ads_provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:advertising_app/constant/string.dart';
import 'package:advertising_app/generated/l10n.dart';
import 'package:advertising_app/presentation/widget/custom_bottom_nav.dart';

class ManageScreen extends StatefulWidget {
  final Function(Locale) onLanguageChange;

  const ManageScreen({Key? key, required this.onLanguageChange})
      : super(key: key);

  @override
  State<ManageScreen> createState() => _ManageScreenState();
}

class _ManageScreenState extends State<ManageScreen> {
  // لتتبع زر الإجراء النشط في أسفل الكارت فقط
  String? _selectedAction; 

  @override
  void initState() {
    super.initState();
    // جلب البيانات بمجرد أن تكون الشاشة جاهزة
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<MyAdsProvider>(context, listen: false);
      provider.fetchMyAds();
      // بدء التحديث التلقائي كل 3 ثوانٍ
      provider.startAutoRefresh();
    });
  }
  
  @override
  void dispose() {
    // إيقاف التحديث التلقائي عند مغادرة الصفحة
    Provider.of<MyAdsProvider>(context, listen: false).stopAutoRefresh();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    _selectedAction ??= s.upgrade; // تعيين القيمة الافتراضية لأزرار الإجراءات

    final Color primaryColor = Color.fromRGBO(1, 84, 126, 1);
    final Color borderColor = Color.fromRGBO(8, 194, 201, 1);
    
    // للوصول إلى Provider والاستماع للتغييرات
    final myAdsProvider = context.watch<MyAdsProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: CustomBottomNav(currentIndex: 3),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              SizedBox(height: 25.h),
              Center(
                child: Text(
                  s.manageAds,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 24.sp,
                    color: KTextColor,
                  ),
                ),
              ),
              SizedBox(height: 5.h),
              _buildFilterButtons(s, primaryColor, myAdsProvider),
              SizedBox(height: 6.h),
              _buildBalanceTable(s, primaryColor), // هذا الجزء لا يزال ثابتًا
              //SizedBox(height: 5.h),

              // --- الجزء الديناميكي لعرض محتوى الإعلانات ---
              _buildAdsContent(s, primaryColor, borderColor, myAdsProvider),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterButtons(S s, Color primaryColor, MyAdsProvider provider) {
    final filters = {
      s.all: "All",
      s.valid: "Valid",
      s.pending: "Pending",
      s.expired: "Expired",
      s.rejected: "Rejected"
    };
    return Row(
      children: filters.entries.map((entry) {
        // حالة الزر المختار تأتي مباشرة من الـ Provider
        final isSelected = provider.selectedStatus == entry.value;
        Widget buttonChild = ElevatedButton(
          // عند الضغط، استدع دالة الفلترة في الـ Provider
          onPressed: () => provider.filterAdsByStatus(entry.value),
          child: Text(entry.key,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: isSelected ? Colors.white : primaryColor,
                  fontWeight: FontWeight.w500,
                  fontSize: 12.sp)),
          style: ElevatedButton.styleFrom(
            backgroundColor: isSelected ? primaryColor : Colors.transparent,
            shadowColor: Colors.transparent,
            elevation: 0,
            padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 2.w),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8)),
          ),
        );
        return Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 2.w),
            child: isSelected
                ? buttonChild
                : Container(
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        gradient: const LinearGradient(
                            colors: [Color(0xFFE4F8F6), Color(0xFFC9F8FE)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter)),
                    child: buttonChild),
          ),
        );
      }).toList(),
    );
  }

  // دالة جديدة لتحديد ما سيعرض: التحميل، الخطأ، أو قائمة الإعلانات
  Widget _buildAdsContent(S s, Color primaryColor, Color borderColor, MyAdsProvider provider) {
    // 1. حالة التحميل
    if (provider.isLoading && provider.displayedAds.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 50.h),
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    // 2. حالة الخطأ
    if (provider.error != null) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 50.h),
        child: Center(
          child: Column(
            children: [
              Text('فشل تحميل الإعلانات. الرجاء المحاولة مرة أخرى.', style: TextStyle(color: Colors.red, fontSize: 16.sp)),
              SizedBox(height: 10.h),
              ElevatedButton(
                onPressed: () => provider.fetchMyAds(),
                child: Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );
    }
    // 3. حالة عدم وجود بيانات
    if (provider.displayedAds.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 50.h),
        child: Center(
          child: Text(
            'لا توجد إعلانات لعرضها في هذه الفئة.',
            style: TextStyle(fontSize: 16.sp, color: Colors.grey.shade700),
          ),
        ),
      );
    }
    // 4. حالة النجاح وعرض البيانات
    return ListView.builder(
      itemCount: provider.displayedAds.length,
      shrinkWrap: true, // مهم جدًا داخل SingleChildScrollView
      physics: const NeverScrollableScrollPhysics(), // لمنع التمرير المتعارض
      itemBuilder: (context, index) {
        final ad = provider.displayedAds[index];
        return _buildAdCard(s, primaryColor, borderColor, ad);
      },
    );
  }


  Widget _buildBalanceTable(S s, Color primaryColor) {
    Widget buildCell(Widget child,
        {bool isHeader = false, Alignment alignment = Alignment.center}) {
      return Container(
        padding: EdgeInsets.all(8.h),
        alignment: alignment,
        child: DefaultTextStyle(
            style: TextStyle(
                color: KTextColor,
                fontSize: 12.sp,
                fontWeight: isHeader ? FontWeight.w600 : FontWeight.w500),
            child: child),
      );
    }

    return Container(
      decoration: BoxDecoration(
          border: Border.all(color: Color.fromRGBO(8, 194, 201, 1)),
          borderRadius: BorderRadius.circular(8)),
      child: Column(
        children: [
          Table(
            border: TableBorder(
                horizontalInside: BorderSide(
                    color: Color.fromRGBO(8, 194, 201, 1), width: 1),
                verticalInside:
                    BorderSide(color: Colors.grey.shade300, width: 1)),
            columnWidths: const {
              0: FlexColumnWidth(1.5),
              1: FlexColumnWidth(1.2),
              2: FlexColumnWidth(1),
              3: FlexColumnWidth(1),
            },
            children: [
              TableRow(children: [
                buildCell(Text(s.adsType),
                    isHeader: true, alignment: Alignment.centerLeft),
                buildCell(
                    Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(s.premium,
                              style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w600)),
                          SizedBox(width: 2.w),
                          Icon(Icons.star,
                              color: Color(0xFFF7C325), size: 13.sp)
                        ]),
                    isHeader: true),
                buildCell(Text(s.premium), isHeader: true),
                buildCell(Text(s.featured), isHeader: true),
              ]),
              TableRow(
                  decoration: BoxDecoration(color: Color(0xFFF9FAFB)),
                  children: [
                    buildCell(Text(s.totalAds),
                        alignment: Alignment.centerLeft),
                    buildCell(Text("100")),
                    buildCell(Text("50")),
                    buildCell(Text("50")),
                  ]),
              TableRow(children: [
                buildCell(Text(s.balance), alignment: Alignment.centerLeft),
                buildCell(Text("60")),
                buildCell(Text("30")),
                buildCell(Text("20")),
              ])
            ],
          ),
          Divider(height: 1, color: Color.fromRGBO(8, 194, 201, 1)),
          Padding(
            padding: EdgeInsets.all(10.h),
            child: Text('${s.contractExpire}:00/00/0000',
                style: TextStyle(
                    color: KTextColor,
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w500)),
          )
        ],
      ),
    );
  }

  Widget _buildAdCard(S s, Color primaryColor, Color borderColor, MyAdModel ad) {
    // تحديد لون ونص الحالة ديناميكيًا
    final Color statusColor;
    final String statusText;
    switch (ad.status) {
      case 'Valid':
        statusColor = Color.fromRGBO(36, 150, 17, 1);
        statusText = s.valid;
        break;
      case 'Pending':
        statusColor = Colors.orange;
        statusText = s.pending;
        break;
      case 'Rejected':
        statusColor = Colors.red;
        statusText = s.rejected;
        break;
      case 'Expired':
        statusColor = Colors.grey.shade600;
        statusText = s.expired;
        break;
      default:
        statusColor = Colors.black;
        statusText = ad.status; // كقيمة احتياطية
    }

    return GestureDetector(
      onTap: () {
        // --- بناءً على نوع الإعلان، ننتقل للرابط الصحيح ---
        // هذا مجرد مثال، ستحتاج إلى إضافة الشروط الأخرى
        if (ad.category == 'Cars Sales') {
            context.push('/car-details/${ad.id}');
        } },
      child: Container(
        margin: EdgeInsets.only(bottom: 5.h),
        padding: EdgeInsets.symmetric(horizontal: 10,vertical: 5),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 2,
                  blurRadius: 5,
                  offset: Offset(0, 3))
            ]),
        child: Column(
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                width: 140.w,
                height: 95.h,
                child: Stack(children: [
                    ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: ad.mainImageUrl,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
                          errorWidget: (context, url, error) => Image.asset('assets/images/car.jpg',
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity),
                        ),
                      ),
                    Positioned(
                      bottom: 4.h,
                      left: 4.w,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 6.w, vertical: 2.h),
                        decoration: BoxDecoration(
                            color: Color.fromRGBO(255, 255, 255, .49),
                            borderRadius: BorderRadius.circular(4)),
                        child: Text(
                          "${Provider.of<MyAdsProvider>(context, listen: false).formatPrice(ad.price)} AED", // <-- بيانات ديناميكية مع تنسيق
                            style: TextStyle(
                                color: Colors.red,
                                fontSize: 10.sp,
                                fontWeight: FontWeight.bold)),
                      ),
                    )
                  ]),
                
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                       Text(
                          [ad.make, ad.model, ad.trim]
                              .where((part) => part != null && part.isNotEmpty)
                              .join(' - '),
                          style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w600,
                              color: KTextColor)),
                      SizedBox(height: 12.h),
                      Text(statusText, // <-- بيانات ديناميكية
                          style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.w500,
                              fontSize: 14.sp)),
                      SizedBox(height: 4.h),
                      Text(
                        '${s.postDate}: ${ad.createdAt.split('T').first}', // <-- بيانات ديناميكية
                          style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w400)),
                      SizedBox(height: 2.h),
                      Text('${s.expiresIn} 10 Days', // بيانات ثابتة حاليًا
                          style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w400))
                    ]),
              ),
               IconButton(
                    onPressed: () {},
                    icon: SvgPicture.asset('assets/icons/deleted.svg',
                        width: 20.w, height: 22.h))
            ]),
            SizedBox(height: 3.h),
            Row(children: [
              Icon(Icons.visibility_outlined,
                  color: Color.fromRGBO(8, 194, 201, 1), size: 16.sp),
              SizedBox(width: 4.w),
              Text('${s.views} 20', // بيانات ثابتة حاليًا
                  style: TextStyle(
                      color: Color.fromRGBO(8, 194, 201, 1),
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w400))
            ]),
            SizedBox(height: 1.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildActionButton(s.refresh, primaryColor, borderColor, s, ad),
                _buildActionButton(s.edit, primaryColor, borderColor, s, ad),
                _buildActionButton(s.renew, primaryColor, borderColor, s, ad),
                _buildActionButton(s.upgrade, primaryColor, borderColor, s, ad),
              ],
            ),
            SizedBox(height: 8.h),
            _buildPaymentRow(s.activeOffersBox, "20", "100", s.pay,
                primaryColor, borderColor, s) // بيانات ثابتة حاليًا
          ],
        ),
      ),
    );
  }
  
  Widget _buildActionButton(
      String label, Color primaryColor, Color borderColor, S s, MyAdModel ad) {
    final bool isSelected = _selectedAction == label;

    return Expanded(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 3.w),
        child: ElevatedButton(
          onPressed: () async{
            setState(() {
              _selectedAction = label;
            });
            
            if (label == s.refresh) {
              Provider.of<MyAdsProvider>(context, listen: false).fetchMyAds();
            } else if (label == s.renew || label == s.upgrade) {
              context.push('/car_sales_ads'); // يمكن تمرير 'ad' كـ extra
            } else if (label == s.edit) {
              
              // +++ الخطوة 2: انتظر (await) حتى تعود من شاشة التعديل +++
              await context.push('/car_sales_save_ads/${ad.id}');

              // +++ الخطوة 3: عندما تعود، قم بإعادة تحميل البيانات +++
              // listen: false لأننا داخل دالة
              if (mounted) { // للتأكد من أن الواجهة ما زالت موجودة
                Provider.of<MyAdsProvider>(context, listen: false).fetchMyAds();
              }
            }
          },
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : primaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 13.sp,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: isSelected ? primaryColor : Colors.white,
            side: BorderSide(color: isSelected ? primaryColor : borderColor),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            padding: EdgeInsets.symmetric(vertical: 8.h),
            elevation: 0,
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentRow(String label, String days, String amount, String pay,
      Color primaryColor, Color borderColor, S s) {
    final labelStyle = TextStyle(
        color: KTextColor, fontSize: 11.sp, fontWeight: FontWeight.w500);

    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Expanded(
          flex: 3,
          child: ElevatedButton(
              onPressed: () {},
              child: Text(label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.white)),
              style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  padding:
                      EdgeInsets.symmetric(horizontal: 4.w, vertical: 8.h)))),
      SizedBox(width: 2.w),
      Expanded(
          flex: 1,
          child: Column(children: [
            Text(s.days, style: labelStyle),
            SizedBox(height: 4.h),
            Container(
                padding: EdgeInsets.symmetric(vertical: 11.h),
                decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: borderColor),
                    borderRadius: BorderRadius.circular(8)),
                child: Center(
                    child: Text(days,
                        style: TextStyle(
                            color: KTextColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 14.sp))))
          ])),
      SizedBox(width: 2.w),
      Expanded(
          flex: 1,
          child: Column(children: [
            Text(s.amount, style: labelStyle),
            SizedBox(height: 4.h),
            Container(
                padding: EdgeInsets.symmetric(vertical: 11.h),
                decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: borderColor),
                    borderRadius: BorderRadius.circular(8)),
                child: Center(
                    child: Text(amount,
                        style: TextStyle(
                            color: KTextColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 14.sp))))
          ])),
      SizedBox(width: 4.w),
      Expanded(
          flex: 2,
          child: ElevatedButton(
              onPressed: () {},
              child: Text(pay,
                  style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.white)),
              style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  padding: EdgeInsets.symmetric(vertical: 11.h))))
    ]);
  }
}