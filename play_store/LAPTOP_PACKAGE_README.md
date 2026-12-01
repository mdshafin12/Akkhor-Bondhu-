# অক্ষর বন্ধু — START HERE

এই package-এ Google Play প্রকাশের জন্য প্রয়োজনীয় application source, signed Android App Bundle, store graphics, listing text, policy documents, privacy website এবং upload signing key রাখা হয়েছে।

## Google Play-এ যে file upload করবেন

`1 - Google Play Upload/android-release/akkhor-bondhu-1.0.0+1.aab`

Expected SHA-256:

`80b03386fa17ba9e5b30684866ebbd0078c5da08c3129145f1548971a820961f`

## Folder guide

- `1 - Google Play Upload`: AAB, graphics, Bengali/English listing, declaration এবং testing guide।
- `2 - Source Code`: সম্পূর্ণ Flutter project source। Generated build/cache/toolchain রাখা হয়নি।
- `3 - Privacy Website`: GitHub Pages-এ প্রকাশযোগ্য bilingual privacy policy।
- `PRIVATE - Upload Signing Key`: অত্যন্ত গোপন upload keystore ও signing configuration।

## গুরুত্বপূর্ণ নিরাপত্তা

`PRIVATE - Upload Signing Key` কখনো GitHub, Google Drive public link, Play Store listing বা অন্য কারও সঙ্গে share করবেন না। অন্তত দুইটি encrypted offline backup রাখুন। Keystore হারালে ভবিষ্যৎ app update জটিল হয়ে যাবে।

## পরবর্তী কাজ

1. `play_store/RELEASE_CHECKLIST.md` অনুসরণ করুন।
2. GitHub Pages-এ `3 - Privacy Website` প্রকাশ করুন।
3. Play Console-এ app তৈরি করে AAB Internal Testing-এ upload করুন।
4. প্রয়োজন হলে ১২ জন tester নিয়ে ১৪ দিনের Closed Test সম্পন্ন করুন।
5. Production access পাওয়ার পর একই tested release production-এ promote করুন।

Support: shafin@fionetix.com
