import 'package:apni_dairy/mascot/mascot_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final mascotControllerProvider =
    NotifierProvider<MascotController, MascotState>(MascotController.new);

class MascotController extends Notifier<MascotState> {
  @override
  MascotState build() => MascotState.idle;
  void show(MascotState next) => state = next;
  void reset() => state = MascotState.idle;
}
