# October 4 evening UI adjustments

Source: Figma file `NhcKSLxZ2vbzwtVBw9eEj6`; login 179:129 and 2072:227, home 105:18, account 2058:1048, BMI 2072:56 / 214:809 / 234:108. Reviewed supplied WhatsApp login recording.

- Welcome login is a fixed, aspect-preserving 393×852 canvas fitted within the safe viewport. No scroll view surrounds it. Login button now uses Figma x48/y732 and the obsolete page indicator is removed. Existing custom character remains.
- Follow-up white-edge fix: paint the teal background independently at full viewport width behind the fitted content. Height and corner scale still follow the content; shorter screens no longer expose white side gutters. Pixel regression tests cover both edges at 320×640, 360×740 and 430×800 and assert that swiping does not move the login button.
- Login/register sheet headings are centered independently of the side actions. Form scrolling remains available only to reach fields/actions when keyboard or a small viewport requires it.
- Home bell, headset and logout shift 8 design pixels right; actual click targets and unread badge move with the icons.
- Account email and chevron are a centered group with ellipsis for long addresses. Header follows the new flat-bottom 499×308 rectangle at x−66/y−126; content still uses actual account data and avatar.
- BMI adopts a full-width 69px green header, centered title, updated input positions, new button gradient and white page background. Existing result calculations, units, editing and validation remain intact. Input geometry translates −5px/−20px, with the female card and calculate button separately aligned to the new frame.
- Article bookmark and overflow glyphs grow from 16 to 24 design pixels; nonoverlapping hit targets grow to 48×48. Card action rows receive additional space so controls are not clipped or layered over titles.

Verification: 38 focused tests across login, account, BMI, articles, home and support; targeted static analysis. Golden comparisons use the shared current navigation. Existing assets are reused; no replacement sample account/article data is introduced.
