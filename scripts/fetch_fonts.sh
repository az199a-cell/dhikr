#!/usr/bin/env bash
# Downloads the two OFL fonts the app embeds. A missing font never fails the
# build: the app falls back to the system font for it.
set -u
dest="Dhikr/Fonts"
mkdir -p "$dest"
base="https://raw.githubusercontent.com/google/fonts/main/ofl"
for f in \
  ibmplexsansarabic/IBMPlexSansArabic-Light.ttf \
  ibmplexsansarabic/IBMPlexSansArabic-Regular.ttf \
  ibmplexsansarabic/IBMPlexSansArabic-Medium.ttf \
  ibmplexsansarabic/IBMPlexSansArabic-SemiBold.ttf \
  amiriquran/AmiriQuran-Regular.ttf
do
  name="$(basename "$f")"
  if curl -fsSL --retry 3 -o "$dest/$name" "$base/$f"; then
    echo "font ok: $name"
  else
    echo "::warning::could not download $name"
    rm -f "$dest/$name"
  fi
done
