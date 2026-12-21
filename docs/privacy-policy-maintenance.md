# Gizlilik politikası bakım kontrolü

Politikanın ana kopyası Google Dokümanlar'dadır. Bu depodaki liste yalnızca
bakım kontrol listesidir; dokümanı otomatik olarak okumaz, düzenlemez veya
herkese açık olarak yayımlamaz.

Yeni uygulama dili eklenirken:

1. Uygulamanın `appLanguages` listesine ve arayüz çevirilerine dili ekle.
2. Gizlilik politikasındaki tüm bilgi ve açıklamaları o dile çevir; kullanıcı
   verilerinin gerçek işlenmesi ve iletişim bilgilerinin doğruluğunu kontrol et.
   Her bölümün aynı politikayı yansıttığından emin ol. Gerekirse uzman incelemesi
   yaptır.
3. Google Dokümanlar'daki politika belgesinin sonuna yeni bölümü ekle. Mevcut
   dillerdeki içerik veya iletişim bilgileri değiştiğinde tüm bölümleri güncelle.
4. Herkese açık yayımlanmış web sayfasını ve uygulamadaki/Play Console'daki
   bağlantıları kontrol et. Erişimi oturum açılmamış bir tarayıcıda dene. Belge
   henüz taslaksa geliştirici ve iletişim bilgilerini tamamlamadan yayımlama.
5. Ancak doküman gerçekten güncellendikten sonra ilgili dil etiketini
   `AltinOran/tool/privacy_policy_languages.json` listesine ekle ve Flutter
   testlerini çalıştır. `privacy_policy_languages_test.dart` uygulama dilleri
   ile liste arasındaki uyumsuzluğu yakalar, ancak Google belgesinin gerçekten
   güncellendiğini veya çevirinin doğru olduğunu kendiliğinden doğrulayamaz.

Uygulamanın veri kullanımı, üçüncü tarafları veya saklama davranışı değişirse
politikanın tüm dil sürümleri de gözden geçirilmelidir.
