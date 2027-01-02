/// The app's clock.
///
/// Every date the app decides for itself - which month is running, whether a
/// rent is overdue, which year the report opens on - asks this instead of
/// calling DateTime.now() at the call site. A store capture pins it so the
/// whole set shows one month, and a test can say what today is without
/// waiting for the calendar.
DateTime Function() appClock = DateTime.now;

DateTime appNow() => appClock();
