import 'package:cloud_firestore/cloud_firestore.dart';

import 'business_status.dart';
import 'fulfilment.dart';
import 'payment.dart';

/// The single document `settings/business`. Public information only –
/// never put passwords or private customer data here (everyone can read it).
class BusinessSettings {
  const BusinessSettings({
    this.businessName = 'Santai Bites',
    this.tagline = 'Skewers · Potato · Drinks',
    this.location = '',
    this.contactNumber = '',
    this.email = '',
    this.whatsappNumber = '',
    this.status = BusinessStatus.closed,
    this.operatingHours = '',
    this.prepTime = '15–25 minutes',
    this.deliveryEnabled = true,
    this.pickupEnabled = true,
    this.deliveryFeeSen = 0,
    this.serviceAreas = '',
    this.pickupLocation = '',
    this.announcement = '',
    this.acceptCashOnDelivery = true,
    this.acceptCashOnPickup = true,
    this.acceptDuitNow = false,
    this.duitNowDetails = '',
    this.aboutText = '',
    this.isDemo = false,
    this.exists = true,
    this.updatedAt,
  });

  /// Used before the settings document has been created.
  static const missing = BusinessSettings(exists: false);

  final String businessName;
  final String tagline;
  final String location;
  final String contactNumber;
  final String email;

  /// WhatsApp number in international format without "+", e.g. 60123456789.
  final String whatsappNumber;
  final BusinessStatus status;
  final String operatingHours;
  final String prepTime;
  final bool deliveryEnabled;
  final bool pickupEnabled;
  final int deliveryFeeSen;
  final String serviceAreas;
  final String pickupLocation;
  final String announcement;
  final bool acceptCashOnDelivery;
  final bool acceptCashOnPickup;
  final bool acceptDuitNow;
  final String duitNowDetails;
  final String aboutText;
  final bool isDemo;
  final bool exists;
  final DateTime? updatedAt;

  bool get acceptsOrders => exists && status.acceptsOrders && (deliveryEnabled || pickupEnabled);

  bool fulfilmentEnabled(Fulfilment f) => f == Fulfilment.delivery ? deliveryEnabled : pickupEnabled;

  bool paymentEnabled(PaymentMethod m) => switch (m) {
        PaymentMethod.cashOnDelivery => acceptCashOnDelivery,
        PaymentMethod.cashOnPickup => acceptCashOnPickup,
        PaymentMethod.duitNow => acceptDuitNow,
      };

  List<PaymentMethod> paymentOptionsFor(Fulfilment f) =>
      PaymentMethod.values.where((m) => paymentEnabled(m) && m.supports(f)).toList();

  /// [wanted], or the other way if that one is switched off. null = none.
  Fulfilment? usableFulfilment(Fulfilment wanted) {
    if (fulfilmentEnabled(wanted)) return wanted;
    for (final f in Fulfilment.values) {
      if (fulfilmentEnabled(f)) return f;
    }
    return null;
  }

  int feeFor(Fulfilment f) => f == Fulfilment.delivery ? deliveryFeeSen : 0;

  factory BusinessSettings.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    if (!doc.exists) return missing;
    final d = doc.data()!;
    return BusinessSettings(
      businessName: (d['businessName'] ?? 'Santai Bites') as String,
      tagline: (d['tagline'] ?? '') as String,
      location: (d['location'] ?? '') as String,
      contactNumber: (d['contactNumber'] ?? '') as String,
      email: (d['email'] ?? '') as String,
      whatsappNumber: (d['whatsappNumber'] ?? '') as String,
      status: BusinessStatus.fromId(d['status'] as String?),
      operatingHours: (d['operatingHours'] ?? '') as String,
      prepTime: (d['prepTime'] ?? '') as String,
      deliveryEnabled: (d['deliveryEnabled'] ?? false) as bool,
      pickupEnabled: (d['pickupEnabled'] ?? false) as bool,
      deliveryFeeSen: (d['deliveryFeeSen'] ?? 0) as int,
      serviceAreas: (d['serviceAreas'] ?? '') as String,
      pickupLocation: (d['pickupLocation'] ?? '') as String,
      announcement: (d['announcement'] ?? '') as String,
      acceptCashOnDelivery: (d['acceptCashOnDelivery'] ?? false) as bool,
      acceptCashOnPickup: (d['acceptCashOnPickup'] ?? false) as bool,
      acceptDuitNow: (d['acceptDuitNow'] ?? false) as bool,
      duitNowDetails: (d['duitNowDetails'] ?? '') as String,
      aboutText: (d['aboutText'] ?? '') as String,
      isDemo: (d['isDemo'] ?? false) as bool,
      updatedAt: (d['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
        'businessName': businessName,
        'tagline': tagline,
        'location': location,
        'contactNumber': contactNumber,
        'email': email,
        'whatsappNumber': whatsappNumber,
        'status': status.id,
        'operatingHours': operatingHours,
        'prepTime': prepTime,
        'deliveryEnabled': deliveryEnabled,
        'pickupEnabled': pickupEnabled,
        'deliveryFeeSen': deliveryFeeSen,
        'serviceAreas': serviceAreas,
        'pickupLocation': pickupLocation,
        'announcement': announcement,
        'acceptCashOnDelivery': acceptCashOnDelivery,
        'acceptCashOnPickup': acceptCashOnPickup,
        'acceptDuitNow': acceptDuitNow,
        'duitNowDetails': duitNowDetails,
        'aboutText': aboutText,
        'isDemo': isDemo,
      };

  BusinessSettings copyWith({
    String? businessName,
    String? tagline,
    String? location,
    String? contactNumber,
    String? email,
    String? whatsappNumber,
    BusinessStatus? status,
    String? operatingHours,
    String? prepTime,
    bool? deliveryEnabled,
    bool? pickupEnabled,
    int? deliveryFeeSen,
    String? serviceAreas,
    String? pickupLocation,
    String? announcement,
    bool? acceptCashOnDelivery,
    bool? acceptCashOnPickup,
    bool? acceptDuitNow,
    String? duitNowDetails,
    String? aboutText,
    bool? isDemo,
  }) =>
      BusinessSettings(
        businessName: businessName ?? this.businessName,
        tagline: tagline ?? this.tagline,
        location: location ?? this.location,
        contactNumber: contactNumber ?? this.contactNumber,
        email: email ?? this.email,
        whatsappNumber: whatsappNumber ?? this.whatsappNumber,
        status: status ?? this.status,
        operatingHours: operatingHours ?? this.operatingHours,
        prepTime: prepTime ?? this.prepTime,
        deliveryEnabled: deliveryEnabled ?? this.deliveryEnabled,
        pickupEnabled: pickupEnabled ?? this.pickupEnabled,
        deliveryFeeSen: deliveryFeeSen ?? this.deliveryFeeSen,
        serviceAreas: serviceAreas ?? this.serviceAreas,
        pickupLocation: pickupLocation ?? this.pickupLocation,
        announcement: announcement ?? this.announcement,
        acceptCashOnDelivery: acceptCashOnDelivery ?? this.acceptCashOnDelivery,
        acceptCashOnPickup: acceptCashOnPickup ?? this.acceptCashOnPickup,
        acceptDuitNow: acceptDuitNow ?? this.acceptDuitNow,
        duitNowDetails: duitNowDetails ?? this.duitNowDetails,
        aboutText: aboutText ?? this.aboutText,
        isDemo: isDemo ?? this.isDemo,
        exists: exists,
        updatedAt: updatedAt,
      );
}
