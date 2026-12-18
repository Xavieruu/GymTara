import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/check_in_repository.dart';

final checkInProvider = Provider<CheckInRepository>(
  (_) => throw StateError('Missing check-in repository'),
);
