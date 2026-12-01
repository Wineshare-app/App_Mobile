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
import 'dart:io' as _i39;

import 'package:auto_route/auto_route.dart' as _i35;
import 'package:cloud_firestore/cloud_firestore.dart' as _i37;
import 'package:commun/commun.dart' as _i38;
import 'package:flutter/material.dart' as _i36;
import 'package:kosmos_chat/kosmos_chat.dart' as _i26;
import 'package:skeleton/skeleton.dart' as _i1;

import '../view/page/blog/article_page.dart' as _i18;
import '../view/page/blog/blog_page.dart' as _i17;
import '../view/page/establishment/establishment_page.dart' as _i10;
import '../view/page/establishment/wine_list_page.dart' as _i11;
import '../view/page/events/event_page.dart' as _i12;
import '../view/page/events/events_page.dart' as _i28;
import '../view/page/explore/explore_page.dart' as _i30;
import '../view/page/home/home_page.dart' as _i27;
import '../view/page/maintenance_page.dart' as _i24;
import '../view/page/map/map_page.dart' as _i29;
import '../view/page/media/media_viewer_page.dart' as _i6;
import '../view/page/messages/messages_page.dart' as _i8;
import '../view/page/notifications/notifications_page.dart' as _i15;
import '../view/page/onboarding/permissions_page.dart' as _i4;
import '../view/page/onboarding/profil_completion_page.dart' as _i2;
import '../view/page/onboarding/referral_code_page.dart' as _i3;
import '../view/page/post/post_page.dart' as _i16;
import '../view/page/profile/profile_tab_page.dart' as _i31;
import '../view/page/profile/user_profile_page.dart' as _i7;
import '../view/page/promotions/promotion_page.dart' as _i14;
import '../view/page/promotions/promotions_page.dart' as _i13;
import '../view/page/publish/capture_page.dart' as _i19;
import '../view/page/publish/crop_page.dart' as _i20;
import '../view/page/publish/publish_form_page.dart' as _i22;
import '../view/page/publish/publish_success_page.dart' as _i23;
import '../view/page/publish/video_preview_page.dart' as _i21;
import '../view/page/report/report_page.dart' as _i5;
import '../view/page/settings/blocked_users_page.dart' as _i33;
import '../view/page/settings/my_account_page.dart' as _i9;
import '../view/page/settings/referral_page.dart' as _i34;
import '../view/page/settings/safe_settings_pages.dart' as _i32;
import '../view/shell/app_shell_page.dart' as _i25;

class AppRouter extends _i35.RootStackRouter {
  AppRouter({
    _i36.GlobalKey<_i36.NavigatorState>? navigatorKey,
    required this.isNotConnectedGuard,
    required this.isConnectedGuard,
  }) : super(navigatorKey);

  final _i1.IsNotConnectedGuard isNotConnectedGuard;

  final _i1.IsConnectedGuard isConnectedGuard;

