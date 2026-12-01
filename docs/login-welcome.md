# Login welcome — October 4, 2026

Figma file `NhcKSLxZ2vbzwtVBw9eEj6`, welcome `179:129`, login sheet `2072:227`, loading `2072:286`.

- `lib/screens/login_screen.dart`: teal welcome header, 4 Fast Menu tiles, login/register bottom panel, keyboard scrolling, inline validation and errors. Actual AuthProvider requests and loading state remain authoritative. Google login remains available beside password recovery. No demo credentials or simulated success.
- `lib/widgets/helavio_welcome_hero.dart`: original transparent illustration floats 5 logical pixels and gently rocks. Three independent health icons float with staggered phases. These are transforms of the complete illustration, not skeletal arm/face animation.
- Change `motionDuration` (4200 ms) for the full motion cycle. Lower means faster.
- Animation uses one controller, cached image decoding and repaint boundaries; stops during the login panel, secondary screens, app background, disabled ticker mode or reduced-motion setting.
- Fast Menu uses the existing pastel icon system: guide, articles, calculator and subscription. Articles and BMI open existing screens, guide opens local instructions, subscription asks for login (no new subscription service was created).
- Initial email is empty and editable; the masked example email from Figma is not used as real data.
- Prior login implementation retained in `lib/screens/legacy_login_screen.dart` as a reference; app routes use the new screen.
- Character asset and generation prompt: see `login-illustration-prompt.md`.

Verification: targeted static analysis, five welcome/form/motion widget tests, splash test and four auth timeout tests. Goldens: `test/goldens/login_welcome.png`, `test/goldens/login_sheet.png`. Backend availability and phone GPU frame times are not covered by widget tests.
