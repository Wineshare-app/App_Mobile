import 'package:easy_localization/easy_localization.dart';

enum AddressLabel { home, work, other }

extension AddresseLabelExtension on AddressLabel {
  String get translate => "app.address.$name".tr();
}