  @override
  final Map<String, _i35.PageFactory> pagesMap = {
    MaybeLoggedUserAppCoreRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i1.MaybeLoggedUserAppCorePage(),
      );
    },
    AuthParentRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i1.AuthParentPage(),
      );
    },
    ProfilCompletionRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i2.ProfilCompletionPage(),
      );
    },
    ReferralCodeRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i3.ReferralCodePage(),
      );
    },
    PermissionsRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i4.PermissionsPage(),
      );
    },
    ReportRoute.name: (routeData) {
      final args = routeData.argsAs<ReportRouteArgs>();
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i5.ReportPage(
          key: args.key,
          objectRef: args.objectRef,
          kind: args.kind,
        ),
      );
    },
    MediaViewerRoute.name: (routeData) {
      final args = routeData.argsAs<MediaViewerRouteArgs>();
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i6.MediaViewerPage(
          key: args.key,
          post: args.post,
          initialIndex: args.initialIndex,
        ),
      );
    },
    UserProfileRoute.name: (routeData) {
      final pathParams = routeData.inheritedPathParams;
      final args = routeData.argsAs<UserProfileRouteArgs>(
          orElse: () => UserProfileRouteArgs(uid: pathParams.getString('uid')));
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i7.UserProfilePage(
          key: args.key,
          uid: args.uid,
          author: args.author,
          asTab: args.asTab,
        ),
      );
    },
    MessagesRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i8.MessagesPage(),
      );
    },
    MyAccountRootRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i9.MyAccountPage(),
      );
    },
    EstablishmentRoute.name: (routeData) {
      final pathParams = routeData.inheritedPathParams;
      final args = routeData.argsAs<EstablishmentRouteArgs>(
          orElse: () => EstablishmentRouteArgs(id: pathParams.getString('id')));
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i10.EstablishmentPage(
          key: args.key,
          id: args.id,
        ),
      );
    },
    WineListRoute.name: (routeData) {
      final pathParams = routeData.inheritedPathParams;
      final args = routeData.argsAs<WineListRouteArgs>(
          orElse: () => WineListRouteArgs(id: pathParams.getString('id')));
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i11.WineListPage(
          key: args.key,
          id: args.id,
        ),
      );
    },
    EventRoute.name: (routeData) {
      final pathParams = routeData.inheritedPathParams;
      final args = routeData.argsAs<EventRouteArgs>(
          orElse: () => EventRouteArgs(id: pathParams.getString('id')));
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i12.EventPage(
          key: args.key,
          id: args.id,
        ),
      );
    },
    PromotionsRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i13.PromotionsPage(),
      );
    },
    PromotionRoute.name: (routeData) {
      final pathParams = routeData.inheritedPathParams;
      final args = routeData.argsAs<PromotionRouteArgs>(
          orElse: () => PromotionRouteArgs(id: pathParams.getString('id')));
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i14.PromotionPage(
          key: args.key,
          id: args.id,
        ),
      );
    },
    NotificationsRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i15.NotificationsPage(),
      );
    },
    PostRoute.name: (routeData) {
      final pathParams = routeData.inheritedPathParams;
      final args = routeData.argsAs<PostRouteArgs>(
          orElse: () => PostRouteArgs(id: pathParams.getString('id')));
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i16.PostPage(
          key: args.key,
          id: args.id,
          openComments: args.openComments,
        ),
      );
    },
    BlogRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i17.BlogPage(),
      );
    },
    ArticleRoute.name: (routeData) {
      final pathParams = routeData.inheritedPathParams;
      final args = routeData.argsAs<ArticleRouteArgs>(
          orElse: () => ArticleRouteArgs(id: pathParams.getString('id')));
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i18.ArticlePage(
          key: args.key,
          id: args.id,
        ),
      );
    },
    CaptureRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i19.CapturePage(),
      );
    },
    CropRoute.name: (routeData) {
      final args = routeData.argsAs<CropRouteArgs>();
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i20.CropPage(
          key: args.key,
          file: args.file,
        ),
      );
    },
    VideoPreviewRoute.name: (routeData) {
      final args = routeData.argsAs<VideoPreviewRouteArgs>();
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i21.VideoPreviewPage(
          key: args.key,
          file: args.file,
        ),
      );
    },
    PublishFormRoute.name: (routeData) {
      final args = routeData.argsAs<PublishFormRouteArgs>();
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i22.PublishFormPage(
          key: args.key,
          file: args.file,
          type: args.type,
        ),
      );
    },
    PublishSuccessRoute.name: (routeData) {
      final args = routeData.argsAs<PublishSuccessRouteArgs>();
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i23.PublishSuccessPage(
          key: args.key,
          post: args.post,
        ),
      );
    },
    LegalInformationRoute.name: (routeData) {
      final pathParams = routeData.inheritedPathParams;
      final args = routeData.argsAs<LegalInformationRouteArgs>(
          orElse: () =>
              LegalInformationRouteArgs(info: pathParams.getString('info')));
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i1.LegalInformationPage(
          key: args.key,
          info: args.info,
        ),
      );
    },
    MaintenanceRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i24.MaintenancePage(),
      );
    },
    AppShellRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i25.AppShellPage(),
      );
    },
    ProfileParentRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i1.ProfileParentPage(),
      );
    },
    TchatMessageRoute.name: (routeData) {
      final pathParams = routeData.inheritedPathParams;
      final args = routeData.argsAs<TchatMessageRouteArgs>(
          orElse: () =>
              TchatMessageRouteArgs(tchatId: pathParams.getString('tchatId')));
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i26.TchatMessagePage(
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
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i26.MediaPreviewerSpecialPage(
          key: args.key,
          tchatId: args.tchatId,
        ),
      );
    },
    HomeRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i27.HomePage(),
      );
    },
    EventsRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i28.EventsPage(),
      );
    },
    MapRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i29.MapPage(),
      );
    },
    ExploreRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i30.ExplorePage(),
      );
    },
    ProfileTabRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i31.ProfileTabPage(),
      );
    },
    WsSettingsRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i32.WsSettingsPage(),
      );
    },
    WsSubNodeRoute.name: (routeData) {
      final pathParams = routeData.inheritedPathParams;
      final args = routeData.argsAs<WsSubNodeRouteArgs>(
          orElse: () => WsSubNodeRouteArgs(
              parentCelluleTag: pathParams.getString('nodeTag')));
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i32.WsSubNodePage(
          key: args.key,
          parentCelluleTag: args.parentCelluleTag,
        ),
      );
    },
    ChangeEmailRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i1.ChangeEmailPage(),
      );
    },
    ChangePasswordRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i1.ChangePasswordPage(),
      );
    },
    ChangePhoneRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i1.ChangePhonePage(),
      );
    },
    MyAccountRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i9.MyAccountPage(),
      );
    },
    BlockedUsersRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i33.BlockedUsersPage(),
      );
    },
    ReferralRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i34.ReferralPage(),
      );
    },
    LoginRoute.name: (routeData) {
      final args = routeData.argsAs<LoginRouteArgs>(
          orElse: () => const LoginRouteArgs());
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: _i1.LoginPage(
          key: args.key,
          onLoginSuccess: args.onLoginSuccess,
        ),
      );
    },
    PhoneLoginRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i1.PhoneLoginPage(),
      );
    },
    CreateAccountRoute.name: (routeData) {
      return _i35.MaterialPageX<dynamic>(
        routeData: routeData,
        child: const _i1.CreateAccountPage(),
      );
    },
  };

  @override
  List<_i35.RouteConfig> get routes => [
        _i35.RouteConfig(
          '/#redirect',
          path: '/',
          redirectTo: 'app',
          fullMatch: true,
        ),
        _i35.RouteConfig(
          MaybeLoggedUserAppCoreRoute.name,
          path: 'app',
          children: [
            _i35.RouteConfig(
              '#redirect',
              path: '',
              parent: MaybeLoggedUserAppCoreRoute.name,
              redirectTo: 'shell',
              fullMatch: true,
            ),
            _i35.RouteConfig(
              AppShellRoute.name,
              path: 'shell',
              parent: MaybeLoggedUserAppCoreRoute.name,
              children: [
                _i35.RouteConfig(
                  '#redirect',
                  path: '',
                  parent: AppShellRoute.name,
                  redirectTo: 'home',
                  fullMatch: true,
                ),
                _i35.RouteConfig(
                  HomeRoute.name,
                  path: 'home',
                  parent: AppShellRoute.name,
                ),
                _i35.RouteConfig(
                  EventsRoute.name,
                  path: 'events',
                  parent: AppShellRoute.name,
                ),
                _i35.RouteConfig(
                  MapRoute.name,
                  path: 'map',
                  parent: AppShellRoute.name,
                ),
                _i35.RouteConfig(
                  ExploreRoute.name,
                  path: 'explore',
                  parent: AppShellRoute.name,
                ),
                _i35.RouteConfig(
                  ProfileTabRoute.name,
                  path: 'my-profile',
                  parent: AppShellRoute.name,
                ),
              ],
            ),
            _i35.RouteConfig(
              ProfileParentRoute.name,
              path: 'profile',
              parent: MaybeLoggedUserAppCoreRoute.name,
              guards: [isConnectedGuard],
              children: [
                _i35.RouteConfig(
                  '#redirect',
                  path: '',
                  parent: ProfileParentRoute.name,
                  redirectTo: 'settings',
                  fullMatch: true,
                ),
                _i35.RouteConfig(
                  WsSettingsRoute.name,
                  path: 'settings',
                  parent: ProfileParentRoute.name,
                ),
                _i35.RouteConfig(
                  WsSubNodeRoute.name,
                  path: 'settings/:nodeTag',
                  parent: ProfileParentRoute.name,
                ),
                _i35.RouteConfig(
                  ChangeEmailRoute.name,
                  path: 'security/email',
                  parent: ProfileParentRoute.name,
                ),
                _i35.RouteConfig(
                  ChangePasswordRoute.name,
                  path: 'security/password',
                  parent: ProfileParentRoute.name,
                ),
                _i35.RouteConfig(
                  ChangePhoneRoute.name,
                  path: 'security/phone-number',
                  parent: ProfileParentRoute.name,
                ),
                _i35.RouteConfig(
                  MyAccountRoute.name,
                  path: 'my-account',
                  parent: ProfileParentRoute.name,
                ),
                _i35.RouteConfig(
                  BlockedUsersRoute.name,
                  path: 'blocked-users',
                  parent: ProfileParentRoute.name,
                ),
                _i35.RouteConfig(
                  ReferralRoute.name,
                  path: 'referral',
                  parent: ProfileParentRoute.name,
                ),
              ],
            ),
            _i35.RouteConfig(
              TchatMessageRoute.name,
              path: 'tchat/:tchatId',
              parent: MaybeLoggedUserAppCoreRoute.name,
            ),
            _i35.RouteConfig(
              MediaPreviewerSpecialRoute.name,
              path: 'tchat/:tchatId/picker',
              parent: MaybeLoggedUserAppCoreRoute.name,
            ),
          ],
        ),
        _i35.RouteConfig(
          AuthParentRoute.name,
          path: '/auth',
          guards: [isNotConnectedGuard],
          children: [
            _i35.RouteConfig(
              '#redirect',
              path: '',
              parent: AuthParentRoute.name,
              redirectTo: 'login',
              fullMatch: true,
            ),
            _i35.RouteConfig(
              LoginRoute.name,
              path: 'login',
              parent: AuthParentRoute.name,
            ),
            _i35.RouteConfig(
              PhoneLoginRoute.name,
              path: 'login-with-phone',
              parent: AuthParentRoute.name,
            ),
            _i35.RouteConfig(
              CreateAccountRoute.name,
              path: 'create-account',
              parent: AuthParentRoute.name,
            ),
          ],
        ),
        _i35.RouteConfig(
          ProfilCompletionRoute.name,
          path: 'profil-completion',
          guards: [isConnectedGuard],
        ),
        _i35.RouteConfig(
          ReferralCodeRoute.name,
          path: 'referral-code',
          guards: [isConnectedGuard],
        ),
        _i35.RouteConfig(
          PermissionsRoute.name,
          path: 'permission',
        ),
        _i35.RouteConfig(
          ReportRoute.name,
          path: 'report',
          guards: [isConnectedGuard],
        ),
        _i35.RouteConfig(
          MediaViewerRoute.name,
          path: 'media',
        ),
        _i35.RouteConfig(
          UserProfileRoute.name,
          path: 'user/:uid',
        ),
        _i35.RouteConfig(
          MessagesRoute.name,
          path: 'messages',
        ),
        _i35.RouteConfig(
          MyAccountRootRoute.name,
          path: 'my-account',
          guards: [isConnectedGuard],
        ),
        _i35.RouteConfig(
          EstablishmentRoute.name,
          path: 'establishment/:id',
        ),
        _i35.RouteConfig(
          WineListRoute.name,
          path: 'establishment/:id/wines',
        ),
        _i35.RouteConfig(
          EventRoute.name,
          path: 'event/:id',
        ),
        _i35.RouteConfig(
          PromotionsRoute.name,
          path: 'promotions',
        ),
        _i35.RouteConfig(
          PromotionRoute.name,
          path: 'promotion/:id',
        ),
        _i35.RouteConfig(
          NotificationsRoute.name,
          path: 'notifications',
          guards: [isConnectedGuard],
        ),
        _i35.RouteConfig(
          PostRoute.name,
          path: 'post/:id',
        ),
        _i35.RouteConfig(
          BlogRoute.name,
          path: 'blog',
        ),
        _i35.RouteConfig(
          ArticleRoute.name,
          path: 'article/:id',
        ),
        _i35.RouteConfig(
          CaptureRoute.name,
          path: 'publish/capture',
          guards: [isConnectedGuard],
        ),
        _i35.RouteConfig(
          CropRoute.name,
          path: 'publish/crop',
          guards: [isConnectedGuard],
        ),
        _i35.RouteConfig(
          VideoPreviewRoute.name,
          path: 'publish/preview',
          guards: [isConnectedGuard],
        ),
        _i35.RouteConfig(
          PublishFormRoute.name,
          path: 'publish/form',
          guards: [isConnectedGuard],
        ),
        _i35.RouteConfig(
          PublishSuccessRoute.name,
          path: 'publish/success',
          guards: [isConnectedGuard],
        ),
        _i35.RouteConfig(
          LegalInformationRoute.name,
          path: 'legal-information/:info',
        ),
        _i35.RouteConfig(
          MaintenanceRoute.name,
          path: '/maintenance',
        ),
        _i35.RouteConfig(
          '*#redirect',
          path: '*',
          redirectTo: '/',
          fullMatch: true,
        ),
      ];
}

