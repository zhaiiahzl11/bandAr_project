import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/onboarding_controller.dart';
import '../../views/admin/admin_bookings_module_view.dart';
import '../../views/admin/admin_bookings_view.dart';
import '../../views/admin/admin_calendar_view.dart';
import '../../views/admin/admin_insights_view.dart';
import '../../views/admin/admin_rooms_view.dart';
import '../../views/admin/admin_settings_view.dart';
import '../../views/admin/admin_shell_view.dart';
import '../../views/admin/admin_studio_blocks_view.dart';
import '../../views/admin/admin_studio_booking_mode_view.dart';
import '../../views/admin/admin_studio_hours_view.dart';
import '../../views/admin/admin_studio_hub_view.dart';
import '../../views/admin/admin_studio_location_view.dart';
import '../../views/admin/admin_studio_module_view.dart';
import '../../views/admin/admin_studio_photos_view.dart';
import '../../views/admin/admin_studio_policies_view.dart';
import '../../views/admin/admin_studio_profile_view.dart';
import '../../views/admin/admin_studio_reviews_view.dart';
import '../../views/admin/admin_today_view.dart';
import '../../views/auth/bootstrap_super_admin_view.dart';
import '../../views/auth/forgot_password_view.dart';
import '../../views/auth/login_view.dart';
import '../../views/auth/onboarding_view.dart';
import '../../views/auth/register_view.dart';
import '../../views/auth/verify_email_view.dart';
import '../../views/musician/book_session_view.dart';
import '../../views/musician/booking_confirmation_view.dart';
import '../../views/musician/booking_detail_view.dart';
import '../../views/musician/musician_edit_profile_view.dart';
import '../../views/musician/musician_home_view.dart';
import '../../views/musician/musician_profile_view.dart';
import '../../views/musician/musician_settings_view.dart';
import '../../views/musician/musician_shell_view.dart';
import '../../views/musician/my_bookings_view.dart';
import '../../views/musician/payment_view.dart';
import '../../views/musician/studio_detail_view.dart';
import '../../views/design/component_gallery_view.dart';
import '../../views/splash/splash_view.dart';
import '../../views/super_admin/super_admin_dashboard_view.dart';
import '../../views/super_admin/super_admin_moderation_view.dart';
import '../../views/super_admin/super_admin_reports_view.dart';
import '../../views/super_admin/super_admin_settings_view.dart';
import '../../views/super_admin/super_admin_shell_view.dart';
import '../../views/super_admin/super_admin_studios_view.dart';
import '../../views/super_admin/super_admin_users_view.dart';
import '../constants/app_routes.dart';

