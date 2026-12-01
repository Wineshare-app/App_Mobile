import 'package:permissionrequest/permissons_package.dart';

PermissionConfig initPermissionConfig() {
  return PermissionConfig(
    permissions: <PermissionDataModel>[
      kDefaultLocationPermission,
      kDefaultNotifPushPermission,
    ],
  );
}