/// generated route for
/// [_i1.MaybeLoggedUserAppCorePage]
class MaybeLoggedUserAppCoreRoute extends _i35.PageRouteInfo<void> {
  const MaybeLoggedUserAppCoreRoute({List<_i35.PageRouteInfo>? children})
      : super(
          MaybeLoggedUserAppCoreRoute.name,
          path: 'app',
          initialChildren: children,
        );

  static const String name = 'MaybeLoggedUserAppCoreRoute';
}

/// generated route for
/// [_i1.AuthParentPage]
class AuthParentRoute extends _i35.PageRouteInfo<void> {
  const AuthParentRoute({List<_i35.PageRouteInfo>? children})
      : super(
          AuthParentRoute.name,
          path: '/auth',
          initialChildren: children,
        );

  static const String name = 'AuthParentRoute';
}

/// generated route for
/// [_i2.ProfilCompletionPage]
class ProfilCompletionRoute extends _i35.PageRouteInfo<void> {
  const ProfilCompletionRoute()
      : super(
          ProfilCompletionRoute.name,
          path: 'profil-completion',
        );

  static const String name = 'ProfilCompletionRoute';
}

/// generated route for
/// [_i3.ReferralCodePage]
class ReferralCodeRoute extends _i35.PageRouteInfo<void> {
  const ReferralCodeRoute()
      : super(
          ReferralCodeRoute.name,
          path: 'referral-code',
        );

