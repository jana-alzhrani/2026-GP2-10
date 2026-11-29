import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

class StatsRefresher {
  static void refresh() {
    FirebaseFunctions.instanceFor(region: 'europe-west1')
        .httpsCallable('refreshPublicStats')
        .call()
        .then((_) {}, onError: (e) => debugPrint('Stats refresh error: $e'));
  }
}
