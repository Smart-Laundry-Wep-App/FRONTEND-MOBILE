class UserModel {
  final String id;
  final String name;
  final String username;
  final String email;
  final String role;
  final String normalizedRole;
  final String phone;
  final String province;
  final String city;
  final String address;
  final String addressDetail;
  final double latitude;
  final double longitude;
  final String? avatarUrl;
  final String language;
  final Map<String, bool> notificationSettings;

  const UserModel({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.role,
    required this.normalizedRole,
    required this.phone,
    required this.province,
    required this.city,
    required this.address,
    required this.addressDetail,
    required this.latitude,
    required this.longitude,
    this.avatarUrl,
    required this.language,
    required this.notificationSettings,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawNotif = json['notification_settings'];
    final notifMap = <String, bool>{};
    if (rawNotif is Map) {
      rawNotif.forEach((k, v) {
        notifMap[k.toString()] = v == true;
      });
    }
    return UserModel(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      username: '${json['username'] ?? ''}',
      email: '${json['email'] ?? ''}',
      role: '${json['role'] ?? 'USER'}',
      normalizedRole: '${json['normalizedRole'] ?? 'USER'}',
      phone: '${json['phone'] ?? ''}',
      province: '${json['province'] ?? 'Jawa Timur'}',
      city: '${json['city'] ?? 'Kota Malang'}',
      address: '${json['address'] ?? ''}',
      addressDetail: '${json['address_detail'] ?? ''}',
      latitude: (json['latitude'] is num)
          ? (json['latitude'] as num).toDouble()
          : (double.tryParse('${json['latitude'] ?? ''}') ?? -7.9826),
      longitude: (json['longitude'] is num)
          ? (json['longitude'] as num).toDouble()
          : (double.tryParse('${json['longitude'] ?? ''}') ?? 112.6308),
      avatarUrl: json['avatar_url'] as String?,
      language: '${json['language'] ?? 'Indonesia (INA)'}',
      notificationSettings: notifMap,
    );
  }
}

class LaundryServiceModel {
  final String id;
  final String name;
  final String category;
  final int price;
  final String unit;
  final int estimatedHours;
  final String description;
  final bool isActive;
  final bool popular;

  const LaundryServiceModel({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.unit,
    required this.estimatedHours,
    required this.description,
    required this.isActive,
    required this.popular,
  });

  factory LaundryServiceModel.fromJson(Map<String, dynamic> json) {
    return LaundryServiceModel(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      category: '${json['category'] ?? 'Kiloan'}',
      price: (json['price'] is num)
          ? (json['price'] as num).round()
          : (int.tryParse('${json['price'] ?? 0}') ?? 0),
      unit: '${json['unit'] ?? 'kg'}',
      estimatedHours: (json['estimatedHours'] is num)
          ? (json['estimatedHours'] as num).round()
          : (int.tryParse('${json['estimatedHours'] ?? 24}') ?? 24),
      description: '${json['description'] ?? ''}',
      isActive: json['isActive'] != false,
      popular: json['popular'] == true,
    );
  }
}

class OrderModel {
  final String id;
  final String orderCode;
  final String serviceName;
  final String serviceDisplayName;
  final String categoryType;
  final bool delivery;
  final String weighingMethod;
  final double quantity;
  final String unit;
  final int pricePerUnit;
  final int subtotal;
  final int discountAmount;
  final String? promoCode;
  final int totalAmount;
  final String status;
  final String orderStatus;
  final String historyStatus;
  final bool isOngoing;
  final String paymentStatus;
  final String mobilePaymentStatus;
  final String paymentMethod;
  final String date;
  final String pickupDate;
  final String pickupTime;
  final String currentStep;
  final int stepIndex;
  final String summaryText;
  final String estimatedDelivery;

  const OrderModel({
    required this.id,
    required this.orderCode,
    required this.serviceName,
    required this.serviceDisplayName,
    required this.categoryType,
    required this.delivery,
    required this.weighingMethod,
    required this.quantity,
    required this.unit,
    required this.pricePerUnit,
    required this.subtotal,
    required this.discountAmount,
    this.promoCode,
    required this.totalAmount,
    required this.status,
    required this.orderStatus,
    required this.historyStatus,
    required this.isOngoing,
    required this.paymentStatus,
    required this.mobilePaymentStatus,
    required this.paymentMethod,
    required this.date,
    required this.pickupDate,
    required this.pickupTime,
    required this.currentStep,
    required this.stepIndex,
    required this.summaryText,
    required this.estimatedDelivery,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final qty = (json['quantity'] is num)
        ? (json['quantity'] as num).toDouble()
        : ((json['weight'] is num)
            ? (json['weight'] as num).toDouble()
            : (double.tryParse('${json['quantity'] ?? json['weight'] ?? 0}') ?? 0.0));
    final unit = '${json['unit'] ?? 'kg'}';
    final srvName = '${json['service_name'] ?? json['service'] ?? 'Laundry'}';
    final statusStr = '${json['statusLabel'] ?? json['status'] ?? 'Pending'}';
    final ongoing = json['isOngoing'] is bool
        ? json['isOngoing'] as bool
        : (statusStr != 'Selesai' && statusStr != 'Dibatalkan');
    final payStatus = '${json['paymentStatus'] ?? 'Belum Bayar'}';
    final mobilePay = '${json['payment_status'] ?? (payStatus == 'Lunas' ? 'paid' : 'unpaid')}';
    final dateStr = '${json['date'] ?? json['formatted_date'] ?? json['pickup_date'] ?? ''}';
    final code = '${json['order_code'] ?? json['orderCode'] ?? json['id'] ?? ''}';
    final summary = json['summaryText'] as String? ??
        '$srvName • ${qty > 0 ? '${qty % 1 == 0 ? qty.toInt() : qty} $unit' : 'Menunggu Timbang'} • $statusStr';

    return OrderModel(
      id: '${json['id'] ?? code}',
      orderCode: code,
      serviceName: srvName,
      serviceDisplayName: '${json['serviceName'] ?? '$srvName - $qty$unit'}',
      categoryType: '${json['category_type'] ?? json['categoryType'] ?? 'pickup_outlet'}',
      delivery: json['delivery'] == true,
      weighingMethod: '${json['weighing_method'] ?? json['weighingMethod'] ?? 'self'}',
      quantity: qty,
      unit: unit,
      pricePerUnit: (json['pricePerKg'] is num)
          ? (json['pricePerKg'] as num).round()
          : ((json['price_per_unit'] is num)
              ? (json['price_per_unit'] as num).round()
              : 0),
      subtotal: (json['subtotal'] is num)
          ? (json['subtotal'] as num).round()
          : ((json['totalAmount'] is num) ? (json['totalAmount'] as num).round() : 0),
      discountAmount: (json['discountAmount'] is num)
          ? (json['discountAmount'] as num).round()
          : 0,
      promoCode: json['promo_code'] as String?,
      totalAmount: (json['totalAmount'] is num)
          ? (json['totalAmount'] as num).round()
          : ((json['total_price'] is num)
              ? (json['total_price'] as num).round()
              : 0),
      status: statusStr,
      orderStatus: '${json['order_status'] ?? 'pending'}',
      historyStatus: '${json['historyStatus'] ?? (ongoing ? 'Berlangsung' : 'Selesai')}',
      isOngoing: ongoing,
      paymentStatus: payStatus,
      mobilePaymentStatus: mobilePay,
      paymentMethod: '${json['paymentMethod'] ?? json['payment_method'] ?? 'QRIS'}',
      date: dateStr,
      pickupDate: '${json['pickup_date'] ?? ''}',
      pickupTime: '${json['pickup_time'] ?? ''}',
      currentStep: '${json['current_step'] ?? statusStr}',
      stepIndex: (json['step_index'] is num) ? (json['step_index'] as num).round() : 1,
      summaryText: summary,
      estimatedDelivery: '${json['estimated_delivery'] ?? json['estimatedDelivery'] ?? '16.00 WIB'}',
    );
  }
}

class PromoModel {
  final String id;
  final String code;
  final String title;
  final String promoTitle;
  final String discountType;
  final double discountValue;
  final int minTransaction;
  final String validity;
  final String description;
  final bool isActive;

  const PromoModel({
    required this.id,
    required this.code,
    required this.title,
    required this.promoTitle,
    required this.discountType,
    required this.discountValue,
    required this.minTransaction,
    required this.validity,
    required this.description,
    required this.isActive,
  });

  factory PromoModel.fromJson(Map<String, dynamic> json) {
    return PromoModel(
      id: '${json['id'] ?? ''}',
      code: '${json['code'] ?? ''}',
      title: '${json['title'] ?? ''}',
      promoTitle: '${json['promoTitle'] ?? json['promo_title'] ?? json['title'] ?? ''}',
      discountType: '${json['discountType'] ?? json['discount_type'] ?? 'percentage'}',
      discountValue: (json['discountValue'] is num)
          ? (json['discountValue'] as num).toDouble()
          : ((json['discount_value'] is num)
              ? (json['discount_value'] as num).toDouble()
              : 0.0),
      minTransaction: (json['minTransaction'] is num)
          ? (json['minTransaction'] as num).round()
          : 0,
      validity: '${json['validity'] ?? json['validUntil'] ?? 'Syarat & Ketentuan Berlaku'}',
      description: '${json['description'] ?? ''}',
      isActive: json['isActive'] != false,
    );
  }
}
