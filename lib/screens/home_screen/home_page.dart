import 'dart:async';
import 'dart:io';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:geolocation/model/dashboard.dart';
import 'package:geolocation/screens/comp_off_screen/list_comp_off/list_comp_off_view.dart';
import 'package:geolocation/screens/home_screen/home_view_model.dart';
import 'package:geolocation/screens/reports/main_report_list.dart';
import 'package:geolocation/screens/tour_forms/list_tour/list_tour_screen.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:iconsax/iconsax.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:slide_to_act/slide_to_act.dart';
import 'package:stacked/stacked.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocation/widgets/period_filter_chip.dart';
import 'package:geolocation/model/leaderboard_model.dart';
import 'package:geolocation/model/territory_summary_model.dart';

import '../../constants.dart';
import '../../router.router.dart';
import '../../widgets/drop_down.dart';
import '../Marketing Material Issue/list_marketing/list_marketing_screen.dart';
import '../analytics/analytics_home_screen.dart';
import '../attendance_request/list_attendance_request/list_attendance_request_screen.dart';
import '../attendence_screen/attendence_view.dart';
import '../holiday_screen/holiday_view.dart';
import '../profile_screen/profile_screen.dart';
import '../self_orders/list_sales_order/list_self_order_screen.dart';
import '../stock_screen/stock_screen.dart';
import '../tracking_screen/background_service.dart';
import '../tracking_screen/track_person_page.dart';

