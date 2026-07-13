import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../auth/account_screen.dart';
import '../platform/platform_summary_screen.dart';
import '../platform/platform_tools_screen.dart';
import '../public_booking/public_booking_screen.dart';
import '../public_booking/public_map_search_screen.dart';
import '../resources/resource_config.dart';
import '../resources/resource_screen.dart';
import '../tools/api_path_tools_screen.dart';
import 'hotel_settings_screen.dart';
import 'reports_screen.dart';

class AppDestination {
  const AppDestination(this.label, this.icon, this.screen);

  final String label;
  final IconData icon;
  final Widget screen;
}

List<AppDestination> destinationsForRole({
  required String role,
  required ApiClient api,
}) {
  if (role == 'platform_admin') {
    return [
      AppDestination(
        'Platform Dashboard',
        Icons.public_outlined,
        PlatformSummaryScreen(api: api),
      ),
      for (final resource in platformResources)
        AppDestination(
          resource.title,
          Icons.business_outlined,
          ResourceScreen(api: api, config: resource),
        ),
      AppDestination(
        'Platform Tools',
        Icons.construction_outlined,
        PlatformToolsScreen(api: api),
      ),
      AppDestination(
        'API Tools',
        Icons.api_outlined,
        ApiPathToolsScreen(
          api: api,
          title: 'Platform API Tools',
          tools: platformApiTools,
        ),
      ),
      AppDestination(
        'Platform RBAC',
        Icons.security_outlined,
        ResourceScreen(api: api, config: rbacResources[2]),
      ),
      AppDestination(
        'Platform Roles',
        Icons.admin_panel_settings_outlined,
        ResourceScreen(api: api, config: rbacResources[3]),
      ),
      const AppDestination(
        'Account',
        Icons.account_circle_outlined,
        AccountScreen(),
      ),
    ];
  }

  final canManageHotel = role == 'hotel_admin';
  final canManageBookings = role == 'hotel_admin' || role == 'receptionist';
  final canManageCustomers = role == 'hotel_admin' || role == 'receptionist';
  final readOnlyRoom = role == 'staff' || role == 'receptionist';
  final readOnlyBooking = role == 'staff';

  final roomResource = readOnlyRoom
      ? readOnly(hotelResources[0])
      : hotelResources[0];
  final customerResource = canManageCustomers
      ? hotelResources[1]
      : readOnly(hotelResources[1]);
  final bookingResource = readOnlyBooking
      ? readOnly(hotelResources[2]).copyWith(actions: const [])
      : canManageBookings
      ? hotelResources[2]
      : readOnly(hotelResources[2]).copyWith(actions: const []);

  return [
    AppDestination(
      'Dashboard',
      Icons.dashboard_outlined,
      ReportsScreen(api: api, dashboardOnly: true),
    ),
    AppDestination(
      'Hotel Settings',
      Icons.settings_outlined,
      HotelSettingsScreen(api: api),
    ),
    AppDestination(
      'Rooms',
      Icons.meeting_room_outlined,
      ResourceScreen(api: api, config: roomResource),
    ),
    AppDestination(
      'Bookings',
      Icons.event_available_outlined,
      ResourceScreen(api: api, config: bookingResource),
    ),
    if (role != 'staff')
      AppDestination(
        'Customers',
        Icons.groups_outlined,
        ResourceScreen(api: api, config: customerResource),
      ),
    if (canManageBookings)
      AppDestination(
        'Payments',
        Icons.point_of_sale_outlined,
        ResourceScreen(api: api, config: hotelResources[3]),
      ),
    if (canManageHotel) ...[
      AppDestination(
        'Employees',
        Icons.badge_outlined,
        ResourceScreen(api: api, config: hotelResources[4]),
      ),
      AppDestination(
        'Salaries',
        Icons.payments_outlined,
        ResourceScreen(api: api, config: hotelResources[5]),
      ),
      AppDestination(
        'Expenses',
        Icons.receipt_long_outlined,
        ResourceScreen(api: api, config: hotelResources[6]),
      ),
      AppDestination(
        'Users',
        Icons.manage_accounts_outlined,
        ResourceScreen(api: api, config: hotelResources[7]),
      ),
      AppDestination(
        'Reports',
        Icons.insert_chart_outlined,
        ReportsScreen(api: api),
      ),
      AppDestination(
        'API Tools',
        Icons.api_outlined,
        ApiPathToolsScreen(
          api: api,
          title: 'Hotel API Tools',
          tools: hotelApiTools,
        ),
      ),
      AppDestination(
        'Hotel Permissions',
        Icons.key_outlined,
        ResourceScreen(api: api, config: rbacResources[0]),
      ),
      AppDestination(
        'Hotel Roles',
        Icons.security_outlined,
        ResourceScreen(api: api, config: rbacResources[1]),
      ),
    ],
    AppDestination(
      'Public Booking',
      Icons.language_outlined,
      PublicBookingScreen(api: api),
    ),
    AppDestination(
      'Map Search',
      Icons.map_outlined,
      PublicMapSearchScreen(api: api),
    ),
    const AppDestination(
      'Account',
      Icons.account_circle_outlined,
      AccountScreen(),
    ),
  ];
}

ResourceConfig readOnly(ResourceConfig config) {
  return config.copyWith(
    actions: const [],
    canCreate: false,
    canEdit: false,
    canDelete: false,
  );
}
