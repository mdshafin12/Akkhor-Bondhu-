import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

const privacyPolicyUrl = 'https://mdshafin12.github.io/Akkhor-Bondhu-/';
const privacyContactEmail = 'shafin@fionetix.com';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'ফিরে যান',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('গোপনীয়তা নীতি'),
        centerTitle: true,
      ),
      body: SelectionArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          children: const [
            Text(
              'অক্ষর বন্ধু — Privacy Policy',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
            ),
            SizedBox(height: 8),
            Text('কার্যকর হওয়ার তারিখ: ৩০ নভেম্বর ২০২৬'),
            _PolicyHeading('শিশু ও পরিবারের গোপনীয়তা'),
            Text(
              'অক্ষর বন্ধু শিশুদের জন্য তৈরি একটি offline শিক্ষামূলক game। '
              'App-টি কোনো account, বিজ্ঞাপন, analytics, tracking, cloud service '
              'বা developer-operated backend ব্যবহার করে না।',
            ),
            _PolicyHeading('কোন তথ্য রাখা হয়'),
            Text(
              'শিশুর optional নাম, stars, favorites, settings এবং শেখার অগ্রগতি '
              'শুধু device-এর private app storage-এ থাকে। এগুলো developer-এর '
              'কাছে পাঠানো, বিক্রি বা অন্য কারও সঙ্গে share করা হয় না।',
            ),
            _PolicyHeading('অনুমতি ও network'),
            Text(
              'Production app কোনো sensitive runtime permission চায় না এবং '
              'শিক্ষার ছবি, শব্দ ও game content local assets থেকে চালায়।',
            ),
            _PolicyHeading('মুছে ফেলা'),
            Text(
              'Parent Zone-এর “সব অগ্রগতি মুছুন”, Android-এর Clear storage, '
              'অথবা app uninstall করলে local তথ্য মুছে যায়। Server-side copy নেই।',
            ),
            _PolicyHeading('যোগাযোগ'),
            Text('Developer: Shafin\nEmail: $privacyContactEmail'),
            _PolicyHeading('Public policy'),
            Text(privacyPolicyUrl),
            SizedBox(height: 28),
            Divider(),
            _PolicyHeading('English summary'),
            Text(
              'Akkhor Bondhu is an offline educational game for children. It has '
              'no accounts, ads, analytics, tracking, cloud storage, or developer '
              'backend. Optional child name, progress, stars, favorites, and '
              'settings remain only in private on-device storage and are not '
              'collected, transmitted, sold, or shared by the developer. Parents '
              'can erase this local data in Parent Zone, by clearing app storage, '
              'or by uninstalling the app.',
            ),
          ],
        ),
      ),
    );
  }
}

class _PolicyHeading extends StatelessWidget {
  const _PolicyHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 7),
        child: Text(
          text,
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontSize: 19,
            fontWeight: FontWeight.w900,
          ),
        ),
      );
}
