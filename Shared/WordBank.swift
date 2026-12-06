import Foundation

/// Ezber kurs içeriği (otomatik üretildi — tools/gen_content.py).
/// Satır biçimi: kelime|anlam|emoji|örnek cümle|örnek cümlenin Türkçesi
/// "@A1" seviye başlığı, "#id|başlık|emoji" ünite başlığıdır.
enum ContentData {
    static let main = """
@A1
#a1-01|Merhaba!|👋
name|isim, ad|📛|What's your name?|Adın ne?
friend|arkadaş|🤝|She is my best friend.|O benim en iyi arkadaşım.
people|insanlar|👥|Many people live here.|Burada çok insan yaşıyor.
meet|tanışmak, buluşmak|🙋|Nice to meet you!|Tanıştığımıza memnun oldum!
love|sevmek|❤️|I love this song.|Bu şarkıyı çok seviyorum.
happy|mutlu|😊|She looks very happy today.|Bugün çok mutlu görünüyor.
help|yardım etmek|🆘|Can you help me with this?|Bu konuda bana yardım edebilir misin?
know|bilmek|🤔|I don't know the answer.|Cevabı bilmiyorum.
understand|anlamak|💡|I don't understand.|Anlamıyorum.
question|soru|❓|Can I ask a question?|Bir soru sorabilir miyim?
#a1-02|Ailem|👨‍👩‍👧
family|aile|👨‍👩‍👧|I love my family.|Ailemi seviyorum.
mother|anne|👩|My mother cooks very well.|Annem çok iyi yemek yapar.
father|baba|👨|My father is a teacher.|Babam öğretmen.
brother|erkek kardeş|👦|My brother is twelve years old.|Erkek kardeşim on iki yaşında.
sister|kız kardeş|👧|My sister lives in Izmir.|Kız kardeşim İzmir'de yaşıyor.
child|çocuk|🧒|The child is playing in the park.|Çocuk parkta oynuyor.
house|ev|🏠|Their house is near the sea.|Onların evi denize yakın.
room|oda|🛋️|My room is small but nice.|Odam küçük ama güzel.
old|eski, yaşlı|🏚️|This is an old building.|Bu eski bir bina.
new|yeni|✨|I have a new phone.|Yeni bir telefonum var.
#a1-03|Yemek & İçecek|🍽️
apple|elma|🍎|I eat an apple every day.|Her gün bir elma yerim.
bread|ekmek|🍞|We buy fresh bread every morning.|Her sabah taze ekmek alırız.
egg|yumurta|🥚|I'd like two eggs.|İki yumurta istiyorum.
fish|balık|🐟|We eat fish on Fridays.|Cuma günleri balık yeriz.
milk|süt|🥛|Do you want milk in your tea?|Çayına süt ister misin?
coffee|kahve|☕|Would you like a coffee?|Kahve ister misin?
water|su|💧|Drink more water.|Daha çok su iç.
eat|yemek yemek|🍴|Let's eat together.|Hadi birlikte yiyelim.
drink|içmek|🥤|I drink tea in the morning.|Sabahları çay içerim.
hungry|aç|😋|I'm hungry. Let's eat.|Acıktım. Hadi yemek yiyelim.
#a1-04|Mutfakta|🍳
breakfast|kahvaltı|🍳|I have eggs for breakfast.|Kahvaltıda yumurta yerim.
dinner|akşam yemeği|🍝|We have dinner at seven.|Yedide akşam yemeği yeriz.
cook|yemek pişirmek|🍲|My mother cooks dinner.|Annem akşam yemeğini pişirir.
kitchen|mutfak|👩‍🍳|Mom is in the kitchen.|Annem mutfakta.
table|masa|🍽️|The keys are on the table.|Anahtarlar masanın üstünde.
chair|sandalye|🪑|Please sit on this chair.|Lütfen bu sandalyeye otur.
hot|sıcak|🔥|The tea is too hot.|Çay çok sıcak.
cold|soğuk|🥶|It's cold today.|Bugün hava soğuk.
clean|temiz|🧼|My room is clean.|Odam temiz.
open|açmak|🔓|Can you open the window?|Pencereyi açabilir misin?
#a1-05|Zaman|⏰
day|gün|☀️|Have a nice day!|İyi günler!
today|bugün|📅|What are you doing today?|Bugün ne yapıyorsun?
tomorrow|yarın|👋|See you tomorrow!|Yarın görüşürüz!
yesterday|dün|⏪|I saw him yesterday.|Onu dün gördüm.
morning|sabah|🌄|I go to work in the morning.|Sabah işe giderim.
evening|akşam|🌆|I watch TV in the evening.|Akşamları televizyon izlerim.
night|gece|🌙|I can't sleep at night.|Geceleri uyuyamıyorum.
hour|saat (süre)|🕐|The film is two hours long.|Film iki saat sürüyor.
minute|dakika|⏱️|Wait a minute, please.|Lütfen bir dakika bekle.
week|hafta|📆|I see her every week.|Onu her hafta görürüm.
#a1-06|Takvim & Hava|🌦️
month|ay|🗓️|My birthday is next month.|Doğum günüm gelecek ay.
year|yıl|🎆|I started school last year.|Geçen yıl okula başladım.
summer|yaz|🏖️|We go to the beach in summer.|Yazın plaja gideriz.
winter|kış|❄️|It snows in winter.|Kışın kar yağar.
weather|hava (durumu)|🌤️|The weather is nice today.|Bugün hava güzel.
rain|yağmur|🌧️|There's a lot of rain in autumn.|Sonbaharda çok yağmur yağar.
early|erken|🌅|I get up early.|Erken kalkarım.
late|geç|🕰️|Sorry, I'm late.|Pardon, geç kaldım.
start|başlamak|▶️|The film starts at nine.|Film dokuzda başlıyor.
wait|beklemek|⏳|Please wait here.|Lütfen burada bekle.
#a1-07|Şehirde|🏙️
city|şehir|🏙️|Istanbul is a big city.|İstanbul büyük bir şehir.
street|sokak, cadde|🛣️|I live on this street.|Bu sokakta yaşıyorum.
bus|otobüs|🚌|I take the bus to school.|Okula otobüsle giderim.
car|araba|🚗|His car is red.|Onun arabası kırmızı.
ticket|bilet|🎫|I bought two tickets for the concert.|Konser için iki bilet aldım.
walk|yürümek|🚶|Let's walk to the park.|Hadi parka yürüyelim.
go|gitmek|🏃|I go to the gym on Mondays.|Pazartesileri spor salonuna giderim.
come|gelmek|🎈|Can you come to my party?|Partime gelebilir misin?
near|yakın|📍|The shop is near my house.|Dükkân evime yakın.
door|kapı|🚪|Close the door, please.|Lütfen kapıyı kapat.
#a1-08|Alışveriş|🛍️
buy|satın almak|🛒|I want to buy a new bag.|Yeni bir çanta almak istiyorum.
pay|ödemek|💳|Can I pay by card?|Kartla ödeyebilir miyim?
money|para|💰|I don't have much money.|Çok param yok.
cheap|ucuz|🪙|This shirt is cheap.|Bu gömlek ucuz.
expensive|pahalı|💸|That car is very expensive.|O araba çok pahalı.
bag|çanta|👜|My bag is very heavy.|Çantam çok ağır.
key|anahtar|🔑|I lost my car key.|Araba anahtarımı kaybettim.
find|bulmak|🔍|I can't find my phone.|Telefonumu bulamıyorum.
give|vermek|🤲|Give me the book, please.|Lütfen bana kitabı ver.
big|büyük|🐘|They have a big garden.|Onların büyük bir bahçesi var.
#a1-09|Okul & İş|🏫
school|okul|🏫|The school is near my house.|Okul evime yakın.
teacher|öğretmen|👩‍🏫|Our teacher is very kind.|Öğretmenimiz çok nazik.
book|kitap|📖|This book is very interesting.|Bu kitap çok ilginç.
read|okumak|📚|I read before bed.|Yatmadan önce okurum.
write|yazmak|✍️|Write your name here.|Adını buraya yaz.
learn|öğrenmek|🧠|I want to learn English.|İngilizce öğrenmek istiyorum.
listen|dinlemek|👂|Listen to me, please.|Lütfen beni dinle.
job|iş, meslek|👔|He has a new job.|Onun yeni bir işi var.
work|çalışmak|🏢|I work from home on Fridays.|Cumaları evden çalışırım.
computer|bilgisayar|💻|I use my computer every day.|Bilgisayarımı her gün kullanırım.
#a1-10|Evde Bir Gün|🏠
bed|yatak|🛏️|I go to bed at eleven.|On birde yatarım.
sleep|uyumak|😴|I sleep eight hours a night.|Gece sekiz saat uyurum.
tired|yorgun|🥱|I'm tired after work.|İşten sonra yorgunum.
window|pencere|🪟|Open the window, it's hot.|Pencereyi aç, hava sıcak.
color|renk|🎨|What's your favorite color?|En sevdiğin renk ne?
small|küçük|🐭|It's a small village.|Küçük bir köy.
slow|yavaş|🐢|The bus is very slow.|Otobüs çok yavaş.
easy|kolay|👌|This test is easy.|Bu test kolay.
hand|el|✋|Wash your hands before dinner.|Yemekten önce ellerini yıka.
see|görmek|👀|I can see the sea from here.|Buradan denizi görebiliyorum.
#a1-11|Hayvanlar & Hareket|🐶
cat|kedi|🐱|The cat is sleeping on the sofa.|Kedi kanepede uyuyor.
dog|köpek|🐶|My dog loves to run.|Köpeğim koşmayı çok sever.
play|oynamak|⚽|The kids play football after school.|Çocuklar okuldan sonra futbol oynar.
run|koşmak|👟|I run every morning.|Her sabah koşarım.
hear|duymak|🎵|Can you hear the music?|Müziği duyabiliyor musun?
speak|konuşmak|🗣️|Do you speak English?|İngilizce konuşuyor musun?
@A2
#a2-01|Duygular|😊
angry|kızgın|😠|Why are you angry?|Neden kızgınsın?
afraid|korkmuş|😨|Don't be afraid of the dog.|Köpekten korkma.
worried|endişeli|😟|I'm worried about the exam.|Sınav için endişeliyim.
boring|sıkıcı|😑|The lesson was boring.|Ders sıkıcıydı.
strange|garip, tuhaf|👽|That's a strange noise.|Bu garip bir ses.
laugh|gülmek|😂|His jokes always make me laugh.|Şakaları beni hep güldürür.
enjoy|keyif almak|😄|Enjoy your meal!|Afiyet olsun!
hope|ummak, umut etmek|🤞|I hope you feel better.|Umarım daha iyi hissedersin.
wish|dilemek|🍀|I wish you good luck.|Sana bol şans dilerim.
surprise|sürpriz|🎉|We planned a surprise party.|Sürpriz bir parti planladık.
#a2-02|Davetler & İnsanlar|🎉
neighbor|komşu|🏘️|Our neighbor has a dog.|Komşumuzun bir köpeği var.
uncle|amca, dayı|🧔|My uncle lives in Ankara.|Amcam Ankara'da yaşıyor.
guest|misafir|🛎️|We have guests tonight.|Bu akşam misafirlerimiz var.
invite|davet etmek|💌|She invited me to her party.|Beni partisine davet etti.
celebrate|kutlamak|🥳|We celebrated his birthday yesterday.|Dün onun doğum gününü kutladık.
wedding|düğün|💍|Their wedding is in June.|Düğünleri haziranda.
gift|hediye|🎁|Thank you for the gift!|Hediye için teşekkürler!
kind|nazik|🤗|He's very kind to animals.|Hayvanlara karşı çok nazik.
famous|ünlü|🌟|He is a famous singer.|O ünlü bir şarkıcı.
promise|söz vermek|🤙|I promise I'll call you.|Seni arayacağıma söz veriyorum.
#a2-03|Yolculuk Hazırlığı|🧳
travel|seyahat etmek|✈️|I love to travel.|Seyahat etmeyi çok severim.
trip|gezi|🗺️|We had a great trip.|Harika bir gezi yaptık.
pack|bavul hazırlamak|🧳|I need to pack for my trip.|Gezim için bavul hazırlamam gerek.
arrive|varmak, ulaşmak|🛬|We arrived at the hotel late.|Otele geç vardık.
village|köy|🏡|My grandparents live in a village.|Büyükannemle büyükbabam bir köyde yaşıyor.
bridge|köprü|🌉|We drove across the bridge.|Köprünün üzerinden arabayla geçtik.
address|adres|📮|What's your home address?|Ev adresin ne?
umbrella|şemsiye|☂️|Take an umbrella, it's raining.|Şemsiye al, yağmur yağıyor.
towel|havlu|🧺|Can I have a clean towel?|Temiz bir havlu alabilir miyim?
foreign|yabancı|🌐|Do you speak any foreign languages?|Hiç yabancı dil konuşuyor musun?
#a2-04|Sağlık|🩺
healthy|sağlıklı|🥦|Vegetables are healthy.|Sebzeler sağlıklıdır.
sick|hasta|🤒|I'm sick today, I can't come.|Bugün hastayım, gelemem.
pain|ağrı, acı|🤕|I have a pain in my back.|Sırtımda bir ağrı var.
medicine|ilaç|💊|Take this medicine twice a day.|Bu ilacı günde iki kez al.
appointment|randevu|📋|I have a doctor's appointment at three.|Saat üçte doktor randevum var.
accident|kaza|💥|There was an accident on the highway.|Otoyolda bir kaza oldu.
dangerous|tehlikeli|☠️|Swimming here is dangerous.|Burada yüzmek tehlikeli.
safe|güvenli|🛡️|Is this area safe at night?|Bu bölge geceleri güvenli mi?
careful|dikkatli|⚠️|Be careful on the stairs.|Merdivenlerde dikkatli ol.
wake up|uyanmak|⏰|I wake up at seven.|Yedide uyanırım.
#a2-05|Para & Alışveriş|💳
wallet|cüzdan|👛|My wallet is in my bag.|Cüzdanım çantamda.
bill|fatura, hesap|🧾|Can we have the bill, please?|Hesabı alabilir miyiz lütfen?
price|fiyat|🏷️|The price is too high.|Fiyat çok yüksek.
cost|mal olmak, tutmak|💲|How much does it cost?|Bunun fiyatı ne kadar?
customer|müşteri|🧍|The customer wants a refund.|Müşteri parasını geri istiyor.
order|sipariş vermek|🍔|Are you ready to order?|Sipariş vermeye hazır mısınız?
rent|kiralamak|🚙|We rented a car for the weekend.|Hafta sonu için araba kiraladık.
borrow|ödünç almak|🔌|Can I borrow your charger?|Şarj aletini ödünç alabilir miyim?
lend|ödünç vermek|💵|Can you lend me some money?|Bana biraz para ödünç verebilir misin?
save|biriktirmek, kaydetmek|🐷|I'm saving money for a new laptop.|Yeni bir dizüstü bilgisayar için para biriktiriyorum.
#a2-06|İletişim|💬
message|mesaj|💬|I sent you a message.|Sana bir mesaj gönderdim.
send|göndermek|📤|I'll send you a message.|Sana bir mesaj göndereceğim.
receive|almak, teslim almak|📥|Did you receive my email?|E-postamı aldın mı?
explain|açıklamak|🧑‍🏫|Can you explain this word?|Bu kelimeyi açıklayabilir misin?
repeat|tekrarlamak|🔂|Can you repeat that, please?|Bunu tekrar edebilir misin lütfen?
shout|bağırmak|📢|Don't shout, I can hear you.|Bağırma, seni duyabiliyorum.
agree|katılmak, aynı fikirde olmak|👍|I agree with you.|Sana katılıyorum.
believe|inanmak|😲|I can't believe it!|Buna inanamıyorum!
information|bilgi|ℹ️|I need more information.|Daha fazla bilgiye ihtiyacım var.
share|paylaşmak|🍕|Let's share the pizza.|Pizzayı paylaşalım.
#a2-07|Karar Vermek|🤔
choose|seçmek|👆|You can choose any color.|İstediğin rengi seçebilirsin.
prefer|tercih etmek|🍵|I prefer tea to coffee.|Çayı kahveye tercih ederim.
compare|karşılaştırmak|⚖️|Compare the prices before you buy.|Almadan önce fiyatları karşılaştır.
change|değiştirmek|🔄|I want to change my phone number.|Telefon numaramı değiştirmek istiyorum.
different|farklı|🔀|We have different ideas.|Farklı fikirlerimiz var.
possible|mümkün|🤷|Is it possible to change the date?|Tarihi değiştirmek mümkün mü?
important|önemli|❗|This is a very important meeting.|Bu çok önemli bir toplantı.
useful|faydalı, kullanışlı|🛠️|This app is really useful.|Bu uygulama gerçekten faydalı.
try|denemek|🍰|Try this cake!|Bu pastayı dene!
allow|izin vermek|🙆|My parents don't allow me to stay out late.|Ailem geç saate kadar dışarıda kalmama izin vermiyor.
#a2-08|Okul & Başarı|📝
exam|sınav|📝|I have a math exam tomorrow.|Yarın matematik sınavım var.
pass|geçmek|✅|I passed my driving test!|Ehliyet sınavını geçtim!
fail|başarısız olmak|❌|He failed the exam.|Sınavdan kaldı.
win|kazanmak|🏆|Our team won the match.|Takımımız maçı kazandı.
lose|kaybetmek|😞|I lost my wallet.|Cüzdanımı kaybettim.
remember|hatırlamak|💭|I don't remember his name.|Adını hatırlamıyorum.
forget|unutmak|🤦|Don't forget your keys.|Anahtarlarını unutma.
follow|takip etmek|👣|Follow me, I know the way.|Beni takip et, yolu biliyorum.
continue|devam etmek|⏭️|Please continue reading.|Lütfen okumaya devam et.
future|gelecek|🔮|What are your plans for the future?|Gelecek için planların neler?
#a2-09|Evde & Şehirde|🏘️
building|bina|🏗️|That building is very tall.|O bina çok yüksek.
noisy|gürültülü|🔊|This street is noisy at night.|Bu sokak geceleri gürültülü.
quiet|sessiz|🤫|The library is quiet.|Kütüphane sessiz.
dirty|kirli|🦠|Your shoes are dirty.|Ayakkabıların kirli.
comfortable|rahat|😌|These shoes are very comfortable.|Bu ayakkabılar çok rahat.
fix|tamir etmek|🔧|Can you fix my bike?|Bisikletimi tamir edebilir misin?
break|kırmak|💔|Be careful, don't break the glass.|Dikkat et, bardağı kırma.
return|geri dönmek, iade etmek|↩️|I'll return the book tomorrow.|Kitabı yarın iade edeceğim.
busy|meşgul|📵|I'm busy right now, call me later.|Şu an meşgulüm, beni sonra ara.
hurry|acele etmek|🏃‍♀️|Hurry up, we're late!|Acele et, geç kaldık!
#a2-10|Duyular & Günlük Hayat|👃
smell|kokmak, koklamak|👃|The kitchen smells great.|Mutfak harika kokuyor.
taste|tadına bakmak|👅|Taste this, it's really good.|Bunun tadına bak, gerçekten güzel.
delicious|lezzetli|🤤|This soup is delicious.|Bu çorba çok lezzetli.
wear|giymek, takmak|👗|She always wears black.|Her zaman siyah giyer.
grow|büyümek, yetiştirmek|🌱|We grow tomatoes in the garden.|Bahçede domates yetiştiriyoruz.
miss|özlemek, kaçırmak|🥺|I miss my friends.|Arkadaşlarımı özlüyorum.
ready|hazır|🚀|Are you ready?|Hazır mısın?
already|zaten, çoktan|✔️|I've already eaten.|Ben zaten yedim.
sometimes|bazen|🔁|I sometimes walk to work.|Bazen işe yürüyerek giderim.
during|sırasında, boyunca|🎬|Don't talk during the film.|Film sırasında konuşma.
wrong|yanlış|🚫|That's the wrong answer.|Bu yanlış cevap.
@B1
#b1-01|Fikirler & Görüşler|💭
opinion|fikir, görüş|🗨️|In my opinion, it's too expensive.|Bence çok pahalı.
advice|tavsiye|🧭|Can you give me some advice?|Bana biraz tavsiye verebilir misin?
argue|tartışmak|🗯️|They often argue about money.|Sık sık para yüzünden tartışırlar.
accept|kabul etmek|📩|She accepted the job offer.|İş teklifini kabul etti.
refuse|reddetmek|🙅|He refused to answer.|Cevap vermeyi reddetti.
deny|inkâr etmek|🙅‍♂️|He denied taking the money.|Parayı aldığını inkâr etti.
judge|yargılamak|👨‍⚖️|Don't judge people by their looks.|İnsanları görünüşlerine göre yargılama.
fair|adil|🟰|That's not fair!|Bu adil değil!
reason|sebep|❔|What's the reason for the delay?|Gecikmenin sebebi ne?
deal|anlaşma|🤜|It's a deal!|Anlaştık!
#b1-02|Karakter & Duygular|🙂
confident|kendinden emin|😎|She looks very confident.|Kendinden çok emin görünüyor.
proud|gururlu|🥹|I'm proud of you.|Seninle gurur duyuyorum.
calm|sakin|🧘|Stay calm and listen.|Sakin ol ve dinle.
guilty|suçlu|😣|I feel guilty about forgetting her birthday.|Doğum gününü unuttuğum için kendimi suçlu hissediyorum.
positive|olumlu|🌞|Try to stay positive.|Olumlu kalmaya çalış.
familiar|tanıdık|🙂|Your face looks familiar.|Yüzün tanıdık geliyor.
respect|saygı duymak|🙇|Respect your elders.|Büyüklerine saygı göster.
admire|hayran olmak|😍|I really admire my grandmother.|Büyükanneme gerçekten hayranım.
trust|güvenmek|🫡|I trust you completely.|Sana tamamen güveniyorum.
regret|pişman olmak|😔|I regret saying that.|Bunu söylediğime pişmanım.
#b1-03|Davranışlar|🧍
behave|davranmak|😇|The kids behaved well today.|Çocuklar bugün iyi davrandı.
complain|şikâyet etmek|😤|He always complains about the food.|Hep yemekten şikâyet eder.
apologize|özür dilemek|🙏|He apologized for being late.|Geç kaldığı için özür diledi.
blame|suçlamak|👉|Don't blame me, it wasn't my fault.|Beni suçlama, benim hatam değildi.
encourage|cesaretlendirmek|📣|My parents encourage me to study.|Ailem beni ders çalışmaya teşvik ediyor.
support|desteklemek|🫶|Thanks for your support.|Desteğin için teşekkürler.
deserve|hak etmek|🎖️|You deserve a break.|Bir molayı hak ediyorsun.
fault|kusur, suç|🫤|It's not your fault.|Senin suçun değil.
rely on|-e güvenmek|🫱|You can always rely on me.|Bana her zaman güvenebilirsin.
responsible|sorumlu|🧑‍✈️|Who is responsible for this?|Bundan kim sorumlu?
#b1-04|Hedefler & Başarı|🎯
goal|hedef|🎯|My goal is to speak English fluently.|Hedefim akıcı İngilizce konuşmak.
habit|alışkanlık|🪥|Reading is a good habit.|Okumak iyi bir alışkanlıktır.
effort|çaba|💪|Learning a language takes effort.|Dil öğrenmek çaba ister.
attempt|girişim, deneme|🎳|This is my third attempt.|Bu benim üçüncü denemem.
succeed|başarılı olmak|🏅|If you work hard, you'll succeed.|Çok çalışırsan başarılı olursun.
manage|idare etmek, başarmak|🙌|I managed to finish on time.|Zamanında bitirmeyi başardım.
skill|beceri|🧰|Communication is an important skill.|İletişim önemli bir beceridir.
experience|deneyim|🧗|Do you have any work experience?|Hiç iş deneyimin var mı?
knowledge|bilgi, birikim|📜|He has a lot of knowledge about history.|Tarih hakkında çok bilgisi var.
prove|kanıtlamak|🧪|Can you prove it?|Bunu kanıtlayabilir misin?
#b1-05|İş & Kariyer|💼
career|kariyer|🎤|She wants a career in music.|Müzikte kariyer yapmak istiyor.
apply|başvurmak|📄|I applied for a new job.|Yeni bir işe başvurdum.
earn|kazanmak (para)|🤑|How much do you earn a month?|Ayda ne kadar kazanıyorsun?
income|gelir|🏦|Their income is very low.|Gelirleri çok düşük.
offer|teklif etmek|💼|They offered me a job.|Bana bir iş teklif ettiler.
compete|yarışmak|🏁|Ten teams will compete in the final.|Finalde on takım yarışacak.
equipment|ekipman|🏋️|The gym has new equipment.|Spor salonunda yeni ekipmanlar var.
available|müsait, mevcut|🟢|Are you available on Friday?|Cuma günü müsait misin?
flexible|esnek|🤸|My working hours are flexible.|Çalışma saatlerim esnek.
require|gerektirmek|📑|This job requires experience.|Bu iş deneyim gerektiriyor.
#b1-06|Değişim & Etki|📈
increase|artmak, artırmak|📈|Prices increased last year.|Geçen yıl fiyatlar arttı.
reduce|azaltmak|📉|We should reduce plastic use.|Plastik kullanımını azaltmalıyız.
develop|geliştirmek|👨‍💻|They developed a new app.|Yeni bir uygulama geliştirdiler.
influence|etkilemek|📱|Social media influences young people.|Sosyal medya gençleri etkiliyor.
affect|etkilemek|🌦️|The weather affects my mood.|Hava ruh halimi etkiliyor.
cause|neden olmak|🌪️|The storm caused a lot of damage.|Fırtına çok hasara neden oldu.
spread|yaymak, yayılmak|📡|News spreads fast online.|Haberler internette hızla yayılır.
replace|yerine koymak, değiştirmek|📲|I need to replace my phone screen.|Telefon ekranımı değiştirmem gerekiyor.
create|yaratmak, oluşturmak|🖌️|She created her own website.|Kendi web sitesini oluşturdu.
remain|kalmak|💺|Please remain seated.|Lütfen yerinizde oturmaya devam edin.
#b1-07|Planlar & Sorunlar|🗓️
prepare|hazırlamak|🗂️|I need to prepare for the exam.|Sınava hazırlanmam gerekiyor.
intend|niyet etmek|📌|I intend to finish this today.|Bunu bugün bitirmeye niyetliyim.
expect|beklemek, ummak|😮|I didn't expect to see you here.|Seni burada görmeyi beklemiyordum.
cancel|iptal etmek|🛑|The flight was cancelled.|Uçuş iptal edildi.
delay|gecikme|⌛|Sorry for the delay.|Gecikme için özür dilerim.
situation|durum|🌀|It's a difficult situation.|Zor bir durum.
solution|çözüm|🧩|We need a quick solution.|Hızlı bir çözüme ihtiyacımız var.
concern|endişe|😰|Safety is our main concern.|Güvenlik ana endişemiz.
condition|durum, koşul|🩺|The car is in good condition.|Arabanın durumu iyi.
depend on|-e bağlı olmak|🔗|It depends on the weather.|Havaya bağlı.
#b1-08|Toplum & Çevre|🌍
community|topluluk|👨‍👩‍👧‍👦|Our community is very friendly.|Topluluğumuz çok samimi.
culture|kültür|🎎|I love learning about other cultures.|Başka kültürleri öğrenmeye bayılırım.
generation|nesil|👶|The younger generation uses TikTok.|Genç nesil TikTok kullanıyor.
environment|çevre|🌍|We must protect the environment.|Çevreyi korumalıyız.
waste|israf etmek|🚱|Don't waste water.|Suyu israf etme.
crowded|kalabalık|🚇|The metro is crowded in the morning.|Metro sabahları kalabalık.
ordinary|sıradan|😐|It was just an ordinary day.|Sıradan bir gündü.
rule|kural|🚦|Those are the rules.|Kurallar bunlar.
permission|izin|🪪|You need permission to enter.|Girmek için izne ihtiyacın var.
announce|duyurmak|📺|They announced the winner on TV.|Kazananı televizyonda duyurdular.
#b1-09|Güvenlik & Değer|🛟
prevent|önlemek|🧴|Wash your hands to prevent illness.|Hastalığı önlemek için ellerini yıka.
survive|hayatta kalmak|🌵|Only one plant survived the winter.|Kışı yalnızca bir bitki atlatabildi.
escape|kaçmak|🕊️|The bird escaped from its cage.|Kuş kafesinden kaçtı.
injury|yaralanma|🩹|He missed the match because of an injury.|Sakatlığı yüzünden maçı kaçırdı.
damage|hasar, zarar|💢|The fire caused serious damage.|Yangın ciddi hasara yol açtı.
lack|eksiklik|🕳️|The problem is a lack of time.|Sorun zaman eksikliği.
quality|kalite|💎|The quality of this phone is great.|Bu telefonun kalitesi harika.
suitable|uygun|🔞|This film isn't suitable for children.|Bu film çocuklar için uygun değil.
convenient|uygun, elverişli|🕑|Is Monday convenient for you?|Pazartesi senin için uygun mu?
valuable|değerli|👑|This ring is very valuable.|Bu yüzük çok değerli.
#b1-10|Bulmak & Ölçmek|🔍
search|aramak|🕵️|I searched everywhere for my wallet.|Cüzdanımı her yerde aradım.
identify|tanımlamak, teşhis etmek|🔎|Can you identify the problem?|Sorunu tespit edebilir misin?
measure|ölçmek|📏|Measure the room before you buy a sofa.|Kanepe almadan önce odayı ölç.
amount|miktar|🧂|Add a small amount of sugar.|Az miktarda şeker ekle.
describe|tarif etmek, betimlemek|🖼️|Can you describe the man?|Adamı tarif edebilir misin?
imagine|hayal etmek|🌈|Imagine a world without phones.|Telefonsuz bir dünya hayal et.
include|dahil etmek|➕|The price includes breakfast.|Fiyata kahvaltı dahil.
contain|içermek|🧃|This drink contains a lot of sugar.|Bu içecek çok şeker içeriyor.
separate|ayrı|✂️|We sleep in separate rooms.|Ayrı odalarda uyuyoruz.
whole|bütün, tüm|🥧|I ate the whole pizza.|Pizzanın tamamını yedim.
#b1-11|Bağlaçlar & Günlük|🔗
almost|neredeyse|🤏|I almost missed the bus.|Otobüsü neredeyse kaçırıyordum.
recently|son zamanlarda|🆕|I've been busy recently.|Son zamanlarda meşguldüm.
unless|-mezse, -medikçe|⚡|We'll be late unless we hurry.|Acele etmezsek geç kalacağız.
otherwise|aksi takdirde|↔️|Hurry, otherwise we'll miss the bus.|Acele et, yoksa otobüsü kaçıracağız.
belong|ait olmak|🔖|This bag belongs to me.|Bu çanta bana ait.
tidy|düzenli, toplu|🧹|Keep your room tidy.|Odanı düzenli tut.
gather|toplamak, toplanmak|🫂|People gathered in the square.|İnsanlar meydanda toplandı.
reach|ulaşmak|🏔️|We reached the top of the mountain.|Dağın zirvesine ulaştık.
provide|sağlamak|📶|The hotel provides free Wi-Fi.|Otel ücretsiz Wi-Fi sağlıyor.
disappear|kaybolmak|🫥|My keys disappeared again.|Anahtarlarım yine kayboldu.
@B2
#b2-01|Düşünce & Varsayım|🧠
assume|varsaymak||I assume you've heard the news.|
consider|göz önünde bulundurmak||Consider all the options.|
perspective|bakış açısı||Try to see it from my perspective.|
interpret|yorumlamak||How do you interpret this poem?|
conclude|sonuca varmak||The study concluded that sleep is vital.|
determine|belirlemek||Your choices determine your future.|
estimate|tahmin etmek||Can you estimate the cost?|
predict|öngörmek, tahmin etmek||Nobody can predict the future.|
bias|önyargı||The article shows a clear bias.|
attitude|tavır, tutum||She has a positive attitude.|
#b2-02|İkna & Tartışma|🗣️
persuade|ikna etmek||I persuaded him to come.|
claim|iddia etmek||He claims he saw a UFO.|
insist|ısrar etmek||She insisted on paying.|
admit|itiraf etmek||He admitted his mistake.|
justify|haklı çıkarmak, gerekçelendirmek||Can you justify this decision?|
advocate|savunmak||He advocates for animal rights.|
criticism|eleştiri||He can't handle criticism.|
controversial|tartışmalı||It's a controversial topic.|
conflict|çatışma, anlaşmazlık||There is a conflict between the two groups.|
negotiate|pazarlık etmek, müzakere etmek||We negotiated a better price.|
#b2-03|Kanıt & Açıklık|🔎
evidence|kanıt||There's no evidence for that.|
demonstrate|göstermek, kanıtlamak||Let me demonstrate how it works.|
illustrate|örneklemek, açıklamak||Let me illustrate this with an example.|
indicate|göstermek, belirtmek||The results indicate a clear trend.|
reveal|ortaya çıkarmak||The test revealed the truth.|
highlight|öne çıkarmak||The report highlights three problems.|
emphasize|vurgulamak||The teacher emphasized the main points.|
explicit|açık, net||The instructions were very explicit.|
vague|belirsiz, muğlak||His answer was vague.|
apparent|belli, görünürdeki||For no apparent reason, he left.|
#b2-04|Kesinlik & Önem|✅
accurate|doğru, kesin||Is this information accurate?|
precise|kesin, tam||Give me the precise time.|
thorough|kapsamlı, titiz||The doctor did a thorough check.|
crucial|çok önemli, kritik||Sleep is crucial for health.|
significant|kayda değer, önemli||There was a significant change.|
relevant|ilgili, alakalı||That's not relevant to our discussion.|
priority|öncelik||Safety is our top priority.|
genuine|gerçek, samimi||She showed genuine interest.|
exaggerate|abartmak||Don't exaggerate!|
flaw|kusur||Every plan has a flaw.|
#b2-05|Değişim & Büyüme|🌱
adapt|uyum sağlamak||It took me a while to adapt to the new city.|
alter|değiştirmek||We had to alter our plans.|
expand|genişletmek, büyümek||The company plans to expand abroad.|
enhance|geliştirmek, artırmak||Good lighting enhances a photo.|
reinforce|güçlendirmek, pekiştirmek||Practice reinforces what you learn.|
decline|azalmak, düşmek||Sales declined this month.|
exceed|aşmak||Don't exceed the speed limit.|
widespread|yaygın||Smartphone use is widespread.|
temporary|geçici||This is only a temporary job.|
sustainable|sürdürülebilir||We need sustainable energy.|
#b2-06|Hedefe Ulaşmak|🏁
accomplish|başarmak, tamamlamak||We accomplished a lot this year.|
fulfill|yerine getirmek||He fulfilled his promise.|
pursue|peşinden gitmek||Pursue your dreams.|
overcome|üstesinden gelmek||She overcame her fear of flying.|
obstacle|engel||We overcame many obstacles.|
obtain|elde etmek||You must obtain a visa.|
acquire|edinmek||She acquired new skills at work.|
recover|iyileşmek, toparlanmak||He recovered quickly after the surgery.|
maintain|sürdürmek, korumak||It's hard to maintain a diet.|
commit|kendini adamak, taahhüt etmek||He is committed to his family.|
#b2-07|İş Hayatı|🏢
colleague|iş arkadaşı||My colleagues are very helpful.|
assign|görevlendirmek, vermek||The boss assigned me a new project.|
allocate|ayırmak, tahsis etmek||We allocated more money to marketing.|
capacity|kapasite||The stadium has a capacity of 50,000.|
efficient|verimli||This is a more efficient method.|
incentive|teşvik||Bonuses are a good incentive for workers.|
demand|talep||There is high demand for nurses.|
contribute|katkıda bulunmak||Everyone contributed to the project.|
compensate|telafi etmek||Nothing can compensate for lost time.|
assess|değerlendirmek||The teacher will assess your progress.|
#b2-08|Sonuçlar|🎲
consequence|sonuç (genelde olumsuz)||Think about the consequences.|
outcome|sonuç||We're waiting for the outcome of the match.|
yield|sonuç vermek, sağlamak||The project yielded good results.|
benefit|fayda||Exercise has many benefits.|
potential|potansiyel, olası||This idea has great potential.|
inevitable|kaçınılmaz||Change is inevitable.|
occur|meydana gelmek||The accident occurred at midnight.|
encounter|karşılaşmak||We encountered a few problems.|
exposure|maruz kalma||Too much exposure to the sun is harmful.|
breakthrough|çığır açan gelişme||Scientists made a major breakthrough.|
#b2-09|Kontrol & Kurallar|⚖️
ensure|sağlamak, garanti etmek||Please ensure the door is locked.|
guarantee|garanti etmek||I can't guarantee it will work.|
impose|dayatmak, uygulamak||The government imposed new taxes.|
eliminate|ortadan kaldırmak, elemek||Our team was eliminated in the semi-final.|
minimize|en aza indirmek||We need to minimize the risks.|
enable|olanak sağlamak||The app enables you to learn faster.|
distinguish|ayırt etmek||Can you distinguish between the twins?|
dependent|bağımlı||He is still dependent on his parents.|
adequate|yeterli||The salary is adequate for my needs.|
initial|ilk, başlangıçtaki||My initial reaction was surprise.|
#b2-10|Tavır & Davranış|🎭
anxious|kaygılı||She felt anxious before the interview.|
reluctant|isteksiz||He was reluctant to help.|
hesitate|tereddüt etmek||Don't hesitate to call me.|
ignore|görmezden gelmek||He ignored my message.|
deliberately|bilerek, kasten||She deliberately ignored me.|
tend to|eğiliminde olmak||I tend to sleep late.|
approach|yaklaşım||We need a new approach.|
absorb|emmek, içine çekmek||Plants absorb water through their roots.|
feature|özellik||This phone has great features.|
likewise|aynı şekilde||He saved money, and I did likewise.|
@C1
#c1-01|Akademik Düşünce|🎓
coherent|tutarlı, anlaşılır||Write a coherent essay.|
consistent|istikrarlı, tutarlı||Be consistent in your studies.|
plausible|akla yatkın||That's a plausible explanation.|
ambiguous|iki anlamlı, belirsiz||The ending was ambiguous.|
arbitrary|keyfi, rastgele||The rules seem arbitrary.|
contemplate|üzerine düşünmek||He contemplated moving abroad.|
conceive|tasarlamak, hayal etmek||It's hard to conceive of such a world.|
perceive|algılamak||How do others perceive you?|
discern|ayırt etmek, sezmek||I could barely discern the shape in the dark.|
deem|saymak, addetmek||The plan was deemed too risky.|
#c1-02|İfade Gücü|🎙️
articulate|açıkça ifade etmek||He couldn't articulate his feelings.|
convey|iletmek, aktarmak||Music can convey deep emotions.|
elaborate|detaylandırmak||Could you elaborate on that?|
eloquent|etkili konuşan, belagatli||She gave an eloquent speech.|
compelling|ikna edici, etkileyici||She made a compelling argument.|
acknowledge|kabul etmek, onaylamak||She acknowledged the problem.|
substantiate|kanıtlamak, doğrulamak||He couldn't substantiate his claims.|
nuance|ince fark, nüans||Translation often loses the nuances.|
subtle|ince, belli belirsiz||There's a subtle difference.|
whereas|oysa, -iken||I like tea, whereas she likes coffee.|
#c1-03|Riskler & Sorunlar|⚠️
deteriorate|kötüleşmek||His health deteriorated quickly.|
hinder|engellemek||Bad weather hindered the rescue.|
undermine|baltalamak, zayıflatmak||Lies undermine trust.|
disrupt|sekteye uğratmak, bozmak||The strike disrupted public transport.|
detrimental|zararlı||Smoking is detrimental to your health.|
vulnerable|savunmasız, korunmasız||Old people are vulnerable to the flu.|
imminent|yakın, eli kulağında||The storm is imminent.|
daunting|göz korkutucu||Starting a business is a daunting task.|
discrepancy|tutarsızlık||There's a discrepancy in the numbers.|
notorious|kötü şöhretli||The road is notorious for accidents.|
#c1-04|Çözüm & Destek|🛠️
mitigate|hafifletmek||We must mitigate the damage.|
bolster|desteklemek, güçlendirmek||The win bolstered the team's confidence.|
foster|teşvik etmek, geliştirmek||Teachers should foster creativity.|
reconcile|barıştırmak, uzlaştırmak||They reconciled after years.|
comply|uymak||All staff must comply with the rules.|
feasible|uygulanabilir||Is the plan feasible?|
conducive|elverişli||Noise is not conducive to studying.|
sustain|sürdürmek||We can't sustain this pace.|
resilient|dirençli, çabuk toparlanan||Children are very resilient.|
endeavor|çaba||We will make every endeavor to help.|
#c1-05|Ölçek & Önem|📊
abundant|bol||Fruit is abundant in summer.|
diminish|azalmak||The pain will diminish over time.|
fluctuate|dalgalanmak||Prices fluctuate throughout the year.|
negligible|önemsiz, ihmal edilebilir||The difference is negligible.|
paramount|en önemli, birincil||Safety is paramount.|
profound|derin||It had a profound effect on me.|
prominent|önde gelen||She is a prominent scientist.|
predominantly|ağırlıklı olarak||The audience was predominantly young.|
prevalent|yaygın||This disease is prevalent in hot countries.|
unprecedented|eşi görülmemiş||The changes were unprecedented.|
#c1-06|Nitelikler|💎
meticulous|titiz||He is meticulous about details.|
rigorous|titiz, sıkı||The training is very rigorous.|
proficient|yetkin, usta||She is proficient in three languages.|
intricate|karmaşık, girift||The carpet has an intricate pattern.|
tangible|somut, elle tutulur||We need tangible results.|
superficial|yüzeysel||Their friendship was superficial.|
mundane|sıradan, sıkıcı||I spend my day on mundane tasks.|
tedious|usandırıcı||Filling in forms is tedious.|
obsolete|modası geçmiş, eskimiş||This technology is obsolete.|
lucrative|kârlı, kazançlı||YouTube can be a lucrative career.|
affluent|varlıklı, zengin||They live in an affluent neighbourhood.|
#c1-07|Süreçler|⏳
anticipate|öngörmek, beklemek||We didn't anticipate so many visitors.|
commence|başlamak||The ceremony will commence at noon.|
culminate|doruğa ulaşmak, sonuçlanmak||Years of work culminated in success.|
compile|derlemek||We compiled a list of the best cafés.|
constrain|kısıtlamak||We are constrained by a tight budget.|
entail|gerektirmek||What does the job entail?|
implication|olası sonuç, ima||Consider the implications of this decision.|
#c1-08|İnce Anlamlar|🪶
inherent|doğasında olan||There are inherent risks in any business.|
scrutiny|dikkatli inceleme||The plan came under scrutiny.|
allegedly|iddiaya göre||He allegedly stole the documents.|
inadvertently|istemeden, farkında olmadan||I inadvertently deleted the file.|
apprehensive|endişeli, tedirgin||She felt apprehensive about the trip.|
reluctance|isteksizlik||He showed reluctance to sign.|
@C2
#c2-01|Kişilik Portreleri|🎭
gregarious|sosyal, girişken||She's outgoing and gregarious.|
taciturn|suskun, az konuşan||My grandfather was a taciturn man.|
laconic|az ve öz konuşan||His laconic reply was just 'No.'|
garrulous|geveze||The garrulous taxi driver talked all the way.|
candid|açık sözlü||Let me be candid with you.|
astute|zeki, kurnaz||He is an astute businessman.|
erudite|bilgili, âlim||He is an erudite historian.|
fastidious|titiz, müşkülpesent||He's fastidious about cleanliness.|
adamant|kesin kararlı, inatçı||She was adamant that she was right.|
tenacious|azimli, inatçı||She is a tenacious negotiator.|
#c2-02|Ruh Halleri|🌗
sanguine|iyimser||He is sanguine about the future.|
nonchalant|kayıtsız, umursamaz||She tried to look nonchalant.|
lethargic|uyuşuk, halsiz||I feel lethargic in the heat.|
ebullient|coşkulu, içi içine sığmayan||She was in an ebullient mood.|
equanimity|soğukkanlılık||She accepted the news with equanimity.|
trepidation|korku, endişe||I opened the letter with trepidation.|
complacent|rehavete kapılmış||Don't get complacent after one win.|
capricious|kaprisli, değişken||The weather here is capricious.|
mercurial|değişken, dengesiz||His mercurial temper scares people.|
impetuous|aceleci, düşüncesiz||It was an impetuous decision.|
#c2-03|İyi & Kötü Niyet|😇
benevolent|yardımsever, iyiliksever||A benevolent old man helped us.|
magnanimous|yüce gönüllü||He was magnanimous in victory.|
belligerent|kavgacı, saldırgan||He became belligerent and loud.|
acrimonious|sert, kırıcı||They had an acrimonious divorce.|
obsequious|dalkavuk||The obsequious waiter kept bowing.|
disingenuous|samimiyetsiz||It's disingenuous to say you didn't know.|
insidious|sinsi||Stress can have an insidious effect.|
innocuous|zararsız||It was an innocuous question.|
zealous|gayretli, ateşli||He is a zealous supporter of the team.|
assiduous|gayretli, özenli||He is an assiduous student.|
#c2-04|Söz Sanatı|📜
bombastic|abartılı, şişirilmiş||His speech was bombastic and empty.|
diatribe|ağır eleştiri, söylev||He launched into a diatribe against the media.|
didactic|öğretici||The film is a bit too didactic.|
cogent|ikna edici, sağlam||She made a cogent case for change.|
corroborate|doğrulamak||Witnesses corroborated his story.|
vindicate|haklı çıkarmak||The results vindicated his decision.|
obfuscate|bulandırmak, karmaşıklaştırmak||Don't obfuscate the issue.|
abstruse|anlaşılması güç||The lecture was too abstruse for me.|
esoteric|az kişinin anladığı||He has an esoteric hobby.|
ostentatious|gösterişli||He drives an ostentatious sports car.|
#c2-05|Durumlar|🌀
conundrum|içinden çıkılmaz durum||It's a real conundrum.|
aberration|sapma, anormallik||The mistake was an aberration.|
anachronism|çağ dışılık||A fax machine feels like an anachronism today.|
antithesis|tam zıttı||Her calm nature is the antithesis of his.|
incongruous|uyumsuz, aykırı||The modern sign looks incongruous in the old village.|
disparity|eşitsizlik, fark||The disparity between rich and poor is growing.|
paucity|azlık, kıtlık||There is a paucity of evidence.|
myriad|sayısız||There are a myriad of options.|
ubiquitous|her yerde bulunan||Smartphones are ubiquitous.|
quintessential|tipik, özünü yansıtan||It's the quintessential English village.|
#c2-06|Etki & Direnç|⚗️
alleviate|hafifletmek||The medicine alleviated the pain.|
ameliorate|iyileştirmek||Steps were taken to ameliorate conditions.|
exacerbate|kötüleştirmek||Stress can exacerbate the problem.|
debilitating|güçten düşüren||It was a debilitating illness.|
circumvent|atlatmak, etrafından dolaşmak||They found a way to circumvent the rules.|
acquiesce|razı olmak, boyun eğmek||He acquiesced to their demands.|
deference|hürmet, saygı||She stayed silent out of deference to her boss.|
recalcitrant|söz dinlemez, inatçı||The recalcitrant child refused to eat.|
indefatigable|yorulmak bilmez||She is an indefatigable worker.|
egregious|korkunç, apaçık (hata)||It was an egregious mistake.|
#c2-07|Şans & Zaman|🍀
serendipity|şans eseri güzel keşif||Meeting her was pure serendipity.|
fortuitous|tesadüfi||Our meeting was purely fortuitous.|
ephemeral|geçici, kısa ömürlü||Fame is ephemeral.|
inexorable|durdurulamaz, kaçınılmaz||The inexorable rise of technology.|
harbinger|habercisi, müjdecisi||The first swallow is a harbinger of spring.|
panacea|her derde deva||Money is not a panacea.|
perfunctory|baştan savma||He gave a perfunctory nod.|
prosaic|sıradan, yavan||The truth was more prosaic.|
#c2-08|Nadir İncelikler|🔮
quixotic|hayalperest||It was a quixotic attempt to change the world.|
pragmatic|gerçekçi, pragmatik||We need a pragmatic solution.|
juxtapose|yan yana koymak||The film juxtaposes wealth and poverty.|
extraneous|alakasız, gereksiz||Remove all extraneous details.|
idiosyncratic|kendine özgü||He has an idiosyncratic style of writing.|
cacophony|gürültü karmaşası||A cacophony of horns filled the street.|
clandestine|gizli, el altından||They held clandestine meetings.|
"""

