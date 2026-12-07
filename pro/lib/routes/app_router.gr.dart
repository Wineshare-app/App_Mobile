// **************************************************************************
// AutoRouteGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AutoRouteGenerator
// **************************************************************************
//
// ignore_for_file: type=lint

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:auto_route/auto_route.dart' as _i27;
import 'package:auto_route/empty_router_widgets.dart' as _i17;
import 'package:commun/commun.dart' as _i31;
import 'package:flutter/material.dart' as _i28;
import 'package:kosmos_chat/kosmos_chat.dart' as _i16;
import 'package:permissionrequest/permissons_package.dart' as _i29;
import 'package:skeleton/skeleton.dart' as _i1;

import '../model/pro_promotion.dart' as _i32;
import '../model/wine_entry.dart' as _i33;
import '../view/page/establishment/establishment_onboarding_page.dart' as _i4;
import '../view/page/establishment/establishment_preview_page.dart' as _i5;
import '../view/page/establishment/establishment_stats_page.dart' as _i22;
import '../view/page/establishment/establishment_tab_page.dart' as _i21;
import '../view/page/events/event_form_page.dart' as _i8;
import '../view/page/events/events_tab_page.dart' as _i18;
import '../view/page/events/promotion_form_page.dart' as _i9;
import '../view/page/kyb/kyb_page.dart' as _i3;
import '../view/page/maintenance_page.dart' as _i14;
import '../view/page/messages/messages_tab_page.dart' as _i20;
import '../view/page/notifications/notifications_page.dart' as _i7;
import '../view/page/onboarding/permissions_page.dart' as _i2;
import '../view/page/pro_success_page.dart' as _i10;
import '../view/page/profile/user_profile_page.dart' as _i6;
import '../view/page/report/report_page.dart' as _i13;
import '../view/page/settings/blocked_users_page.dart' as _i26;
import '../view/page/settings/my_account_page.dart' as _i24;
import '../view/page/settings/phone_number_page.dart' as _i25;
import '../view/page/settings/safe_settings_pages.dart' as _i23;
import '../view/page/wine_list/wine_form_page.dart' as _i11;
import '../view/page/wine_list/wine_import_page.dart' as _i12;
import '../view/page/wine_list/wine_list_tab_page.dart' as _i19;
import '../view/shell/pro_shell_page.dart' as _i15;
import 'kyb_guard.dart' as _i30;

class AppRouter extends _i27.RootStackRouter {
  AppRouter({
    _i28.GlobalKey<_i28.NavigatorState>? navigatorKey,
    required this.isConnectedGuard,
    required this.permissionGuard,
    required this.kybGuard,
    required this.isNotConnectedGuard,
  }) : super(navigatorKey);

  final _i1.IsConnectedGuard isConnectedGuard;

  final _i29.PermissionGuard permissionGuard;

  final _i30.KybGuard kybGuard;

  final _i1.IsNotConnectedGuard isNotConnectedGuard;