  static const String name = 'ReferralCodeRoute';
}

/// generated route for
/// [_i4.PermissionsPage]
class PermissionsRoute extends _i35.PageRouteInfo<void> {
  const PermissionsRoute()
      : super(
          PermissionsRoute.name,
          path: 'permission',
        );

  static const String name = 'PermissionsRoute';
}

/// generated route for
/// [_i5.ReportPage]
class ReportRoute extends _i35.PageRouteInfo<ReportRouteArgs> {
  ReportRoute({
    _i36.Key? key,
    required _i37.DocumentReference<Object?> objectRef,
    required _i5.ReportKind kind,
  }) : super(
          ReportRoute.name,
          path: 'report',
          args: ReportRouteArgs(
            key: key,
            objectRef: objectRef,
            kind: kind,
          ),
        );

  static const String name = 'ReportRoute';
}

class ReportRouteArgs {
  const ReportRouteArgs({
    this.key,
    required this.objectRef,
    required this.kind,
  });

  final _i36.Key? key;

  final _i37.DocumentReference<Object?> objectRef;

  final _i5.ReportKind kind;

  @override
  String toString() {
    return 'ReportRouteArgs{key: $key, objectRef: $objectRef, kind: $kind}';
  }
}

/// generated route for
/// [_i6.MediaViewerPage]
class MediaViewerRoute extends _i35.PageRouteInfo<MediaViewerRouteArgs> {
  MediaViewerRoute({
    _i36.Key? key,
    required _i38.PostModel post,
    int initialIndex = 0,
  }) : super(
          MediaViewerRoute.name,
          path: 'media',
          args: MediaViewerRouteArgs(
            key: key,
            post: post,
            initialIndex: initialIndex,
          ),
        );

