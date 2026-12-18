import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

enum LegalDocument { terms, privacy, dataDeletion }

/// In-app legal pages required for Play Store transparency: Terms of Use,
/// Privacy Policy and Data Deletion instructions.
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.document});
  final LegalDocument document;

  @override
  Widget build(BuildContext context) {
    final content = _contentFor(document);
    return Scaffold(
      appBar: AppBar(title: Text(content.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFFFFF8E3), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFF0DDA3))),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.gavel_rounded, size: 19, color: AppColors.goldDeep),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      content.intro,
                      style: const TextStyle(fontSize: 12.5, height: 1.55, color: Color(0xFF6B5200), fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('Last updated: December 2026', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11.5)),
            ),
            ...content.sections.map(
              (section) => Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(section.$1, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 15, color: AppColors.navy)),
                    const SizedBox(height: 6),
                    Text(section.$2, style: const TextStyle(fontSize: 13.5, height: 1.68, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Center(
              child: Text(
                'Rohit Properties · तुमच्या स्वप्नांना मिळवा हक्काचा पत्ता',
                style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static _LegalContent _contentFor(LegalDocument doc) {
    switch (doc) {
      case LegalDocument.terms:
        return const _LegalContent(
          title: 'Terms of Use',
          intro: 'Rohit Properties app use karun tumhi in terms shi sehmat aahet. App Pune (PMC) aani Pimpri-Chinchwad (PCMC) madhe property discovery aani enquiry sathi aahe.',
          sections: [
            ('1. App cha Purpose', 'He app customers la PMC & PCMC ki properties browse karne, save karne, enquiry pathavne, tumchi property list karne aani redevelopment kiva joint venture proposals submit karne chi suvidha deta aahe. App ek discovery aani enquiry platform aahe; he kuthlihi legal title verification, valuation kiva brokerage guarantee nahi deta.'),
            ('2. Mobile OTP Verification', 'Login aani protected actions sathi mobile number var SMS OTP verification hoti aahe. OTP verification fakt tumche mobile number var control confirm karto; he tumchi legal identity verify nahi karta. Tumcha OTP kisi sobat share na kara.'),
            ('3. Property Information', 'Property details, photos, prices, carpet area, amenities aani MahaRERA numbers owners, agents kiva admin dwara diye jaate aahet. Verified badges fakt recorded verification states sathi aahet. Kuthlihi property book kiva pay karne madun pehle tumhala documents, title, approvals aani MahaRERA registration svatah kiva tumche legal advisor madun verify karne pahije.'),
            ('4. Enquiries aani Communication', 'Enquiry submit karne var tumcha naam, verified mobile number aani enquiry details Rohit Properties la is enquiry cha jawab dene sathi share hote aahet. WhatsApp var click karun tumhi WhatsApp ki tumchi terms khali communicate kartat. App madhe dikhaye gele EMI, stamp duty, registration aani GST estimates fakt indicative aahet.'),
            ('5. User Listings', 'List Property che through pathavli geli listings admin review nantar publish hoti aahet. Tumhi guarantee dete aahet ki tumchi di geli mahiti barobar aahe aani tumhala property list karne cha adhikaar aahe. Chook, misleading kiva duplicate listings shivay notice hata di ja sakti aahet. Approval cha arth title ki legal verification nahi aahe.'),
            ('6. Acceptable Use', 'Tumhi app cha use unlawful purpose, fraud, spam, doosron ki personal information che misuse, kiva app che security features bypass karne sathi nahi karnar. Aisa karne var account suspend kiva terminate kiya ja shakto aahe.'),
            ('7. Third-Party Services', 'App Firebase (authentication, database, storage, notifications), Google Maps aani WhatsApp jaise third-party services use karto. Unki availability aani terms tumche aani un service providers che beech aahet.'),
            ('8. Limitation of Liability', 'App aani uski information "as is" basis var available aahe. Property transactions, payments kiva third-party links madun hone aslelya kisi sudhha nuksaan sathi Rohit Properties zimmedar nahi hoil, jithe paryant law allow nahi karta.'),
            ('9. Changes aani Governing Law', 'He terms samay-samay var update ho shakta; updated version app madhe publish hoil. He terms Indian law khali aahet aani Pune, Maharashtra che courts cha exclusive jurisdiction hoil.'),
          ],
        );
      case LegalDocument.privacy:
        return const _LegalContent(
          title: 'Privacy Policy',
          intro: 'Rohit Properties tumchi privacy chi respect karto. He policy batati aahe ki app kaunsi information collect karto, cha collect karto aani tumchya kade kay controls aahet.',
          sections: [
            ('1. Information We Collect', '• Mobile number aani OTP verification status (Firebase Phone Authentication).\n• Naam jo tumhi profile madhe dete aahet.\n• Tumchi saved properties (favourites), submitted listings aani unki photos.\n• Enquiry details: property, tumcha message, redevelopment kiva joint venture form ki mahiti.\n• Optional profile photo.\n• Device notification token (FCM installation ID) aani app version.\n• Coarse usage events (jaise property view kiva search) — fakt tevha jevha tumhi analytics opt-in kara.'),
            ('2. How We Use Information', 'Tumche enquiries cha jawab dene, listings review karne, favourites sync karne, tumchi pasand che notifications pathavne, app security aani abuse rokne, aani service improve karne sathi. Amhi tumcha mobile number kisi la bechte nahi aahet.'),
            ('3. Sharing', 'Enquiry kiva listing submit karne var tumchi di geli mahiti Rohit Properties (business owner) tak jaate aahe mhanun to aapse contact kar sake. Amhi Firebase/Google Cloud la data hosting aani notifications sathi use kartat. WhatsApp var jaate waqt message tumche WhatsApp account madun pathavla jaato aahe. Legal requirement var hi authorities sobat information share ki ja sakti aahe.'),
            ('4. Analytics aani Notifications', 'Analytics collection default madhe off aahe; tumhi Profile madhe kabhi sudhha on/off karu shakta. Amhi analytics madhe naam, mobile number, OTP kiva message text log nahi karte. Tumhi notification preferences Profile madun control karu shakta.'),
            ('5. Data Retention aani Security', 'Tumcha data tevha tak rakha jaato aahe jevha tak account active aahe kiva service sathi zaroori aahe. Data Firebase che secure servers var store hota aahe aani Firestore/Storage security rules madun protected aahe. Kuthlihi internet system 100% secure nahi hota, mhanun tumcha OTP aani device safe rakhein.'),
            ('6. Tumche Rights aani Controls', 'Tumhi Profile madun tumcha naam badal shakta, mobile number OTP madun change karu shakta, favourites hata shakta, notification/analytics preferences badal shakta aani account deletion request pathavu shakta. Account delete hone var tumchi personal profile, favourites aani listings associated data delete ki jaate aahe, siwaaye tya data che jo legal kiva fraud-prevention reasons madun rakhna zaroori ho.'),
            ('7. Children', 'He app 18 saal peksha kami umar che bachchon sathi nahi aahe. Amhi jaanbujh kar bachchon madun personal information collect nahi karte.'),
            ('8. Policy Changes', 'Policy update hone var nava version app madhe publish hoil aani "Last updated" date badlegi. Important changes sathi app notification sudhha pathavli ja sakti aahe.'),
          ],
        );
      case LegalDocument.dataDeletion:
        return const _LegalContent(
          title: 'Data Deletion',
          intro: 'Tumhi kabhi sudhha tumcha Rohit Properties account aani associated personal data delete karne chi request pathavu shakta. Neeche diye steps follow kara.',
          sections: [
            ('Option 1: In-App Deletion Request (Recommended)', '1. Mobile OTP madun app madhe login kara.\n2. Profile tevha kholein.\n3. "Delete My Account" var tap kara aani confirmation dya.\n4. Tumchi request server var securely register hoil aani tumhi logout hotil.'),
            ('Kay Data Delete Hota Aahe', '• Tumcha naam, profile photo aani mobile number aslela user profile.\n• Saved properties (favourites).\n• Tumchi submitted listings aani unki uploaded photos.\n• Tumche notification registrations.\nEnquiry records (leads) business records che roop madhe kahi samay tak rakhe ja shakta mhanun pending follow-ups aani legal obligations purni ho sakein; inme madun tumchi personal details request var hatayi ja sakti aahet.'),
            ('Processing Time', 'Deletion requests 7 working days che andar process ki jaate aahet. Process hone nantar tumhala app madhe dobara login karne var nava account banega.'),
            ('Option 2: Enquiry che through Request', 'Agar tumhi app madhe login nahi kar shakta, to kisi sudhha property page madun "WhatsApp Enquiry" kiva "Call Rohit" cha use karun account deletion request pathva. Tumcha registered mobile number aani "Account Deletion Request" likhein. Identity confirm hone nantar request process ki jayegi.'),
            ('Important Note', 'Account delete karne nantar tumchi saved properties, listings aani preferences parat nahi aayengi. Agar tumcha kuthlihi pending enquiry kiva listing review suru aahe, to use pehle complete kar lein.'),
          ],
        );
    }
  }
}

class _LegalContent {
  const _LegalContent({required this.title, required this.intro, required this.sections});
  final String title;
  final String intro;
  final List<(String, String)> sections;
}