  @override
  final Map<String, _i27.PageFactory> pagesMap = {
    LoggedUserAppCoreRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i1.LoggedUserAppCorePage(),
      );
    },
    AuthParentRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i1.AuthParentPage(),
      );
    },
    PermissionsRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i2.PermissionsPage(),
      );
    },
    KybRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i3.KybPage(),
      );
    },
    EstablishmentOnboardingRoute.name: (routeData) {
      final args = routeData.argsAs<EstablishmentOnboardingRouteArgs>(
          orElse: () => const EstablishmentOnboardingRouteArgs());
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i4.EstablishmentOnboardingPage(
          key: args.key,
          onFinished: args.onFinished,
        ),
      );
    },
    EstablishmentPreviewRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i5.EstablishmentPreviewPage(),
      );
    },
    UserProfileRoute.name: (routeData) {
      final pathParams = routeData.inheritedPathParams;
      final args = routeData.argsAs<UserProfileRouteArgs>(
          orElse: () => UserProfileRouteArgs(uid: pathParams.getString('uid')));
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i6.UserProfilePage(
          key: args.key,
          uid: args.uid,
        ),
      );
    },
    NotificationsRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i7.NotificationsPage(),
      );
    },
    EventFormRoute.name: (routeData) {
      final args = routeData.argsAs<EventFormRouteArgs>(
          orElse: () => const EventFormRouteArgs());
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i8.EventFormPage(
          key: args.key,
          event: args.event,
        ),
      );
    },
    PromotionFormRoute.name: (routeData) {
      final args = routeData.argsAs<PromotionFormRouteArgs>(
          orElse: () => const PromotionFormRouteArgs());
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i9.PromotionFormPage(
          key: args.key,
          promotion: args.promotion,
        ),
      );
    },
    ProSuccessRoute.name: (routeData) {
      final args = routeData.argsAs<ProSuccessRouteArgs>();
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i10.ProSuccessPage(
          key: args.key,
          title: args.title,
          message: args.message,
        ),
      );
    },
    WineFormRoute.name: (routeData) {
      final args = routeData.argsAs<WineFormRouteArgs>(
          orElse: () => const WineFormRouteArgs());
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i11.WineFormPage(
          key: args.key,
          entry: args.entry,
        ),
      );
    },
    WineImportRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i12.WineImportPage(),
      );
    },
    ReportRoute.name: (routeData) {
      final args = routeData.argsAs<ReportRouteArgs>();
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i13.ReportPage(
          key: args.key,
          postId: args.postId,
        ),
      );
    },
    LegalInformationRoute.name: (routeData) {
      final pathParams = routeData.inheritedPathParams;
      final args = routeData.argsAs<LegalInformationRouteArgs>(
          orElse: () =>
              LegalInformationRouteArgs(info: pathParams.getString('info')));
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i1.LegalInformationPage(
          key: args.key,
          info: args.info,
        ),
      );
    },
    MaintenanceRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i14.MaintenancePage(),
      );
    },
    ProShellRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i15.ProShellPage(),
      );
    },
    ProfileParentRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i1.ProfileParentPage(),
      );
    },
    TchatMessageRoute.name: (routeData) {
      final pathParams = routeData.inheritedPathParams;
      final args = routeData.argsAs<TchatMessageRouteArgs>(
          orElse: () =>
              TchatMessageRouteArgs(tchatId: pathParams.getString('tchatId')));
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i16.TchatMessagePage(
          key: args.key,
          tchatId: args.tchatId,
          tchat: args.tchat,
        ),
      );
    },
    MediaPreviewerSpecialRoute.name: (routeData) {
      final pathParams = routeData.inheritedPathParams;
      final args = routeData.argsAs<MediaPreviewerSpecialRouteArgs>(
          orElse: () => MediaPreviewerSpecialRouteArgs(
              tchatId: pathParams.getString('tchatId')));
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i16.MediaPreviewerSpecialPage(
          key: args.key,
          tchatId: args.tchatId,
        ),
      );
    },
    EstablishmentTabRouter.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i17.EmptyRouterPage(),
      );
    },
    EventsTabRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i18.EventsTabPage(),
      );
    },
    WineListTabRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i19.WineListTabPage(),
      );
    },
    MessagesTabRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i20.MessagesTabPage(),
      );
    },
    EstablishmentTabRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i21.EstablishmentTabPage(),
      );
    },
    EstablishmentStatsRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i22.EstablishmentStatsPage(),
      );
    },
    SafeSettingsRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i23.SafeSettingsPage(),
      );
    },
    SafeSubNodeRoute.name: (routeData) {
      final pathParams = routeData.inheritedPathParams;
      final args = routeData.argsAs<SafeSubNodeRouteArgs>(
          orElse: () => SafeSubNodeRouteArgs(
              parentCelluleTag: pathParams.getString('nodeTag')));
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i23.SafeSubNodePage(
          key: args.key,
          parentCelluleTag: args.parentCelluleTag,
        ),
      );
    },
    MyAccountRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i24.MyAccountPage(),
      );
    },
    ChangeEmailRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i1.ChangeEmailPage(),
      );
    },
    ChangePasswordRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i1.ChangePasswordPage(),
      );
    },
    PhoneNumberRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i25.PhoneNumberPage(),
      );
    },
    BlockedUsersRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i26.BlockedUsersPage(),
      );
    },
    LoginRoute.name: (routeData) {
      final args = routeData.argsAs<LoginRouteArgs>(
          orElse: () => const LoginRouteArgs());
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i1.LoginPage(
          key: args.key,
          onLoginSuccess: args.onLoginSuccess,
        ),
      );
    },
    PhoneLoginRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i1.PhoneLoginPage(),
      );
    },
    CreateAccountRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i1.CreateAccountPage(),
      );
    },
    ResetPasswordRoute.name: (routeData) {
      return _i27.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i1.ResetPasswordPage(),
      );
    },
  };

  @override
  List<_i27.RouteConfig> get routes => [
        _i27.RouteConfig(
          '/#redirect',
          path: '/',
          redirectTo: 'app',
          fullMatch: true,
        ),
        _i27.RouteConfig(
          LoggedUserAppCoreRoute.name,
          path: 'app',
          guards: [
            isConnectedGuard,
            permissionGuard,
            kybGuard,
          ],
          children: [
            _i27.RouteConfig(
              '#redirect',
              path: '',
              parent: LoggedUserAppCoreRoute.name,
              redirectTo: 'shell',
              fullMatch: true,
            ),
            _i27.RouteConfig(
              ProShellRoute.name,
              path: 'shell',
              parent: LoggedUserAppCoreRoute.name,
              children: [
                _i27.RouteConfig(
                  '#redirect',
                  path: '',
                  parent: ProShellRoute.name,
                  redirectTo: 'establishment',
                  fullMatch: true,
                ),
                _i27.RouteConfig(
                  EstablishmentTabRouter.name,
                  path: 'establishment',
                  parent: ProShellRoute.name,
                  children: [
                    _i27.RouteConfig(
                      EstablishmentTabRoute.name,
                      path: '',
                      parent: EstablishmentTabRouter.name,
                    ),
                    _i27.RouteConfig(
                      EstablishmentStatsRoute.name,
                      path: 'stats',
                      parent: EstablishmentTabRouter.name,
                    ),
                  ],
                ),
                _i27.RouteConfig(
                  EventsTabRoute.name,
                  path: 'events',
                  parent: ProShellRoute.name,
                ),
                _i27.RouteConfig(
                  WineListTabRoute.name,
                  path: 'wine-list',
                  parent: ProShellRoute.name,
                ),
                _i27.RouteConfig(
                  MessagesTabRoute.name,
                  path: 'messages',
                  parent: ProShellRoute.name,
                ),
              ],
            ),
            _i27.RouteConfig(
              ProfileParentRoute.name,
              path: 'profile',
              parent: LoggedUserAppCoreRoute.name,
              guards: [isConnectedGuard],
              children: [
                _i27.RouteConfig(
                  '#redirect',
                  path: '',
                  parent: ProfileParentRoute.name,
                  redirectTo: 'settings',
                  fullMatch: true,
                ),
                _i27.RouteConfig(
                  SafeSettingsRoute.name,
                  path: 'settings',
                  parent: ProfileParentRoute.name,
                ),
                _i27.RouteConfig(
                  SafeSubNodeRoute.name,
                  path: 'settings/:nodeTag',
                  parent: ProfileParentRoute.name,
                ),
                _i27.RouteConfig(
                  MyAccountRoute.name,
                  path: 'my-account',
                  parent: ProfileParentRoute.name,
                ),
                _i27.RouteConfig(
                  ChangeEmailRoute.name,
                  path: 'security/email',
                  parent: ProfileParentRoute.name,
                ),
                _i27.RouteConfig(
                  ChangePasswordRoute.name,
                  path: 'security/password',
                  parent: ProfileParentRoute.name,
                ),
                _i27.RouteConfig(
                  PhoneNumberRoute.name,
                  path: 'security/phone-number',
                  parent: ProfileParentRoute.name,
                ),
                _i27.RouteConfig(
                  BlockedUsersRoute.name,
                  path: 'blocked-users',
                  parent: ProfileParentRoute.name,
                ),
              ],
            ),
            _i27.RouteConfig(
              TchatMessageRoute.name,
              path: 'tchat/:tchatId',
              parent: LoggedUserAppCoreRoute.name,
            ),
            _i27.RouteConfig(
              MediaPreviewerSpecialRoute.name,
              path: 'tchat/:tchatId/picker',
              parent: LoggedUserAppCoreRoute.name,
            ),
          ],
        ),
        _i27.RouteConfig(
          AuthParentRoute.name,
          path: '/auth',
          guards: [isNotConnectedGuard],
          children: [
            _i27.RouteConfig(
              '#redirect',
              path: '',
              parent: AuthParentRoute.name,
              redirectTo: 'login',
              fullMatch: true,
            ),
            _i27.RouteConfig(
              LoginRoute.name,
              path: 'login',
              parent: AuthParentRoute.name,
            ),
            _i27.RouteConfig(
              PhoneLoginRoute.name,
              path: 'login-with-phone',
              parent: AuthParentRoute.name,
            ),
            _i27.RouteConfig(
              CreateAccountRoute.name,
              path: 'create-account',
              parent: AuthParentRoute.name,
            ),
            _i27.RouteConfig(
              ResetPasswordRoute.name,
              path: 'reset-password',
              parent: AuthParentRoute.name,
            ),
          ],
        ),
        _i27.RouteConfig(
          PermissionsRoute.name,
          path: 'permission',
        ),
        _i27.RouteConfig(
          KybRoute.name,
          path: 'kyb',
        ),
        _i27.RouteConfig(
          EstablishmentOnboardingRoute.name,
          path: 'profil-completion',
          guards: [isConnectedGuard],
        ),
        _i27.RouteConfig(
          EstablishmentPreviewRoute.name,
          path: 'establishment-preview',
        ),
        _i27.RouteConfig(
          UserProfileRoute.name,
          path: 'user/:uid',
        ),
        _i27.RouteConfig(
          NotificationsRoute.name,
          path: 'notifications',
          guards: [isConnectedGuard],
        ),
        _i27.RouteConfig(
          EventFormRoute.name,
          path: 'event-form',
        ),
        _i27.RouteConfig(
          PromotionFormRoute.name,
          path: 'promotion-form',
        ),
        _i27.RouteConfig(
          ProSuccessRoute.name,
          path: 'pro-success',
        ),
        _i27.RouteConfig(
          WineFormRoute.name,
          path: 'wine-form',
        ),
        _i27.RouteConfig(
          WineImportRoute.name,
          path: 'wine-import',
        ),
        _i27.RouteConfig(
          ReportRoute.name,
          path: 'report',
        ),
        _i27.RouteConfig(
          LegalInformationRoute.name,
          path: 'legal-information/:info',
        ),
        _i27.RouteConfig(
          MaintenanceRoute.name,
          path: '/maintenance',
        ),
        _i27.RouteConfig(
          '*#redirect',
          path: '*',
          redirectTo: '/',
          fullMatch: true,
        ),
      ];
}

