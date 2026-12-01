# Keluhan UI — 21 October 2026

Implemented from the supplied Keluhan.png, not a live Figma read.
The consultation icon uses the existing Material icon system.

- Main form: teal curved header, consultation card, multiline description,
  attachment action and send action.
- Top-right menu opens Riwayat Keluhan. History cards open a detail screen
  with the actual server response and a confirmed-delete action.
- Empty, loading and retry states; requests time out after 20 seconds;
  failed submission retains the draft. Async updates check mounted state.
- Existing text create/list/delete API calls remain in use. Attachments are
  explicitly unavailable because createKeluhan only sends title/description;
  no file is silently discarded or reported as uploaded.
- getKeluhan's optional throwOnError is enabled by the new history screen;
  other callers retain their existing non-200 behavior.

Validation: four widget tests cover form golden, validation, submission,
history/detail/delete, network failure/retry and a 320x640 viewport.
Goldens: keluhan_form.png, keluhan_history.png, keluhan_detail.png.
Server integration was not exercised against a live patient account.
