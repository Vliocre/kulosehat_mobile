# Helavio account screen

Reference: Figma file NhcKSLxZ2vbzwtVBw9eEj6, frames 2058:1048 and
2058:1237 (identical layouts). Implementation: lib/screens/account_screen.dart.

The shared main navbar highlights Akun. The 393px design scales with screen
width and scrolls on short/landscape devices. The gradient extends behind the
status bar, while controls respect its inset. Account identity comes from
AuthProvider, including local/network avatars; missing photos show initials.
No sample name, email or reference person's photo is used as account data.

The header/status-bar background is one continuous rounded rectangle. Its
gradient follows the Figma angle (241.0926 degrees) and stops (43.435% and
103.64%), composited over white. A render regression test samples adjacent
pixels on both sides of the status-bar boundary to catch visible seams.

SVGs are unchanged Figma exports under assets/figma/helavio_account_*.svg.
Language/message group exports were blank; the visible original leaf vectors
are used at their design offsets and intrinsic sizes. The header menu SVG is
rotated 90 degrees, matching the design. The existing navbar assets are reused.

- Pencil: existing profile editor, with teal styling; save/cancel returns here.
- Plus/email: active account options; switching requires logout confirmation.
- Header menu: edit profile, consultation history, logout confirmation.
- Notifikasi: existing inbox, retaining the selected Akun tab on return.
- Informasi akun: existing real profile details, including email/age/phone.
- Bahasa aplikasi: displays the supported language (Indonesia).
- Informasi pembaruan: installed release 1.0.0 and implemented features.
- Masukan: existing customer-service dialer/copy contact sheet.
- Langganan/Pesan: explicit coming-soon messages; no purchase/chat API added.

Profile changes continue through the existing AuthProvider/API/persistence.
The profile editor and account-info editor entry return to their prior route.
Tests cover real session data, notification callback, details/contact routes,
profile save/persistence, switch-account cancellation, and scrolling at narrow
and landscape sizes. Golden: test/goldens/helavio_account.png.

Menu rows support press/hold feedback based on the WhatsApp reference video
2026-10-03 17:28:51: one full-width muted highlight while held, fading after
release. A long hold does not open the option; short taps keep their existing
actions. Scrolling/cancel clears feedback. The 100ms transition honors reduced
motion, and only the pressed row rebuilds. Implementation:
lib/widgets/helavio_press_highlight.dart. Tests cover hold/release/tap/scroll,
with a held-state render in test/goldens/helavio_account_held.png.