  static const String name = 'MediaViewerRoute';
}

class MediaViewerRouteArgs {
  const MediaViewerRouteArgs({
    this.key,
    required this.post,
    this.initialIndex = 0,
  });

  final _i36.Key? key;

  final _i38.PostModel post;

  final int initialIndex;

  @override
  String toString() {
    return 'MediaViewerRouteArgs{key: $key, post: $post, initialIndex: $initialIndex}';
  }
}

/// generated route for
/// [_i7.UserProfilePage]
class UserProfileRoute extends _i35.PageRouteInfo<UserProfileRouteArgs> {
  UserProfileRoute({
    _i36.Key? key,
    required String uid,
    _i38.PostAuthor? author,
    bool asTab = false,
  }) : super(
          UserProfileRoute.name,
          path: 'user/:uid',
          args: UserProfileRouteArgs(
            key: key,
            uid: uid,
            author: author,
            asTab: asTab,
          ),
          rawPathParams: {'uid': uid},
        );

  static const String name = 'UserProfileRoute';
}

class UserProfileRouteArgs {
  const UserProfileRouteArgs({
    this.key,
    required this.uid,
    this.author,
    this.asTab = false,
  });

  final _i36.Key? key;

  final String uid;

  final _i38.PostAuthor? author;

  final bool asTab;

  @override
  String toString() {
    return 'UserProfileRouteArgs{key: $key, uid: $uid, author: $author, asTab: $asTab}';
  }
}

/// generated route for
/// [_i8.MessagesPage]
class MessagesRoute extends _i35.PageRouteInfo<void> {
  const MessagesRoute()
      : super(
          MessagesRoute.name,
          path: 'messages',
        );

  static const String name = 'MessagesRoute';
}

/// generated route for
/// [_i9.MyAccountPage]
class MyAccountRootRoute extends _i35.PageRouteInfo<void> {
  const MyAccountRootRoute()
      : super(
          MyAccountRootRoute.name,
          path: 'my-account',
        );

  static const String name = 'MyAccountRootRoute';
}

/// generated route for
/// [_i10.EstablishmentPage]
class EstablishmentRoute extends _i35.PageRouteInfo<EstablishmentRouteArgs> {
  EstablishmentRoute({
    _i36.Key? key,
    required String id,
  }) : super(
          EstablishmentRoute.name,
          path: 'establishment/:id',
          args: EstablishmentRouteArgs(
            key: key,
            id: id,
          ),
          rawPathParams: {'id': id},
        );

  static const String name = 'EstablishmentRoute';
}

class EstablishmentRouteArgs {
  const EstablishmentRouteArgs({
    this.key,
    required this.id,
  });

  final _i36.Key? key;

  final String id;

  @override
  String toString() {
    return 'EstablishmentRouteArgs{key: $key, id: $id}';
  }
}

/// generated route for
/// [_i11.WineListPage]
class WineListRoute extends _i35.PageRouteInfo<WineListRouteArgs> {
  WineListRoute({
    _i36.Key? key,
    required String id,
  }) : super(
          WineListRoute.name,
          path: 'establishment/:id/wines',
          args: WineListRouteArgs(
            key: key,
            id: id,
          ),
          rawPathParams: {'id': id},
        );

  static const String name = 'WineListRoute';
}

class WineListRouteArgs {
  const WineListRouteArgs({
    this.key,
    required this.id,
  });

  final _i36.Key? key;

  final String id;

  @override
  String toString() {
    return 'WineListRouteArgs{key: $key, id: $id}';
  }
}

/// generated route for
/// [_i12.EventPage]
class EventRoute extends _i35.PageRouteInfo<EventRouteArgs> {
  EventRoute({
    _i36.Key? key,
    required String id,
  }) : super(
          EventRoute.name,
          path: 'event/:id',
          args: EventRouteArgs(
            key: key,
            id: id,
          ),
          rawPathParams: {'id': id},
        );