    static let topics: [(id: String, title: String, emoji: String, subtitle: String, text: String)] = [
        (id: "phrasal", title: "Phrasal Verbs", emoji: "🧩", subtitle: "Günlük hayatın vazgeçilmez fiil kalıpları", text: """
#phrasal-01|Günlük Rutin|☀️
get up|kalkmak (yataktan)|⏰|I get up at 7 every day.|
look after|bakmak, ilgilenmek|🍼|Can you look after my cat this weekend?|
look for|aramak|🔍|I'm looking for my glasses.|
look up|(sözlükte) aramak|📖|Look up the word in the dictionary.|
put on|giymek, takmak|🧥|Put on your jacket, it's cold.|
take off|çıkarmak; havalanmak|🛫|The plane took off on time.|
check in|giriş yapmak (otel, havalimanı)|🏨|We checked in at the hotel at 3 pm.|
fill in|doldurmak (form)|📝|Please fill in this form.|
pick up|almak; kapmak (dil)|📦|I'll pick you up at eight.|
hang out|takılmak, vakit geçirmek|🛋️|We hang out at the mall on weekends.|
#phrasal-02|İlişkiler|🤝
get along with|ile iyi geçinmek|🤝|I get along with my neighbours.|
make up|uydurmak; barışmak|🤥|He made up an excuse.|
show up|gelmek, ortaya çıkmak|🙋|He didn't show up to the meeting.|
calm down|sakinleşmek|😮‍💨|Calm down, everything is fine.|
catch up|yetişmek, arayı kapatmak|☕|Let's meet and catch up soon.|
bring up|gündeme getirmek; yetiştirmek|🗣️|Don't bring up politics at dinner.|
give back|geri vermek|↩️|Give me back my phone!|
give in|teslim olmak, boyun eğmek|🏳️|He finally gave in and said yes.|
point out|belirtmek, dikkat çekmek|👉|She pointed out a mistake in my essay.|
come across|rastlamak|👀|I came across an old photo.|
#phrasal-03|Planlar & Sorunlar|🧭
find out|öğrenmek, ortaya çıkarmak|💡|I found out the truth yesterday.|
get over|atlatmak|🩹|It took me months to get over the breakup.|
go on|devam etmek|▶️|Please go on, I'm listening.|
put off|ertelemek|⏸️|Stop putting off your homework.|
turn down|reddetmek; kısmak|👎|She turned down the offer.|
set up|kurmak|🏗️|We set up a new company.|
break down|bozulmak|🚗|Our car broke down on the highway.|
call off|iptal etmek|❌|They called off the match because of rain.|
carry on|sürdürmek, devam etmek|🚶|Carry on with your work.|
cut down on|azaltmak|✂️|I'm trying to cut down on sugar.|
sort out|halletmek, çözmek|🧩|Don't worry, I'll sort it out.|
work out|spor yapmak; çözmek|🏋️|I work out three times a week.|
"""),
        (id: "idioms", title: "Deyimler", emoji: "💬", subtitle: "Ana dili gibi konuşmanı sağlayan kalıplar", text: """
#idioms-01|Günlük Deyimler|💬
break the ice|buzları eritmek|🧊|He told a joke to break the ice.|
piece of cake|çocuk oyuncağı, çok kolay|🍰|The exam was a piece of cake.|
hit the books|sıkı ders çalışmak|📚|I need to hit the books tonight.|
under the weather|keyifsiz, biraz hasta|🤒|I'm feeling a bit under the weather.|
cost an arm and a leg|çok pahalı olmak|💸|That phone cost an arm and a leg.|
once in a blue moon|kırk yılda bir|🌕|I eat fast food once in a blue moon.|
spill the beans|ağzından kaçırmak|🫘|Come on, spill the beans!|
the ball is in your court|top sende, karar senin|🎾|I've made my offer. The ball is in your court.|
bite the bullet|dişini sıkmak|😬|I bit the bullet and went to the dentist.|
call it a day|bugünlük bu kadar demek|🌙|We're tired, let's call it a day.|
#idioms-02|İş & İlişkiler|🤝
cut corners|işi baştan savma yapmak|✂️|Don't cut corners on safety.|
get out of hand|kontrolden çıkmak|🌪️|The party got out of hand.|
hang in there|dayan, pes etme|💪|Hang in there, it will get better.|
not rocket science|o kadar da zor değil|🚀|Cooking pasta is not rocket science.|
miss the boat|fırsatı kaçırmak|⛴️|I waited too long and missed the boat.|
on the same page|aynı fikirde, aynı noktada|📄|Let's make sure we're on the same page.|
pull someone's leg|biriyle şakalaşmak|😜|Relax, I'm just pulling your leg.|
see eye to eye|aynı görüşte olmak|👁️|We don't always see eye to eye.|
speak of the devil|iti an çomağı hazırla|😈|Speak of the devil, here he comes!|
take it easy|sakin ol, kafana takma|😌|Take it easy, it's just a game.|
#idioms-03|Hayat Dersleri|🌈
when pigs fly|balık kavağa çıkınca|🐷|He'll clean his room when pigs fly.|
better late than never|geç olsun güç olmasın|⏰|You finally came! Better late than never.|
beat around the bush|lafı dolandırmak|🌳|Stop beating around the bush and tell me.|
burn the midnight oil|gece geç saatlere kadar çalışmak|🕯️|I burned the midnight oil before the exam.|
every cloud has a silver lining|her işte bir hayır vardır|🌥️|Don't be sad. Every cloud has a silver lining.|
get cold feet|son anda cesareti kırılmak|🥶|He got cold feet before the wedding.|
in hot water|başı dertte|🔥|He's in hot water with his boss.|
no pain, no gain|emek olmadan yemek olmaz|🏋️|Keep training. No pain, no gain!|
let the cat out of the bag|sırrı açığa vurmak|🐱|Who let the cat out of the bag?|
a blessing in disguise|kötü görünen ama hayırlı çıkan şey|🎁|Losing that job was a blessing in disguise.|
"""),
        (id: "travel", title: "Seyahat", emoji: "✈️", subtitle: "Havalimanından otele, yolda lazım olan her şey", text: """
#travel-01|Havalimanında|🛫
boarding pass|biniş kartı|🎟️|Please show your boarding pass.|
luggage|bagaj|🧳|My luggage didn't arrive.|
carry-on bag|kabin bagajı|🎒|You can take one carry-on bag.|
customs|gümrük|🛃|We went through customs quickly.|
departure|kalkış|🛫|The departure time is 10:30.|
arrival|varış|🛬|Check the arrival board.|
delayed|rötarlı|⏳|Our flight is delayed by two hours.|
gate|kapı (havalimanı)|🚪|Boarding is at gate 12.|
passport|pasaport|🛂|Don't forget your passport.|
visa|vize|📄|Do I need a visa for Japan?|
#travel-02|Plan & Konaklama|🏨
round trip|gidiş-dönüş|🔁|A round trip ticket is cheaper.|
one-way|tek yön|➡️|I bought a one-way ticket.|
reservation|rezervasyon|📒|I have a reservation for two nights.|
sightseeing|gezip görme|📸|We went sightseeing all day.|
souvenir|hediyelik eşya|🗿|I bought souvenirs for my family.|
currency exchange|döviz bürosu|💱|Is there a currency exchange nearby?|
landmark|simge yapı|🗼|Galata Tower is a famous landmark.|
itinerary|seyahat planı|🗺️|Here's our itinerary for the week.|
accommodation|konaklama|🏨|Accommodation is expensive in summer.|
fully booked|tamamen dolu|🈵|Sorry, the hotel is fully booked.|
#travel-03|Yolda|🧭
vacancy|boş oda|🛏️|Do you have any vacancies?|
destination|varış noktası|📍|Paris is a popular destination.|
jet lag|saat farkı yorgunluğu|😵‍💫|I still have jet lag.|
layover|aktarma molası|⏸️|We have a three-hour layover in Doha.|
aisle seat|koridor tarafı koltuk|💺|Can I have an aisle seat?|
window seat|cam kenarı koltuk|🪟|I always ask for a window seat.|
lost and found|kayıp eşya bürosu|🧤|Check the lost and found.|
tourist trap|turist tuzağı|🪤|That restaurant is a tourist trap.|
tip|bahşiş|💵|How much should I tip?|
directions|yol tarifi|🧭|Can you give me directions to the station?|
"""),
        (id: "business", title: "İş İngilizcesi", emoji: "💼", subtitle: "Toplantı, e-posta ve ofis dili", text: """
#business-01|Ofiste|🗂️
deadline|son teslim tarihi|⏰|The deadline is Friday.|
meeting|toplantı|👥|The meeting starts at ten.|
agenda|gündem|📋|What's on the agenda today?|
schedule|program, takvim|🗓️|My schedule is full this week.|
invoice|fatura|🧾|I'll send you the invoice.|
salary|maaş|💰|The salary is paid monthly.|
raise|zam|📈|I asked my boss for a raise.|
promotion|terfi|🎖️|She got a promotion last month.|
resign|istifa etmek|🚪|He resigned from his job.|
hire|işe almak|🤝|We're hiring new designers.|
#business-02|Ekip & Müşteri|🤝
coworker|iş arkadaşı|🧑‍💼|My coworker helped me with the report.|
manager|yönetici|👔|I need to talk to my manager.|
client|müşteri|🤵|We have a meeting with a new client.|
contract|sözleşme|📝|Read the contract carefully.|
proposal|teklif|📑|They accepted our proposal.|
budget|bütçe|💹|We're over budget.|
revenue|gelir, ciro|💵|Revenue increased by 20%.|
profit|kâr|💲|The company made a big profit.|
launch|piyasaya sürmek|🚀|We'll launch the app next month.|
follow up|takip etmek|📧|I'll follow up with an email.|
#business-03|Çalışma Hayatı|💻
brainstorm|beyin fırtınası yapmak|🧠|Let's brainstorm some ideas.|
feedback|geri bildirim|💬|Thanks for your feedback.|
workload|iş yükü|🏋️|My workload is heavy this week.|
remote work|uzaktan çalışma|🏠|Remote work is very common now.|
shift|vardiya|🔄|I work the night shift.|
overtime|fazla mesai|🌙|I worked overtime yesterday.|
job interview|iş görüşmesi|🎤|I have a job interview tomorrow.|
resume|özgeçmiş, CV|📄|Send us your resume.|
ASAP|en kısa sürede|⚡|Please reply ASAP.|
out of office|ofis dışında|🏝️|I'm out of office until Monday.|
"""),
        (id: "gaming", title: "Oyun & İnternet", emoji: "🎮", subtitle: "Oyun, yayın ve sosyal medya dili", text: """
#gaming-01|Oyunda|🎮
level up|seviye atlamak|⬆️|I leveled up twice today.|
respawn|yeniden doğmak|🔄|You respawn after ten seconds.|
lag|gecikme, kasma|🐌|The game has so much lag tonight.|
noob|acemi|🐣|Don't laugh, I'm a noob.|
nerf|zayıflatmak (oyunda)|📉|They nerfed my favorite weapon.|
buff|güçlendirmek (oyunda)|💪|This character got a huge buff.|
loot|ganimet|💰|We found great loot in the cave.|
spawn|ortaya çıkmak (oyunda)|✨|Enemies spawn near the bridge.|
boss fight|boss savaşı|👹|The final boss fight was crazy.|
leaderboard|sıralama tablosu|🏆|I'm number one on the leaderboard.|
#gaming-02|Platformlar|📺
patch|yama|🩹|The new patch fixed the bug.|
update|güncelleme|🔃|The app needs an update.|
subscribe|abone olmak|🔔|Don't forget to subscribe!|
streamer|yayıncı|🎥|He's a popular streamer.|
thumbnail|küçük kapak resmi|🖼️|A good thumbnail gets more clicks.|
go viral|viral olmak|🚀|Her video went viral overnight.|
follower|takipçi|👥|She has a million followers.|
content creator|içerik üreticisi|🎬|I want to be a content creator.|
clickbait|tık tuzağı|🎣|That title is pure clickbait.|
spoiler|sürprizbozan|🤐|No spoilers, please!|
#gaming-03|İnternet Dili|💬
meme|mim, caps|😂|That meme is so funny.|
troll|trol, provokatör|🧌|Just ignore the trolls.|
DM|özel mesaj|📩|Send me a DM.|
screenshot|ekran görüntüsü|📸|Take a screenshot and send it to me.|
upload|yüklemek|☁️|I'll upload the video tonight.|
username|kullanıcı adı|🪪|What's your username?|
GG|iyi oyundu (good game)|🤝|GG, that was close!|
AFK|klavyeden uzakta|💤|Sorry, I was AFK for a minute.|
cringe|utandırıcı, yüz kızartıcı|😬|That video was so cringe.|
algorithm|algoritma|🤖|The algorithm loves short videos.|
"""),
    ]
}
