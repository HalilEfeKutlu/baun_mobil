# BAÜN Mobil

Balıkesir Üniversitesi öğrencilerinin günlük kampüs yaşamını kolaylaştıran Flutter uygulaması. Yemek menüsü, üniversite duyuruları, akademik takvim, kişisel ders programı, ring saatleri, kampüs haritası, ikinci el pazarı ve kampüs yaşamı özelliklerini içerir.

## Geliştirme ortamı

- Flutter ve Dart (sürüm aralığı `pubspec.yaml` içinde)
- Android Studio veya VS Code
- Firebase projesi: `baun-mobil`

Uygulamayı proje kökünde çalıştır:

```sh
flutter pub get
flutter run
```

Admin panelini geliştirme için ayrı giriş noktasından çalıştır:

```sh
flutter run -t lib/admin_main.dart
```

Admin ekranına Firebase Console'daki `adminUsers/{uid}` kaydı bulunan hesap girebilir.

Firebase bağlantı ayarları `lib/firebase_options.dart` içindedir. Servis hesabı anahtarı veya Gemini API anahtarı mobil uygulama kaynak koduna eklenmemelidir.

## Üniversite asistanı kurulumu

Asistan, Firebase AI Logic üzerinden Gemini Developer API'yi kullanır. Firebase Console'da **AI Services → AI Logic** bölümünden Gemini Developer API sağlayıcısını etkinleştir. Uygulama, `firebase_ai` SDK'sını kullanır; ayrıca uygulamaya gizli anahtar eklenmez.

Ücretsiz kullanım için Gemini Developer API'nin free tier seçeneğinde kal ve projeye Cloud Billing hesabı bağlama. Ücretsiz kullanımın kota sınırları vardır; kota dolarsa asistan kaynak özetiyle çalışmaya devam eder. Ücretli kademeye geçmek için ayrıca billing hesabı bağlamak gerekir.

AI Logic için App Check zorunludur. Geliştirme derlemesi Android debug sağlayıcısını kullanır. İlk çalıştırmada App Check debug token'ını Flutter/Android logunda bulup Firebase Console'da **App Check → Apps → Manage debug tokens** bölümüne kaydet. Token'ı depoya veya herkese açık bir mesaja ekleme. Yayın derlemesi Play Integrity kullanır; uygulamayı dağıtmadan önce Firebase App Check'te Android uygulamasını kaydet ve Play Integrity ayarlarını tamamla.

Asistan yalnızca uygulamanın getirebildiği menü, duyuru, kampüs birimleri, etkinlikler ve admin ekibinin doğruladığı bilgi kartlarıyla yanıt üretir. Ders kuralları, bölüm müfredatı, AKTS ve başvuru tarihleri eksikse yanıt uydurmaz. Ekip, doğrulanmış bilgileri admin panelindeki **Asistan bilgileri** bölümünden kaynak bağlantısıyla ekleyebilir. Canlı Gemini yanıtı kullanılamazsa eşleşen kaynak özeti gösterilir.

## Kampüs ağı ve denetim

Kampüs ağına gönderi, yorum veya beğeni eklemek için e-posta doğrulaması ve admin tarafından onaylanmış öğrenci hesabı gerekir. E-posta adresi gönderilerde gösterilmez. Gönderiler raporlanabilir; proje ekibi admin panelindeki **Kampüs ağı** bölümünden paylaşımları ve bildirimleri yönetir.

Yeni Firestore koleksiyonları için güncel `firestore.rules` kurallarını ve `firestore.indexes.json` indekslerini Firebase projesinde yayımla. Firebase CLI kurulu ve `baun-mobil` projesinde oturum açıkken Flutter proje kökünden `firebase deploy --only firestore:rules,firestore:indexes` komutu ikisini birlikte yayımlar. Kurallar öğrenci onayı olmadan kampüs ağına yazmayı engeller; admin koleksiyonları yalnızca `adminUsers/{uid}` kaydı bulunan hesaplara açıktır. Admin yetkisini uygulama içinden kullanıcıya verme.

## Mevcut sınırlar

- Üniversite web sayfasındaki duyuru ve menü yapısı değişirse veri okuyucuların güncellenmesi gerekebilir.
- Asistan akademik PDF'leri kendi başına okuyup müfredat çıkarmaz. Bu bilgilerin kaynaklı kartlar olarak admin tarafından eklenmesi gerekir.
- Kampüs ağı ilk sürümde metin gönderisi, yorum ve beğeniyle sınırlıdır; özel mesaj ve fotoğraf yükleme yoktur.
- Firestore kurallarının değiştirilmesi yerel dosyaları günceller; Firebase Console'da yayımlanmadıkça canlı projeye uygulanmaz.
