part of 'main.dart';

// Port of the Kotlin LanguageManager AppStrings: every onboarding string in
// English, Amharic and Afaan Oromoo, selected by Directory.language.
const appStrings = <String, List<String>>{
  'shopLocation': ['Shop location', 'የሱቁ መገኛ', 'Bakka suuqii'],
  'businessHours': ['Business hours', 'የሥራ ሰዓት', 'Sa’aatii hojii'],
  'myListings': ['My listings', 'መዝገቦቼ', 'Galmeewwan koo'],
  'allListings': ['All listings', 'ሁሉም መዝገቦች', 'Galmeewwan hunda'],
  'addListing': ['Add listing', 'መዝገብ ጨምር', 'Galmee dabali'],
  'shopAssistant': ['Shop assistant', 'የሱቅ ረዳት', 'Gargaaraa suuqii'],
  'reviews': ['Reviews', 'አስተያየቶች', 'Yaadawwan'],
  'activity': ['Activity', 'እንቅስቃሴ', 'Sochii'],
  'cancel': ['Cancel', 'ተው', 'Dhiisi'],
  'save': ['Save', 'አስቀምጥ', 'Kuusi'],
  'welcomeTitle': [
    "Ethiopian Business Directory",
    "የኢትዮጵያ የንግድ ማውጫ",
    "Kallattii Daldalaa Itiyoophiyaa",
  ],
  'welcomeSubtitle': [
    "Connecting customers and local merchants smoothly across Ethiopia.",
    "ደንበኞችን እና የአገር ውስጥ ነጋዴዎችን በመላው ኢትዮጵያ በምቾት ያገናኛል።",
    "Maamiltoota daldaltoota naannoo waliin guutuu Itiyoophiyaatti salphaatti walitti hidha.",
  ],
  'getStarted': [
    "Get Started",
    "ለመጀመር ይጫኑ",
    "Jalqabuuf Ka'i",
  ],
  'selectRoleTitle': [
    "Select Your Role",
    "ሚናዎን ይምረጡ",
    "Gahee Keessan Filadhaa",
  ],
  'selectRoleSubtitle': [
    "Are you looking for local spots or listing your business?",
    "የአገር ውስጥ ሱቆችን መፈለግ ይፈልጋሉ ወይስ ንግድዎን መመዝገብ?",
    "Bakka naannoo barbaadaa jirtu moo daldala keessan galmeessuufi?",
  ],
  'roleCustomerTitle': [
    "Customer",
    "ደንበኛ (ገዥ)",
    "Maamila",
  ],
  'roleCustomerDesc': [
    "Discover local spots, restaurants, pharmacies, hotels, and hardware shops around you.",
    "በአቅራቢያዎ ያሉ ሱቆችን፣ ምግቦች ቤቶችን፣ ፋርማሲዎችን፣ ሆቴሎችን እና ኮንስትራክሽን ዕቃዎች ሱቆችን ያግኙ።",
    "Bakkeewwan naannoo, hoteelota, agarsiisa, bu'uura kkf naannoo keessan jiran salphaatti badhaadhaa.",
  ],
  'roleOwnerTitle': [
    "Shop Owner",
    "የሱቅ ባለቤት (ሻጭ)",
    "Abbaa Sookii / Abbaa Daldalaa",
  ],
  'roleOwnerDesc': [
    "List your storefront, share operational hours, landmark details, and accept Telebirr/CBE Birr.",
    "ሱቅዎን ይመዝገቡ፣ የስራ ሰዓትዎን፣ መለያ ምልክቶችን ያጋሩ እና በቴሌብር/በሲቢኢ ብር ክፍያ ይቀበሉ።",
    "Sookii keessan galmeessaa, sa'aatii hojii, mallattoolee ibsaa fi Telebirr/CBE Birr dhaan kaffaltii fudhadhaa.",
  ],
  'btnContinue': [
    "Continue",
    "ቀጥል",
    "Itti Fufi",
  ],
  'btnBack': [
    "Back",
    "ተመለስ",
    "Gara Duubaa",
  ],
  'customerSetupTitle': [
    "Customer Profile",
    "የደንበኛ መገለጫ",
    "Ibsa Maamilaa",
  ],
  'customerSetupSubtitle': [
    "Provide a few details to customize your neighborhood discovery.",
    "የአካባቢዎን ሱቆች ፍለጋ ለማቀላጠፍ ጥቂት መረጃዎችን ያጋሩ።",
    "Mootummaa naannoo keessanii salphisuuf odeeffannoo muraasa kennaa.",
  ],
  'fullNameLabel': [
    "Full Name",
    "ሙሉ ስም",
    "Maqaa Guutuu",
  ],
  'fullNamePlaceholder': [
    "e.g., Almaz Tesfaye",
    "ምሳሌ፡ አልማዝ ተስፋዬ",
    "fkn, Almaz Tesfaye",
  ],
  'phoneLabel': [
    "Phone Number",
    "የስልክ ቁጥር",
    "Lakkoofsa Bilbilaa",
  ],
  'phonePlaceholder': [
    "911 23 45 67 (or 711 ...)",
    "911 23 45 67 (ወይም 711 ...)",
    "911 23 45 67 (ykn 711 ...)",
  ],
  'phoneValidationErr': [
    "Enforce strict local 9-digit format starting with 9 or 7.",
    "በ9 ወይም በ7 የሚጀምር ባለ 9 አሃዝ ትክክለኛ የኢትዮጵያ ስልክ ቁጥር ያስገቡ።",
    "Lakkoofsa bilbilaa Itiyoophiyaa sirrii kutaalee 9 kan 9 ykn 7 jalqabu galchaa.",
  ],
  'locationRationaleTitle': [
    "Location Permission Required",
    "የቦታ መረጃ ፈቃድ ያስፈልጋል",
    "Eeyyama Bakkaa Barbaachisadha",
  ],
  'locationRationaleDesc': [
    "Our app requests precise location permissions to calculate distances to nearby shops (like Sook, Cafe, Pharmacy) and show your real-time landmark pin on our Ethiopian business directory.",
    "መተግበሪያችን በአቅራቢያዎ ያሉ ሱቆችን (እንደ ሱቅ፣ ካፌ፣ ፋርማሲ ያሉ) ርቀት ለማስላት እና በካርታው ላይ መለያ ምልክቶችን ለማሳየት የቦታ መረጃዎን ይፈልጋል።",
    "Appilikeeshiniin keenya dhihaachuu Sookii, Bu'uura, kkf naannoo keessanii shallaguuf fi maappii irratti daldala keessan agarsiisuuf eeyyama bakkaa sirrii gaafata.",
  ],
  'btnGrantLocation': [
    "Grant Permission",
    "ፈቃድ ስጥ",
    "Eeyyami",
  ],
  'ownerStep1Title': [
    "Business Essentials (Step 1/3)",
    "ቀዳሚ የንግድ መረጃዎች (ደረጃ 1/3)",
    "Bu'uuraalee Daldalaa (Tarkaanfii 1/3)",
  ],
  'ownerStep1Subtitle': [
    "Provide essential details about your local Ethiopian enterprise.",
    "ስለ አገር በቀል ንግድዎ መሠረታዊ መረጃዎችን ያስገቡ።",
    "Odeeffannoo bu'uuraa daldala keessan naannoo galchaa.",
  ],
  'businessNameLabel': [
    "Business Name",
    "የድርጅቱ ስም",
    "Maqaa Daldalaa",
  ],
  'businessNamePlaceholder': [
    "e.g., Shola Cafe & Sook",
    "ምሳሌ፡ ሾላ ካፌ እና ሱቅ",
    "fkn, Shola Kafe & Sookii",
  ],
  'descriptionLabel': [
    "Description",
    "የንግዱ መግለጫ",
    "Ibsa Daldalaa",
  ],
  'descriptionPlaceholder': [
    "Describe your goods, main specials, and service history...",
    "የሚሸጡትን እቃዎች፣ ልዩ አገልግሎቶችዎን እና የንግድ አመጣጥዎን ያብራሩ...",
    "Ibsa meeshalee, tajaajiloota fi seenaa daldala keessanii ibsaa...",
  ],
  'categoryLabel': [
    "Business Category",
    "የንግድ ዘርፍ (ምድብ)",
    "Kataa Daldalaa",
  ],
  'categoryPlaceholder': [
    "Type to search category...",
    "ለመፈለግ እዚህ ይጻፉ...",
    "Filachuuf asitti barreessi...",
  ],
  'storefrontPhotoTitle': [
    "Storefront Banner Photo",
    "የሱቅ የፊት ገጽታ ፎቶ",
    "Suuraa Fuula Sookii",
  ],
  'storefrontPhotoPlaceholder': [
    "Tap to upload or select photo asset",
    "ፎቶ ለመምረጥ ወይም ለመጫን እዚህ ይንኩ",
    "Suuraa daldalaa filachuuf as tuqi",
  ],
  'ownerStep2Title': [
    "Operation Details (Step 2/3)",
    "የስራ ዝርዝሮች (ደረጃ 2/3)",
    "Hojiiwwan Bal'aa (Tarkaanfii 2/3)",
  ],
  'ownerStep2Subtitle': [
    "Let customers know your operating schedules and accepted payment methods.",
    "ደንበኞችዎ የስራ ሰዓትን እና የሚቀበሏቸውን የክፍያ አማራጮች ይወቁ።",
    "Sa'aatiiwwan hojii fi kaffaltiiwwan duraa daldala keessanii maamiltoota beeksisaa.",
  ],
  'weeklyScheduleTitle': [
    "Weekly Scheduler Configuration",
    "ሳምንታዊ የስራ ሰዓታት ማስተካከያ",
    "Gulaallii Sa'aatii Hojii Torbanii",
  ],
  'openStatus': [
    "Open",
    "ክፍት",
    "Banamee",
  ],
  'closedStatus': [
    "Closed",
    "ዝግ",
    "Cufamee",
  ],
  'paymentMethodsTitle': [
    "Accepted Payment Badges",
    "የሚቀበሏቸው የክፍያ መንገዶች",
    "Filannoowwan Kaffaltii Fudhataman",
  ],
  'ownerStep3Title': [
    "Location Sync (Step 3/3)",
    "የቦታ ማመሳሰል (ደረጃ 3/3)",
    "Wal-Simannaa Bakkaa (Tarkaanfii 3/3)",
  ],
  'ownerStep3Subtitle': [
    "Mark your spot on the map and configure final communication links.",
    "ሱቅዎን በካርታው ላይ ምልክት ያድርጉ እና ማህበራዊ አድራሻዎን ያገናኙ።",
    "Iddoo keessan maappii irratti agarsiisaa fi lakkoofsota garaa waliin hidhaa.",
  ],
  'mapTitle': [
    "Shop location",
    "የሱቅ አድራሻ",
    "Iddoo suuqii",
  ],
  'mapDesc': [
    "Tap the map or use My location to set your shop pin.",
    "የሱቅዎን ቦታ ለማመልከት ካርታውን ይንኩ ወይም My location ይጠቀሙ።",
    "Bakka suuqii keessanii agarsiisuuf kaartaa tuqaa ykn My location fayyadamaa.",
  ],
  'landmarkLabel': [
    "Nearby Visual Landmarks / References",
    "በአቅራቢያ የሚገኙ መለያ ምልክቶች (ህንፃዎች)",
    "Mallattoolee Ibsaa Naannoo Jiranii",
  ],
  'landmarkPlaceholder': [
    "e.g., Behind Dembel City Center, adjacent to Telebirr booth",
    "ምሳሌ፡ ከደንበል ሲቲ ሴንተር ጀርባ፣ ከቴሌብር ኩዮስክ አጠገብ",
    "fkn, Gara duuba Dembel City Center, Telebirr buufata reefu dhiyoo",
  ],
  'telegramLabel': [
    "Telegram Channel Link",
    "የቴሌግራም ቻናል ሊንክ",
    "Gara Chaanalii Telegram",
  ],
  'telegramPlaceholder': [
    "e.g., t.me/sholacafe",
    "ምሳሌ፡ t.me/sholacafe",
    "fkn, t.me/sholacafe",
  ],
  'btnCompleteSync': [
    "Complete Sync & Save",
    "አመሳስል እና መረጃ አስቀምጥ",
    "Wal-simsiisi fi Ol-kaa'i",
  ],
  'syncSuccessTitle': [
    "Enterprise Synced Successfully!",
    "የንግድ መግለጫዎ በተሳካ ሁኔታ ተመዝግቧል!",
    "Milkaa'inaan Wal-simsiifameera!",
  ],
  'syncSuccessMessage': [
    "Your shop is now cataloged locally in the Ethiopian Business Directory database.",
    "አሁን ሱቅዎ በኢትዮጵያ የንግድ ማውጫ አካባቢያዊ ዳታቤዝ ውስጥ ተካቷል።",
    "Sookiin keessan daldala directory Itiyoophiyaatti milkaa'inaan ol-kaa'amera.",
  ],
  'offlineModeLabel': [
    "Offline Cached Databases Active",
    "ያለ ኢንተርኔት የሚሰራ ዳታቤዝ ንቁ ነው",
    "Database caase kaachii hojjetaa jira",
  ],
  'dialButtonLabel': [
    "Call Merchant",
    "ለንግድ ባለቤቱ ደውል",
    "Bilbiluuf",
  ],
  'listTitle': [
    "Registered Local Businesses (Room Offline Cache)",
    "የተመዘገቡ የአካባቢ ንግዶች (ከተቀመጠው ዳታቤዝ)",
    "Daldala Naannoo Galmeeffaman (Room Caache)",
  ],
};

String t(Directory d, String key) => appStrings[key]![d.language];