GoRouter createAppRouter(
  AuthController authController,
  OnboardingController onboardingController,
) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: Listenable.merge(<Listenable>[
      authController,
      onboardingController,
    ]),
    redirect: (BuildContext context, GoRouterState state) {
      final String location = state.matchedLocation;
      final bool onSplash = location == AppRoutes.splash;
      final bool onDesignGallery = location == AppRoutes.designSystem;
      final bool onOnboarding = location == AppRoutes.onboarding;
      final bool onLogin = location == AppRoutes.login;
      final bool onRegister = location == AppRoutes.register;
      final bool onForgot = location == AppRoutes.forgotPassword;
      final bool onVerify = location == AppRoutes.verifyEmail;
      final bool onBootstrap = location == AppRoutes.bootstrapSuperAdmin;
      final bool onAuthFlow =
          onLogin ||
          onRegister ||
          onForgot ||
          onBootstrap ||
          onSplash ||
          onOnboarding ||
          onVerify;
      final bool onMusician = location.startsWith('/musician');
      final bool onAdmin = location.startsWith('/admin');
      final bool onSuperAdmin = location.startsWith('/super-admin');

      if (onDesignGallery) return null;

      if (authController.isInitializing || !onboardingController.isReady) {
        return onSplash ? null : AppRoutes.splash;
      }

      final bool signedIn = authController.isAuthenticated;

      if (!signedIn) {
        // Splash is only a gate while initializing; leave it once auth is ready.
        if (onSplash) {
          return onboardingController.isComplete
              ? AppRoutes.login
              : AppRoutes.onboarding;
        }
        if (onOnboarding) return null;
        if (onAuthFlow) {
          if (onVerify) return AppRoutes.login;
          if (onBootstrap && !authController.bootstrapAvailable) {
            return AppRoutes.login;
          }
          return null;
        }
        return onboardingController.isComplete
            ? AppRoutes.login
            : AppRoutes.onboarding;
      }

      if (authController.needsEmailVerification) {
        return onVerify ? null : AppRoutes.verifyEmail;
      }

      if (onAuthFlow) {
        return authController.homeRouteForCurrentUser;
      }

      final String home = authController.homeRouteForCurrentUser;
      if (onMusician && home != AppRoutes.musicianHome) {
        return home;
      }
      if (onAdmin && home != AppRoutes.adminHome) {
        return home;
      }
      if (onSuperAdmin && home != AppRoutes.superAdminHome) {
        return home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (BuildContext context, GoRouterState state) {
          return const SplashView();
        },
      ),
      GoRoute(
        path: AppRoutes.designSystem,
        name: 'designSystem',
        builder: (BuildContext context, GoRouterState state) {
          return const ComponentGalleryView();
        },
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        builder: (BuildContext context, GoRouterState state) {
          return const OnboardingView();
        },
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (BuildContext context, GoRouterState state) {
          return const LoginView();
        },
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        name: 'verifyEmail',
        builder: (BuildContext context, GoRouterState state) {
          return const VerifyEmailView();
        },
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (BuildContext context, GoRouterState state) {
          return const RegisterView();
        },
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        name: 'forgotPassword',
        builder: (BuildContext context, GoRouterState state) {
          return const ForgotPasswordView();
        },
      ),
      GoRoute(
        path: AppRoutes.bootstrapSuperAdmin,
        name: 'bootstrapSuperAdmin',
        builder: (BuildContext context, GoRouterState state) {
          return const BootstrapSuperAdminView();
        },
      ),
      StatefulShellRoute.indexedStack(
        builder:
            (
              BuildContext context,
              GoRouterState state,
              StatefulNavigationShell navigationShell,
            ) {
              return MusicianShellView(navigationShell: navigationShell);
            },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.musicianHome,
                name: 'musicianHome',
                builder: (BuildContext context, GoRouterState state) {
                  return const MusicianHomeView();
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.musicianBookings,
                name: 'musicianBookings',
                builder: (BuildContext context, GoRouterState state) {
                  return const MyBookingsView();
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.musicianProfile,
                name: 'musicianProfile',
                builder: (BuildContext context, GoRouterState state) {
                  return const MusicianProfileView();
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.musicianBrowse,
        name: 'musicianBrowse',
        redirect: (BuildContext context, GoRouterState state) =>
            AppRoutes.musicianHome,
      ),
      GoRoute(
        path: AppRoutes.musicianProfileEdit,
        name: 'musicianProfileEdit',
        builder: (BuildContext context, GoRouterState state) {
          return const MusicianEditProfileView();
        },
      ),
      GoRoute(
        path: AppRoutes.musicianSettings,
        name: 'musicianSettings',
        builder: (BuildContext context, GoRouterState state) {
          return const MusicianSettingsView();
        },
      ),
      GoRoute(
        path: '/musician/profile/edit',
        redirect: (BuildContext context, GoRouterState state) =>
            AppRoutes.musicianProfileEdit,
      ),
      GoRoute(
        path: '/musician/profile/settings',
        redirect: (BuildContext context, GoRouterState state) =>
            AppRoutes.musicianSettings,
      ),
      GoRoute(
        path: '/musician/studio/:studioId',
        name: 'musicianStudio',
        redirect: (BuildContext context, GoRouterState state) {
          if (state.uri.queryParameters['tab'] == 'book') {
            return AppRoutes.bookPath(
              state.pathParameters['studioId']!,
              state.uri.queryParameters['roomId'],
            );
          }
          return null;
        },
        builder: (BuildContext context, GoRouterState state) {
          return StudioDetailView(
            studioId: state.pathParameters['studioId']!,
            preferredRoomId: state.uri.queryParameters['roomId'],
          );
        },
      ),
      GoRoute(
        path: '/musician/book/:studioId/:roomId',
        name: 'musicianBook',
        builder: (BuildContext context, GoRouterState state) {
          return BookSessionView(
            studioId: state.pathParameters['studioId']!,
            roomId: state.pathParameters['roomId']!,
          );
        },
      ),
      GoRoute(
        path: '/musician/payment/:bookingId',
        name: 'musicianPayment',
        builder: (BuildContext context, GoRouterState state) {
          return PaymentView(bookingId: state.pathParameters['bookingId']!);
        },
      ),
      GoRoute(
        path: '/musician/confirm/:bookingId',
        name: 'musicianConfirm',
        builder: (BuildContext context, GoRouterState state) {
          return BookingConfirmationView(
            bookingId: state.pathParameters['bookingId']!,
          );
        },
      ),
      GoRoute(
        path: '/musician/bookings/:bookingId',
        name: 'musicianBookingDetail',
        builder: (BuildContext context, GoRouterState state) {
          return BookingDetailView(
            bookingId: state.pathParameters['bookingId']!,
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder:
            (
              BuildContext context,
              GoRouterState state,
              StatefulNavigationShell navigationShell,
            ) {
              return AdminShellView(navigationShell: navigationShell);
            },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminHome,
                name: 'adminHome',
                builder: (BuildContext context, GoRouterState state) {
                  return const AdminTodayView();
                },
              ),
              GoRoute(
                path: AppRoutes.adminInsights,
                name: 'adminInsights',
                builder: (BuildContext context, GoRouterState state) {
                  return const AdminInsightsView();
                },
              ),
              GoRoute(
                path: AppRoutes.adminReports,
                name: 'adminReports',
                redirect: (BuildContext context, GoRouterState state) =>
                    AppRoutes.adminInsights,
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminCalendar,
                name: 'adminCalendar',
                builder: (BuildContext context, GoRouterState state) {
                  return const AdminCalendarView();
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              ShellRoute(
                builder:
                    (BuildContext context, GoRouterState state, Widget child) {
                      return AdminBookingsModuleView(
                        location: state.uri.path,
                        child: child,
                      );
                    },
                routes: [
                  GoRoute(
                    path: AppRoutes.adminBookings,
                    name: 'adminBookings',
                    redirect: (BuildContext context, GoRouterState state) {
                      if (state.uri.path != AppRoutes.adminBookings) {
                        return null;
                      }
                      return AppRoutes.adminBookingsPending;
                    },
                    builder: (BuildContext context, GoRouterState state) {
                      return const AdminBookingsView(statusFilter: 'pending');
                    },
                    routes: [
                      GoRoute(
                        path: 'pending',
                        name: 'adminBookingsPending',
                        builder: (BuildContext context, GoRouterState state) {
                          return const AdminBookingsView(
                            statusFilter: 'pending',
                          );
                        },
                      ),
                      GoRoute(
                        path: 'confirmed',
                        name: 'adminBookingsConfirmed',
                        builder: (BuildContext context, GoRouterState state) {
                          return const AdminBookingsView(
                            statusFilter: 'confirmed',
                          );
                        },
                      ),
                      GoRoute(
                        path: 'cancelled',
                        name: 'adminBookingsCancelled',
                        builder: (BuildContext context, GoRouterState state) {
                          return const AdminBookingsView(
                            statusFilter: 'cancelled',
                          );
                        },
                      ),
                      GoRoute(
                        path: 'all',
                        name: 'adminBookingsAll',
                        builder: (BuildContext context, GoRouterState state) {
                          return const AdminBookingsView(statusFilter: 'all');
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              ShellRoute(
                builder:
                    (BuildContext context, GoRouterState state, Widget child) {
                      return AdminStudioModuleView(
                        location: state.uri.path,
                        child: child,
                      );
                    },
                routes: [
                  GoRoute(
                    path: AppRoutes.adminStudio,
                    name: 'adminStudio',
                    redirect: (BuildContext context, GoRouterState state) {
                      if (state.uri.path != AppRoutes.adminStudio) {
                        return null;
                      }
                      final String? section =
                          state.uri.queryParameters['section'];
                      if (section == null || section.isEmpty) return null;
                      return AppRoutes.adminStudioPath(section: section);
                    },
                    builder: (BuildContext context, GoRouterState state) {
                      return const AdminStudioHubView();
                    },
                    routes: [
                      GoRoute(
                        path: 'profile',
                        name: 'adminStudioProfile',
                        builder: (BuildContext context, GoRouterState state) {
                          return const AdminStudioProfileView();
                        },
                      ),
                      GoRoute(
                        path: 'rooms',
                        name: 'adminStudioRooms',
                        builder: (BuildContext context, GoRouterState state) {
                          return const AdminRoomsView();
                        },
                      ),
                      GoRoute(
                        path: 'schedule',
                        name: 'adminStudioSchedule',
                        builder: (BuildContext context, GoRouterState state) {
                          return const AdminStudioHoursView();
                        },
                      ),
                      GoRoute(
                        path: 'reviews',
                        name: 'adminStudioReviews',
                        builder: (BuildContext context, GoRouterState state) {
                          return const AdminStudioReviewsView();
                        },
                      ),
                      GoRoute(
                        path: 'location',
                        name: 'adminStudioLocation',
                        builder: (BuildContext context, GoRouterState state) {
                          return const AdminStudioLocationView();
                        },
                      ),
                      GoRoute(
                        path: 'photos',
                        name: 'adminStudioPhotos',
                        builder: (BuildContext context, GoRouterState state) {
                          return const AdminStudioPhotosView();
                        },
                      ),
                      GoRoute(
                        path: 'blocks',
                        name: 'adminStudioBlocks',
                        builder: (BuildContext context, GoRouterState state) {
                          return const AdminStudioBlocksView();
                        },
                      ),
                      GoRoute(
                        path: 'policies',
                        name: 'adminStudioPolicies',
                        builder: (BuildContext context, GoRouterState state) {
                          return const AdminStudioPoliciesView();
                        },
                      ),
                      GoRoute(
                        path: 'booking-mode',
                        name: 'adminStudioBookingMode',
                        builder: (BuildContext context, GoRouterState state) {
                          return const AdminStudioBookingModeView();
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.adminSettings,
        name: 'adminSettings',
        builder: (BuildContext context, GoRouterState state) {
          return const AdminSettingsView();
        },
      ),
      GoRoute(
        path: AppRoutes.adminRooms,
        name: 'adminRooms',
        redirect: (BuildContext context, GoRouterState state) =>
            AppRoutes.adminStudioRooms,
      ),
      GoRoute(
        path: AppRoutes.adminSchedule,
        name: 'adminSchedule',
        redirect: (BuildContext context, GoRouterState state) =>
            AppRoutes.adminStudioSchedule,
      ),
      GoRoute(
        path: '/admin/reports-legacy',
        redirect: (BuildContext context, GoRouterState state) =>
            AppRoutes.adminInsights,
      ),
      StatefulShellRoute.indexedStack(
        builder:
            (
              BuildContext context,
              GoRouterState state,
              StatefulNavigationShell navigationShell,
            ) {
              return SuperAdminShellView(navigationShell: navigationShell);
            },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.superAdminHome,
                name: 'superAdminHome',
                builder: (BuildContext context, GoRouterState state) {
                  return const SuperAdminDashboardView();
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.superAdminStudios,
                name: 'superAdminStudios',
                builder: (BuildContext context, GoRouterState state) {
                  return const SuperAdminStudiosView();
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.superAdminUsers,
                name: 'superAdminUsers',
                builder: (BuildContext context, GoRouterState state) {
                  return const SuperAdminUsersView();
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.superAdminModeration,
                name: 'superAdminModeration',
                builder: (BuildContext context, GoRouterState state) {
                  return const SuperAdminModerationView();
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.superAdminSettings,
                name: 'superAdminSettings',
                builder: (BuildContext context, GoRouterState state) {
                  return const SuperAdminSettingsView();
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.superAdminReports,
        name: 'superAdminReports',
        builder: (BuildContext context, GoRouterState state) {
          return const SuperAdminReportsView();
        },
      ),
    ],
  );
}
