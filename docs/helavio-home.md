# Helavio Beranda

Implemented from Figma file NhcKSLxZ2vbzwtVBw9eEj6, frame 105:18
(Beranda Kulosehat mobile), updated from design context on 2026-10-03.

October 3: header actions now use the 25px Figma icons at x=271/308.5/346,
the nearby-facility banner is 348x95, includes the exported map icon, and
search/settings move to y=335. The lighter search fill and custom menu icons
requested separately are retained. Article data still comes from the API.

Notification frames 2048:50, 2048:257, 2048:316 and 2048:383 are implemented
as a notification page, update filter, detail dialog and settings sheet.
The bottom navbar remains shared; Back returns to the previous main tab.
Filters scroll horizontally so the partly clipped Transactions tab remains
reachable. Read status is stored locally per account. The initial message is
an actual local announcement of this UI change, not the sample version/date
in Figma. There is no notification/transaction/push API in the current backend;
the transaction filter stays empty. Figma sample content is used only in tests.

- Updated account card: balance label, account information, 99px inner panel,
  205px outer panel; menu icons moved to y=195.
- Added nearby-facility banner at y=226, search/settings moved to y=330,
  article section begins at y=387. Kept the requested custom menu icons.
- Balance uses `balance_display` from user data, otherwise an em dash.
  Account information and nearby facilities show an unavailable notice until
  their real services exist. The Figma sample balance is never presented as real.

## Login troubleshooting (USB debug)

Authentication requests now time out after 12 seconds and close their transport;
optional profile refresh waits at most 3 seconds. Loading resets on failure and
late responses cannot save a timed-out login. Token-only success responses are
also supported. Corrupt local session data no longer traps startup.

The debug API defaults to `http://127.0.0.1:8000/api`. Start the Laravel backend
on port 8000, connect/authorize the phone for USB debugging, then run
`C:\androidsdk\platform-tools\adb.exe reverse tcp:8000 tcp:8000`.
Restart the Flutter app after applying code changes. At verification time no
ADB device or listener on port 8000 was detected; real-device login is unverified.

- Header stays fixed; the article/doctor area scrolls vertically.
- Article cards and doctor previews scroll horizontally.
- Home, Article, BMI and Account share the new five-item navigation, including
  the animated active indicator. Screen contents retain their existing designs.
  Keluhan is reachable from the Home quick-action menu.
- Home, Article, BMI and Account navigation use existing app functionality.
- Guide opens local instructions; logout requires confirmation.
- Token balance uses token_balance from saved user data when available, otherwise
  an em dash. No balance or successful purchase is fabricated.
- AI, notifications, feature settings, subscriptions, messages and doctor services
  show an unavailable notice until their backend integration exists.
- Figma news and doctor imagery is retained as explicitly identified design
  samples only for doctor previews. Articles now come from the Laravel API;
  empty and failed responses show clear states instead of sample news.
- Quick-action squares now contain pastel layered vector icons, following the
  user's service-menu reference (2026-10-01). Their 40 × 40 slots are unchanged.

## Assets

All 33 supplied assets are stored locally under assets/figma/helavio_*.
The SVG view boxes and root geometry are unchanged. Inter, Tilt Warp and
42dot Sans are bundled fonts; font licenses are in assets/fonts.

The reference includes SVG filter effects. flutter_svg ignores SVG filters;
panel/card shadows and the center navigation glow are implemented as native
Flutter shadows.

## Branding

Display names and visible app copy use Helavio. Package/application IDs,
Firebase project settings, server URLs, binary names and existing asset names
are deliberately unchanged to preserve login and installed-app identity.

## Verification

test/helavio_home_test.dart covers the initial/scrolled render, offline
messaging, guide, logout cancellation and narrow/large/landscape sizes.
Golden references are test/goldens/helavio_home*.png.

## Home loading (Figma 2053:628)

The incomplete Loading frame is completed in Flutter with a mint skeleton and
a left-to-right highlight. The remote article images also become placeholders
instead of displaying unrelated sample news. Static navigation, menu icons and
labels remain usable; account values show placeholders only while being read.
No Figma file was modified. No new assets or packages are required.

`lib/widgets/helavio_home_skeleton.dart` exposes `homeShimmerDuration` (1600ms)
and `homeRevealDuration` (240ms). Lower durations mean faster animation.
The skeleton repaints through CustomPainter inside a RepaintBoundary, without
rebuilding the home each tick. Reduced-motion settings disable the sweep and
reveal; app background/TickerMode pause the ticker, and disposal releases it.

Account and article requests finish independently, with 8-second timeouts.
There is no artificial minimum loading duration. Initial errors exit loading;
pull-to-refresh retries. Refresh failures preserve previously loaded articles.
`test/helavio_loading_test.dart` covers loading-to-data, timeout/retry, failed
refresh, reduced motion, independent account completion, size and disposal.

## Customer service (Figma 2055:839)

The home headset opens the Costumer Service bottom sheet, with a 177px visible
height at the 393x852 reference size, 24px corners, and a 50% black barrier.
Phone and separator SVGs are downloaded unchanged from the frame; all existing
home content remains behind the modal. Back, barrier tap and swipe dismiss it.

The contact row opens the system phone app using `tel:+6285922069016` via
url_launcher. No call permission is requested. If no phone app can open the
number, a dialog offers copying it. The constants in
`lib/widgets/helavio_customer_service.dart` control the displayed/dialed number.
This uses the admin number in Figma; no support chat API is involved.
`test/customer_service_test.dart` verifies the contact URI, copy fallback,
home entry point, Figma panel geometry, and narrow/landscape dismiss behavior.
