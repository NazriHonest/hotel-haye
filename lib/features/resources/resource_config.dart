import 'package:flutter/material.dart';

enum FieldKind {
  text,
  multiline,
  number,
  integer,
  date,
  dateTime,
  select,
  remoteSelect,
  month,
  year,
  boolean,
}

class FieldConfig {
  const FieldConfig({
    required this.name,
    required this.label,
    this.kind = FieldKind.text,
    this.required = false,
    this.options = const [],
    this.optionEndpoint,
    this.optionValueKey = 'id',
    this.optionLabelKey = 'name',
    this.createOnly = false,
  });

  final String name;
  final String label;
  final FieldKind kind;
  final bool required;
  final List<String> options;
  final String? optionEndpoint;
  final String optionValueKey;
  final String optionLabelKey;
  final bool createOnly;
}

class RowAction {
  const RowAction({
    required this.label,
    required this.icon,
    required this.pathSuffix,
    this.method = 'PATCH',
    this.body = const {},
  });

  final String label;
  final IconData icon;
  final String pathSuffix;
  final String method;
  final Map<String, dynamic> body;
}

class ResourceConfig {
  const ResourceConfig({
    required this.title,
    required this.path,
    required this.fields,
    required this.columns,
    this.searchParam,
    this.filterParam,
    this.filterOptions = const [],
    this.actions = const [],
    this.canCreate = true,
    this.canEdit = true,
    this.canDetails = true,
    this.canDelete = true,
    this.createLabel,
  });

  final String title;
  final String path;
  final List<FieldConfig> fields;
  final List<String> columns;
  final String? searchParam;
  final String? filterParam;
  final List<String> filterOptions;
  final List<RowAction> actions;
  final bool canCreate;
  final bool canEdit;
  final bool canDetails;
  final bool canDelete;
  final String? createLabel;

  ResourceConfig copyWith({
    String? title,
    String? path,
    List<FieldConfig>? fields,
    List<String>? columns,
    String? searchParam,
    String? filterParam,
    List<String>? filterOptions,
    List<RowAction>? actions,
    bool? canCreate,
    bool? canEdit,
    bool? canDetails,
    bool? canDelete,
    String? createLabel,
  }) {
    return ResourceConfig(
      title: title ?? this.title,
      path: path ?? this.path,
      fields: fields ?? this.fields,
      columns: columns ?? this.columns,
      searchParam: searchParam ?? this.searchParam,
      filterParam: filterParam ?? this.filterParam,
      filterOptions: filterOptions ?? this.filterOptions,
      actions: actions ?? this.actions,
      canCreate: canCreate ?? this.canCreate,
      canEdit: canEdit ?? this.canEdit,
      canDetails: canDetails ?? this.canDetails,
      canDelete: canDelete ?? this.canDelete,
      createLabel: createLabel ?? this.createLabel,
    );
  }
}

const roomTypes = ['single', 'double', 'twin', 'suite', 'family'];
const roomStatuses = ['available', 'occupied', 'maintenance', 'inactive'];
const bookingStatuses = [
  'pending',
  'confirmed',
  'checked_in',
  'checked_out',
  'cancelled',
];
const employeeStatuses = ['active', 'inactive'];
const paymentMethods = ['cash', 'card', 'bank', 'mobile_money', 'other'];
const hotelStatuses = ['active', 'inactive', 'suspended'];

