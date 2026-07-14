import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../auth/account_screen.dart';
import '../platform/platform_summary_screen.dart';
import '../platform/platform_admin_screens.dart';
import '../platform/platform_tools_screen.dart';
import '../public_booking/public_booking_screen.dart';
import '../public_booking/public_map_search_screen.dart';
import '../resources/resource_config.dart';
import '../resources/resource_screen.dart';
import '../tools/api_path_tools_screen.dart';
import 'hotel_settings_screen.dart';
import 'hotel_admin_screens.dart';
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
      AppDestination(
        'Platform Hotels',
        Icons.apartment_outlined,
        PlatformHotelsScreen(api: api),
      ),
      AppDestination(
        'Users',
        Icons.groups_outlined,
        PlatformUsersScreen(api: api),
      ),
      AppDestination(
        'Create Hotel Admin',
        Icons.person_add_alt_1_outlined,
        CreateHotelAdminScreen(api: api),
      ),
      AppDestination(
        'Roles',
        Icons.admin_panel_settings_outlined,
        PlatformRolesScreen(api: api),
      ),
      AppDestination(
        'Permissions',
        Icons.key_outlined,
        PlatformPermissionsScreen(api: api),
      ),
      AppDestination(
        'Audit Logs',
        Icons.history_outlined,
        PlatformAuditLogsScreen(api: api),
      ),
      AppDestination(
        'Reports',
        Icons.insert_chart_outlined,
        PlatformReportsScreen(api: api),
      ),
      const AppDestination(
        'Platform Settings',
        Icons.settings_outlined,
        PlatformSettingsScreen(),
      ),
      AppDestination(
        'Reset Password',
        Icons.lock_reset_outlined,
        ResetUserPasswordScreen(api: api),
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

  return [
    AppDestination(
      'Dashboard',
      Icons.dashboard_outlined,
      HotelDashboardScreen(api: api),
    ),
    AppDestination(
      'Hotel Settings',
      Icons.settings_outlined,
      HotelSettingsScreen(api: api),
    ),
    AppDestination(
      'Rooms',
      Icons.meeting_room_outlined,
      HotelRoomsScreen(api: api, readOnly: readOnlyRoom),
    ),
    AppDestination(
      'Bookings',
      Icons.event_available_outlined,
      HotelBookingsScreen(api: api, readOnly: readOnlyBooking),
    ),
    if (role != 'staff')
      AppDestination(
        'Guests',
        Icons.groups_outlined,
        HotelGuestsScreen(api: api, readOnly: !canManageCustomers),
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