/// generated route for
/// [_i1.LoggedUserAppCorePage]
class LoggedUserAppCoreRoute extends _i27.PageRouteInfo<void> {
  const LoggedUserAppCoreRoute({List<_i27.PageRouteInfo>? children})
      : super(
          LoggedUserAppCoreRoute.name,
          path: 'app',
          initialChildren: children,
        );

  static const String name = 'LoggedUserAppCoreRoute';
}

/// generated route for
/// [_i1.AuthParentPage]
class AuthParentRoute extends _i27.PageRouteInfo<void> {
  const AuthParentRoute({List<_i27.PageRouteInfo>? children})
      : super(
          AuthParentRoute.name,
          path: '/auth',
          initialChildren: children,
        );

  static const String name = 'AuthParentRoute';
}

/// generated route for
/// [_i2.PermissionsPage]
class PermissionsRoute extends _i27.PageRouteInfo<void> {
  const PermissionsRoute()
      : super(
          PermissionsRoute.name,
          path: 'permission',
        );

  static const String name = 'PermissionsRoute';
}

/// generated route for
/// [_i3.KybPage]
class KybRoute extends _i27.PageRouteInfo<void> {
  const KybRoute()
      : super(
          KybRoute.name,
          path: 'kyb',
        );

  static const String name = 'KybRoute';
}