final hotelResources = <ResourceConfig>[
  ResourceConfig(
    title: 'Rooms',
    path: '/rooms',
    filterParam: 'status',
    filterOptions: roomStatuses,
    columns: ['room_number', 'room_type', 'floor', 'status', 'price_per_night'],
    actions: const [
      RowAction(
        label: 'Available',
        icon: Icons.check_circle_outline,
        pathSuffix: '/status',
        body: {'status': 'available'},
      ),
      RowAction(
        label: 'Occupied',
        icon: Icons.hotel_outlined,
        pathSuffix: '/status',
        body: {'status': 'occupied'},
      ),
      RowAction(
        label: 'Maintenance',
        icon: Icons.build_outlined,
        pathSuffix: '/status',
        body: {'status': 'maintenance'},
      ),
      RowAction(
        label: 'Inactive',
        icon: Icons.block_outlined,
        pathSuffix: '/status',
        body: {'status': 'inactive'},
      ),
    ],
    fields: const [
      FieldConfig(name: 'room_number', label: 'Room Number', required: true),
      FieldConfig(
        name: 'room_type',
        label: 'Room Type',
        kind: FieldKind.select,
        options: roomTypes,
        required: true,
      ),
      FieldConfig(name: 'floor', label: 'Floor'),
      FieldConfig(
        name: 'price_per_night',
        label: 'Price Per Night',
        kind: FieldKind.number,
        required: true,
      ),
      FieldConfig(
        name: 'status',
        label: 'Status',
        kind: FieldKind.select,
        options: roomStatuses,
      ),
      FieldConfig(
        name: 'description',
        label: 'Description',
        kind: FieldKind.multiline,
      ),
    ],
  ),
  ResourceConfig(
    title: 'Customers',
    path: '/customers',
    searchParam: 'search',
    columns: ['full_name', 'phone', 'email', 'nationality', 'id_number'],
    fields: const [
      FieldConfig(name: 'full_name', label: 'Full Name', required: true),
      FieldConfig(name: 'phone', label: 'Phone', required: true),
      FieldConfig(name: 'email', label: 'Email'),
      FieldConfig(name: 'nationality', label: 'Nationality'),
      FieldConfig(name: 'id_type', label: 'ID Type'),
      FieldConfig(name: 'id_number', label: 'ID Number'),
      FieldConfig(name: 'address', label: 'Address', kind: FieldKind.multiline),
    ],
  ),
  ResourceConfig(
    title: 'Bookings',
    path: '/bookings',
    searchParam: 'search',
    filterParam: 'status',
    filterOptions: bookingStatuses,
    columns: [
      'booking_reference',
      'status',
      'room_id',
      'customer_id',
      'total_amount',
      'balance',
    ],
    actions: const [
      RowAction(
        label: 'Confirm',
        icon: Icons.verified_outlined,
        pathSuffix: '/confirm',
        method: 'POST',
      ),
      RowAction(
        label: 'Check in',
        icon: Icons.login,
        pathSuffix: '/check-in',
        method: 'POST',
      ),
      RowAction(
        label: 'Check out',
        icon: Icons.logout,
        pathSuffix: '/check-out',
        method: 'POST',
      ),
      RowAction(
        label: 'Cancel',
        icon: Icons.cancel_outlined,
        pathSuffix: '/cancel',
        method: 'POST',
      ),
    ],
    fields: const [
      FieldConfig(
        name: 'customer_id',
        label: 'Customer',
        kind: FieldKind.remoteSelect,
        optionEndpoint: '/customers',
        optionLabelKey: 'full_name',
        required: true,
      ),
      FieldConfig(
        name: 'room_id',
        label: 'Room',
        kind: FieldKind.remoteSelect,
        optionEndpoint: '/rooms',
        optionLabelKey: 'room_number',
        required: true,
      ),
      FieldConfig(
        name: 'check_in_date',
        label: 'Check In Date',
        kind: FieldKind.date,
        required: true,
      ),
      FieldConfig(
        name: 'check_out_date',
        label: 'Check Out Date',
        kind: FieldKind.date,
        required: true,
      ),
      FieldConfig(
        name: 'number_of_guests',
        label: 'Guests',
        kind: FieldKind.integer,
      ),
      FieldConfig(
        name: 'total_amount',
        label: 'Total Amount',
        kind: FieldKind.number,
      ),
      FieldConfig(
        name: 'paid_amount',
        label: 'Paid Amount',
        kind: FieldKind.number,
      ),
      FieldConfig(name: 'source', label: 'Source'),
      FieldConfig(name: 'notes', label: 'Notes', kind: FieldKind.multiline),
    ],
  ),
  ResourceConfig(
    title: 'Payments',
    path: '/payments',
    searchParam: 'search',
    filterParam: 'payment_method',
    filterOptions: paymentMethods,
    columns: ['booking_id', 'amount', 'payment_method', 'paid_at'],
    canEdit: false,
    canDelete: false,
    fields: const [
      FieldConfig(
        name: 'booking_id',
        label: 'Booking',
        kind: FieldKind.remoteSelect,
        optionEndpoint: '/bookings',
        optionLabelKey: 'booking_reference',
        required: true,
      ),
      FieldConfig(
        name: 'amount',
        label: 'Amount',
        kind: FieldKind.number,
        required: true,
      ),
      FieldConfig(
        name: 'payment_method',
        label: 'Method',
        kind: FieldKind.select,
        options: paymentMethods,
      ),
      FieldConfig(name: 'payment_reference', label: 'Reference'),
      FieldConfig(name: 'note', label: 'Note', kind: FieldKind.multiline),
      FieldConfig(name: 'paid_at', label: 'Paid At', kind: FieldKind.dateTime),
    ],
  ),
  ResourceConfig(
    title: 'Employees',
    path: '/employees',
    columns: ['full_name', 'position', 'department', 'salary_amount', 'status'],
    fields: const [
      FieldConfig(name: 'full_name', label: 'Full Name', required: true),
      FieldConfig(name: 'phone', label: 'Phone', required: true),
      FieldConfig(name: 'email', label: 'Email'),
      FieldConfig(name: 'position', label: 'Position', required: true),
      FieldConfig(name: 'department', label: 'Department'),
      FieldConfig(
        name: 'hire_date',
        label: 'Hire Date',
        kind: FieldKind.date,
        required: true,
      ),
      FieldConfig(
        name: 'salary_amount',
        label: 'Salary Amount',
        kind: FieldKind.number,
        required: true,
      ),
      FieldConfig(
        name: 'status',
        label: 'Status',
        kind: FieldKind.select,
        options: employeeStatuses,
      ),
    ],
  ),
  ResourceConfig(
    title: 'Salaries',
    path: '/salaries',
    columns: ['employee_id', 'month', 'year', 'net_salary', 'payment_status'],
    actions: const [
      RowAction(
        label: 'Mark paid',
        icon: Icons.payments_outlined,
        pathSuffix: '/mark-paid',
        method: 'POST',
      ),
    ],
    fields: const [
      FieldConfig(
        name: 'employee_id',
        label: 'Employee',
        kind: FieldKind.remoteSelect,
        optionEndpoint: '/employees',
        optionLabelKey: 'full_name',
        required: true,
      ),
      FieldConfig(
        name: 'month',
        label: 'Month',
        kind: FieldKind.month,
        required: true,
      ),
      FieldConfig(
        name: 'year',
        label: 'Year',
        kind: FieldKind.year,
        required: true,
      ),
      FieldConfig(
        name: 'base_salary',
        label: 'Base Salary',
        kind: FieldKind.number,
        required: true,
      ),
      FieldConfig(name: 'bonus', label: 'Bonus', kind: FieldKind.number),
      FieldConfig(
        name: 'deductions',
        label: 'Deductions',
        kind: FieldKind.number,
      ),
    ],
  ),
  ResourceConfig(
    title: 'Expenses',
    path: '/expenses',
    columns: ['title', 'category', 'amount', 'expense_date', 'payment_method'],
    fields: const [
      FieldConfig(name: 'title', label: 'Title', required: true),
      FieldConfig(name: 'category', label: 'Category', required: true),
      FieldConfig(
        name: 'amount',
        label: 'Amount',
        kind: FieldKind.number,
        required: true,
      ),
      FieldConfig(
        name: 'expense_date',
        label: 'Expense Date',
        kind: FieldKind.date,
        required: true,
      ),
      FieldConfig(
        name: 'payment_method',
        label: 'Payment Method',
        required: true,
      ),
      FieldConfig(
        name: 'description',
        label: 'Description',
        kind: FieldKind.multiline,
      ),
    ],
  ),
  ResourceConfig(
    title: 'Users',
    path: '/users',
    columns: ['full_name', 'username', 'email', 'is_active'],
    canCreate: false,
    fields: const [
      FieldConfig(name: 'full_name', label: 'Full Name'),
      FieldConfig(name: 'email', label: 'Email'),
      FieldConfig(name: 'username', label: 'Username'),
      FieldConfig(name: 'phone', label: 'Phone'),
      FieldConfig(name: 'is_active', label: 'Active', kind: FieldKind.boolean),
    ],
  ),
];

