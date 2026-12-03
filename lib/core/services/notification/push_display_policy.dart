/// Whether a remote push should present a system/local banner.
///
/// Background and terminated: the OS shows the FCM `notification` payload.
/// Foreground: a local notification, so Android and iOS both show a banner
/// while the booking screen is still open. Inbox refresh stays separate.
bool shouldPresentPushBanner({required bool appOpen}) => true;