/// generated route for
/// [_i4.EstablishmentOnboardingPage]
class EstablishmentOnboardingRoute
    extends _i27.PageRouteInfo<EstablishmentOnboardingRouteArgs> {
  EstablishmentOnboardingRoute({
    _i28.Key? key,
    void Function()? onFinished,
  }) : super(
          EstablishmentOnboardingRoute.name,
          path: 'profil-completion',
          args: EstablishmentOnboardingRouteArgs(
            key: key,
            onFinished: onFinished,
          ),
        );

  static const String name = 'EstablishmentOnboardingRoute';
}

class EstablishmentOnboardingRouteArgs {
  const EstablishmentOnboardingRouteArgs({
    this.key,
    this.onFinished,
  });

  final _i28.Key? key;

  final void Function()? onFinished;

  @override
  String toString() {
    return 'EstablishmentOnboardingRouteArgs{key: $key, onFinished: $onFinished}';
  }
}

/// generated route for
/// [_i5.EstablishmentPreviewPage]
class EstablishmentPreviewRoute extends _i27.PageRouteInfo<void> {
  const EstablishmentPreviewRoute()
      : super(
          EstablishmentPreviewRoute.name,
          path: 'establishment-preview',
        );

  static const String name = 'EstablishmentPreviewRoute';
}