  static const String name = 'EventRoute';
}

class EventRouteArgs {
  const EventRouteArgs({
    this.key,
    required this.id,
  });

  final _i36.Key? key;

  final String id;

  @override
  String toString() {
    return 'EventRouteArgs{key: $key, id: $id}';
  }
}

/// generated route for
/// [_i13.PromotionsPage]
class PromotionsRoute extends _i35.PageRouteInfo<void> {
  const PromotionsRoute()
      : super(
          PromotionsRoute.name,
          path: 'promotions',
        );

  static const String name = 'PromotionsRoute';
}

/// generated route for
/// [_i14.PromotionPage]
class PromotionRoute extends _i35.PageRouteInfo<PromotionRouteArgs> {
  PromotionRoute({
    _i36.Key? key,
    required String id,
  }) : super(
          PromotionRoute.name,
          path: 'promotion/:id',
          args: PromotionRouteArgs(
            key: key,
            id: id,
          ),
          rawPathParams: {'id': id},
        );

  static const String name = 'PromotionRoute';
}

class PromotionRouteArgs {
  const PromotionRouteArgs({
    this.key,
    required this.id,
  });

  final _i36.Key? key;

  final String id;

  @override
  String toString() {
    return 'PromotionRouteArgs{key: $key, id: $id}';
  }
}

/// generated route for
/// [_i15.NotificationsPage]
class NotificationsRoute extends _i35.PageRouteInfo<void> {
  const NotificationsRoute()
      : super(
          NotificationsRoute.name,
          path: 'notifications',
        );

  static const String name = 'NotificationsRoute';
}

/// generated route for
/// [_i16.PostPage]
class PostRoute extends _i35.PageRouteInfo<PostRouteArgs> {
  PostRoute({
    _i36.Key? key,
    required String id,
    bool openComments = false,
  }) : super(
          PostRoute.name,
          path: 'post/:id',
          args: PostRouteArgs(
            key: key,
            id: id,
            openComments: openComments,
          ),
          rawPathParams: {'id': id},
        );

  static const String name = 'PostRoute';
}

class PostRouteArgs {
  const PostRouteArgs({
    this.key,
    required this.id,
    this.openComments = false,
  });

  final _i36.Key? key;

  final String id;

  final bool openComments;

  @override
  String toString() {
    return 'PostRouteArgs{key: $key, id: $id, openComments: $openComments}';
  }
}

/// generated route for
/// [_i17.BlogPage]
class BlogRoute extends _i35.PageRouteInfo<void> {
  const BlogRoute()
      : super(
          BlogRoute.name,
          path: 'blog',
        );

  static const String name = 'BlogRoute';
}

/// generated route for
/// [_i18.ArticlePage]
class ArticleRoute extends _i35.PageRouteInfo<ArticleRouteArgs> {
  ArticleRoute({
    _i36.Key? key,
    required String id,
  }) : super(
          ArticleRoute.name,
          path: 'article/:id',
          args: ArticleRouteArgs(
            key: key,
            id: id,
          ),
          rawPathParams: {'id': id},
        );

  static const String name = 'ArticleRoute';
}

class ArticleRouteArgs {
  const ArticleRouteArgs({
    this.key,
    required this.id,
  });

  final _i36.Key? key;

  final String id;

  @override
  String toString() {
    return 'ArticleRouteArgs{key: $key, id: $id}';
  }
}

/// generated route for
/// [_i19.CapturePage]
class CaptureRoute extends _i35.PageRouteInfo<void> {
  const CaptureRoute()
      : super(
          CaptureRoute.name,
          path: 'publish/capture',
        );

  static const String name = 'CaptureRoute';
}

/// generated route for
/// [_i20.CropPage]
class CropRoute extends _i35.PageRouteInfo<CropRouteArgs> {
  CropRoute({
    _i36.Key? key,
    required _i39.File file,
  }) : super(
          CropRoute.name,
          path: 'publish/crop',
          args: CropRouteArgs(
            key: key,
            file: file,
          ),
        );

  static const String name = 'CropRoute';
}

class CropRouteArgs {
  const CropRouteArgs({
    this.key,
    required this.file,
  });

  final _i36.Key? key;

  final _i39.File file;

  @override
  String toString() {
    return 'CropRouteArgs{key: $key, file: $file}';
  }
}

/// generated route for
/// [_i21.VideoPreviewPage]
class VideoPreviewRoute extends _i35.PageRouteInfo<VideoPreviewRouteArgs> {
  VideoPreviewRoute({
    _i36.Key? key,
    required _i39.File file,
  }) : super(
          VideoPreviewRoute.name,
          path: 'publish/preview',
          args: VideoPreviewRouteArgs(
            key: key,
            file: file,
          ),
        );

  static const String name = 'VideoPreviewRoute';
}