Future<Position> getAttendanceLocation() async {
  final serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) {
    throw Exception("Please enable GPS location and try again.");
  }

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied) {
    throw Exception("Location permission denied.");
  }
  if (permission == LocationPermission.deniedForever) {
    throw Exception("Enable location permission from app settings.");
  }

  // 1st try — medium accuracy, 30s. Usually resolves in a few seconds.
  try {
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.medium,
      timeLimit: const Duration(seconds: 30),
    );
  } on TimeoutException {
    // fall through
  }

  // 2nd try — low accuracy, 20s. Covers weak indoor signal.
  try {
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.low,
      timeLimit: const Duration(seconds: 20),
    );
  } on TimeoutException {
    // fall through
  }

  // 3rd try — last known cached fix (instant if phone had any recent GPS use).
  final last = await Geolocator.getLastKnownPosition();
  if (last != null) return last;

  throw Exception(
    "Unable to determine your location. Please move near a window or open "
        "area and try again.",
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Reversible Home cleanup switches. Set either value to true when the
  // corresponding legacy section is required on Home again.
  static const bool _showCurrentAreaSelector = false;
  static const bool _showLegacyHomeAnalytics = false;

  final ScrollController _leaderboardHorizontal = ScrollController();
  final ScrollController _leaderboardVertical = ScrollController();

  final ScrollController _territoryHorizontal = ScrollController();
  final ScrollController _territoryVertical = ScrollController();
  @override
  void initState() {
    super.initState();
    _ensureTrackingAlive();
  }

  @override
  void dispose() {

    // _leaderboardHorizontal.dispose();
    // _leaderboardVertical.dispose();
    //
    // _territoryHorizontal.dispose();
    // _territoryVertical.dispose();

    super.dispose();
  }


  Future<void> _ensureTrackingAlive() async {
    final prefs = await SharedPreferences.getInstance();
    final isCheckedIn = prefs.getBool("is_checked_in") ?? false;

    if (isCheckedIn) {
      await initializeService();  // ✅ only start if checked-in
    }
  }

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<HomeViewModel>.reactive(
      viewModelBuilder: () => HomeViewModel(),
      onViewModelReady: (vm) => vm.initialize(context),
      builder: (context, model, child) {
        // Wait until initial check loaded
        if (!model.checkInStatusLoaded) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (model.dashboard.isEmployee == false) {
          return DistributorHomePage();
        }
        // If NOT checked in -> show full-screen lock page
        if (!model.dashboard.isOfficeEmployee && !model.isCheckedIn) {
          return CheckInLockScreen(model: model);
        }

        // Otherwise show normal dashboard
        return Scaffold(
          backgroundColor: const Color(0xFFF5F7FA),
          body: SafeArea(child: dashboardPage(context, model)),
        );
      },
    );
  }

  Widget dashboardPage(BuildContext context, HomeViewModel model) {
    return RefreshIndicator(
      onRefresh: () => model.onRefresh(),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Header
          Row(
            children: [
              // Logo (kept your fade-in, but wrapped + sized consistently)
              SizedBox(
                height: 40,
                child: Image.asset(
                  'assets/images/Logo D CMYK.png',
                  width: 120,
                  cacheWidth: 360,
                  fit: BoxFit.contain,
                  frameBuilder:
                      (context, child, frame, wasSynchronouslyLoaded) {
                    if (wasSynchronouslyLoaded) return child;
                    return AnimatedOpacity(
                      opacity: frame == null ? 0 : 1,
                      duration: const Duration(milliseconds: 250),
                      child: child,
                    );
                  },
                ),
              ),

              const Spacer(),
              if (model.dashboard.role.toString().toLowerCase() == "manager")
                IconButton(
                  tooltip: "Tracking",
                  icon: const Icon(Icons.my_location),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const TrackPersonPage(),
                      ),
                    );
                  },
                ),
              // Profile button
              Tooltip(
                message: 'Profile',
                child: InkResponse(
                  radius: 24,
                  onTap: () =>
                      Navigator.pushNamed(context, Routes.profileScreen),
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor:
                    Theme.of(context).colorScheme.surfaceContainerHighest,
                    child: Icon(
                      Icons.person_rounded,
                      size: 20,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 10),

              // Logout button
              GestureDetector(
                child: const Icon(Icons.logout),
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        title: const Text('Logout'),
                        content:
                        const Text('Are you sure you want to log out?'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('Cancel')),
                          TextButton(
                            onPressed: () {
                              logout(context);
                              // implement logout
                            },
                            child: const Text('Logout',
                                style: TextStyle(color: Colors.redAccent)),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// ---- TOP ROW: Welcome + Date + Button ----
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    /// Left side (Welcome + Date)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Welcome, ${model.dashboard.empName ?? ''}!",
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('EEEE, dd/MM/yyyy')
                                .format(DateTime.now()),
                            style: const TextStyle(color: Colors.black54),
                          ),
                        ],
                      ),
                    ),

                    /// Right side button
                    ElevatedButton(
                      onPressed: () async {
                        if (model.loadingIn || model.loadingOut) return;

                        final nextType =
                        model.isCheckedIn ? "OUT" : "IN";

                        final isOfficeEmployee =
                            model.dashboard.isOfficeEmployee;

                        String? meterReading;
                        File? photoFile;
                        Position position;

                        try {
                          if (isOfficeEmployee) {
                            // OFFICE EMPLOYEE
                            // Direct GPS and attendance.
                            position = await getAttendanceLocation();

                          } else {
                            // SALES PERSON - Existing process.

                            if (model.dashboard.trackingEnabled == true) {
                              meterReading = await Navigator.push<String>(
                                context,
                                MaterialPageRoute(
                                  fullscreenDialog: true,
                                  builder: (_) =>
                                      MeterReadingScreen(type: nextType),
                                ),
                              );

                              if (!mounted ||
                                  meterReading == null ||
                                  meterReading.isEmpty) {
                                if (mounted) {
                                  _showError(context, "Meter reading required");
                                }
                                return;
                              }
                            }

                            if (!mounted) return;

                            final photoPath = await Navigator.push<String>(
                              context,
                              MaterialPageRoute(
                                fullscreenDialog: true,
                                builder: (_) =>
                                    PhotoCaptureScreen(type: nextType),
                              ),
                            );

                            if (!mounted ||
                                photoPath == null ||
                                photoPath.isEmpty) {
                              if (mounted) {
                                _showError(context, "Photo capture cancelled");
                              }
                              return;
                            }

                            photoFile = File(photoPath);

                            final selectedPosition =
                            await Navigator.push<Position>(
                              context,
                              MaterialPageRoute(
                                fullscreenDialog: true,
                                builder: (_) =>
                                    LocationScreen(type: nextType),
                              ),
                            );

                            if (!mounted || selectedPosition == null) {
                              if (mounted) {
                                _showError(context, "Location access failed");
                              }
                              return;
                            }

                            position = selectedPosition;
                          }

                          if (!mounted) return;

                          showDialog<void>(
                            context: context,
                            barrierDismissible: false,
                            builder: (_) =>
                                ProcessingScreen(type: nextType),
                          );

                          bool success = false;

                          try {
                            success = await model.employeeLog(
                              nextType,
                              context,
                              photoFile: photoFile,
                              meterReading: meterReading,
                              position: position,
                            );
                          } finally {
                            if (mounted) {
                              Navigator.of(context, rootNavigator: true).pop();
                            }
                          }

                          if (!mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                success
                                    ? "Employee $nextType successful"
                                    : "Failed to update log",
                              ),
                              backgroundColor:
                              success ? Colors.green : Colors.red,
                            ),
                          );

                        } catch (e) {
                          if (mounted) {
                            _showError(
                              context,
                              "Unable to complete attendance: $e",
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        model.isCheckedIn ? "Day-Out" : "Day-In",
                        style:
                        const TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                /// ---- BOTTOM ROW: Day-In | Spend | Day-Out ----
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    /// Day In
                    Expanded(
                      child: Column(
                        children: [
                          const Text(
                            "Day In",
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(model.dashboard.inTime ?? "Not Marked"),
                        ],
                      ),
                    ),

                    /// Divider
                    Container(
                        width: 1, height: 40, color: Colors.grey.shade300),

                    /// Spend
                    Expanded(
                      child: Column(
                        children: [
                          const Text(
                            "Spend",
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(model.spendHours),
                        ],
                      ),
                    ),

                    /// Divider
                    Container(
                        width: 1, height: 40, color: Colors.grey.shade300),

                    /// Day Out
                    Expanded(
                      child: Column(
                        children: [
                          const Text(
                            "Day Out",
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(model.dashboard.outTime?.isNotEmpty == true
                              ? model.dashboard.outTime!
                              : "Not Marked"),
                        ],
                      ),
                    ),

                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

    if (model.dashboard.isOfficeEmployee)
    _officeEmployeeGrid(context, model)
    else ...[
    // Analytics navigation
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF1769E0),
                  Color(0xFF0C4FB8),
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1769E0).withOpacity(0.20),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AnalyticsHomeScreen(),
                    ),
                  );
                },
                child: const Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 42,
                        height: 42,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Color(0x26FFFFFF),
                            borderRadius: BorderRadius.all(
                              Radius.circular(11),
                            ),
                          ),
                          child: Icon(
                            Icons.insights_rounded,
                            color: Colors.white,
                            size: 23,
                          ),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Analytics',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Sales, commission and performance insights',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(0xD9FFFFFF),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        color: Colors.white,
                        size: 15,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // HOME CLEANUP: Current Area selection moved out of Home.
          // Set `_showCurrentAreaSelector` to true to restore it.
          if (_showCurrentAreaSelector) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.location_on, color: Colors.blueAccent),
                      SizedBox(width: 8),
                      Text(
                        "Current Area",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    "Tap to change area",
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.black45,
                    ),
                  ),
                  const SizedBox(height: 14),
                  CustomDropdownButton2(
                    value: model.selectedTerritory,
                    items: model.territoryList,
                    hintText: 'Select Area / Territory',
                    onChanged: (value) {
                      if (value != null) {
                        model.setSelectedTerritory(value);
                      }
                    },
                    validator: (value) => (value == null || value.isEmpty)
                        ? 'Please select an area'
                        : null,
                    labelText: '',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
          ],

          // ---------------------------------------------------------
          // If NO Territory → Show Friendly Message, Hide Dashboard
          // ---------------------------------------------------------
          // HOME CLEANUP: Territory is no longer required to display Home.
          if (_showCurrentAreaSelector &&
              model.selectedTerritory == null) ...[
            Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black12,
                        blurRadius: 6,
                        offset: Offset(0, 2))
                  ],
                ),
                child: Column(
                  children: const [
                    Icon(Icons.info, color: Colors.blueAccent, size: 40),
                    SizedBox(height: 12),
                    Text(
                      "Please select your Territory to continue",
                      textAlign: TextAlign.center,
                      style:
                      TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 40),
          ] else ...[
            // Quick Actions + rest of dashboard content
            const SizedBox(height: 10), // Space after Analytics
            const Text("Quick Actions",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 16),
            SizedBox(
              height: 104, // adjust based on your card height
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 16.0),
                    child: _QuickActionCard(
                      icon: Iconsax.filter_search,
                      label: "Search",
                      accentColor: const Color(0xFF2563EB),
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) =>
                                  QuickActionGrid(model: model))),
                    ),
                  ),
                  if (model.isFormAvailableForDocType("Customer"))
                    Padding(
                      padding: const EdgeInsets.only(right: 16.0),
                      child: _QuickActionCard(
                        icon: Iconsax.user_add,
                        label: "Customer",
                        accentColor: const Color(0xFF0EA5A8),
                        onTap: () =>
                            Navigator.pushNamed(context, Routes.customerList),
                      ),
                    ),
                  if (model.isFormAvailableForDocType("Tours"))
                    Padding(
                      padding: const EdgeInsets.only(right: 16.0),
                      child: _QuickActionCard(
                        icon: Iconsax.map_1,
                        label: "Tours",
                        accentColor: const Color(0xFF7C3AED),
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => ListTourScreen())),
                      ),
                    ),
                  if (model.isFormAvailableForDocType("Lead"))
                    Padding(
                      padding: const EdgeInsets.only(right: 16.0),
                      child: _QuickActionCard(
                        icon: Iconsax.activity,
                        label: "Lead",
                        accentColor: const Color(0xFFF97316),
                        onTap: () =>
                            Navigator.pushNamed(context, Routes.leadListScreen),
                      ),
                    ),
                  if (model.isFormAvailableForDocType("Visit"))
                    Padding(
                      padding: const EdgeInsets.only(right: 16.0),
                      child: _QuickActionCard(
                        icon: Iconsax.location,
                        label: "Visit",
                        accentColor: const Color(0xFF16A34A),
                        onTap: () =>
                            Navigator.pushNamed(context, Routes.visitScreen),
                      ),
                    ),
                  if (model.isFormAvailableForDocType("Sales Order"))
                    Padding(
                      padding: const EdgeInsets.only(right: 16.0),
                      child: _QuickActionCard(
                        icon: Iconsax.shopping_cart,
                        label: "Orders",
                        accentColor: const Color(0xFF4F46E5),
                        onTap: () => Navigator.pushNamed(
                            context, Routes.listOrderScreen),
                      ),
                    ),

                  Padding(
                    padding: const EdgeInsets.only(right: 16.0),
                    child: _QuickActionCard(
                      icon: Iconsax.money,
                      label: "Incentive",
                      accentColor: const Color(0xFFDB2777),
                      onTap: () => Navigator.pushNamed(
                          context, Routes.salesIncentiveScreen),
                    ),
                  ),
                  if (model.isFormAvailableForDocType("Expense Claim"))
                    Padding(
                      padding: const EdgeInsets.only(right: 16.0),
                      child: _QuickActionCard(
                        icon: Iconsax.wallet,
                        label: "Expense",
                        accentColor: const Color(0xFFD97706),
                        onTap: () =>
                            Navigator.pushNamed(context, Routes.expenseScreen),
                      ),
                    ),
                  if (model.isFormAvailableForDocType("Leave Application"))
                    Padding(
                      padding: const EdgeInsets.only(right: 16.0),
                      child: _QuickActionCard(
                        icon: Iconsax.briefcase,
                        label: "Leaves",
                        accentColor: const Color(0xFF0891B2),
                        onTap: () => Navigator.pushNamed(
                            context, Routes.listLeaveScreen),
                      ),
                    ),
                  // if (model.isFormAvailableForDocType("Delivery Note"))
                  //   Padding(
                  //     padding: const EdgeInsets.only(right: 16.0),
                  //     child: _QuickActionCard(
                  //       icon: Iconsax.box,
                  //       label: "Delivery",
                  //       onTap: () => Navigator.pushNamed(
                  //           context, Routes.listDeliveryNoteScreen),
                  //     ),
                  //   ),

                  if (model.isFormAvailableForDocType("Stock Entry"))
                    Padding(
                      padding: const EdgeInsets.only(right: 16.0),
                      child: _QuickActionCard(
                        icon: Iconsax.graph,
                        label: "Actual Stock",
                        accentColor: const Color(0xFF475569),
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => ItemStockScreen())),
                      ),
                    ),

                  // Padding(
                  //   padding: const EdgeInsets.only(right: 16.0),
                  //   child: _QuickActionCard(
                  //     icon: Iconsax.receipt,
                  //     label: "Report",
                  //     onTap: () => Navigator.push(
                  //         context,
                  //         MaterialPageRoute(
                  //             builder: (context) => ReportsPage())),
                  //   ),
                  // ),
                ],
              ),
            ),
            // HOME CLEANUP: Current-location map moved out of Home.
            // const CurrentLocationMapCard(),
            // const SizedBox(height: 16),

            if (model.hasCommissionDashboard ||
                model.commissionLoading ||
                model.commissionError != null) ...[
              CommissionDashboardCard(model: model),
              const SizedBox(height: 16),
            ],

            // HOME CLEANUP: Detailed analytics now live on Analytics screens.
            // Set `_showLegacyHomeAnalytics` to true to restore Visit/Tour,
            // period filters, leaderboard, territory and activity summaries.
            if (_showLegacyHomeAnalytics) ...[
// Sales Dashboard
              const Text(
                "Visit & Tour Dashboard",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 8,
                      spreadRadius: 1,
                    )
                  ],
                ),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: const [
                          Text(
                            "The Visit & Tour",
                            style: TextStyle(color: Colors.grey, fontSize: 14),
                          ),
                          Icon(Iconsax.trend_up, color: Colors.green, size: 18),
                        ],
                      ),
                      const SizedBox(height: 16),
                      weeklySummary(model.weekData),
                      // const SizedBox(height: 16),
                      // weeklyBarChart(model.weekData),
                    ]),
              ),
              const SizedBox(height: 24),

              /// ===== MONTH SUMMARY =====
              // Text(
              //   "${model.selectedPeriod} Summary",
              //   style: const TextStyle(
              //     fontSize: 18,
              //     fontWeight: FontWeight.bold,
              //   ),
              // ),

              Container(
                height: 52,
                width: 220,

                decoration: BoxDecoration(
                  color: Colors.white,

                  borderRadius: BorderRadius.circular(18),

                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],

                  border: Border.all(
                    color: const Color(0xFFE5E7EB),
                    width: 1,
                  ),
                ),

                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                  ),

                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(

                      value: model.selectedPeriod,

                      isExpanded: true,

                      borderRadius: BorderRadius.circular(18),

                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 26,
                        color: Color(0xFF6366F1),
                      ),

                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),

                      items: const [

                        DropdownMenuItem(
                          value: "Daily",
                          child: Text("Daily"),
                        ),

                        DropdownMenuItem(
                          value: "Monthly",
                          child: Text("Monthly"),
                        ),

                        DropdownMenuItem(
                          value: "Yearly",
                          child: Text("Yearly"),
                        ),

                        DropdownMenuItem(
                          value: "Custom Range",
                          child: Row(
                            children: [
                              Icon(
                                Icons.calendar_month,
                                size: 18,
                              ),
                              SizedBox(width: 8),
                              Text("Custom Range"),
                            ],
                          ),
                        ),
                      ],

                      onChanged: (value) async {

                        if (value == null) return;

                        if (value == "Custom Range") {

                          await model.openCustomRangePicker(
                            context,
                          );

                        } else {

                          await model.changePeriod(
                            value,
                          );
                        }
                      },
                    ),
                  ),
                ),
              ),
              if (model.selectedPeriod == "Custom Range" &&
                  model.selectedRange != null)

                Padding(
                  padding: const EdgeInsets.only(top: 10),

                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),

                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(12),
                    ),

                    child: Text(
                      "${DateFormat('dd MMM yyyy').format(model.selectedRange!.start)}"
                          " → "
                          "${DateFormat('dd MMM yyyy').format(model.selectedRange!.end)}",

                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF4338CA),
                      ),
                    ),
                  ),
                ),

              // SizedBox(
              //   height: 300,
              //   child: Column(
              //     children: [
              //
              //       // ✅ HEADER (Horizontal scroll only)
              //       SingleChildScrollView(
              //         scrollDirection: Axis.horizontal,
              //         controller: _leaderboardHorizontal,
              //         child: DataTable(
              //           columns: const [
              //             DataColumn(label: Text("Trend")),
              //             DataColumn(label: Text("Sales Person")),
              //             DataColumn(label: Text("Sales")),
              //           ],
              //           rows: const [], // ❗ EMPTY
              //         ),
              //       ),
              //
              //       // ✅ BODY (Vertical + Horizontal)
              //       Expanded(
              //         child: Scrollbar(
              //           thumbVisibility: true,
              //           child: SingleChildScrollView(
              //             controller: _leaderboardVertical,
              //             scrollDirection: Axis.vertical,
              //             child: SingleChildScrollView(
              //               controller: _leaderboardHorizontal, // 🔥 SAME controller
              //               scrollDirection: Axis.horizontal,
              //               child: DataTable(
              //                 columns: const [
              //                   DataColumn(label: Text("")),
              //                   DataColumn(label: Text("")),
              //                   DataColumn(label: Text("")),
              //                 ],
              //                 rows: (model.dashboard.leaderboard ?? [])
              //                     .map((e) => DataRow(
              //                   cells: [
              //                     // SAME YOUR EXISTING CELLS (NO CHANGE)
              //                     DataCell(Container(
              //                       padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              //                       decoration: BoxDecoration(
              //                         color: e.trend == "up"
              //                             ? Colors.green.withOpacity(0.1)
              //                             : e.trend == "down"
              //                             ? Colors.red.withOpacity(0.1)
              //                             : Colors.grey.withOpacity(0.1),
              //                         borderRadius: BorderRadius.circular(6),
              //                       ),
              //                       child: Row(
              //                         mainAxisSize: MainAxisSize.min,
              //                         children: [
              //                           Text(
              //                             "${e.percentage?.toStringAsFixed(0) ?? 0}%",
              //                             style: TextStyle(
              //                               color: e.trend == "up"
              //                                   ? Colors.green
              //                                   : e.trend == "down"
              //                                   ? Colors.red
              //                                   : Colors.grey,
              //                               fontWeight: FontWeight.bold,
              //                               fontSize: 13,
              //                             ),
              //                           ),
              //                           const SizedBox(width: 4),
              //                           Icon(
              //                             e.trend == "up"
              //                                 ? Icons.arrow_upward
              //                                 : e.trend == "down"
              //                                 ? Icons.arrow_downward
              //                                 : Icons.remove,
              //                             size: 16,
              //                             color: e.trend == "up"
              //                                 ? Colors.green
              //                                 : e.trend == "down"
              //                                 ? Colors.red
              //                                 : Colors.grey,
              //                           ),
              //                         ],
              //                       ),
              //                     ),
              //                     ), // paste your trend container
              //                     DataCell(Column(
              //                       crossAxisAlignment: CrossAxisAlignment.start,
              //                       mainAxisAlignment: MainAxisAlignment.center,
              //                       children: [
              //                         Text(
              //                           e.salesPerson,
              //                           style: const TextStyle(
              //                             fontWeight: FontWeight.w600,
              //                             fontSize: 13,
              //                           ),
              //                         ),
              //                         const SizedBox(height: 2),
              //                         Text(
              //                           "O: ${e.orders}   V: ${e.visits}",
              //                           style: TextStyle(
              //                             fontSize: 9,
              //                             color: Colors.grey.shade600,
              //                           ),
              //                         ),
              //                       ],
              //                     ),), // paste your sales person column
              //                     DataCell(Text(e.totalSales.toStringAsFixed(0))),
              //                   ],
              //                 ))
              //                     .toList(),
              //               ),
              //             ),
              //           ),
              //         ),
              //       ),
              //     ],
              //   ),
              // ),

              // const SizedBox(height: 16),
              //
              // SizedBox(
              //   height: 300,
              //   child: Column(
              //     children: [
              //
              //       // ✅ HEADER
              //       SingleChildScrollView(
              //         scrollDirection: Axis.horizontal,
              //         controller: _territoryHorizontal,
              //         child: DataTable(
              //           columns: const [
              //             DataColumn(label: Text("Territory")),
              //             DataColumn(label: Text("New")),
              //             DataColumn(label: Text("Converted")),
              //             DataColumn(label: Text("Leads")),
              //           ],
              //           rows: const [],
              //         ),
              //       ),
              //
              //       // ✅ BODY
              //       Expanded(
              //         child: Scrollbar(
              //           thumbVisibility: true,
              //           child: SingleChildScrollView(
              //             controller: _territoryVertical,
              //             scrollDirection: Axis.vertical,
              //             child: SingleChildScrollView(
              //               controller: _territoryHorizontal, // 🔥 SAME controller
              //               scrollDirection: Axis.horizontal,
              //               child: DataTable(
              //                 columns: const [
              //                   DataColumn(label: Text("")),
              //                   DataColumn(label: Text("")),
              //                   DataColumn(label: Text("")),
              //                   DataColumn(label: Text("")),
              //                 ],
              //                 rows: (model.dashboard.territory ?? [])
              //                     .map((e) => DataRow(
              //                   cells: [
              //                     DataCell(
              //                       Container(
              //                         alignment: Alignment.center,
              //                         child: Text(e.territory),
              //                       ),
              //                     ),
              //                     DataCell(
              //                       Container(
              //                         alignment: Alignment.center,
              //                         child: Text(e.newCustomers.toString()),
              //                       ),
              //                     ),
              //                     DataCell(
              //                       Container(
              //                         alignment: Alignment.center,
              //                         child: Text(e.converted.toString()),
              //                       ),
              //                     ),
              //                     DataCell(
              //                       Container(
              //                         alignment: Alignment.center,
              //                         child: Text(e.leads.toString()),
              //                       ),
              //                     ),
              //                   ],
              //                 ))
              //                     .toList(),
              //               ),
              //             ),
              //           ),
              //         ),
              //       ),
              //     ],
              //   ),
              // ),
              //
              //
              //
              //
              //
              //
              const SizedBox(height: 16),

              // _buildSectionCard(
              //   title: "Sales Leaderboard",
              //   onViewAll: () => Navigator.pushNamed(
              //     context,
              //     Routes.leaderboardScreen,
              //     arguments: model.selectedPeriod,
              //   ),
              //   child: model.isBusy
              //       ? const Center(child: CircularProgressIndicator())
              //       : (model.dashboard.leaderboard ?? []).isEmpty
              //       ? const Center(child: Text("No data available"))
              //       : LayoutBuilder(
              //     builder: (context, constraints) {
              //       final isTablet = constraints.maxWidth > 600;
              //
              //       return SizedBox(
              //         height: 320,
              //         child: Scrollbar(
              //           thumbVisibility: false,
              //           child: SingleChildScrollView(
              //             scrollDirection: Axis.vertical,
              //             child: SingleChildScrollView(
              //               scrollDirection: Axis.horizontal,
              //               child: ConstrainedBox(
              //                 constraints:
              //                 BoxConstraints(minWidth: constraints.maxWidth),
              //                 child: DataTable(
              //                   columnSpacing: isTablet ? 40 : 20,
              //                   dataRowMinHeight: isTablet ? 70 : 54,
              //                   dataRowMaxHeight: isTablet ? 80 : 60,
              //                   headingRowHeight: isTablet ? 60 : 48,
              //
              //                   headingTextStyle: TextStyle(
              //                     fontSize: isTablet ? 16 : 14,
              //                     fontWeight: FontWeight.w600,
              //                     color: Colors.black,
              //                   ),
              //                   dataTextStyle: TextStyle(
              //                     fontSize: isTablet ? 14 : 13,
              //                     color: Colors.black87,
              //                   ),
              //                   headingRowColor:
              //                   MaterialStateProperty.all(Colors.grey.shade100),
              //
              //                   // columns: const [
              //                   //   DataColumn(label: Text("Trend")),
              //                   //   DataColumn(label: Text("Sales Person")),
              //                   //   DataColumn(label: Text("Sales")),
              //                   // ],
              //
              //                   columns: [
              //                     const DataColumn(label: Text("Rank")),
              //
              //                     const DataColumn(label: Text("Sales Person")),
              //
              //                     if (model.selectedPeriod == "Daily")
              //                       const DataColumn(label: Text("Yesterday")),
              //
              //                     if (model.selectedPeriod == "Monthly")
              //                       const DataColumn(label: Text("Last Month")),
              //
              //                     if (model.selectedPeriod == "Yearly")
              //                       const DataColumn(label: Text("Last Year")),
              //
              //                     if (model.selectedPeriod == "Daily")
              //                       const DataColumn(label: Text("Today")),
              //
              //                     if (model.selectedPeriod == "Monthly")
              //                       const DataColumn(label: Text("Current Month")),
              //
              //                     if (model.selectedPeriod == "Yearly")
              //                       const DataColumn(label: Text("Current Year")),
              //
              //                     const DataColumn(label: Text("Growth")),
              //
              //                     const DataColumn(label: Text("Status")),
              //                   ],
              //
              //                   rows: (model.dashboard.leaderboard ?? [])
              //                       .map(
              //                           (e) => DataRow(
              //
              //                           color: MaterialStateProperty.resolveWith<Color?>(
              //                                 (Set<MaterialState> states) {
              //
              //                               if ((e.percentage ?? 0) > 25) {
              //                                 return Colors.green.withOpacity(0.06);
              //                               }
              //
              //                               if ((e.percentage ?? 0) >= 0) {
              //                                 return Colors.orange.withOpacity(0.05);
              //                               }
              //
              //                               return Colors.red.withOpacity(0.05);
              //                             },
              //                           ),
              //
              //                           cells: [
              //                     // DataCell(
              //                     //   Container(
              //                     //     padding: const EdgeInsets.symmetric(
              //                     //         horizontal: 10, vertical: 6),
              //                     //     decoration: BoxDecoration(
              //                     //       color: e.trend == "up"
              //                     //           ? Colors.green.withOpacity(0.1)
              //                     //           : e.trend == "down"
              //                     //           ? Colors.red.withOpacity(0.1)
              //                     //           : Colors.grey.withOpacity(0.1),
              //                     //       borderRadius:
              //                     //       BorderRadius.circular(6),
              //                     //     ),
              //                     //     child: Row(
              //                     //       mainAxisSize: MainAxisSize.min,
              //                     //       children: [
              //                     //         Text(
              //                     //           "${e.percentage?.toStringAsFixed(0) ?? 0}%",
              //                     //           style: TextStyle(
              //                     //             color: e.trend == "up"
              //                     //                 ? Colors.green
              //                     //                 : e.trend == "down"
              //                     //                 ? Colors.red
              //                     //                 : Colors.grey,
              //                     //             fontWeight: FontWeight.bold,
              //                     //             fontSize: isTablet ? 14 : 13,
              //                     //           ),
              //                     //         ),
              //                     //         const SizedBox(width: 4),
              //                     //         Icon(
              //                     //           e.trend == "up"
              //                     //               ? Icons.arrow_upward
              //                     //               : e.trend == "down"
              //                     //               ? Icons.arrow_downward
              //                     //               : Icons.remove,
              //                     //           size: isTablet ? 18 : 16,
              //                     //           color: e.trend == "up"
              //                     //               ? Colors.green
              //                     //               : e.trend == "down"
              //                     //               ? Colors.red
              //                     //               : Colors.grey,
              //                     //         ),
              //                     //       ],
              //                     //     ),
              //                     //   ),
              //                     // ),
              //
              //
              //                     DataCell(
              //                       Container(
              //                         width: 34,
              //                         height: 34,
              //
              //                         alignment: Alignment.center,
              //
              //                         decoration: BoxDecoration(
              //                           color: e.rank == 1
              //                               ? Colors.amber.shade100
              //                               : e.rank == 2
              //                               ? Colors.grey.shade300
              //                               : e.rank == 3
              //                               ? Colors.orange.shade100
              //                               : Colors.blue.shade50,
              //
              //                           borderRadius: BorderRadius.circular(10),
              //                         ),
              //
              //                         child: Text(
              //                           e.rank.toString(),
              //
              //                           style: TextStyle(
              //                             fontWeight: FontWeight.bold,
              //
              //                             color: e.rank == 1
              //                                 ? Colors.orange
              //                                 : e.rank == 2
              //                                 ? Colors.black87
              //                                 : e.rank == 3
              //                                 ? Colors.deepOrange
              //                                 : Colors.blue,
              //                           ),
              //                         ),
              //                       ),
              //                     ),
              //                     DataCell(
              //                       Row(
              //                         children: [
              //
              //                           CircleAvatar(
              //                             radius: 18,
              //
              //                             backgroundColor: Colors.blue.shade100,
              //
              //                             child: Text(
              //                               e.salesPerson.isNotEmpty
              //                                   ? e.salesPerson[0].toUpperCase()
              //                                   : "?",
              //
              //                               style: const TextStyle(
              //                                 fontWeight: FontWeight.bold,
              //                                 color: Colors.black,
              //                               ),
              //                             ),
              //                           ),
              //
              //                           const SizedBox(width: 10),
              //
              //                           Column(
              //                             crossAxisAlignment: CrossAxisAlignment.start,
              //                             mainAxisAlignment: MainAxisAlignment.center,
              //
              //                             children: [
              //
              //                               Text(
              //                                 e.salesPerson,
              //
              //                                 style: TextStyle(
              //                                   fontWeight: FontWeight.w600,
              //                                   fontSize: isTablet ? 15 : 13,
              //                                 ),
              //                               ),
              //
              //                               const SizedBox(height: 2),
              //
              //                               Text(
              //                                 "O: ${e.orders}   V: ${e.visits}",
              //
              //                                 style: TextStyle(
              //                                   fontSize: isTablet ? 12 : 10,
              //                                   color: Colors.black54,
              //                                 ),
              //                               ),
              //                             ],
              //                           ),
              //                         ],
              //                       ),
              //                     ),
              //                     // DataCell(
              //                     //     Text(e.totalSales.toStringAsFixed(0))),
              //
              //
              //
              //
              //                     if (model.selectedPeriod == "Daily")
              //                       DataCell(
              //                   Text(
              //                       NumberFormat.compact().format(
              //                       e.fullLastDaySales ?? 0,
              //                         ),
              //                   ),
              //                       ),
              //
              //                     if (model.selectedPeriod == "Monthly")
              //                       DataCell(
              //                       Text(
              //                       NumberFormat.compact().format(
              //                         e.fullLastMonthSales ?? 0,
              //                         ),
              //                       ),
              //                       ),
              //
              //                     if (model.selectedPeriod == "Yearly")
              //                       DataCell(
              //                       Text(
              //                         NumberFormat.compact().format(
              //                         e.fullLastYearSales ?? 0,
              //                         ),
              //                       ),
              //                       ),
              //
              //                     if (model.selectedPeriod == "Daily")
              //                       DataCell(
              //                         Text(
              //                           NumberFormat.compact().format(
              //                             e.currentDaySales ?? 0,
              //                           ),
              //                           style: const TextStyle(
              //                             fontWeight: FontWeight.bold,
              //                           ),
              //                         ),
              //                       ),
              //
              //                     if (model.selectedPeriod == "Monthly")
              //                       DataCell(
              //                         Text(
              //                           NumberFormat.compact().format(
              //                             e.currentMonthSales ?? 0,
              //                           ),
              //                           style: const TextStyle(
              //                             fontWeight: FontWeight.bold,
              //                           ),
              //                         ),
              //                       ),
              //
              //                     if (model.selectedPeriod == "Yearly")
              //                       DataCell(
              //                         Text(
              //                           NumberFormat.compact().format(
              //                             e.currentYearSales ?? 0,
              //                           ),
              //                           style: const TextStyle(
              //                             fontWeight: FontWeight.bold,
              //                           ),
              //                         ),
              //                       ),
              //
              //                     DataCell(
              //                       Container(
              //                         padding: const EdgeInsets.symmetric(
              //                           horizontal: 12,
              //                           vertical: 8,
              //                         ),
              //                         decoration: BoxDecoration(
              //                           color: (e.percentage ?? 0) > 25
              //                               ? Colors.green.withOpacity(0.1)
              //                               : (e.percentage ?? 0) >= 0
              //                               ? Colors.orange.withOpacity(0.1)
              //                               : Colors.red.withOpacity(0.1),
              //
              //                           borderRadius: BorderRadius.circular(10),
              //                         ),
              //
              //                         child: Row(
              //                           mainAxisSize: MainAxisSize.min,
              //
              //                           children: [
              //
              //                             Icon(
              //                               (e.percentage ?? 0) >= 0
              //                                   ? Icons.arrow_upward
              //                                   : Icons.arrow_downward,
              //
              //                               size: 16,
              //
              //                               color: (e.percentage ?? 0) > 25
              //                                   ? Colors.green
              //                                   : (e.percentage ?? 0) >= 0
              //                                   ? Colors.orange
              //                                   : Colors.red,
              //                             ),
              //
              //                             const SizedBox(width: 4),
              //
              //                             Text(
              //                               "${e.percentage?.toStringAsFixed(1) ?? 0}%",
              //
              //                               style: TextStyle(
              //                                 fontWeight: FontWeight.bold,
              //
              //                                 color: (e.percentage ?? 0) > 25
              //                                     ? Colors.green
              //                                     : (e.percentage ?? 0) >= 0
              //                                     ? Colors.orange
              //                                     : Colors.red,
              //                               ),
              //                             ),
              //                           ],
              //                         ),
              //                       ),
              //                     ),
              //                     DataCell(
              //                       Container(
              //                         padding: const EdgeInsets.symmetric(
              //                           horizontal: 10,
              //                           vertical: 7,
              //                         ),
              //                         decoration: BoxDecoration(
              //                           color: (e.percentage ?? 0) > 25
              //                               ? Colors.green.withOpacity(0.15)
              //                               : (e.percentage ?? 0) >= 0
              //                               ? Colors.orange.withOpacity(0.15)
              //                               : Colors.red.withOpacity(0.15),
              //                           borderRadius: BorderRadius.circular(8),
              //                         ),
              //                         child: Text(
              //                           (e.percentage ?? 0) > 25
              //                               ? "HIGH"
              //                               : (e.percentage ?? 0) >= 0
              //                               ? "NEUTRAL"
              //                               : "LOW",
              //                           style: TextStyle(
              //                             fontWeight: FontWeight.bold,
              //                             color: (e.percentage ?? 0) > 25
              //                                 ? Colors.green
              //                                 : (e.percentage ?? 0) >= 0
              //                                 ? Colors.orange
              //                                 : Colors.red,
              //                           ),
              //                         ),
              //                       ),
              //                     ),
              //                   ]))
              //                       .toList(),
              //                 ),
              //               ),
              //             ),
              //           ),
              //         ),
              //       );
              //     },
              //   ),
              // ),


              SalesLeaderboardCard(
                entries: model.dashboard.leaderboard ?? [],
                selectedPeriod: model.selectedPeriod,
                isBusy: model.isBusy,

                onViewAll: () => Navigator.pushNamed(
                  context,
                  Routes.leaderboardScreen,
                  arguments: model.selectedPeriod,
                ),
              ),

              const SizedBox(height: 16),

              const SizedBox(height: 16),

              // _buildSectionCard(
              //   title: "Territory Summary",
              //
              //   onViewAll: () => Navigator.pushNamed(
              //     context,
              //     Routes.territorySummaryScreen,
              //     arguments: model.selectedPeriod,
              //   ),
              //
              //   child: model.isBusy
              //
              //       ? const Center(
              //     child: CircularProgressIndicator(),
              //   )
              //
              //       : (model.dashboard.territory ?? []).isEmpty
              //
              //       ? const Center(
              //     child: Text("No data available"),
              //   )
              //
              //   :SizedBox(
              //
              //     height: 320,
              //
              //     child: Scrollbar(
              //
              //       thumbVisibility: true,
              //
              //       child: SingleChildScrollView(
              //
              //         scrollDirection: Axis.horizontal,
              //
              //         child: SingleChildScrollView(
              //
              //           scrollDirection: Axis.vertical,
              //
              //           child: DataTable(
              //
              //             columnSpacing: 32,
              //
              //             headingRowHeight: 52,
              //
              //             dataRowMinHeight: 60,
              //
              //             dataRowMaxHeight: 70,
              //
              //             headingRowColor:
              //             MaterialStateProperty.all(
              //               Colors.grey.shade100,
              //             ),
              //
              //             columns: const [
              //
              //               DataColumn(
              //                 label: Text(
              //                   "Territory",
              //                   style: TextStyle(
              //                     fontWeight: FontWeight.bold,
              //                   ),
              //                 ),
              //               ),
              //
              //               DataColumn(
              //                 label: Text(
              //                   "New",
              //                   style: TextStyle(
              //                     fontWeight: FontWeight.bold,
              //                   ),
              //                 ),
              //               ),
              //
              //               DataColumn(
              //                 label: Text(
              //                   "Converted",
              //                   style: TextStyle(
              //                     fontWeight: FontWeight.bold,
              //                   ),
              //                 ),
              //               ),
              //
              //               DataColumn(
              //                 label: Text(
              //                   "Leads",
              //                   style: TextStyle(
              //                     fontWeight: FontWeight.bold,
              //                   ),
              //                 ),
              //               ),
              //             ],
              //
              //             rows:
              //
              //             (model.dashboard.territory ?? [])
              //
              //                 .asMap()
              //
              //                 .entries
              //
              //                 .map((entry) {
              //
              //               final index = entry.key;
              //
              //               final e = entry.value;
              //
              //               final colors = [
              //                 Colors.deepPurple,
              //                 Colors.green,
              //                 Colors.orange,
              //                 Colors.blue,
              //                 Colors.pink,
              //                 Colors.teal,
              //               ];
              //
              //               final color =
              //               colors[index % colors.length];
              //
              //               return DataRow(
              //
              //                 cells: [
              //
              //                   DataCell(
              //
              //                     Row(
              //
              //                       children: [
              //
              //                         CircleAvatar(
              //                           radius: 18,
              //
              //                           backgroundColor:
              //                           color.withOpacity(0.15),
              //
              //                           child: Text(
              //
              //                             e.territory.isNotEmpty
              //                                 ? e.territory[0]
              //                                 .toUpperCase()
              //                                 : "?",
              //
              //                             style: TextStyle(
              //                               color: color,
              //                               fontWeight:
              //                               FontWeight.bold,
              //                             ),
              //                           ),
              //                         ),
              //
              //                         const SizedBox(width: 10),
              //
              //                         Text(
              //                           e.territory,
              //                         ),
              //                       ],
              //                     ),
              //                   ),
              //
              //                   DataCell(
              //
              //                     Text(
              //                       e.newCustomers.toString(),
              //
              //                       style: const TextStyle(
              //                         fontWeight:
              //                         FontWeight.bold,
              //                         color: Colors.blue,
              //                       ),
              //                     ),
              //                   ),
              //
              //                   DataCell(
              //
              //                     Text(
              //                       e.converted.toString(),
              //
              //                       style: const TextStyle(
              //                         fontWeight:
              //                         FontWeight.bold,
              //                         color: Colors.green,
              //                       ),
              //                     ),
              //                   ),
              //
              //                   DataCell(
              //
              //                     Text(
              //                       e.leads.toString(),
              //
              //                       style: const TextStyle(
              //                         fontWeight:
              //                         FontWeight.bold,
              //                         color: Colors.deepPurple,
              //                       ),
              //                     ),
              //                   ),
              //                 ],
              //               );
              //             })
              //
              //                 .toList(),
              //           ),
              //         ),
              //       ),
              //     ),
              //   ),
              // ),

              TerritorySummaryCard(
                entries: model.dashboard.territory ?? [],
                isBusy: model.isBusy,

                onViewAll: () => Navigator.pushNamed(
                  context,
                  Routes.territorySummaryScreen,
                  arguments: model.selectedPeriod,
                ),
              ),

              const SizedBox(height: 12),

              SizedBox(
                height: 100,

                child: ListView.builder(

                  scrollDirection: Axis.horizontal,

                  itemCount: 6,

                  itemBuilder: (context, index) {

                    final summaries = [

                      {
                        "title": "Visits",
                        "value": model.dashboard.summary?.visit?.total ?? 0,
                        "icon": Icons.location_on,
                        "color": Colors.blue,
                      },

                      {
                        "title": "Attendance",
                        "value": model.dashboard.summary?.attendance?.total ?? 0,
                        "icon": Icons.how_to_reg,
                        "color": Colors.green,
                      },

                      {
                        "title": "Leaves",
                        "value": model.dashboard.summary?.leave?.total ?? 0,
                        "icon": Icons.beach_access,
                        "color": Colors.orange,
                      },

                      {
                        "title": "Orders",
                        "value": model.dashboard.summary?.orders?.total ?? 0,
                        "icon": Icons.shopping_cart,
                        "color": Colors.purple,
                      },

                      {
                        "title": "Leads",
                        "value": model.dashboard.summary?.leads?.total ?? 0,
                        "icon": Icons.leaderboard,
                        "color": Colors.redAccent,
                      },

                      {
                        "title": "Tours",
                        "value": model.dashboard.summary?.tours?.total ?? 0,
                        "icon": Icons.location_on_outlined,
                        "color": Colors.orangeAccent,
                      }

                    ];

                    final summary = summaries[index];

                    return Padding(

                      padding: const EdgeInsets.only(right: 8),

                      child: SizedBox(

                        width: 120,

                        child: MonthSummary(

                          title: summary["title"]?.toString() ?? "",

                          value: int.tryParse(
                            summary["value"].toString(),
                          ) ?? 0,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],


          ],
    ],
        ]),
      ),
    );
  }

  Widget _officeEmployeeGrid(BuildContext context, HomeViewModel model) {
    final actions = <Widget>[];

    void addAction({
      required String doctype,
      required String label,
      required IconData icon,
      required VoidCallback onTap,
    }) {
      if (!model.isFormAvailableForDocType(doctype)) return;

      actions.add(
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 26, color: const Color(0xFF2563EB)),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    void openScreen(WidgetBuilder builder) {
      Navigator.of(context).push(MaterialPageRoute(builder: builder));
    }

    addAction(
      doctype: 'Attendance',
      label: 'Attendance',
      icon: Iconsax.calendar,
      onTap: () => openScreen((_) => AttendanceScreen()),
    );
    addAction(
      doctype: 'Leave Application',
      label: 'Leaves',
      icon: Iconsax.briefcase,
      onTap: () {
        Navigator.pushNamed(context, Routes.listLeaveScreen);
      },
    );
    addAction(
      doctype: 'Attendance Request',
      label: 'Attendance Request',
      icon: Iconsax.document_text,
      onTap: () => openScreen((_) => AttendanceRequestScreen()),
    );
    addAction(
      doctype: 'Compensatory Leave Request',
      label: 'Comp Off',
      icon: Iconsax.receipt_add,
      onTap: () => openScreen((_) => ListCompOffView()),
    );
    addAction(
      doctype: 'Holiday List',
      label: 'Holidays',
      icon: Iconsax.calendar_search5,
      onTap: () => openScreen((_) => HolidayScreen()),
    );
    // addAction(
    //   doctype: 'Employee',
    //   label: 'Profile',
    //   icon: Iconsax.personalcard,
    //   onTap: () => openScreen((_) => ProfileScreen()),
    // );

    if (actions.isEmpty) return const SizedBox.shrink();

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      mainAxisExtent: 120,
      children: actions,
    );
  }

  void _showError(BuildContext c, String msg) {
    ScaffoldMessenger.of(c).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.redAccent));
  }

  Widget weeklyBarChart(List<SalesPerson> data) {
    if (data.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(
          child: Text(
            "No data for this week",
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    final maxY = data
        .map((e) => (e.visitCount ?? 0) + (e.tourCount ?? 0))
        .fold<int>(0, (prev, el) => el > prev ? el : prev)
        .toDouble() +
        1;

    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          barTouchData: BarTouchData(enabled: true),
          gridData: FlGridData(show: true, horizontalInterval: 1),
          borderData: FlBorderData(show: false),
          barGroups: data.asMap().entries.map((e) {
            final day = DateTime.parse(e.value.date!).weekday;

            return BarChartGroupData(
              x: day,
              barsSpace: 6,
              barRods: [
                BarChartRodData(
                  toY: (e.value.visitCount ?? 0).toDouble(),
                  width: 7,
                  color: Colors.blue.shade400,
                  borderRadius: BorderRadius.circular(4),
                ),
                BarChartRodData(
                  toY: (e.value.tourCount ?? 0).toDouble(),
                  width: 7,
                  color: Colors.blue.shade100,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            );
          }).toList(),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                getTitlesWidget: (value, meta) => Text(
                  value.toInt().toString(),
                  style: const TextStyle(fontSize: 10),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  const days = [
                    "",
                    "Mon",
                    "Tue",
                    "Wed",
                    "Thu",
                    "Fri",
                    "Sat",
                    "Sun"
                  ];
                  return Text(
                    days[value.toInt()],
                    style: const TextStyle(fontSize: 10),
                  );
                },
              ),
            ),
            topTitles:
            const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
            const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
        ),
      ),
    );
  }


  Widget _buildTerritoryStat({
    required String title,
    required String value,
    required Color color,
  }) {

    return Column(
      children: [

        Text(
          value,

          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),

        const SizedBox(height: 4),

        Text(
          title,

          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 11,
          ),
        ),
      ],
    );
  }





  Widget weeklySummary(List<SalesPerson> data) {
    final totalVisits =
    data.fold<int>(0, (sum, e) => sum + ((e.visitCount ?? 0) as int));
    final totalTours = data.fold<int>(0, (sum, e) => sum + (e.tourCount ?? 0));

    return Row(
      children: [
        _summaryCard(
          title: "Visits",
          value: totalVisits.toString(),
          color: Colors.blue.shade400,
        ),
        const SizedBox(width: 12),
        _summaryCard(
          title: "Tours",
          value: totalTours.toString(),
          color: Colors.blue.shade100,
        ),
      ],
    );
  }

  Widget _summaryCard({
    required String title,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withOpacity(.12),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style:
                const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            Text(value,
                style:
                const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }





  Widget _buildSectionCard({
    required String title,
    required Widget child,
    required VoidCallback onViewAll,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// HEADER
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
              // TextButton(
              //   onPressed: onViewAll,
              //   child: const Text("View All →"),
              // )
            ],
          ),

          const SizedBox(height: 8),

          /// CONTENT
          child,
        ],
      ),
    );
  }




}