/// generated route for
/// [_i6.UserProfilePage]
class UserProfileRoute extends _i27.PageRouteInfo<UserProfileRouteArgs> {
  UserProfileRoute({
    _i28.Key? key,
    required String uid,
  }) : super(
          UserProfileRoute.name,
          path: 'user/:uid',
          args: UserProfileRouteArgs(
            key: key,
            uid: uid,
          ),
          rawPathParams: {'uid': uid},
        );

  static const String name = 'UserProfileRoute';
}

class UserProfileRouteArgs {
  const UserProfileRouteArgs({
    this.key,
    required this.uid,
  });

  final _i28.Key? key;

  final String uid;

  @override
  String toString() {
    return 'UserProfileRouteArgs{key: $key, uid: $uid}';
  }
}

/// generated route for
/// [_i7.NotificationsPage]
class NotificationsRoute extends _i27.PageRouteInfo<void> {
  const NotificationsRoute()
      : super(
          NotificationsRoute.name,
          path: 'notifications',
        );

  static const String name = 'NotificationsRoute';
}

/// generated route for
/// [_i8.EventFormPage]
class EventFormRoute extends _i27.PageRouteInfo<EventFormRouteArgs> {
  EventFormRoute({
    _i28.Key? key,
    _i31.EventModel? event,
  }) : super(
          EventFormRoute.name,
          path: 'event-form',
          args: EventFormRouteArgs(
            key: key,
            event: event,
          ),
        );

  static const String name = 'EventFormRoute';
}

class EventFormRouteArgs {
  const EventFormRouteArgs({
    this.key,
    this.event,
  });

  final _i28.Key? key;

  final _i31.EventModel? event;

  @override
  String toString() {
    return 'EventFormRouteArgs{key: $key, event: $event}';
  }
}

/// generated route for
/// [_i9.PromotionFormPage]
class PromotionFormRoute extends _i27.PageRouteInfo<PromotionFormRouteArgs> {
  PromotionFormRoute({
    _i28.Key? key,
    _i32.ProPromotion? promotion,
  }) : super(
          PromotionFormRoute.name,
          path: 'promotion-form',
          args: PromotionFormRouteArgs(
            key: key,
            promotion: promotion,
          ),
        );

  static const String name = 'PromotionFormRoute';
}

class PromotionFormRouteArgs {
  const PromotionFormRouteArgs({
    this.key,
    this.promotion,
  });

  final _i28.Key? key;

  final _i32.ProPromotion? promotion;

  @override
  String toString() {
    return 'PromotionFormRouteArgs{key: $key, promotion: $promotion}';
  }
}

/// generated route for
/// [_i10.ProSuccessPage]
class ProSuccessRoute extends _i27.PageRouteInfo<ProSuccessRouteArgs> {
  ProSuccessRoute({
    _i28.Key? key,
    required String title,
    required String message,
  }) : super(
          ProSuccessRoute.name,
          path: 'pro-success',
          args: ProSuccessRouteArgs(
            key: key,
            title: title,
            message: message,
          ),
        );