final platformResources = <ResourceConfig>[
  ResourceConfig(
    title: 'Platform Hotels',
    path: '/platform/hotels',
    filterParam: 'status',
    filterOptions: hotelStatuses,
    createLabel: 'Register Hotel',
    columns: ['name', 'slug', 'status', 'email', 'phone'],
    actions: const [
      RowAction(
        label: 'Activate',
        icon: Icons.toggle_on_outlined,
        pathSuffix: '/status',
        body: {'status': 'active'},
      ),
      RowAction(
        label: 'Suspend',
        icon: Icons.block_outlined,
        pathSuffix: '/status',
        body: {'status': 'suspended'},
      ),
    ],
    canDelete: false,
    fields: const [
      FieldConfig(name: 'name', label: 'Hotel Name', required: true),
      FieldConfig(name: 'slug', label: 'Slug', required: true),
      FieldConfig(name: 'email', label: 'Email'),
      FieldConfig(name: 'phone', label: 'Phone'),
      FieldConfig(name: 'address', label: 'Address', kind: FieldKind.multiline),
      FieldConfig(name: 'timezone', label: 'Timezone'),
      FieldConfig(name: 'currency', label: 'Currency'),
      FieldConfig(name: 'district', label: 'District'),
      FieldConfig(name: 'latitude', label: 'Latitude', kind: FieldKind.number),
      FieldConfig(
        name: 'longitude',
        label: 'Longitude',
        kind: FieldKind.number,
      ),
      FieldConfig(name: 'public_address', label: 'Public Address'),
      FieldConfig(
        name: 'public_description',
        label: 'Public Description',
        kind: FieldKind.multiline,
      ),
      FieldConfig(name: 'public_image_url', label: 'Public Image URL'),
      FieldConfig(name: 'is_public', label: 'Public', kind: FieldKind.boolean),
    ],
  ),
  ResourceConfig(
    title: 'Audit Logs',
    path: '/audit-logs',
    columns: ['action', 'resource_type', 'actor_id', 'created_at'],
    canCreate: false,
    canEdit: false,
    canDetails: false,
    canDelete: false,
    fields: const [
      FieldConfig(name: 'action', label: 'Action'),
      FieldConfig(name: 'resource_type', label: 'Resource Type'),
      FieldConfig(name: 'actor_id', label: 'Actor ID'),
      FieldConfig(name: 'created_at', label: 'Created At'),
    ],
  ),
];

