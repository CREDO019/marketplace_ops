class NotificationSettings {
  final bool pushNotifications;
  final bool emailNotifications;

  // Sipariş
  final bool newOrders;
  final bool orderStatusChange;
  final bool orderCancellation;

  // Stok
  final bool lowStock;
  final bool outOfStock;
  final bool stockUpdates;

  // Finans
  final bool newPayments;
  final bool invoiceReminders;
  final bool dailyReports;

  // Sistem
  final bool systemUpdates;
  final bool securityAlerts;
  final bool marketingEmails;

  const NotificationSettings({
    required this.pushNotifications,
    required this.emailNotifications,
    required this.newOrders,
    required this.orderStatusChange,
    required this.orderCancellation,
    required this.lowStock,
    required this.outOfStock,
    required this.stockUpdates,
    required this.newPayments,
    required this.invoiceReminders,
    required this.dailyReports,
    required this.systemUpdates,
    required this.securityAlerts,
    required this.marketingEmails,
  });

  factory NotificationSettings.defaults() {
    return const NotificationSettings(
      pushNotifications: true,
      emailNotifications: true,
      newOrders: true,
      orderStatusChange: true,
      orderCancellation: true,
      lowStock: true,
      outOfStock: true,
      stockUpdates: false,
      newPayments: true,
      invoiceReminders: true,
      dailyReports: false,
      systemUpdates: true,
      securityAlerts: true,
      marketingEmails: false,
    );
  }

  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    bool pickBool(List<String> keys, bool fallback) {
      for (final key in keys) {
        final value = json[key];
        if (value is bool) return value;
        if (value is num) return value != 0;
      }
      return fallback;
    }

    final defaults = NotificationSettings.defaults();

    return NotificationSettings(
      pushNotifications: pickBool([
        'pushNotifications',
        'push_notifications',
      ], defaults.pushNotifications),
      emailNotifications: pickBool([
        'emailNotifications',
        'email_notifications',
      ], defaults.emailNotifications),
      newOrders: pickBool(['newOrders', 'new_orders'], defaults.newOrders),
      orderStatusChange: pickBool([
        'orderStatusChange',
        'order_status_change',
      ], defaults.orderStatusChange),
      orderCancellation: pickBool([
        'orderCancellation',
        'order_cancellation',
      ], defaults.orderCancellation),
      lowStock: pickBool(['lowStock', 'low_stock'], defaults.lowStock),
      outOfStock: pickBool(['outOfStock', 'out_of_stock'], defaults.outOfStock),
      stockUpdates: pickBool([
        'stockUpdates',
        'stock_updates',
      ], defaults.stockUpdates),
      newPayments: pickBool([
        'newPayments',
        'new_payments',
      ], defaults.newPayments),
      invoiceReminders: pickBool([
        'invoiceReminders',
        'invoice_reminders',
      ], defaults.invoiceReminders),
      dailyReports: pickBool([
        'dailyReports',
        'daily_reports',
      ], defaults.dailyReports),
      systemUpdates: pickBool([
        'systemUpdates',
        'system_updates',
      ], defaults.systemUpdates),
      securityAlerts: pickBool([
        'securityAlerts',
        'security_alerts',
      ], defaults.securityAlerts),
      marketingEmails: pickBool([
        'marketingEmails',
        'marketing_emails',
      ], defaults.marketingEmails),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pushNotifications': pushNotifications,
      'emailNotifications': emailNotifications,
      'newOrders': newOrders,
      'orderStatusChange': orderStatusChange,
      'orderCancellation': orderCancellation,
      'lowStock': lowStock,
      'outOfStock': outOfStock,
      'stockUpdates': stockUpdates,
      'newPayments': newPayments,
      'invoiceReminders': invoiceReminders,
      'dailyReports': dailyReports,
      'systemUpdates': systemUpdates,
      'securityAlerts': securityAlerts,
      'marketingEmails': marketingEmails,
    };
  }

  NotificationSettings copyWith({
    bool? pushNotifications,
    bool? emailNotifications,
    bool? newOrders,
    bool? orderStatusChange,
    bool? orderCancellation,
    bool? lowStock,
    bool? outOfStock,
    bool? stockUpdates,
    bool? newPayments,
    bool? invoiceReminders,
    bool? dailyReports,
    bool? systemUpdates,
    bool? securityAlerts,
    bool? marketingEmails,
  }) {
    return NotificationSettings(
      pushNotifications: pushNotifications ?? this.pushNotifications,
      emailNotifications: emailNotifications ?? this.emailNotifications,
      newOrders: newOrders ?? this.newOrders,
      orderStatusChange: orderStatusChange ?? this.orderStatusChange,
      orderCancellation: orderCancellation ?? this.orderCancellation,
      lowStock: lowStock ?? this.lowStock,
      outOfStock: outOfStock ?? this.outOfStock,
      stockUpdates: stockUpdates ?? this.stockUpdates,
      newPayments: newPayments ?? this.newPayments,
      invoiceReminders: invoiceReminders ?? this.invoiceReminders,
      dailyReports: dailyReports ?? this.dailyReports,
      systemUpdates: systemUpdates ?? this.systemUpdates,
      securityAlerts: securityAlerts ?? this.securityAlerts,
      marketingEmails: marketingEmails ?? this.marketingEmails,
    );
  }
}