  static const String name = 'ProSuccessRoute';
}

class ProSuccessRouteArgs {
  const ProSuccessRouteArgs({
    this.key,
    required this.title,
    required this.message,
  });

  final _i28.Key? key;

  final String title;

  final String message;

  @override
  String toString() {
    return 'ProSuccessRouteArgs{key: $key, title: $title, message: $message}';
  }
}

/// generated route for
/// [_i11.WineFormPage]
class WineFormRoute extends _i27.PageRouteInfo<WineFormRouteArgs> {
  WineFormRoute({
    _i28.Key? key,
    _i33.WineEntry? entry,
  }) : super(
          WineFormRoute.name,
          path: 'wine-form',
          args: WineFormRouteArgs(
            key: key,
            entry: entry,
          ),
        );

  static const String name = 'WineFormRoute';
}

class WineFormRouteArgs {
  const WineFormRouteArgs({
    this.key,
    this.entry,
  });

  final _i28.Key? key;

  final _i33.WineEntry? entry;

  @override
  String toString() {
    return 'WineFormRouteArgs{key: $key, entry: $entry}';
  }
}

/// generated route for
/// [_i12.WineImportPage]
class WineImportRoute extends _i27.PageRouteInfo<void> {
  const WineImportRoute()
      : super(
          WineImportRoute.name,
          path: 'wine-import',
        );

  static const String name = 'WineImportRoute';
}

/// generated route for
/// [_i13.ReportPage]
class ReportRoute extends _i27.PageRouteInfo<ReportRouteArgs> {
  ReportRoute({
    _i28.Key? key,
    required String postId,
  }) : super(
          ReportRoute.name,
          path: 'report',
          args: ReportRouteArgs(
            key: key,
            postId: postId,
          ),
        );

  static const String name = 'ReportRoute';
}

class ReportRouteArgs {
  const ReportRouteArgs({
    this.key,
    required this.postId,
  });

  final _i28.Key? key;

  final String postId;

  @override
  String toString() {
    return 'ReportRouteArgs{key: $key, postId: $postId}';
  }
}

/// generated route for
/// [_i1.LegalInformationPage]
class LegalInformationRoute
    extends _i27.PageRouteInfo<LegalInformationRouteArgs> {
  LegalInformationRoute({
    _i28.Key? key,
    required String info,
  }) : super(
          LegalInformationRoute.name,
          path: 'legal-information/:info',
          args: LegalInformationRouteArgs(
            key: key,
            info: info,
          ),
          rawPathParams: {'info': info},
        );

  static const String name = 'LegalInformationRoute';
}

class LegalInformationRouteArgs {
  const LegalInformationRouteArgs({
    this.key,
    required this.info,
  });

  final _i28.Key? key;

  final String info;

  @override
  String toString() {
    return 'LegalInformationRouteArgs{key: $key, info: $info}';
  }
}

/// generated route for
/// [_i14.MaintenancePage]
class MaintenanceRoute extends _i27.PageRouteInfo<void> {
  const MaintenanceRoute()
      : super(
          MaintenanceRoute.name,
          path: '/maintenance',
        );

  static const String name = 'MaintenanceRoute';
}

/// generated route for
/// [_i15.ProShellPage]
class ProShellRoute extends _i27.PageRouteInfo<void> {
  const ProShellRoute({List<_i27.PageRouteInfo>? children})
      : super(
          ProShellRoute.name,
          path: 'shell',
          initialChildren: children,
        );

  static const String name = 'ProShellRoute';
}

/// generated route for
/// [_i1.ProfileParentPage]
class ProfileParentRoute extends _i27.PageRouteInfo<void> {
  const ProfileParentRoute({List<_i27.PageRouteInfo>? children})
      : super(
          ProfileParentRoute.name,
          path: 'profile',
          initialChildren: children,
        );

  static const String name = 'ProfileParentRoute';
}