final rbacResources = <ResourceConfig>[
  ResourceConfig(
    title: 'Hotel Permissions',
    path: '/hotel-rbac/permissions',
    columns: ['code', 'description'],
    canCreate: false,
    canEdit: false,
    canDetails: false,
    canDelete: false,
    fields: const [
      FieldConfig(name: 'code', label: 'Code'),
      FieldConfig(name: 'description', label: 'Description'),
    ],
  ),
  ResourceConfig(
    title: 'Hotel Roles',
    path: '/hotel-rbac/roles',
    columns: ['name', 'description', 'is_system'],
    canCreate: false,
    canEdit: false,
    canDetails: false,
    canDelete: false,
    fields: const [
      FieldConfig(name: 'name', label: 'Name', required: true),
      FieldConfig(name: 'description', label: 'Description'),
    ],
  ),
  ResourceConfig(
    title: 'Platform Permissions',
    path: '/permissions',
    columns: ['code', 'description'],
    canCreate: false,
    canEdit: false,
    canDetails: false,
    canDelete: false,
    fields: const [
      FieldConfig(name: 'code', label: 'Code'),
      FieldConfig(name: 'description', label: 'Description'),
    ],
  ),
  ResourceConfig(
    title: 'Platform Roles',
    path: '/roles',
    columns: ['name', 'description'],
    canDetails: false,
    fields: const [
      FieldConfig(name: 'name', label: 'Name', required: true),
      FieldConfig(name: 'description', label: 'Description'),
      FieldConfig(
        name: 'permissions',
        label: 'Permission Codes',
        kind: FieldKind.multiline,
      ),
    ],
  ),
];
