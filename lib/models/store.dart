import 'model_parsing.dart';

class Store {
  final String id;
  final String name;
  final String address;
  final String? phone;
  final String? hours;
  final GeoLocation? location;
  final StorePricing pricing;

  Store({
    required this.id,
    required this.name,
    required this.address,
    this.phone,
    this.hours,
    this.location,
    this.pricing = const StorePricing(),
  });

  factory Store.fromMap(Map<String, dynamic> map, String id) {
    return Store(
      id: id,
      name: map['name'] ?? '',
      address: map['address'] ?? '',
      phone: map['phone'],
      hours: map['hours'],
      location: map['location'] != null
          ? GeoLocation.fromMap(map['location'])
          : null,
      pricing: map['pricing'] is Map
          ? StorePricing.fromMap(
              Map<String, dynamic>.from(map['pricing'] as Map),
            )
          : const StorePricing(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'address': address,
      'phone': phone,
      'hours': hours,
      'location': location?.toMap(),
      'pricing': pricing.toMap(),
    };
  }
}

class StorePricing {
  final double entryFee;
  final double hourlyFee;
  final int includedMinutes;

  const StorePricing({
    this.entryFee = 30,
    this.hourlyFee = 20,
    this.includedMinutes = 120,
  });

  factory StorePricing.fromMap(Map<String, dynamic> map) {
    return StorePricing(
      entryFee: (map['entryFee'] as num? ?? 30).toDouble(),
      hourlyFee: (map['hourlyFee'] as num? ?? 20).toDouble(),
      includedMinutes: (map['includedMinutes'] as num? ?? 120).toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'entryFee': entryFee,
      'hourlyFee': hourlyFee,
      'includedMinutes': includedMinutes,
    };
  }
}

class GeoLocation {
  final double latitude;
  final double longitude;

  GeoLocation({required this.latitude, required this.longitude});

  factory GeoLocation.fromMap(Map<String, dynamic> map) {
    return GeoLocation(
      latitude: (map['latitude'] ?? 0).toDouble(),
      longitude: (map['longitude'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {'latitude': latitude, 'longitude': longitude};
  }
}

class Seat {
  final String id;
  final String storeId;
  final String name;
  final int capacity;
  final String status;

  Seat({
    required this.id,
    required this.storeId,
    required this.name,
    required this.capacity,
    this.status = 'available',
  });

  factory Seat.fromMap(Map<String, dynamic> map, String id) {
    return Seat(
      id: id,
      storeId: map['storeId'] ?? '',
      name: map['name'] ?? '',
      capacity: map['capacity'] ?? 0,
      status: map['status'] ?? 'available',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'storeId': storeId,
      'name': name,
      'capacity': capacity,
      'status': status,
    };
  }

  Seat copyWith({
    String? id,
    String? storeId,
    String? name,
    int? capacity,
    String? status,
  }) {
    return Seat(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      name: name ?? this.name,
      capacity: capacity ?? this.capacity,
      status: status ?? this.status,
    );
  }
}

class Session {
  final String id;
  final String userId;
  final String storeId;
  final String? seatId;
  final DateTime startTime;
  final DateTime? endTime;
  final int people;
  final double fee;
  final String status;

  Session({
    required this.id,
    required this.userId,
    required this.storeId,
    this.seatId,
    required this.startTime,
    this.endTime,
    required this.people,
    this.fee = 0,
    this.status = 'active',
  });

  factory Session.fromMap(Map<String, dynamic> map, String id) {
    return Session(
      id: id,
      userId: map['userId'] ?? '',
      storeId: map['storeId'] ?? '',
      seatId: map['seatId'],
      startTime: dateTimeOrNow(map['startTime']),
      endTime: optionalDateTime(map['endTime']),
      people: map['people'] ?? 1,
      fee: (map['fee'] ?? 0).toDouble(),
      status: map['status'] ?? 'active',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'storeId': storeId,
      'seatId': seatId,
      'startTime': startTime,
      'endTime': endTime,
      'people': people,
      'fee': fee,
      'status': status,
    };
  }

  double calculateFee(
    double entryFee,
    double hourlyFee, {
    int includedMinutes = 120,
  }) {
    final duration = endTime != null
        ? endTime!.difference(startTime)
        : DateTime.now().difference(startTime);
    final overtimeMinutes =
        duration.inMilliseconds / Duration.millisecondsPerMinute -
        includedMinutes;

    if (overtimeMinutes <= 0) {
      return entryFee * people;
    }
    return entryFee * people + hourlyFee * (overtimeMinutes / 60) * people;
  }

  Session copyWith({
    String? id,
    String? userId,
    String? storeId,
    String? seatId,
    DateTime? startTime,
    DateTime? endTime,
    int? people,
    double? fee,
    String? status,
  }) {
    return Session(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      storeId: storeId ?? this.storeId,
      seatId: seatId ?? this.seatId,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      people: people ?? this.people,
      fee: fee ?? this.fee,
      status: status ?? this.status,
    );
  }
}

class Booking {
  final String id;
  final String userId;
  final String storeId;
  final String? seatId;
  final DateTime date;
  final String time;
  final int people;
  final int durationMinutes;
  final String status;

  Booking({
    required this.id,
    required this.userId,
    required this.storeId,
    this.seatId,
    required this.date,
    required this.time,
    required this.people,
    this.durationMinutes = 120,
    this.status = 'pending',
  });

  factory Booking.fromMap(Map<String, dynamic> map, String id) {
    return Booking(
      id: id,
      userId: map['userId'] ?? '',
      storeId: map['storeId'] ?? '',
      seatId: map['seatId'],
      date: dateTimeOrNow(map['date']),
      time: map['time'] ?? '',
      people: map['people'] ?? 1,
      durationMinutes: map['durationMinutes'] ?? 120,
      status: map['status'] ?? 'pending',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'storeId': storeId,
      'seatId': seatId,
      'date': date,
      'time': time,
      'people': people,
      'durationMinutes': durationMinutes,
      'status': status,
    };
  }

  DateTime get startAt {
    final parts = time.split(':');
    final hour = parts.isNotEmpty ? int.tryParse(parts.first) ?? 0 : 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  DateTime get endAt => startAt.add(Duration(minutes: durationMinutes));

  Booking copyWith({
    String? id,
    String? userId,
    String? storeId,
    String? seatId,
    DateTime? date,
    String? time,
    int? people,
    int? durationMinutes,
    String? status,
  }) {
    return Booking(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      storeId: storeId ?? this.storeId,
      seatId: seatId ?? this.seatId,
      date: date ?? this.date,
      time: time ?? this.time,
      people: people ?? this.people,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      status: status ?? this.status,
    );
  }
}