/// generated route for
/// [_i16.TchatMessagePage]
class TchatMessageRoute extends _i27.PageRouteInfo<TchatMessageRouteArgs> {
  TchatMessageRoute({
    _i28.Key? key,
    required String tchatId,
    _i16.TchatModel? tchat,
  }) : super(
          TchatMessageRoute.name,
          path: 'tchat/:tchatId',
          args: TchatMessageRouteArgs(
            key: key,
            tchatId: tchatId,
            tchat: tchat,
          ),
          rawPathParams: {'tchatId': tchatId},
        );

  static const String name = 'TchatMessageRoute';
}

class TchatMessageRouteArgs {
  const TchatMessageRouteArgs({
    this.key,
    required this.tchatId,
    this.tchat,
  });

  final _i28.Key? key;

  final String tchatId;

  final _i16.TchatModel? tchat;

  @override
  String toString() {
    return 'TchatMessageRouteArgs{key: $key, tchatId: $tchatId, tchat: $tchat}';
  }
}

/// generated route for
/// [_i16.MediaPreviewerSpecialPage]
class MediaPreviewerSpecialRoute
    extends _i27.PageRouteInfo<MediaPreviewerSpecialRouteArgs> {
  MediaPreviewerSpecialRoute({
    _i28.Key? key,
    required String tchatId,
  }) : super(
          MediaPreviewerSpecialRoute.name,
          path: 'tchat/:tchatId/picker',
          args: MediaPreviewerSpecialRouteArgs(
            key: key,
            tchatId: tchatId,
          ),
          rawPathParams: {'tchatId': tchatId},
        );

  static const String name = 'MediaPreviewerSpecialRoute';
}

class MediaPreviewerSpecialRouteArgs {
  const MediaPreviewerSpecialRouteArgs({
    this.key,
    required this.tchatId,
  });

  final _i28.Key? key;

  final String tchatId;

  @override
  String toString() {
    return 'MediaPreviewerSpecialRouteArgs{key: $key, tchatId: $tchatId}';
  }
}

/// generated route for
/// [_i17.EmptyRouterPage]
class EstablishmentTabRouter extends _i27.PageRouteInfo<void> {
  const EstablishmentTabRouter({List<_i27.PageRouteInfo>? children})
      : super(
          EstablishmentTabRouter.name,
          path: 'establishment',
          initialChildren: children,
        );

  static const String name = 'EstablishmentTabRouter';
}

/// generated route for
/// [_i18.EventsTabPage]
class EventsTabRoute extends _i27.PageRouteInfo<void> {
  const EventsTabRoute()
      : super(
          EventsTabRoute.name,
          path: 'events',
        );

  static const String name = 'EventsTabRoute';
}

/// generated route for
/// [_i19.WineListTabPage]
class WineListTabRoute extends _i27.PageRouteInfo<void> {
  const WineListTabRoute()
      : super(
          WineListTabRoute.name,
          path: 'wine-list',
        );

  static const String name = 'WineListTabRoute';
}

/// generated route for
/// [_i20.MessagesTabPage]
class MessagesTabRoute extends _i27.PageRouteInfo<void> {
  const MessagesTabRoute()
      : super(
          MessagesTabRoute.name,
          path: 'messages',
        );

  static const String name = 'MessagesTabRoute';
}

/// generated route for
/// [_i21.EstablishmentTabPage]
class EstablishmentTabRoute extends _i27.PageRouteInfo<void> {
  const EstablishmentTabRoute()
      : super(
          EstablishmentTabRoute.name,
          path: '',
        );

  static const String name = 'EstablishmentTabRoute';
}

/// generated route for
/// [_i22.EstablishmentStatsPage]
class EstablishmentStatsRoute extends _i27.PageRouteInfo<void> {
  const EstablishmentStatsRoute()
      : super(
          EstablishmentStatsRoute.name,
          path: 'stats',
        );

  static const String name = 'EstablishmentStatsRoute';
}

/// generated route for
/// [_i23.SafeSettingsPage]
class SafeSettingsRoute extends _i27.PageRouteInfo<void> {
  const SafeSettingsRoute()
      : super(
          SafeSettingsRoute.name,
          path: 'settings',
        );

  static const String name = 'SafeSettingsRoute';
}

