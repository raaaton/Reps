# Reps 1.5.25 (147) — monochrome icon

Match the training palette. Keep the existing barbell, angle, scale,
overlap and native material settings. Use a white front, silver outer
weights and a darker handle on charcoal. Neutralize the dark background too.

1. Change only the icon palette, release metadata and documentation.
2. Compile the icon, inspect the fallback at native size and check its channels.
3. Run Debug, strict lint, host and metadata tests, then inspect the unsigned
   Release IPA. Check the transferred copy separately from any installation.

Home Screen lighting and user-selected tint need physical review.

Completed the palette changes and inspected the 120 px compiled fallback.
The largest RGB channel difference in the fallback is one level out of 255.
Debug, release-local and package verification passed. The copy in Firefox
Downloads matched byte for byte. No installation was performed.