// ─────────────────────────────────────────────
//  SALES LEADERBOARD CARD
// ─────────────────────────────────────────────
class CommissionDashboardCard extends StatelessWidget {
  final HomeViewModel model;

  const CommissionDashboardCard({
    super.key,
    required this.model,
  });

  static const Color _primary = Color(0xFF2563EB);
  static const Color _primaryDark = Color(0xFF1D4ED8);
  static const Color _green = Color(0xFF059669);
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF0F172A);
  static const Color _textSecondary = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);

  @override
  Widget build(BuildContext context) {
    final data = model.commissionDashboard;

    if (data == null) {
      return _buildUnavailableState();
    }

    final summary = data.summary;

    if (summary == null) {
      return _buildUnavailableState();
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: Container(
        key: ValueKey(
          '${data.selectedSalesPerson?.name}-'
              '${data.period?.monthValue}',
        ),
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.045),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context, data),

                  if (data.isSalesManager) ...[
                    const SizedBox(height: 12),
                    _buildSalesPersonDropdown(data),
                  ],

                  const SizedBox(height: 14),
                  _buildSummary(summary, data.currency),

                  const SizedBox(height: 14),
                  _buildProgress(summary),

                  const SizedBox(height: 16),

                  if (data.milestones.isNotEmpty)
                    _CommissionMilestoneFlow(
                      milestones: data.milestones,
                      currency: data.currency,
                      achievementPercent: summary.achievementPercent,
                    )
                  else
                    const _CommissionMilestoneEmpty(),

                  if (data.nextGoal != null) ...[
                    const SizedBox(height: 14),
                    _CommissionNextGoalCard(
                      goal: data.nextGoal!,
                      currency: data.currency,
                    ),
                  ],

                  // HOME CLEANUP: Customer commission opportunities and
                  // weekly performance moved to the Analytics module.
                  // Restore the calls below if these sections are needed
                  // on Home again.
                  // const SizedBox(height: 16),
                  // _buildCustomerCommissionOpportunities(
                  //   data,
                  //   data.currency,
                  // ),
                  // const SizedBox(height: 16),
                  // _buildWeeklyHeader(),
                  // const SizedBox(height: 8),
                  // _buildWeeks(
                  //   data.weeks,
                  //   data.currency,
                  // ),

                  const SizedBox(height: 10),
                  _buildCommissionTotal(
                    summary,
                    data.currency,
                  ),
                ],
              ),
            ),

            if (model.commissionLoading)
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    color: Colors.white.withOpacity(0.72),
                    alignment: Alignment.center,
                    child: const SizedBox(
                      height: 28,
                      width: 28,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: _primary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
      BuildContext context,
      CommissionDashboard data,
      ) {
    final monthLabel = data.period?.month ??
        DateFormat('MMMM yyyy').format(
          model.selectedCommissionMonth,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title always stays in one horizontal row.
        Row(
          children: [
            Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.bar_chart_rounded,
                color: _primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Sales Target & Commission',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Subtitle and month selector use a separate row.
        Row(
          children: [
            const Expanded(
              child: Text(
                'Monthly sales performance',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: model.commissionLoading
                    ? null
                    : () => _selectMonth(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_month_outlined,
                        size: 15,
                        color: _primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        monthLabel,
                        style: const TextStyle(
                          color: _textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: _textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _selectMonth(BuildContext context) async {
    final selectedMonth = await showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return _CommissionMonthPicker(
          initialMonth: model.selectedCommissionMonth,
          firstYear: 2020,
          lastYear: DateTime.now().year + 1,
        );
      },
    );

    if (selectedMonth == null) {
      return;
    }

    await model.changeCommissionMonth(
      DateTime(
        selectedMonth.year,
        selectedMonth.month,
        1,
      ),
    );
  }

  Widget _buildSalesPersonDropdown(
      CommissionDashboard data,
      ) {
    final people = data.salesPersons;

    if (people.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: const Color(0xFFFDE68A),
          ),
        ),
        child: const Text(
          'No Sales Persons are available for your company.',
          style: TextStyle(
            color: Color(0xFF92400E),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }

    final selectedName =
    people.any(
          (person) =>
      person.name ==
          model.selectedCommissionSalesPerson,
    )
        ? model.selectedCommissionSalesPerson
        : null;

    return DropdownButtonFormField<String>(
      value: selectedName,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Sales Person',
        prefixIcon: const Icon(
          Icons.person_search_outlined,
          size: 20,
          color: _primary,
        ),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: _border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(
            color: _primary,
            width: 1.4,
          ),
        ),
      ),
      items: people.map((person) {
        return DropdownMenuItem<String>(
          value: person.name,
          child: Text(
            person.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      }).toList(),
      onChanged: model.commissionLoading
          ? null
          : model.changeCommissionSalesPerson,
    );
  }

  Widget _buildSummary(
      CommissionSummary summary,
      String currency,
      ) {
    return Row(
      children: [
        Expanded(
          child: _CommissionMetric(
            label: 'Monthly Target',
            value: _money(
              summary.monthlyTarget,
              currency,
            ),
            color: _textPrimary,
          ),
        ),
        _verticalDivider(),
        Expanded(
          child: _CommissionMetric(
            label: 'Total Sales',
            value: _money(
              summary.totalSales,
              currency,
            ),
            color: _primary,
          ),
        ),
        _verticalDivider(),
        Expanded(
          child: _CommissionMetric(
            label: 'Achievement',
            value:
            '${summary.achievementPercent.toStringAsFixed(1)}%',
            color: summary.targetAchieved
                ? _green
                : _orange,
          ),
        ),
      ],
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 1,
      height: 42,
      color: _border,
    );
  }

  Widget _buildProgress(CommissionSummary summary) {
    final progress = summary.progress;

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 9,
            backgroundColor: const Color(0xFFE8EEF7),
            valueColor: const AlwaysStoppedAnimation<Color>(
              _primary,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text(
              summary.targetAchieved
                  ? 'Monthly target achieved'
                  : '${_compactMoney(summary.targetRemaining)} remaining',
              style: TextStyle(
                color: summary.targetAchieved
                    ? _green
                    : _textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Text(
              '${summary.achievementPercent.toStringAsFixed(1)}%',
              style: const TextStyle(
                color: _primaryDark,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCustomerCommissionOpportunities(
      CommissionDashboard data,
      String currency,
      ) {
    final opportunities = data.customerOpportunities;
    final selectedPerson =
        data.selectedSalesPerson?.displayName ?? 'Sales Person';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFFFFBEB),
            Color(0xFFFFF7ED),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFFDE3A7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 36,
                width: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEDD5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  size: 21,
                  color: Color(0xFFF59E0B),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Customer Commission Opportunities',
                      maxLines: 2,
                      style: TextStyle(
                        color: _textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      data.isSalesManager
                          ? 'Showing opportunities for $selectedPerson'
                          : 'Do more sales and earn additional commission',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _textSecondary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              if (opportunities.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.8),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${opportunities.length}',
                    style: const TextStyle(
                      color: Color(0xFFD97706),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 11),

          if (opportunities.isEmpty)
            _buildCustomerOpportunityEmptyState(data)
          else
            ...opportunities.map(
                  (opportunity) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _buildCustomerOpportunityRow(
                  opportunity,
                  currency,
                ),
              ),
            ),
        ],
      ),
    );
  }


  Widget _buildCustomerOpportunityEmptyState(
      CommissionDashboard data,
      ) {
    final selectedPerson =
        data.selectedSalesPerson?.displayName ??
            'Selected salesperson';

    final title = data.isSalesManager
        ? 'No customer opportunities for $selectedPerson'
        : 'Unlock more customer commission';

    final message = data.isSalesManager
        ? '$selectedPerson has not yet made a qualifying sale '
        'to a new or reactivated customer this month.'
        : 'Create a new customer or reactivate an inactive '
        'customer, complete the required sales and earn '
        'additional commission.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.86),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFFDE7BA),
        ),
      ),
      child: Column(
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: const BoxDecoration(
              color: Color(0xFFFFF7E6),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.add_business_rounded,
              color: Color(0xFFF59E0B),
              size: 23,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _textPrimary,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _textSecondary,
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildOpportunitySuggestion(
                  icon: Icons.person_add_alt_1_rounded,
                  label: 'New Customer',
                  color: const Color(0xFF059669),
                  backgroundColor: const Color(0xFFECFDF5),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildOpportunitySuggestion(
                  icon: Icons.refresh_rounded,
                  label: 'Reactivate',
                  color: const Color(0xFFEA580C),
                  backgroundColor: const Color(0xFFFFF7ED),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOpportunitySuggestion({
    required IconData icon,
    required String label,
    required Color color,
    required Color backgroundColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 15,
            color: color,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerOpportunityRow(
      CustomerCommissionOpportunity opportunity,
      String currency,
      ) {
    final isNewCustomer = opportunity.isNewCustomer;

    final accentColor = isNewCustomer
        ? const Color(0xFF059669)
        : const Color(0xFFEA580C);

    final lightColor = isNewCustomer
        ? const Color(0xFFECFDF5)
        : const Color(0xFFFFF7ED);

    final displayDate = isNewCustomer
        ? opportunity.customerCreatedOn
        : opportunity.previousPurchaseDate;

    final dateLabel = isNewCustomer
        ? 'Created'
        : 'Last purchase';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: accentColor.withOpacity(0.14),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isNewCustomer
                          ? Icons.person_add_alt_1_rounded
                          : Icons.autorenew_rounded,
                      color: Colors.white,
                      size: 12,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      opportunity.typeLabel.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (opportunity.isEarned)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Earned',
                    style: TextStyle(
                      color: Color(0xFF15803D),
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 9),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: lightColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.storefront_rounded,
                  color: accentColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      opportunity.customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _textPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (displayDate != null &&
                        displayDate.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 11,
                            color: _textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '$dateLabel: '
                                  '${_formatOpportunityDate(displayDate)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _textSecondary,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${_money(opportunity.currentSales, currency)}'
                    ' / '
                    '${_money(
                  opportunity.minimumPurchaseAmount,
                  currency,
                )}',
                style: TextStyle(
                  color: accentColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),

          const SizedBox(height: 9),

          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: opportunity.progress,
              minHeight: 7,
              backgroundColor: const Color(0xFFE5E7EB),
              valueColor: AlwaysStoppedAnimation<Color>(
                accentColor,
              ),
            ),
          ),

          const SizedBox(height: 7),

          if (opportunity.isEarned)
            Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF059669),
                  size: 15,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    '${_money(
                      opportunity.commissionAmount,
                      currency,
                    )} commission achieved',
                    style: const TextStyle(
                      color: Color(0xFF047857),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            )
          else ...[
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: _money(
                      opportunity.remainingSales,
                      currency,
                    ),
                    style: TextStyle(
                      color: accentColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const TextSpan(
                    text: ' more sales to earn ',
                  ),
                  TextSpan(
                    text: _money(
                      opportunity.commissionAmount,
                      currency,
                    ),
                    style: TextStyle(
                      color: accentColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const TextSpan(
                    text: ' commission',
                  ),
                ],
              ),
              style: const TextStyle(
                color: _textSecondary,
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                height: 1.3,
              ),
            ),
            if (!opportunity.canStillEarn) ...[
              const SizedBox(height: 4),
              const Text(
                'The selected commission period has ended.',
                style: TextStyle(
                  color: Color(0xFFB91C1C),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildWeeklyHeader() {
    return const Row(
      children: [
        Icon(
          Icons.calendar_view_week_rounded,
          color: _primary,
          size: 20,
        ),
        SizedBox(width: 7),
        Text(
          'Weekly Sales Performance',
          style: TextStyle(
            color: _textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildWeeks(
      List<CommissionWeek> weeks,
      String currency,
      ) {
    if (weeks.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(11),
        ),
        child: const Text(
          'No weekly sales information is available.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _textSecondary,
            fontSize: 12,
          ),
        ),
      );
    }

    return Column(
      children: weeks.map((week) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: _CommissionWeekRow(
            week: week,
            currency: currency,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCommissionTotal(
      CommissionSummary summary,
      String currency,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 11,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFEFF6FF),
            Color(0xFFF0FDF4),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFDBEAFE),
        ),
      ),
      child: Row(
        children: [
          const Text(
            'Total Commission',
            style: TextStyle(
              color: _textPrimary,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          Text(
            _money(
              summary.totalCommission,
              currency,
            ),
            style: const TextStyle(
              color: _green,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnavailableState() {
    if (model.commissionLoading) {
      return Container(
        height: 130,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _border),
        ),
        child: const CircularProgressIndicator(
          strokeWidth: 2.5,
          color: _primary,
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFDC2626),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              model.commissionError ??
                  'Commission information is unavailable.',
              style: const TextStyle(
                color: _textSecondary,
                fontSize: 12,
              ),
            ),
          ),
          TextButton(
            onPressed: model.retryCommissionDashboard,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }


  static String _formatOpportunityDate(String value) {
    final date = DateTime.tryParse(value);

    if (date == null) {
      return value;
    }

    return DateFormat('dd MMM yyyy').format(date);
  }
  static String _money(
      double value,
      String currency,
      ) {
    final symbol = currency == 'INR' ? '₹' : '$currency ';

    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: symbol,
      decimalDigits: 0,
    ).format(value);
  }

  static String _compactMoney(double value) {
    if (value >= 10000000) {
      return '₹${(value / 10000000).toStringAsFixed(1)}Cr';
    }

    if (value >= 100000) {
      return '₹${(value / 100000).toStringAsFixed(1)}L';
    }

    if (value >= 1000) {
      return '₹${(value / 1000).toStringAsFixed(1)}K';
    }

    return '₹${value.toStringAsFixed(0)}';
  }
}

class _CommissionMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _CommissionMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFF64748B),
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            maxLines: 1,
            style: TextStyle(
              color: color,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}
class _CommissionMilestoneFlow extends StatelessWidget {
  final List<CommissionMilestone> milestones;
  final String currency;
  final double achievementPercent;

  const _CommissionMilestoneFlow({
    required this.milestones,
    required this.currency,
    required this.achievementPercent,
  });

  int _currentMilestoneIndex() {
    final backendCurrentIndex = milestones.indexWhere(
          (milestone) => milestone.isCurrent,
    );

    if (backendCurrentIndex >= 0) {
      return backendCurrentIndex;
    }

    int currentIndex = 0;

    for (int index = 0; index < milestones.length; index++) {
      if (achievementPercent >=
          milestones[index].fromTargetPercent) {
        currentIndex = index;
      }
    }

    return currentIndex;
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = _currentMilestoneIndex();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            // Icon(
            //   Icons.route_rounded,
            //   color: Color(0xFF2563EB),
            //   size: 19,
            // ),
            SizedBox(width: 7),
            Text(
              'Commission Progress',
              style: TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        LayoutBuilder(
          builder: (context, constraints) {
            final count = milestones.length;
            final itemWidth = constraints.maxWidth / count;

            return SizedBox(
              height: 116,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (count > 1)
                    Positioned(
                      left: itemWidth / 2,
                      right: itemWidth / 2,
                      top: 42,
                      child: Container(
                        height: 2,
                        color: const Color(0xFFCBD5E1),
                      ),
                    ),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: List.generate(
                      count,
                          (index) {
                        final milestone = milestones[index];
                        final isCurrent =
                            index == currentIndex;
                        final isCompleted =
                            index < currentIndex;

                        return Expanded(
                          child: _CommissionMilestoneNode(
                            milestone: milestone,
                            isCurrent: isCurrent,
                            isCompleted: isCompleted,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _CommissionMilestoneNode extends StatelessWidget {
  final CommissionMilestone milestone;
  final bool isCurrent;
  final bool isCompleted;

  const _CommissionMilestoneNode({
    required this.milestone,
    required this.isCurrent,
    required this.isCompleted,
  });

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF2563EB);
    const green = Color(0xFF059669);
    const inactive = Color(0xFF94A3B8);

    final nodeColor = isCurrent
        ? primary
        : isCompleted
        ? green
        : inactive;

    return Column(
      children: [
        SizedBox(
          height: 25,
          child: isCurrent
              ? Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: primary,
              borderRadius: BorderRadius.circular(7),
            ),
            child: const Text(
              'You are here',
              maxLines: 1,
              style: TextStyle(
                color: Colors.white,
                fontSize: 8,
                fontWeight: FontWeight.w700,
              ),
            ),
          )
              : null,
        ),

        const SizedBox(height: 2),

        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: isCompleted
                ? green
                : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: nodeColor,
              width: isCurrent ? 3 : 2,
            ),
            boxShadow: isCurrent
                ? [
              BoxShadow(
                color: primary.withOpacity(0.22),
                blurRadius: 8,
                spreadRadius: 2,
              ),
            ]
                : null,
          ),
          alignment: Alignment.center,
          child: isCompleted
              ? const Icon(
            Icons.check_rounded,
            color: Colors.white,
            size: 18,
          )
              : isCurrent
              ? Container(
            width: 18,
            height: 18,
            decoration: const BoxDecoration(
              color: primary,
              shape: BoxShape.circle,
            ),
          )
              : Text(
            '${milestone.fromTargetPercent.toStringAsFixed(0)}',
            style: const TextStyle(
              color: inactive,
              fontSize: 8,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),

        const SizedBox(height: 5),

        Text(
          '${milestone.fromTargetPercent.toStringAsFixed(0)}%',
          maxLines: 1,
          style: TextStyle(
            color: isCurrent
                ? primary
                : isCompleted
                ? green
                : const Color(0xFF0F172A),
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 2),

        Text(
          '${milestone.commissionPercent.toStringAsFixed(2)}%',
          maxLines: 1,
          style: TextStyle(
            color: isCurrent
                ? primary
                : const Color(0xFF64748B),
            fontSize: 9,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _CommissionNextGoalCard extends StatelessWidget {
  final CommissionNextGoal goal;
  final String currency;

  const _CommissionNextGoalCard({
    required this.goal,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: const Color(0xFFBFDBFE),
        ),
      ),
      child: Row(
        children: [
          // Container(
          //   height: 34,
          //   width: 34,
          //   decoration: const BoxDecoration(
          //     color: Color(0xFFDBEAFE),
          //     shape: BoxShape.circle,
          //   ),
          //   // child: const Icon(
          //   //   Icons.track_changes_rounded,
          //   //   color: Color(0xFF2563EB),
          //   //   size: 20,
          //   // ),
          // ),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  color: Color(0xFF334155),
                  fontSize: 11,
                  height: 1.35,
                ),
                children: [
                  TextSpan(
                    text:
                    '${CommissionDashboardCard._money(goal.remainingSales, currency)} more sales ',
                    style: const TextStyle(
                      color: Color(0xFF0F172A),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextSpan(
                    text:
                    'to reach ${goal.targetPercent.toStringAsFixed(0)}% '
                        'and unlock ${goal.commissionPercent.toStringAsFixed(2)}% commission.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommissionWeekRow extends StatelessWidget {
  final CommissionWeek week;
  final String currency;

  const _CommissionWeekRow({
    required this.week,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = week.isCompleted
        ? const Color(0xFF059669)
        : week.isCurrent
        ? const Color(0xFF2563EB)
        : const Color(0xFF94A3B8);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: week.isCurrent
            ? const Color(0xFFF8FAFF)
            : const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: week.isCurrent
              ? const Color(0xFFBFDBFE)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 28,
            width: 28,
            decoration: BoxDecoration(
              color: activeColor.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              week.isCompleted
                  ? Icons.check_rounded
                  : Icons.circle,
              size: week.isCompleted ? 17 : 10,
              color: activeColor,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Week ${week.week}',
                  style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _dateRange(
                    week.fromDate,
                    week.toDate,
                  ),
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 9.5,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  CommissionDashboardCard._money(
                    week.sales,
                    currency,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${week.commissionPercent.toStringAsFixed(2)}% commission',
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              CommissionDashboardCard._money(
                week.commission,
                currency,
              ),
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF059669),
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _dateRange(
      String? fromDate,
      String? toDate,
      ) {
    final from = DateTime.tryParse(fromDate ?? '');
    final to = DateTime.tryParse(toDate ?? '');

    if (from == null || to == null) {
      return '';
    }

    return '${DateFormat('d MMM').format(from)}'
        ' – '
        '${DateFormat('d MMM').format(to)}';
  }
}


class SalesLeaderboardCard extends StatelessWidget {
  final List<LeaderboardModel> entries;
  final String selectedPeriod; // "Daily" | "Monthly" | "Yearly"
  final bool isBusy;
  final VoidCallback? onViewAll;

  const SalesLeaderboardCard({
    Key? key,
    required this.entries,
    required this.selectedPeriod,
    this.isBusy = false,
    this.onViewAll,
  }) : super(key: key);

  // ── header labels ──────────────────────────
  String get _prevLabel {

    if (selectedPeriod == "Custom Range") {
      return "Previous Range";
    }

    if (entries.isEmpty) return "Previous";

    final e = entries.first;

    if (selectedPeriod == 'Daily') {
      return e.sales.daily.previousLabel;
    }

    if (selectedPeriod == 'Monthly') {
      return e.sales.monthly.previousLabel;
    }

    return e.sales.fiscal.previousLabel;
  }

  String get _currLabel {

    if (selectedPeriod == "Custom Range") {
      return "Selected Range";
    }

    if (entries.isEmpty) return "Current";

    final e = entries.first;

    if (selectedPeriod == 'Daily') {
      return e.sales.daily.currentLabel;
    }

    if (selectedPeriod == 'Monthly') {
      return e.sales.monthly.currentLabel;
    }

    return e.sales.fiscal.currentLabel;
  }
  // ── flex widths ────────────────────────────
  //  Rank | SalesPerson | Prev | Curr | Growth | Status
  static const _flex = [2, 6, 3, 3, 4, 3];

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Sales Leaderboard',
      onViewAll: onViewAll,
      child: isBusy
          ? const _Loader()
          : entries.isEmpty
          ? const _Empty()
          : _tableBody(context),
    );
  }

  Widget _tableBody(BuildContext context) {

    return SizedBox(
      height: 360,

      child: Scrollbar(
        thumbVisibility: true,

        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,

          child: SizedBox(
            width: MediaQuery.of(context).size.width * 1.08,

            child: SingleChildScrollView(
              scrollDirection: Axis.vertical,

              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),

                child: Column(
                  children: [

                    // FIXED HEADER
                    _TableHeader(
                      labels: [
                        'Rank',
                        'Sales Person',
                        _prevLabel,
                        _currLabel,
                        'Growth',
                        'Status',
                      ],
                      flex: _flex,
                    ),

                    // SCROLLABLE ROWS
                    SizedBox(
                      height: 300,

                      child: SingleChildScrollView(
                        scrollDirection: Axis.vertical,

                        child: Column(
                          children: List.generate(entries.length, (i) {

                            final e = entries[i];
                            final isLast = i == entries.length - 1;

                            double prev = 0, curr = 0;

                            if (selectedPeriod == 'Daily') {

                              prev = e.sales.daily.previous;
                              curr = e.sales.daily.current;

                            } else if (selectedPeriod == 'Monthly') {

                              prev = e.sales.monthly.previous;
                              curr = e.sales.monthly.current;

                            } else if (selectedPeriod == 'Custom Range') {

                              prev = e.comparison.previousSales;
                              curr = e.totalSales;

                            } else {

                              prev = e.sales.fiscal.previous;
                              curr = e.sales.fiscal.current;
                            }
                            return _LeaderboardRow(
                              entry: e,
                              prevSales: prev,
                              currSales: curr,
                              isLast: isLast,
                              flex: _flex,
                            );
                          }),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  TERRITORY SUMMARY CARD
// ─────────────────────────────────────────────

class TerritorySummaryCard extends StatelessWidget {
  final List<TerritorySummary> entries;
  final bool isBusy;
  final VoidCallback? onViewAll;

  const TerritorySummaryCard({
    Key? key,
    required this.entries,
    this.isBusy = false,
    this.onViewAll,
  }) : super(key: key);

  static const List<Color> _colors = [
    Color(0xFF7C3AED), // purple
    Color(0xFF059669), // green
    Color(0xFFD97706), // orange
    Color(0xFF2563EB), // blue
    Color(0xFFDB2777), // pink
    Color(0xFF0D9488), // teal
  ];

  // flex: Territory | New | Converted | Leads
  static const _flex = [5, 2, 3, 2];

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Territory Summary',
      onViewAll: onViewAll,
      child: isBusy
          ? const _Loader()
          : entries.isEmpty
          ? const _Empty()
          : _tableBody(context),
    );
  }

  Widget _tableBody(BuildContext context) {

    return SizedBox(
      height: 320,

      child: Scrollbar(
        thumbVisibility: true,

        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,

          child: SizedBox(
            width: MediaQuery.of(context).size.width * 1.00,

            child: SingleChildScrollView(
              scrollDirection: Axis.vertical,

              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),

                child: Column(
                  children: [

                    // FIXED HEADER
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),

                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFF6366F1),
                            Color(0xFF8B5CF6),
                          ],
                        ),
                      ),

                      child: Row(
                        children: [
                          _gradientHeader('Territory', flex: _flex[0]),
                          _gradientHeader('New', flex: _flex[1], center: true),
                          _gradientHeader('Converted', flex: _flex[2], center: true),
                          _gradientHeader('Leads', flex: _flex[3], center: true),
                        ],
                      ),
                    ),

                    // SCROLLABLE ROWS
                    SizedBox(
                      height: 250,

                      child: SingleChildScrollView(
                        scrollDirection: Axis.vertical,

                        child: Column(
                          children: List.generate(entries.length, (i) {

                            final e = entries[i];
                            final isLast = i == entries.length - 1;
                            final color = _colors[i % _colors.length];

                            return _TerritoryRow(
                              entry: e,
                              color: color,
                              isLast: isLast,
                              flex: _flex,
                            );
                          }),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _gradientHeader(String text,
      {required int flex, bool center = false}) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        textAlign: center ? TextAlign.center : TextAlign.start,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  PRIVATE — SHARED SECTION CARD
// ─────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final String title;
  final VoidCallback? onViewAll;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.child,
    this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 18,
            spreadRadius: 0,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding:
            const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A1A2E),
                    letterSpacing: -0.3,
                  ),
                ),
                if (onViewAll != null)
                  GestureDetector(
                    onTap: onViewAll,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6366F1).withOpacity(0.08),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      // child: const Text(
                      //   'View All',
                      //   style: TextStyle(
                      //     fontSize: 11,
                      //     fontWeight: FontWeight.w700,
                      //     color: Color(0xFF6366F1),
                      //   ),
                      // ),
                    ),
                  ),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  PRIVATE — TABLE HEADER (leaderboard)
// ─────────────────────────────────────────────

class _TableHeader extends StatelessWidget {
  final List<String> labels;
  final List<int> flex;

  const _TableHeader({required this.labels, required this.flex});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      color: const Color(0xFFF8F9FA),
      child: Row(
        children: List.generate(labels.length, (i) {
          final isFirst = i == 0;
          return Expanded(
            flex: flex[i],
            child: Text(
              labels[i],
              textAlign:
              isFirst ? TextAlign.center : TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w900,
                color: Colors.black,
                height: 1.35,
                letterSpacing: 0.2,
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  PRIVATE — LEADERBOARD ROW
// ─────────────────────────────────────────────

class _LeaderboardRow extends StatelessWidget {
  final LeaderboardModel entry;
  final double prevSales;
  final double currSales;
  final bool isLast;
  final List<int> flex;

  const _LeaderboardRow({
    required this.entry,
    required this.prevSales,
    required this.currSales,
    required this.isLast,
    required this.flex,
  });

  @override
  Widget build(BuildContext context) {
    final pct = entry.comparison.percentage;
    final Color rowBg;
    if (pct > 25) {
      rowBg = const Color(0xFFF0FDF4); // green tint
    } else if (pct >= 0) {
      rowBg = const Color(0xFFFFFBEB); // yellow tint
    } else {
      rowBg = const Color(0xFFFFF1F2); // red tint
    }

    return Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: rowBg,
        border: isLast
            ? null
            : const Border(
            bottom: BorderSide(color: Color(0xFFF0F0F0))),
      ),
      child: Row(
        children: [
          // Rank Badge
          Expanded(
            flex: flex[0],
            child: Align(
              alignment: Alignment.centerLeft,
              child: _RankBadge(rank: entry.rank),
            ),
          ),
          // Sales Person
          Expanded(
            flex: flex[1],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [

                Text(
                  entry.salesPerson,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1A2E),
                    height: 1.2,
                  ),
                ),

                // const SizedBox(height: 2),

                // Text(
                //   'O:${entry.orders}  V:${entry.visits}',
                //   style: const TextStyle(
                //     fontSize: 9,
                //     color: Color(0xFFAAAAAA),
                //     fontWeight: FontWeight.w500,
                //   ),
                // ),
              ],
            ),
          ),
          // Previous
          Expanded(
            flex: flex[2],
            child: Text(
              NumberFormat.compact().format(prevSales),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10,
                color: Color(0xFF888888),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          // Current
          Expanded(
            flex: flex[3],
            child: Text(
              NumberFormat.compact().format(currSales),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A2E),
              ),
            ),
          ),
          // Growth
          Expanded(
            flex: flex[4],
            child: Center(child: _GrowthBadge(percentage: pct)),
          ),
          // Status
          Expanded(
            flex: flex[5],
            child: Center(child: _StatusDot(percentage: pct)),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  PRIVATE — TERRITORY ROW
// ─────────────────────────────────────────────

class _TerritoryRow extends StatelessWidget {
  final TerritorySummary entry;
  final Color color;
  final bool isLast;
  final List<int> flex;

  const _TerritoryRow({
    required this.entry,
    required this.color,
    required this.isLast,
    required this.flex,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: isLast
            ? null
            : const Border(
            bottom: BorderSide(color: Color(0xFFF5F5F5))),
      ),
      child: Row(
        children: [
          // Territory
          Expanded(
            flex: flex[0],
            child: Row(
              children: [
                // CircleAvatar(
                //   radius: 17,
                //   backgroundColor: color.withOpacity(0.14),
                //   child: Text(
                //     entry.territory.isNotEmpty
                //         ? entry.territory[0].toUpperCase()
                //         : '?',
                //     style: TextStyle(
                //       color: color,
                //       fontWeight: FontWeight.w800,
                //       fontSize: 14,
                //     ),
                //   ),
                // ),
                // const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    entry.territory,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // New
          Expanded(
            flex: flex[1],
            child: Text(
              entry.newCustomers.toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: Color(0xFF2563EB),
              ),
            ),
          ),
          // Converted
          Expanded(
            flex: flex[2],
            child: Text(
              entry.converted.toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: Color(0xFF059669),
              ),
            ),
          ),
          // Leads
          Expanded(
            flex: flex[3],
            child: Text(
              entry.leads.toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: Color(0xFF7C3AED),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  PRIVATE — MICRO WIDGETS
// ─────────────────────────────────────────────

class _RankBadge extends StatelessWidget {
  final int rank;
  const _RankBadge({required this.rank});

  @override
  Widget build(BuildContext context) {
    // Medal for top 3
    if (rank == 1) {
      return _medalBadge(
        rank: 1,
        bg: const Color(0xFFFEF3C7),
        border: const Color(0xFFF59E0B),
        text: const Color(0xFFB45309),
      );
    }
    if (rank == 2) {
      return _medalBadge(
        rank: 2,
        bg: const Color(0xFFF3F4F6),
        border: const Color(0xFF9CA3AF),
        text: const Color(0xFF6B7280),
      );
    }
    if (rank == 3) {
      return _medalBadge(
        rank: 3,
        bg: const Color(0xFFFEE2E2),
        border: const Color(0xFFF97316),
        text: const Color(0xFFEA580C),
      );
    }

    // Others
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(
        rank.toString(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: Color(0xFF3B82F6),
        ),
      ),
    );
  }

  Widget _medalBadge({
    required int rank,
    required Color bg,
    required Color border,
    required Color text,
  }) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border.withOpacity(0.5), width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(
        rank.toString(),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w900,
          color: text,
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String name;
  const _Avatar({required this.name});

  // cycle through soft pastel backgrounds
  static const List<Color> _bgs = [
    Color(0xFFDBEAFE),
    Color(0xFFD1FAE5),
    Color(0xFFFEE2E2),
    Color(0xFFF3E8FF),
    Color(0xFFFFEDD5),
    Color(0xFFCCFBF1),
  ];
  static const List<Color> _fgs = [
    Color(0xFF1D4ED8),
    Color(0xFF065F46),
    Color(0xFF991B1B),
    Color(0xFF6D28D9),
    Color(0xFFB45309),
    Color(0xFF0F766E),
  ];

  @override
  Widget build(BuildContext context) {
    final idx = name.isNotEmpty ? name.codeUnitAt(0) % _bgs.length : 0;
    return CircleAvatar(
      radius: 15,
      backgroundColor: _bgs[idx],
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: _fgs[idx],
        ),
      ),
    );
  }
}

class _GrowthBadge extends StatelessWidget {
  final double percentage;
  const _GrowthBadge({required this.percentage});

  @override
  Widget build(BuildContext context) {
    final Color color;
    if (percentage > 25) {
      color = const Color(0xFF059669);
    } else if (percentage >= 0) {
      color = const Color(0xFFD97706);
    } else {
      color = const Color(0xFFDC2626);
    }

    return Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
            child: Icon(
              percentage >= 0
                  ? Icons.arrow_upward_rounded
                  : Icons.arrow_downward_rounded,
              size: 10,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 3),
          Text(
            '${percentage.toStringAsFixed(1)}%',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  final double percentage;
  const _StatusDot({required this.percentage});

  @override
  Widget build(BuildContext context) {
    final Color color;
    final String label;
    if (percentage > 25) {
      color = const Color(0xFF059669);
      label = 'High';
    } else if (percentage >= 0) {
      color = const Color(0xFFD97706);
      label = 'Neutral';
    } else {
      color = const Color(0xFFDC2626);
      label = 'Low';
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _Loader extends StatelessWidget {
  const _Loader();
  @override
  Widget build(BuildContext context) =>
      const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
}

class _Empty extends StatelessWidget {
  const _Empty();
  @override
  Widget build(BuildContext context) =>
      const Padding(
        padding: EdgeInsets.all(32),
        child: Center(
          child: Text(
            'No data available',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
}

class MonthSummary extends StatelessWidget {
  final String title;
  final int value;

  const MonthSummary({
    super.key,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          /// VALUE
          Text(
            value.toString(),
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
          ),

          const SizedBox(height: 6),

          /// TITLE
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),

          const SizedBox(height: 4),

          /// SUB TEXT
          // const Text(
          //   "Total Count",
          //   style: TextStyle(
          //     fontSize: 12,
          //     color: Colors.grey,
          //   ),
          // ),
        ],
      ),
    );
  }
}

class QuickActionGrid extends StatefulWidget {
  final dynamic model;

  const QuickActionGrid({super.key, required this.model});

  @override
  State<QuickActionGrid> createState() => _QuickActionGridState();
}

class _QuickActionGridState extends State<QuickActionGrid>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  late AnimationController _anim;

  Map<String, List<Map<String, dynamic>>> sections = {};
  List<Map<String, dynamic>> allActionsFlat = [];

  @override
  void initState() {
    super.initState();

    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
      lowerBound: 0.92,
      upperBound: 1.0,
    );

    _buildSections();
  }

  void _buildSections() {
    // SALES
    List<Map<String, dynamic>> sales = [
      if (widget.model.isFormAvailableForDocType("Customer"))
        {
          "label": "Customer",
          "icon": Iconsax.user_add,
          "route": Routes.customerList
        },
      if (widget.model.isFormAvailableForDocType("Lead"))
        {
          "label": "Lead",
          "icon": Iconsax.activity,
          "route": Routes.leadListScreen
        },
      if (widget.model.isFormAvailableForDocType("Sales Order"))
        {
          "label": "Orders",
          "icon": Iconsax.shopping_cart,
          "route": Routes.listOrderScreen
        },
      // if (widget.model.isFormAvailableForDocType("Delivery Note"))
      //   {
      //     "label": "Delivery",
      //     "icon": Iconsax.box,
      //     "route": Routes.listDeliveryNoteScreen
      //   },
      {"label": "Visit", "icon": Iconsax.location, "route": Routes.visitScreen},

      {
        "label": "Sales Incentive",
        "icon": Iconsax.money,
        "route": Routes.salesIncentiveScreen

      },
    ];

    // HR
    List<Map<String, dynamic>> hr = [
      if (widget.model.isFormAvailableForDocType("Leave Application"))
        {
          "label": "Leaves",
          "icon": Iconsax.briefcase,
          "route": Routes.listLeaveScreen
        },
      if (widget.model.isFormAvailableForDocType("Attendance"))
        {
          "label": "Attendance",
          "icon": Iconsax.calendar,
          "screen": AttendanceScreen()
        },
      if (widget.model.isFormAvailableForDocType("Compensatory Leave Request"))
        {
          "label": "Comp off Request",
          "icon": Iconsax.receipt_add,
          "screen": ListCompOffView()
        },
      if (widget.model.isFormAvailableForDocType("Attendance Request"))
        {
          "label": "Attendance Request",
          "icon": Iconsax.document_text,
          "screen": AttendanceRequestScreen()
        },
      if (widget.model.isFormAvailableForDocType("Expense Claim"))
        {
          "label": "Expense",
          "icon": Iconsax.wallet,
          "route": Routes.expenseScreen
        },
      if (widget.model.isFormAvailableForDocType("Holiday List"))
        {
          "label": "Holiday",
          "icon": Iconsax.calendar_search5,
          "screen": HolidayScreen()
        },
      if (widget.model.isFormAvailableForDocType("Employee"))
        {
          "label": "Profile",
          "icon": Iconsax.personalcard,
          "screen": ProfileScreen()
        },
    ];

    // OPERATIONS
    List<Map<String, dynamic>> operations = [
      if (widget.model.isFormAvailableForDocType("Stock Entry"))
        {"label": "Stock", "icon": Iconsax.graph, "screen": ItemStockScreen()},
      if (widget.model.isFormAvailableForDocType("Marketing Material Issue"))
        {
          "label": "Merchandise",
          "icon": Iconsax.shopping_cart,
          "screen": MarketingListScreen()
        },
      {"label": "Tours", "icon": Iconsax.calendar, "screen": ListTourScreen()},
      //{"label": "Reports", "icon": Iconsax.receipt, "screen": ReportsPage()},
    ];

    sections = {
      "Sales": sales,
      "HR": hr,
      "Operations": operations,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Search Options")),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _buildSearchBar(),
              const SizedBox(height: 20),
              _buildSectionView(),
            ],
          ),
        ),
      ),
    );
  }

  // SEARCH BAR
  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          )
        ],
      ),
      child: TextField(
        controller: _searchController,
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: "Search actions...",
          border: InputBorder.none,
          contentPadding: EdgeInsets.all(14),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  // SECTION VIEW — FIXED (NO LISTVIEW!)
  Widget _buildSectionView() {
    final query = _searchController.text.toLowerCase();

    return Column(
      children: [
        for (var entry in sections.entries)
          if (_hasVisibleItems(entry.value, query))
            _buildSectionCard(entry.key, entry.value, query),
      ],
    );
  }

  bool _hasVisibleItems(List<Map<String, dynamic>> list, String query) =>
      list.any((a) => a["label"].toLowerCase().contains(query));

  // SECTION CARD
  Widget _buildSectionCard(
      String title, List<Map<String, dynamic>> items, String query) {
    final filtered =
    items.where((a) => a["label"].toLowerCase().contains(query)).toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
              const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Container(height: 1, color: Colors.black12),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filtered.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.8,
            ),
            itemBuilder: (_, i) => _buildActionButton(filtered[i]),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(Map<String, dynamic> item) {
    return GestureDetector(
      onTap: () {
        if (item["route"] != null) {
          Navigator.pushNamed(context, item["route"]);
        } else {
          Navigator.push(
              context, MaterialPageRoute(builder: (_) => item["screen"]));
        }
      },
      child: Column(
        children: [
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.blueAccent.withOpacity(.1),
              border: Border.all(color: Colors.blueAccent.withOpacity(.3)),
            ),
            child: Icon(item["icon"], color: Colors.blueAccent, size: 28),
          ),
          const SizedBox(height: 6),
          AutoSizeText(
            item["label"],
            textAlign: TextAlign.center,
            minFontSize: 10,
            style: const TextStyle(
              fontSize: 11, // 👈 smaller text
              fontWeight: FontWeight.w600,
              height: 1.1,
            ),
          )
        ],
      ),
    );
  }
}

// -----------------------------
// CHECK-IN LOCK SCREEN
// -----------------------------
class CheckInLockScreen extends StatefulWidget {
  final HomeViewModel model;
  const CheckInLockScreen({super.key, required this.model});

  @override
  State<CheckInLockScreen> createState() => _CheckInLockScreenState();
}

class _CheckInLockScreenState extends State<CheckInLockScreen> {
  final GlobalKey<SlideActionState> _slideKey = GlobalKey();
  bool _processing = false;

  @override
  void dispose() {
    _processing = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF2196F3), Color(0xFF64B5F6)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 🔒 Animated Glass Icon
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.85, end: 1),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutBack,
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Container(
                  padding: const EdgeInsets.all(26),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withOpacity(0.28),
                        Colors.white.withOpacity(0.08),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.25),
                        blurRadius: 18,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.lock_clock_rounded,
                    size: 96,
                    color: Colors.white,
                  ),
                ),
              ),

              const SizedBox(height: 32),

              const Text(
                "Welcome Back",
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                "Slide to check-in and start your workday",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  height: 1.4,
                  color: Colors.white.withOpacity(0.85),
                ),
              ),

              const SizedBox(height: 44),

              // 🟢 SLIDE TO CHECK-IN
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(36),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 8,
                      offset: Offset(0, 4),
                    )
                  ],
                ),
                padding: const EdgeInsets.all(4),
                child: SwipeToConfirm(
                  processing: _processing,
                  text: "Slide to Check-In 🌟",
                  onConfirm: () => _handleCheckIn(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ================= CHECK-IN FLOW =================

  Future<void> _handleCheckIn(BuildContext context) async {
    if (_processing) return;

    setState(() {
      _processing = true;
    });

    try {
      final isOfficeEmployee =
          widget.model.dashboard.isOfficeEmployee;

      String? meterReading;
      File? photoFile;
      Position position;

      if (isOfficeEmployee) {
        // OFFICE EMPLOYEE
        // No meter, no camera, no map page.
        position = await getAttendanceLocation();

      } else {
        // SALES PERSON - Existing workflow.

        if (widget.model.dashboard.trackingEnabled == true) {
          meterReading = await Navigator.push<String>(
            context,
            MaterialPageRoute(
              fullscreenDialog: true,
              builder: (_) =>
              const MeterReadingScreen(type: "IN"),
            ),
          );

          if (!mounted ||
              meterReading == null ||
              meterReading.isEmpty) {
            return;
          }
        }

        if (!mounted) return;

        final photoPath = await Navigator.push<String>(
          context,
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) =>
            const PhotoCaptureScreen(type: "IN"),
          ),
        );

        if (!mounted ||
            photoPath == null ||
            photoPath.isEmpty) {
          return;
        }

        photoFile = File(photoPath);

        final selectedPosition =
        await Navigator.push<Position>(
          context,
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) =>
            const LocationScreen(type: "IN"),
          ),
        );

        if (!mounted || selectedPosition == null) {
          return;
        }

        position = selectedPosition;
      }

      if (!mounted) return;

      // Same API call for both employee types.
      final success = await widget.model.employeeLog(
        "IN",
        context,
        photoFile: photoFile,
        meterReading: meterReading,
        position: position,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? "Check-in successful"
                : "Check-in failed",
          ),
          backgroundColor:
          success ? Colors.green : Colors.red,
        ),
      );

      // HomePage rebuilds automatically when
      // the ViewModel changes isCheckedIn to true.

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Check-in failed: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      _reset();
    }
  }

  void _reset() {
    if (!mounted) return;

    try {
      _slideKey.currentState?.reset();
    } catch (e, stack) {
      debugPrint("SlideAction reset skipped: $e\n$stack");
    }

    if (mounted) {
      setState(() => _processing = false);
    }
  }
}

class SwipeToConfirm extends StatefulWidget {
  final VoidCallback onConfirm;
  final bool processing;
  final String text;

  const SwipeToConfirm({
    super.key,
    required this.onConfirm,
    required this.processing,
    this.text = "Slide to Check-In",
  });

  @override
  State<SwipeToConfirm> createState() => _SwipeToConfirmState();
}

class _SwipeToConfirmState extends State<SwipeToConfirm> {
  double _dragX = 0;
  final double _buttonSize = 52;

  @override
  Widget build(BuildContext context) {
    final maxDrag = MediaQuery.of(context).size.width - _buttonSize - 64;

    return Container(
      height: 60,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(36),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          // 📝 Text
          Center(
            child: widget.processing
                ? const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(strokeWidth: 3),
            )
                : Text(
              widget.text,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          // 👉 Draggable button
          Positioned(
            left: _dragX,
            child: GestureDetector(
              onHorizontalDragUpdate: widget.processing
                  ? null
                  : (details) {
                setState(() {
                  _dragX += details.delta.dx;
                  _dragX = _dragX.clamp(0, maxDrag);
                });
              },
              onHorizontalDragEnd: widget.processing
                  ? null
                  : (_) {
                if (_dragX >= maxDrag * 0.9) {
                  widget.onConfirm();
                }
                setState(() => _dragX = 0);
              },
              child: Container(
                height: _buttonSize,
                width: _buttonSize,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.blueAccent,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 4,
                      offset: Offset(2, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.login,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------
// METER READING SCREEN
// -----------------------------

// ─── Meter Reading Screen ─────────────────────────────────────────────────────

class MeterReadingScreen extends StatefulWidget {
  final String type;
  const MeterReadingScreen({super.key, required this.type});

  @override
  State<MeterReadingScreen> createState() => _MeterReadingScreenState();
}

class _MeterReadingScreenState extends State<MeterReadingScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  late AnimationController _animCtrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;
  bool _hasValue = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      setState(() => _hasValue = _controller.text.isNotEmpty);
    });
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..forward();
    _fade = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.07),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _controller.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: cs.surfaceContainerHighest,
      body: Column(
        children: [
          _buildHeader(cs),
          Expanded(
            child: FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
                  child: _buildCard(cs),
                ),
              ),
            ),
          ),
          _buildBottomBar(cs),
        ],
      ),
    );
  }

  // ── Gradient header ──────────────────────────────────────────────────────────

  Widget _buildHeader(ColorScheme cs) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [cs.primary, cs.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Positioned(
              right: -24,
              top: -16,
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.07),
                ),
              ),
            ),
            Positioned(
              right: 48,
              top: 28,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.07),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 20),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: IconButton(
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.type,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Text(
                          "Meter Reading",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.speed_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Main card ────────────────────────────────────────────────────────────────

  Widget _buildCard(ColorScheme cs) {
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outline),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card header strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: cs.primary.withOpacity(0.05),
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: cs.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child:
                  Icon(Icons.speed_rounded, color: cs.onPrimary, size: 18),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Current Reading",
                      style: TextStyle(
                        fontSize: 11,
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.3,
                      ),
                    ),
                    Text(
                      "Enter odometer value",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Input + helper
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Large input
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color:
                      _hasValue ? cs.primary.withOpacity(0.5) : cs.outline,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          keyboardType: TextInputType.number,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                            letterSpacing: -0.5,
                          ),
                          decoration: InputDecoration(
                            hintText: "0",
                            hintStyle: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              color: cs.onSurfaceVariant.withOpacity(0.3),
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                          ),
                        ),
                      ),
                      // Unit badge
                      Container(
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: cs.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          "km",
                          style: TextStyle(
                            color: cs.primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Helper text
                Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 13,
                      color: cs.onSurfaceVariant.withOpacity(0.6),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      "Enter the current vehicle odometer reading",
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Bottom bar ───────────────────────────────────────────────────────────────

  Widget _buildBottomBar(ColorScheme cs) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).padding.bottom + 16,
      ),
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(top: BorderSide(color: cs.outline)),
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed:
          _hasValue ? () => Navigator.pop(context, _controller.text) : null,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            backgroundColor: cs.primary,
            disabledBackgroundColor: cs.surfaceContainerHighest,
            disabledForegroundColor: cs.onSurfaceVariant,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "Next",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: cs.onPrimary,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward_rounded, color: cs.onPrimary, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------
// PHOTO CAPTURE SCREEN (returns path String)
// -----------------------------

class PhotoCaptureScreen extends StatefulWidget {
  final String type;
  const PhotoCaptureScreen({super.key, required this.type});

  @override
  _PhotoCaptureScreenState createState() => _PhotoCaptureScreenState();
}

class _PhotoCaptureScreenState extends State<PhotoCaptureScreen> {
  final ImagePicker picker = ImagePicker();
  File? photo;
  bool isCapturing = true;

  @override
  void initState() {
    super.initState();
    // Launch camera after small delay
    Future.delayed(const Duration(milliseconds: 300), capturePhoto);
  }

  Future<void> capturePhoto() async {
    setState(() => isCapturing = true);

    try {
      final picked = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 70,
        maxWidth: 1280,
      );

      if (!mounted) return;

      if (picked != null) {
        photo = File(picked.path);
        // Return path to previous screen
        Navigator.pop(context, picked.path);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to capture photo: $e")),
      );
    } finally {
      setState(() => isCapturing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: Text(
          "Capture Photo (${widget.type})",
          style: const TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: photo != null
            ? ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(photo!, fit: BoxFit.cover),
        )
            : Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            CircularProgressIndicator(color: Colors.blueAccent),
            SizedBox(height: 16),
            Text(
              "Opening Camera...",
              style: TextStyle(color: Colors.white70, fontSize: 18),
            ),
          ],
        ),
      ),
      floatingActionButton: photo == null
          ? FloatingActionButton(
        onPressed: capturePhoto,
        backgroundColor: Colors.blueAccent,
        child:
        const Icon(Icons.camera_alt, color: Colors.white, size: 32),
      )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}

// -----------------------------
// LOCATION SCREEN (returns Position)
// -----------------------------
class LocationScreen extends StatefulWidget {
  final String type;
  final Position? initialPosition; // optional pre-fetched position

  const LocationScreen({super.key, required this.type, this.initialPosition});

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  Position? pos;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    // Use initial position if provided
    if (widget.initialPosition != null) {
      pos = widget.initialPosition;
      loading = false;
      _fetchFreshLocation(); // still update in background
    } else {
      _fetchLocation();
    }
  }

  Future<void> _fetchLocation() async {
    try {
      // 1️⃣ Check location service
      if (!await Geolocator.isLocationServiceEnabled()) {
        await Geolocator.openLocationSettings();
        return;
      }

      // 2️⃣ Check permissions
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Location permission denied")),
          );
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  "Location permission permanently denied.\nEnable it from settings.")),
        );
        await Geolocator.openAppSettings();
        return;
      }

      // 3️⃣ Try last known position first (fast)
      pos = await Geolocator.getLastKnownPosition();

      // 4️⃣ Immediately show last known position if available
      if (pos != null) {
        setState(() => loading = false);
      }

      // 5️⃣ Fetch fresh high-accuracy position
      await _fetchFreshLocation();
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Failed to get location: $e")));
    }
  }

  Future<void> _fetchFreshLocation() async {
    try {
      final freshPos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );
      pos = freshPos;
      if (mounted) setState(() => loading = false);
    } catch (e) {
      if (mounted) setState(() => loading = false);
    }
  }

  GoogleMapController? _mapController;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text("${widget.type} - Location",
              style:
              const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        ),
        body: SafeArea(
          child: Stack(
            children: [
              // Map
              if (pos != null)
                GoogleMap(
                  mapType: MapType.hybrid,
                  initialCameraPosition: CameraPosition(
                    target: LatLng(pos!.latitude, pos!.longitude),
                    zoom: 16,
                  ),
                  markers: {
                    Marker(
                      markerId: const MarkerId("me"),
                      position: LatLng(pos!.latitude, pos!.longitude),
                      icon: BitmapDescriptor.defaultMarkerWithHue(
                        BitmapDescriptor.hueRed,
                      ),
                    ),
                  },
                  zoomControlsEnabled: false,
                  myLocationButtonEnabled: false,
                  onMapCreated: (controller) => _mapController = controller,
                ),
              // Loading overlay
              if (loading)
                const Center(
                  child: CircularProgressIndicator(color: Colors.blueAccent),
                ),
              // Coordinates card (bottom of map)
              if (pos != null)
                Positioned(
                  bottom: 16,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: cs.outline),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: cs.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.location_on_rounded,
                            color: cs.primary,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Current Location",
                                style: TextStyle(
                                  fontSize: 11,
                                  color: cs.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                "${pos!.latitude.toStringAsFixed(5)}, ${pos!.longitude.toStringAsFixed(5)}",
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: cs.onSurface,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Accuracy badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            "±${pos!.accuracy.toStringAsFixed(0)}m",
                            style: const TextStyle(
                              color: Colors.green,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        bottomNavigationBar: Container(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.of(context).padding.bottom + 16,
          ),
          decoration: BoxDecoration(
            color: cs.surface,
            border: Border(top: BorderSide(color: cs.outline)),
          ),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: pos != null ? () => Navigator.pop(context, pos) : null,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: cs.primary,
                disabledBackgroundColor: cs.surfaceContainerHighest,
                disabledForegroundColor: cs.onSurfaceVariant,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Confirm Location",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: cs.onPrimary,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.check_rounded, color: cs.onPrimary, size: 18),
                ],
              ),
            ),
          ),
        ));
  }
}

// -----------------------------
// PROCESSING SCREEN (modal)
// -----------------------------
class ProcessingScreen extends StatelessWidget {
  final String type;

  const ProcessingScreen({
    super.key,
    required this.type,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withOpacity(0.55),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 28,
            vertical: 24,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                height: 42,
                width: 42,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                "Processing $type",
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                "Please wait…",
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color accentColor;

  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accentColor = const Color(0xFF2563EB),
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 62,
                  height: 62,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: accentColor.withOpacity(0.12),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accentColor.withOpacity(0.12),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                      const BoxShadow(
                        color: Color(0x0D0F172A),
                        blurRadius: 5,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: accentColor.withOpacity(0.10),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      icon,
                      size: 27,
                      color: accentColor,
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF172033),
                    fontSize: 11.5,
                    height: 1.1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _SummaryCard({
    required this.title,
    required this.value,
    this.color = Colors.black,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 14)),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class CurrentLocationMapCard extends StatefulWidget {
  const CurrentLocationMapCard({super.key});

  @override
  State<CurrentLocationMapCard> createState() => _CurrentLocationMapCardState();
}

class _CurrentLocationMapCardState extends State<CurrentLocationMapCard> {
  GoogleMapController? _mapController;
  StreamSubscription<Position>? _sub;

  LatLng? _position;
  DateTime? _fetchedAt;

  bool _loading = true;
  String? _error;

  // ✅ Throttle UI updates (prevents excessive setState)
  DateTime _lastUiUpdate = DateTime.fromMillisecondsSinceEpoch(0);
  static const _uiUpdateGap = Duration(milliseconds: 800);

  @override
  void initState() {
    super.initState();
    _initAndTrack();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _initAndTrack() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw Exception("Location services are disabled");

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw Exception("Location permission denied");
      }
      if (permission == LocationPermission.deniedForever) {
        throw Exception("Location permission permanently denied");
      }

      // NOTE: Show last known position quickly for slow networks/GPS.
      Position? lastKnown;
      try {
        lastKnown = await Geolocator.getLastKnownPosition();
      } catch (_) {}

      if (lastKnown != null && mounted) {
        setState(() {
          _position = LatLng(lastKnown!.latitude, lastKnown!.longitude);
          _fetchedAt = DateTime.now();
          _loading = false;
          _error = null;
        });
      }

      // NOTE: Get a fresh fix; keep last known if this times out.
      Position? first;
      try {
        first = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 8),
        );
      } catch (_) {
        if (lastKnown == null) {
          throw Exception("Unable to get location");
        }
      }

      if (first != null && mounted) {
        setState(() {
          _position = LatLng(first!.latitude, first.longitude);
          _fetchedAt = DateTime.now();
          _loading = false;
          _error = null;
        });
      }

      // ✅ Start listening, but not too frequently
      await _sub?.cancel();

      const settings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // ✅ updates only after 10 meters movement
      );

      _sub = Geolocator.getPositionStream(locationSettings: settings).listen(
            (pos) {
          final now = DateTime.now();
          // ✅ throttle UI rebuilds
          if (now.difference(_lastUiUpdate) < _uiUpdateGap) return;
          _lastUiUpdate = now;

          if (!mounted) return;
          setState(() {
            _position = LatLng(pos.latitude, pos.longitude);
            _fetchedAt = now;
          });
        },
        onError: (e) {
          if (!mounted) return;
          setState(() {
            _error = e.toString();
          });
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
        _position = null;
        _fetchedAt = null;
      });
    }
  }

  String _formatTime(DateTime dt) => DateFormat('dd MMM, hh:mm a').format(dt);

  Future<void> _recenter() async {
    if (_position == null || _mapController == null) return;
    await _mapController!.animateCamera(
      CameraUpdate.newLatLngZoom(_position!, 16),
    );
  }

  void _openFullMap(BuildContext context) {
    if (_position == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FullMapView(
          lat: _position!.latitude,
          lng: _position!.longitude,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(top: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.my_location, color: Colors.blueAccent),
                const SizedBox(width: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: _position == null ? null : () => _openFullMap(context),
                  child: Text(
                    "Current Location",
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                if (_fetchedAt != null)
                  Text(
                    _formatTime(_fetchedAt!),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.black45,
                    ),
                  ),
                const SizedBox(width: 6),
                IconButton(
                  tooltip: "Recenter",
                  onPressed: _recenter,
                  icon: const Icon(Icons.center_focus_strong, size: 20),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 180,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(16),
              ),
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : (_position == null)
                  ? _LocationUnavailable(
                message: _error ??
                    "Unable to fetch current location right now.",
                onRetry: _initAndTrack,
              )
                  : GoogleMap(
                onMapCreated: (c) => _mapController = c,
                initialCameraPosition: CameraPosition(
                  target: _position!,
                  zoom: 16,
                ),
                markers: {
                  Marker(
                    markerId: const MarkerId("current"),
                    position: _position!,
                  ),
                },
                myLocationEnabled: true,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                compassEnabled: false,
                mapToolbarEnabled: false,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationUnavailable extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _LocationUnavailable({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey.shade50,
      padding: const EdgeInsets.all(14),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.location_off, size: 30, color: Colors.black45),
            const SizedBox(height: 10),
            Text(
              message.replaceFirst("Exception: ", ""),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text("Retry"),
            ),
          ],
        ),
      ),
    );
  }
}

class GoogleMapWidget extends StatelessWidget {
  final LatLng position;

  const GoogleMapWidget({super.key, required this.position});

  @override
  Widget build(BuildContext context) {
    return GoogleMap(
      initialCameraPosition: CameraPosition(
        target: position,
        zoom: 16,
      ),
      markers: {
        Marker(
          markerId: const MarkerId("current"),
          position: position,
        ),
      },
      myLocationEnabled: true,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      compassEnabled: false,
      mapToolbarEnabled: false,
    );
  }
}

class FullMapView extends StatelessWidget {
  final double lat;
  final double lng;

  const FullMapView({super.key, required this.lat, required this.lng});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pos = LatLng(lat, lng);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Current Location"),
        centerTitle: true,
        elevation: 0,
        backgroundColor: theme.colorScheme.surface,
        foregroundColor: theme.colorScheme.onSurface,
      ),
      body: GoogleMap(
        initialCameraPosition: CameraPosition(
          target: pos,
          zoom: 17,
        ),

        // ✅ UX / polish
        mapType: MapType.hybrid,
        myLocationEnabled: true,
        myLocationButtonEnabled: true,
        zoomControlsEnabled: false,
        compassEnabled: true,
        mapToolbarEnabled: true,

        // ✅ marker for current point
        markers: {
          Marker(
            markerId: const MarkerId("current"),
            position: pos,
            infoWindow: const InfoWindow(title: "Current Location"),
          ),
        },
      ),

      // Optional bottom action (open in map apps, share, etc. later)
      // bottomNavigationBar: SafeArea(
      //   child: Padding(
      //     padding: const EdgeInsets.all(12),
      //     child: FilledButton.icon(
      //       onPressed: () {},
      //       icon: const Icon(Icons.share),
      //       label: const Text("Share Location"),
      //     ),
      //   ),
      // ),
    );
  }
}

class DistributorHomePage extends StatelessWidget {
  const DistributorHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<HomeViewModel>.reactive(
      viewModelBuilder: () => HomeViewModel(),
      onViewModelReady: (vm) => vm.initialize(context),
      builder: (context, model, child) {
        final dashboard = model.dashboard;

        return Scaffold(
          backgroundColor: const Color(0xFFF4F6FA),
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: () => model.onRefresh(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(context),
                    const SizedBox(height: 18),
                    _DistributorBannerCard(
                      company:"Our Partner",
                      name: dashboard.empName ?? "Distributor",
                      email: dashboard.email ?? "",
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      "Quick Actions",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 1.05,
                      children: [
                        _DistributorActionCard(
                          icon: Iconsax.shopping_cart,
                          label: "Assigned Orders",
                          subtitle: "Orders assigned to you",
                          color: const Color(0xFF2563EB),
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              Routes.listDistributorOrderScreen,
                            );
                          },
                        ),
                        _DistributorActionCard(
                          icon: Iconsax.shopping_cart,
                          label: "My Orders",
                          subtitle: "Orders created by you",
                          color: const Color(0xFF7C3AED),
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              Routes.listSelfOrderScreen,
                            );
                          },
                        ),
                        _DistributorActionCard(
                          icon: Iconsax.box,
                          label: "Delivery Note",
                          subtitle: "Manage deliveries",
                          color: const Color(0xFFF59E0B),
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              Routes.listDeliveryNoteScreen,
                            );
                          },
                        ),
                        _DistributorActionCard(
                          icon: Iconsax.graph,
                          label: "Actual Stock",
                          subtitle: "View available stock",
                          color: const Color(0xFF10B981),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ItemStockScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      "Management Shortcuts",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          _ShortcutTile(
                            icon: Iconsax.shopping_cart,
                            title: "Assigned Orders",
                            subtitle: "Orders assigned to you",
                            onTap: () {
                              Navigator.pushNamed(
                                context,
                                Routes.listDistributorOrderScreen,
                              );
                            },
                          ),
                          const Divider(height: 20),
                          _ShortcutTile(
                            icon: Iconsax.box,
                            title: "My Orders",
                            subtitle: "Orders created by you",
                            onTap: () {
                              Navigator.pushNamed(
                                context,
                                Routes.listSelfOrderScreen,
                              );
                            },
                          ),
                          const Divider(height: 20),
                          _ShortcutTile(
                            icon: Iconsax.box,
                            title: "Delivery Notes",
                            subtitle: "View and manage delivery workflow",
                            onTap: () {
                              Navigator.pushNamed(
                                context,
                                Routes.listDeliveryNoteScreen,
                              );
                            },
                          ),
                          const Divider(height: 20),
                          _ShortcutTile(
                            icon: Iconsax.graph,
                            title: "Stock Position",
                            subtitle: "Check available item stock",
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ItemStockScreen(),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          height: 40,
          child: Image.asset(
            'assets/images/Logo D CMYK.png',
            width: 120,
            fit: BoxFit.contain,
          ),
        ),
        const Spacer(),
        InkResponse(
          radius: 24,
          onTap: () =>
              Navigator.pushNamed(context, Routes.changePasswordScreen),
          child: CircleAvatar(
            radius: 19,
            backgroundColor:
            Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Icon(
              Icons.password_outlined,
              size: 20,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: () {
            showDialog(
              context: context,
              builder: (_) => AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                title: const Text('Logout'),
                content: const Text('Are you sure you want to log out?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () {
                      logout(context);
                    },
                    child: const Text(
                      'Logout',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                  ),
                ],
              ),
            );
          },
          child: const Icon(Icons.logout),
        ),
      ],
    );
  }
}

class _DistributorBannerCard extends StatelessWidget {
  final String name;
  final String company;
  final String email;

  const _DistributorBannerCard({
    required this.name,
    required this.company,
    required this.email,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFF1D4ED8), Color(0xFF3B82F6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3B82F6).withOpacity(0.22),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 58,
            width: 58,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Iconsax.shop,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                const SizedBox(height: 4),
                Text(
                  company,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withOpacity(0.92),
                  ),
                ),

                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                // const SizedBox(height: 4),
                // Text(
                //   email,
                //   maxLines: 1,
                //   overflow: TextOverflow.ellipsis,
                //   style: TextStyle(
                //     fontSize: 12,
                //     color: Colors.white.withOpacity(0.84),
                //   ),
                // ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DistributorActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _DistributorActionCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: color.withOpacity(0.12),
                  child: Icon(
                    icon,
                    color: color,
                    size: 25,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ShortcutTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: const Color(0xFFEEF2FF),
              child: Icon(icon, color: const Color(0xFF2563EB), size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.black38),
          ],
        ),
      ),
    );
  }
}
class _CommissionMonthPicker extends StatefulWidget {
  final DateTime initialMonth;
  final int firstYear;
  final int lastYear;

  const _CommissionMonthPicker({
    required this.initialMonth,
    required this.firstYear,
    required this.lastYear,
  });

  @override
  State<_CommissionMonthPicker> createState() =>
      _CommissionMonthPickerState();
}

class _CommissionMonthPickerState
    extends State<_CommissionMonthPicker> {
  static const Color _primary = Color(0xFF2563EB);
  static const Color _textPrimary = Color(0xFF0F172A);
  static const Color _textSecondary = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);

  late int _selectedYear;
  late int _selectedMonth;

  @override
  void initState() {
    super.initState();
    _selectedYear = widget.initialMonth.year;
    _selectedMonth = widget.initialMonth.month;
  }

  bool get _canGoPrevious =>
      _selectedYear > widget.firstYear;

  bool get _canGoNext =>
      _selectedYear < widget.lastYear;

  void _changeYear(int difference) {
    final nextYear = _selectedYear + difference;

    if (nextYear < widget.firstYear ||
        nextYear > widget.lastYear) {
      return;
    }

    setState(() {
      _selectedYear = nextYear;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      margin: EdgeInsets.only(
        left: 12,
        right: 12,
        bottom: 12 + bottomInset,
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFCBD5E1),
              borderRadius: BorderRadius.circular(10),
            ),
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              Container(
                height: 36,
                width: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.calendar_month_rounded,
                  color: _primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Select commission month',
                  style: TextStyle(
                    color: _textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(
                  Icons.close_rounded,
                  color: _textSecondary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 6,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _border),
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Previous year',
                  onPressed: _canGoPrevious
                      ? () => _changeYear(-1)
                      : null,
                  icon: const Icon(
                    Icons.chevron_left_rounded,
                  ),
                ),
                Expanded(
                  child: Text(
                    '$_selectedYear',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next year',
                  onPressed: _canGoNext
                      ? () => _changeYear(1)
                      : null,
                  icon: const Icon(
                    Icons.chevron_right_rounded,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 12,
            gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.15,
            ),
            itemBuilder: (context, index) {
              final monthNumber = index + 1;
              final selected =
                  monthNumber == _selectedMonth;

              return Material(
                color: selected
                    ? _primary
                    : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    setState(() {
                      _selectedMonth = monthNumber;
                    });
                  },
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected
                            ? _primary
                            : _border,
                      ),
                    ),
                    child: Text(
                      DateFormat('MMM').format(
                        DateTime(2026, monthNumber, 1),
                      ),
                      style: TextStyle(
                        color: selected
                            ? Colors.white
                            : _textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  DateTime(
                    _selectedYear,
                    _selectedMonth,
                    1,
                  ),
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: _primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Apply ${DateFormat('MMMM yyyy').format(
                  DateTime(
                    _selectedYear,
                    _selectedMonth,
                    1,
                  ),
                )}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommissionMilestoneEmpty extends StatelessWidget {
  const _CommissionMilestoneEmpty();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 11,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: const Color(0xFFFDE68A),
        ),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: Color(0xFFD97706),
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Commission milestones are not configured for this sales person.',
              style: TextStyle(
                color: Color(0xFF92400E),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