/// generated route for
/// [_i23.SafeSubNodePage]
class SafeSubNodeRoute extends _i27.PageRouteInfo<SafeSubNodeRouteArgs> {
  SafeSubNodeRoute({
    _i28.Key? key,
    required String parentCelluleTag,
  }) : super(
          SafeSubNodeRoute.name,
          path: 'settings/:nodeTag',
          args: SafeSubNodeRouteArgs(
            key: key,
            parentCelluleTag: parentCelluleTag,
          ),
          rawPathParams: {'nodeTag': parentCelluleTag},
        );

  static const String name = 'SafeSubNodeRoute';
}

class SafeSubNodeRouteArgs {
  const SafeSubNodeRouteArgs({
    this.key,
    required this.parentCelluleTag,
  });

  final _i28.Key? key;

  final String parentCelluleTag;

  @override
  String toString() {
    return 'SafeSubNodeRouteArgs{key: $key, parentCelluleTag: $parentCelluleTag}';
  }
}

/// generated route for
/// [_i24.MyAccountPage]
class MyAccountRoute extends _i27.PageRouteInfo<void> {
  const MyAccountRoute()
      : super(
          MyAccountRoute.name,
          path: 'my-account',
        );

  static const String name = 'MyAccountRoute';
}

/// generated route for
/// [_i1.ChangeEmailPage]
class ChangeEmailRoute extends _i27.PageRouteInfo<void> {
  const ChangeEmailRoute()
      : super(
          ChangeEmailRoute.name,
          path: 'security/email',
        );

  static const String name = 'ChangeEmailRoute';
}

/// generated route for
/// [_i1.ChangePasswordPage]
class ChangePasswordRoute extends _i27.PageRouteInfo<void> {
  const ChangePasswordRoute()
      : super(
          ChangePasswordRoute.name,
          path: 'security/password',
        );

  static const String name = 'ChangePasswordRoute';
}

/// generated route for
/// [_i25.PhoneNumberPage]
class PhoneNumberRoute extends _i27.PageRouteInfo<void> {
  const PhoneNumberRoute()
      : super(
          PhoneNumberRoute.name,
          path: 'security/phone-number',
        );

  static const String name = 'PhoneNumberRoute';
}

/// generated route for
/// [_i26.BlockedUsersPage]
class BlockedUsersRoute extends _i27.PageRouteInfo<void> {
  const BlockedUsersRoute()
      : super(
          BlockedUsersRoute.name,
          path: 'blocked-users',
        );

  static const String name = 'BlockedUsersRoute';
}

/// generated route for
/// [_i1.LoginPage]
class LoginRoute extends _i27.PageRouteInfo<LoginRouteArgs> {
  LoginRoute({
    _i28.Key? key,
    void Function(_i28.BuildContext)? onLoginSuccess,
  }) : super(
          LoginRoute.name,
          path: 'login',
          args: LoginRouteArgs(
            key: key,
            onLoginSuccess: onLoginSuccess,
          ),
        );

  static const String name = 'LoginRoute';
}

class LoginRouteArgs {
  const LoginRouteArgs({
    this.key,
    this.onLoginSuccess,
  });

  final _i28.Key? key;

  final void Function(_i28.BuildContext)? onLoginSuccess;

  @override
  String toString() {
    return 'LoginRouteArgs{key: $key, onLoginSuccess: $onLoginSuccess}';
  }
}

/// generated route for
/// [_i1.PhoneLoginPage]
class PhoneLoginRoute extends _i27.PageRouteInfo<void> {
  const PhoneLoginRoute()
      : super(
          PhoneLoginRoute.name,
          path: 'login-with-phone',
        );

  static const String name = 'PhoneLoginRoute';
}

/// generated route for
/// [_i1.CreateAccountPage]
class CreateAccountRoute extends _i27.PageRouteInfo<void> {
  const CreateAccountRoute()
      : super(
          CreateAccountRoute.name,
          path: 'create-account',
        );

  static const String name = 'CreateAccountRoute';
}

/// generated route for
/// [_i1.ResetPasswordPage]
class ResetPasswordRoute extends _i27.PageRouteInfo<void> {
  const ResetPasswordRoute()
      : super(
          ResetPasswordRoute.name,
          path: 'reset-password',
        );

  static const String name = 'ResetPasswordRoute';
}