class VideoPreviewRouteArgs {
  const VideoPreviewRouteArgs({
    this.key,
    required this.file,
  });

  final _i36.Key? key;

  final _i39.File file;

  @override
  String toString() {
    return 'VideoPreviewRouteArgs{key: $key, file: $file}';
  }
}

/// generated route for
/// [_i22.PublishFormPage]
class PublishFormRoute extends _i35.PageRouteInfo<PublishFormRouteArgs> {
  PublishFormRoute({
    _i36.Key? key,
    required _i39.File file,
    required _i38.PostMediaType type,
  }) : super(
          PublishFormRoute.name,
          path: 'publish/form',
          args: PublishFormRouteArgs(
            key: key,
            file: file,
            type: type,
          ),
        );

  static const String name = 'PublishFormRoute';
}

class PublishFormRouteArgs {
  const PublishFormRouteArgs({
    this.key,
    required this.file,
    required this.type,
  });

  final _i36.Key? key;

  final _i39.File file;

  final _i38.PostMediaType type;

  @override
  String toString() {
    return 'PublishFormRouteArgs{key: $key, file: $file, type: $type}';
  }
}

/// generated route for
/// [_i23.PublishSuccessPage]
class PublishSuccessRoute extends _i35.PageRouteInfo<PublishSuccessRouteArgs> {
  PublishSuccessRoute({
    _i36.Key? key,
    required _i38.PostModel post,
  }) : super(
          PublishSuccessRoute.name,
          path: 'publish/success',
          args: PublishSuccessRouteArgs(
            key: key,
            post: post,
          ),
        );

  static const String name = 'PublishSuccessRoute';
}

class PublishSuccessRouteArgs {
  const PublishSuccessRouteArgs({
    this.key,
    required this.post,
  });

  final _i36.Key? key;

  final _i38.PostModel post;

  @override
  String toString() {
    return 'PublishSuccessRouteArgs{key: $key, post: $post}';
  }
}

/// generated route for
/// [_i1.LegalInformationPage]
class LegalInformationRoute
    extends _i35.PageRouteInfo<LegalInformationRouteArgs> {
  LegalInformationRoute({
    _i36.Key? key,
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

  final _i36.Key? key;

  final String info;

  @override
  String toString() {
    return 'LegalInformationRouteArgs{key: $key, info: $info}';
  }
}

/// generated route for
/// [_i24.MaintenancePage]
class MaintenanceRoute extends _i35.PageRouteInfo<void> {
  const MaintenanceRoute()
      : super(
          MaintenanceRoute.name,
          path: '/maintenance',
        );

  static const String name = 'MaintenanceRoute';
}

/// generated route for
/// [_i25.AppShellPage]
class AppShellRoute extends _i35.PageRouteInfo<void> {
  const AppShellRoute({List<_i35.PageRouteInfo>? children})
      : super(
          AppShellRoute.name,
          path: 'shell',
          initialChildren: children,
        );

  static const String name = 'AppShellRoute';
}

/// generated route for
/// [_i1.ProfileParentPage]
class ProfileParentRoute extends _i35.PageRouteInfo<void> {
  const ProfileParentRoute({List<_i35.PageRouteInfo>? children})
      : super(
          ProfileParentRoute.name,
          path: 'profile',
          initialChildren: children,
        );

  static const String name = 'ProfileParentRoute';
}

/// generated route for
/// [_i26.TchatMessagePage]
class TchatMessageRoute extends _i35.PageRouteInfo<TchatMessageRouteArgs> {
  TchatMessageRoute({
    _i36.Key? key,
    required String tchatId,
    _i26.TchatModel? tchat,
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

  final _i36.Key? key;

  final String tchatId;

  final _i26.TchatModel? tchat;

  @override
  String toString() {
    return 'TchatMessageRouteArgs{key: $key, tchatId: $tchatId, tchat: $tchat}';
  }
}

/// generated route for
/// [_i26.MediaPreviewerSpecialPage]
class MediaPreviewerSpecialRoute
    extends _i35.PageRouteInfo<MediaPreviewerSpecialRouteArgs> {
  MediaPreviewerSpecialRoute({
    _i36.Key? key,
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

  final _i36.Key? key;

  final String tchatId;

  @override
  String toString() {
    return 'MediaPreviewerSpecialRouteArgs{key: $key, tchatId: $tchatId}';
  }
}

/// generated route for
/// [_i27.HomePage]
class HomeRoute extends _i35.PageRouteInfo<void> {
  const HomeRoute()
      : super(
          HomeRoute.name,
          path: 'home',
        );

  static const String name = 'HomeRoute';
}

/// generated route for
/// [_i28.EventsPage]
class EventsRoute extends _i35.PageRouteInfo<void> {
  const EventsRoute()
      : super(
          EventsRoute.name,
          path: 'events',
        );

  static const String name = 'EventsRoute';
}

/// generated route for
/// [_i29.MapPage]
class MapRoute extends _i35.PageRouteInfo<void> {
  const MapRoute()
      : super(
          MapRoute.name,
          path: 'map',
        );

  static const String name = 'MapRoute';
}

/// generated route for
/// [_i30.ExplorePage]
class ExploreRoute extends _i35.PageRouteInfo<void> {
  const ExploreRoute()
      : super(
          ExploreRoute.name,
          path: 'explore',
        );

  static const String name = 'ExploreRoute';
}

/// generated route for
/// [_i31.ProfileTabPage]
class ProfileTabRoute extends _i35.PageRouteInfo<void> {
  const ProfileTabRoute()
      : super(
          ProfileTabRoute.name,
          path: 'my-profile',
        );

  static const String name = 'ProfileTabRoute';
}

/// generated route for
/// [_i32.WsSettingsPage]
class WsSettingsRoute extends _i35.PageRouteInfo<void> {
  const WsSettingsRoute()
      : super(
          WsSettingsRoute.name,
          path: 'settings',
        );

  static const String name = 'WsSettingsRoute';
}

/// generated route for
/// [_i32.WsSubNodePage]
class WsSubNodeRoute extends _i35.PageRouteInfo<WsSubNodeRouteArgs> {
  WsSubNodeRoute({
    _i36.Key? key,
    required String parentCelluleTag,
  }) : super(
          WsSubNodeRoute.name,
          path: 'settings/:nodeTag',
          args: WsSubNodeRouteArgs(
            key: key,
            parentCelluleTag: parentCelluleTag,
          ),
          rawPathParams: {'nodeTag': parentCelluleTag},
        );

  static const String name = 'WsSubNodeRoute';
}

class WsSubNodeRouteArgs {
  const WsSubNodeRouteArgs({
    this.key,
    required this.parentCelluleTag,
  });

  final _i36.Key? key;

  final String parentCelluleTag;

  @override
  String toString() {
    return 'WsSubNodeRouteArgs{key: $key, parentCelluleTag: $parentCelluleTag}';
  }
}

/// generated route for
/// [_i1.ChangeEmailPage]
class ChangeEmailRoute extends _i35.PageRouteInfo<void> {
  const ChangeEmailRoute()
      : super(
          ChangeEmailRoute.name,
          path: 'security/email',
        );

  static const String name = 'ChangeEmailRoute';
}

/// generated route for
/// [_i1.ChangePasswordPage]
class ChangePasswordRoute extends _i35.PageRouteInfo<void> {
  const ChangePasswordRoute()
      : super(
          ChangePasswordRoute.name,
          path: 'security/password',
        );

  static const String name = 'ChangePasswordRoute';
}

/// generated route for
/// [_i1.ChangePhonePage]
class ChangePhoneRoute extends _i35.PageRouteInfo<void> {
  const ChangePhoneRoute()
      : super(
          ChangePhoneRoute.name,
          path: 'security/phone-number',
        );

  static const String name = 'ChangePhoneRoute';
}

/// generated route for
/// [_i9.MyAccountPage]
class MyAccountRoute extends _i35.PageRouteInfo<void> {
  const MyAccountRoute()
      : super(
          MyAccountRoute.name,
          path: 'my-account',
        );

  static const String name = 'MyAccountRoute';
}

/// generated route for
/// [_i33.BlockedUsersPage]
class BlockedUsersRoute extends _i35.PageRouteInfo<void> {
  const BlockedUsersRoute()
      : super(
          BlockedUsersRoute.name,
          path: 'blocked-users',
        );

  static const String name = 'BlockedUsersRoute';
}

/// generated route for
/// [_i34.ReferralPage]
class ReferralRoute extends _i35.PageRouteInfo<void> {
  const ReferralRoute()
      : super(
          ReferralRoute.name,
          path: 'referral',
        );

  static const String name = 'ReferralRoute';
}

/// generated route for
/// [_i1.LoginPage]
class LoginRoute extends _i35.PageRouteInfo<LoginRouteArgs> {
  LoginRoute({
    _i36.Key? key,
    void Function(_i36.BuildContext)? onLoginSuccess,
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

  final _i36.Key? key;

  final void Function(_i36.BuildContext)? onLoginSuccess;

  @override
  String toString() {
    return 'LoginRouteArgs{key: $key, onLoginSuccess: $onLoginSuccess}';
  }
}

/// generated route for
/// [_i1.PhoneLoginPage]
class PhoneLoginRoute extends _i35.PageRouteInfo<void> {
  const PhoneLoginRoute()
      : super(
          PhoneLoginRoute.name,
          path: 'login-with-phone',
        );

  static const String name = 'PhoneLoginRoute';
}

/// generated route for
/// [_i1.CreateAccountPage]
class CreateAccountRoute extends _i35.PageRouteInfo<void> {
  const CreateAccountRoute()
      : super(
          CreateAccountRoute.name,
          path: 'create-account',
        );

  static const String name = 'CreateAccountRoute';
}
