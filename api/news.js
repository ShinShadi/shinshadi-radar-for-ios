import { getCache, metric } from '@vercel/functions';
import crypto from 'node:crypto';

const BROWSER_UA =
  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';

const RSS_FEEDS = [
  // 1. ألعاب فيديو — 10 مصادر (6 حالية + 4 جديدة)
  { category: 'gaming', subCategory: 'news', source: 'IGN', url: 'https://feeds.feedburner.com/ign/games-all', limit: 4 },
  { category: 'gaming', subCategory: 'news', source: 'GameSpot', url: 'https://www.gamespot.com/feeds/game-news/', limit: 4 },
  { category: 'gaming', subCategory: 'news', source: 'VGC', url: 'https://www.videogameschronicle.com/feed/', limit: 3 },
  { category: 'gaming', subCategory: 'news', source: 'Eurogamer', url: 'https://www.eurogamer.net/feed', limit: 3 },
  { category: 'gaming', subCategory: 'news', source: 'TrueGaming', url: 'https://www.true-gaming.net/home/feed/', limit: 4 },
  { category: 'gaming', subCategory: 'news', source: 'VGA4A', url: 'https://vga4a.com/feed/', limit: 3 },
  { category: 'gaming', subCategory: 'news', source: 'IGN الشرق الأوسط', url: 'https://me.ign.com/ar/feed.xml', limit: 4 },
  { category: 'gaming', subCategory: 'news', source: 'Insider Gaming', url: 'https://insider-gaming.com/feed/', limit: 3 },
  { category: 'gaming', subCategory: 'news', source: 'Gematsu', url: 'https://www.gematsu.com/feed', limit: 3 },
  { category: 'gaming', subCategory: 'news', source: 'GamesRadar+', url: 'https://www.gamesradar.com/feeds.xml', limit: 3 },

  // 2. تقييمات (تُضاف إلى Metacritic ألعاب/أفلام + OpenCritic + Rotten Tomatoes + IMDb)
  { category: 'reviews', subCategory: 'game-review', ratingPlatform: 'ign', source: 'IGN Reviews', url: 'https://feeds.feedburner.com/ign/reviews', limit: 4 },
  { category: 'reviews', subCategory: 'game-review', ratingPlatform: 'gamespot', source: 'GameSpot Reviews', url: 'https://www.gamespot.com/feeds/reviews/', limit: 4 },

  // 3. ترفيه — 7 مصادر (سينما + أنمي + مانجا + مانهوا كورية)
  { category: 'entertainment', subCategory: 'anime', source: 'Crunchyroll العربية', url: 'https://cr-news-api-service.prd.crunchyrollsvc.com/v1/ar-SA/rss', limit: 5 },
  { category: 'entertainment', subCategory: 'anime', source: 'Anime News Network', url: 'https://www.animenewsnetwork.com/all/rss.xml', limit: 4 },
  { category: 'entertainment', subCategory: 'manga', source: 'أخبار المانجا', url: 'https://news.google.com/rss/search?q=manga+new+chapter+OR+volume+release&hl=en-US&gl=US&ceid=US:en', limit: 4 },
  { category: 'entertainment', subCategory: 'manhwa', source: 'مانهوا كورية', url: 'https://news.google.com/rss/search?q=manhwa+OR+webtoon+korean+comics&hl=en-US&gl=US&ceid=US:en', limit: 5 },
  { category: 'entertainment', subCategory: 'manga', source: 'CBR Anime & Manga', url: 'https://www.cbr.com/feed/category/anime-news/', limit: 3 },
  { category: 'entertainment', subCategory: 'cinema', source: 'IGN Movies', url: 'https://feeds.feedburner.com/ign/movies-all', limit: 4 },
  { category: 'entertainment', subCategory: 'cinema', source: 'Variety Cinema', url: 'https://variety.com/v/film/feed/', limit: 4 },

  // 4. PC — 9 مصادر (هاردوير وألعاب الـ PC — تم فصل الـ AI والطباعة 3D لقسم مستقل)
  { category: 'pc', subCategory: 'hardware', source: "Tom's Hardware", url: 'https://www.tomshardware.com/feeds/all', limit: 5 },
  { category: 'pc', subCategory: 'pc-gaming', source: 'PC Gamer', url: 'https://www.pcgamer.com/rss/', limit: 4 },
  { category: 'pc', subCategory: 'hardware', source: 'عرب هاردوير', url: 'https://arabhardware.net/feed/', limit: 5 },
  { category: 'pc', subCategory: 'hardware', source: 'VideoCardz', url: 'https://videocardz.com/rss-feed', limit: 4 },
  { category: 'pc', subCategory: 'hardware', source: 'TechPowerUp', url: 'https://www.techpowerup.com/rss/news', limit: 3 },
  { category: 'pc', subCategory: 'pc-gaming', source: 'Rock Paper Shotgun', url: 'https://www.rockpapershotgun.com/feed', limit: 3 },
  { category: 'pc', subCategory: 'pc-gaming', source: 'PCGamesN', url: 'https://www.pcgamesn.com/mainrss.xml', limit: 3 },
  { category: 'pc', subCategory: 'pc-gaming', source: 'DSOGaming', url: 'https://www.dsogaming.com/feed/', limit: 3 },
  { category: 'pc', subCategory: 'hardware', source: 'TechSpot', url: 'https://www.techspot.com/backend.xml', limit: 3 },

  // 5. الذكاء الاصطناعي والطباعة ثلاثية الأبعاد (AI & 3D Printing) — 9 مصادر متخصصة
  { category: 'ai3d', subCategory: 'ai', source: 'عالم التقنية (AI)', url: 'https://www.tech-wd.com/wd/tag/%d8%a7%d9%84%d8%b0%d9%83%d8%a7%d8%a1-%d8%a7%d9%84%d8%a7%d8%b5%d8%b7%d9%86%d8%a7%d8%b9%d9%8a/feed/', limit: 5 },
  { category: 'ai3d', subCategory: 'ai', source: 'TechCrunch AI', url: 'https://techcrunch.com/category/artificial-intelligence/feed/', limit: 4 },
  { category: 'ai3d', subCategory: 'ai', source: 'The Verge AI', url: 'https://www.theverge.com/rss/ai-artificial-intelligence/index.xml', limit: 4 },
  { category: 'ai3d', subCategory: 'ai', source: 'Ars Technica AI', url: 'https://arstechnica.com/ai/feed/', limit: 3 },
  { category: 'ai3d', subCategory: 'ai', source: 'أخبار AI عربية', url: 'https://news.google.com/rss/search?q=%D8%A7%D9%84%D8%B0%D9%83%D8%A7%D8%A1+%D8%A7%D9%84%D8%A7%D8%B5%D8%B7%D9%86%D8%A7%D8%B9%D9%8A+OR+OpenAI+OR+Gemini+OR+Claude&hl=ar&gl=SA&ceid=SA:ar', limit: 4 },
  { category: 'ai3d', subCategory: '3d-printing', source: '3D Printing Industry', url: 'https://3dprintingindustry.com/feed/', limit: 4 },
  { category: 'ai3d', subCategory: '3d-printing', source: 'All3DP', url: 'https://all3dp.com/feed/', limit: 4 },
  { category: 'ai3d', subCategory: '3d-printing', source: '3DPrint.com', url: 'https://3dprint.com/feed/', limit: 4 },
  { category: 'ai3d', subCategory: '3d-printing', source: 'أخبار الطباعة 3D', url: 'https://news.google.com/rss/search?q=%223D+printing%22+OR+%223D+printer%22+OR+%22Bambu+Lab%22+OR+Prusa+OR+Creality&hl=en-US&gl=US&ceid=US:en', limit: 4 },

  // 6. سيارات — 5 مصادر (أخبار ومراجعات)
  { category: 'cars', subCategory: 'car-news', source: 'عرب جي تي', url: 'https://arabgt.com/feed/', limit: 5 },
  { category: 'cars', subCategory: 'car-news', source: 'المربع نت', url: 'https://www.almuraba.net/feed/', limit: 5 },
  { category: 'cars', subCategory: 'car-news', source: 'Motor1 News', url: 'https://www.motor1.com/rss/news/all/', limit: 4 },
  { category: 'cars', subCategory: 'car-review', source: 'Motor1 Reviews', url: 'https://www.motor1.com/rss/reviews/all/', limit: 4 },
  { category: 'cars', subCategory: 'car-review', source: 'Car and Driver', url: 'https://www.caranddriver.com/rss/all.xml/', limit: 4 },
];

const FALLBACK_IMAGES = {
  gaming: './images/gaming.jpg',
  reviews: './images/reviews.jpg',
  entertainment: './images/anime.jpg',
  pc: './images/pc.jpg',
  ai3d: './images/ai.jpg',
  cars: './images/cars.jpg',
};

const NAMED_ENTITIES = {
  amp: '&',
  lt: '<',
  gt: '>',
  quot: '"',
  apos: "'",
  nbsp: ' ',
  ndash: '–',
  mdash: '—',
  hellip: '…',
  laquo: '«',
  raquo: '»',
  lsquo: '‘',
  rsquo: '’',
  ldquo: '“',
  rdquo: '”',
};

function decodeEntities(str) {
  if (!str) return '';
  return str
    .replace(/&#x([0-9a-fA-F]+);/g, (_, hex) => {
      const code = parseInt(hex, 16);
      return Number.isFinite(code) ? String.fromCodePoint(code) : '';
    })
    .replace(/&#(\d+);/g, (_, dec) => {
      const code = parseInt(dec, 10);
      return Number.isFinite(code) ? String.fromCodePoint(code) : '';
    })
    .replace(/&([a-zA-Z]+);/g, (match, name) => NAMED_ENTITIES[name.toLowerCase()] ?? match);
}

function unwrapCdata(str) {
  if (!str) return '';
  return str.replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, '$1').trim();
}

function stripHtml(html) {
  if (!html) return '';
  return decodeEntities(
    html
      .replace(/<script[\s\S]*?<\/script>/gi, ' ')
      .replace(/<style[\s\S]*?<\/style>/gi, ' ')
      .replace(/<[^>]+>/g, ' ')
  )
    .replace(/\s+/g, ' ')
    .trim();
}

function extractTag(block, tagName) {
  const re = new RegExp(`<${tagName}(?:\\s[^>]*)?>([\\s\\S]*?)<\\/${tagName}>`, 'i');
  const m = block.match(re);
  return m ? unwrapCdata(m[1]) : '';
}

function extractAllTags(block, tagName) {
  const re = new RegExp(`<${tagName}(?:\\s[^>]*)?>([\\s\\S]*?)<\\/${tagName}>`, 'gi');
  const results = [];
  let m;
  while ((m = re.exec(block)) !== null) {
    const clean = stripHtml(unwrapCdata(m[1]));
    if (clean) results.push(clean);
  }
  return results;
}

function isUsableImageUrl(url) {
  if (!url || !/^https?:\/\//i.test(url)) return false;
  const lower = url.toLowerCase();
  if (
    lower.includes('gravatar.com') ||
    lower.includes('s.w.org/images/core/emoji') ||
    lower.includes('pixel') ||
    lower.includes('1x1') ||
    lower.includes('favicon') ||
    lower.includes('news.google.com') ||
    lower.endsWith('.svg') ||
    lower.endsWith('.gif')
  ) {
    return false;
  }
  return true;
}

function extractImage(block, htmlBody, fallback) {
  const mediaPatterns = [
    /<media:content[^>]+url=["']([^"']+)["'][^>]*>/i,
    /<media:thumbnail[^>]+url=["']([^"']+)["'][^>]*>/i,
    /<enclosure[^>]+type=["']image\/[^"']+["'][^>]+url=["']([^"']+)["'][^>]*>/i,
    /<enclosure[^>]+url=["']([^"']+)["'][^>]+type=["']image\/[^"']+["'][^>]*>/i,
    /<enclosure[^>]+url=["']([^"']+\.(?:jpg|jpeg|png|webp)(?:\?[^"']*)?)["'][^>]*>/i,
  ];

  for (const re of mediaPatterns) {
    const m = block.match(re);
    if (m && isUsableImageUrl(m[1])) {
      return decodeEntities(m[1]).replace(/^http:\/\//i, 'https://');
    }
  }

  if (htmlBody) {
    const imgMatches = htmlBody.matchAll(/<img[^>]+(?:data-src|src)=["']([^"']+)["'][^>]*>/gi);
    for (const m of imgMatches) {
      if (isUsableImageUrl(m[1])) {
        return decodeEntities(m[1]).replace(/^http:\/\//i, 'https://');
      }
    }
  }

  return fallback;
}

function extractParagraphs(htmlBody, descriptionHtml, title) {
  const sourceHtml = htmlBody && htmlBody.length > descriptionHtml.length ? htmlBody : descriptionHtml;
  const rawParts = sourceHtml
    .replace(/<script[\s\S]*?<\/script>/gi, '')
    .replace(/<style[\s\S]*?<\/style>/gi, '')
    .split(/<\/p>|<br\s*\/?>|\n{2,}/i)
    .map((p) => stripHtml(p))
    .map((p) =>
      p
        .replace(/ظهرت المقالة[\s\S]*?أولاً على[\s\S]*$/i, '')
        .replace(/The post [\s\S]*? appeared first on[\s\S]*$/i, '')
        .replace(/\[…\]|\[\.\.\.\]/g, '…')
        .trim()
    )
    .filter((p) => p.length >= 30 && p !== title);

  const unique = [];
  for (const p of rawParts) {
    if (!unique.includes(p)) unique.push(p);
    if (unique.length >= 4) break;
  }

  if (unique.length === 0) {
    const plain = stripHtml(descriptionHtml || htmlBody)
      .replace(/ظهرت المقالة[\s\S]*?أولاً على[\s\S]*$/i, '')
      .replace(/The post [\s\S]*? appeared first on[\s\S]*$/i, '')
      .trim();
    unique.push(plain.length >= 20 ? plain : `${title} — تابع التفاصيل الكاملة عبر المصدر الأصلي.`);
  }
  return unique;
}

function buildExcerpt(paragraphs, descriptionHtml, title) {
  const base = stripHtml(descriptionHtml)
    .replace(/ظهرت المقالة[\s\S]*?أولاً على[\s\S]*$/i, '')
    .replace(/The post [\s\S]*? appeared first on[\s\S]*$/i, '')
    .replace(/\[…\]|\[\.\.\.\]/g, '…')
    .trim();

  const candidate = base.length >= 30 ? base : paragraphs[0] || title;
  return candidate.length <= 210 ? candidate : `${candidate.slice(0, 207).trim()}…`;
}

function formatArabicDateLabel(dateObj) {
  try {
    const now = new Date();
    const diffMs = now.getTime() - dateObj.getTime();
    const diffMin = Math.floor(diffMs / 60000);
    if (diffMin >= 0 && diffMin < 60) {
      if (diffMin <= 1) return 'الآن';
      if (diffMin === 2) return 'منذ دقيقتين';
      if (diffMin <= 10) return `منذ ${diffMin} دقائق`;
      return `منذ ${diffMin} دقيقة`;
    }
    const diffHours = Math.floor(diffMin / 60);
    if (diffHours >= 1 && diffHours < 24) {
      if (diffHours === 1) return 'منذ ساعة';
      if (diffHours === 2) return 'منذ ساعتين';
      if (diffHours <= 10) return `منذ ${diffHours} ساعات`;
      return `منذ ${diffHours} ساعة`;
    }
    return new Intl.DateTimeFormat('ar-SA', {
      day: 'numeric',
      month: 'long',
      year: 'numeric',
    }).format(dateObj);
  } catch {
    return dateObj.toISOString().slice(0, 10);
  }
}

function estimateReadTime(paragraphs) {
  const words = paragraphs.join(' ').split(/\s+/).filter(Boolean).length;
  const mins = Math.max(1, Math.min(8, Math.ceil(words / 180)));
  if (mins === 1) return 'دقيقة واحدة';
  if (mins === 2) return 'دقيقتان';
  return `${mins} دقائق`;
}

function makeStableId(prefix, key) {
  const hash = crypto.createHash('sha1').update(`${prefix}:${key}`).digest('hex').slice(0, 12);
  return `${prefix}-${hash}`;
}

function isAlreadyArabic(text) {
  if (!text) return true;
  const arChars = (text.match(/[\u0600-\u06FF]/g) || []).length;
  const latChars = (text.match(/[A-Za-z]/g) || []).length;
  return arChars >= 6 && arChars >= latChars * 0.45;
}

// Editorial Arabic polisher: converts robotic/literal phrasing into fluent Arabic tech/gaming journalism
function polishArabicJournalism(text, { isTitle = false } = {}) {
  if (!text) return '';
  let out = text
    .replace(/\u200f|\u200e/g, '')
    .replace(/\s+/g, ' ')
    .trim();

  // Domain-specific journalistic phrasing refinements (non-literal Arabic terminology)
  const replacements = [
    [/^\s*(?:\(PR\)|\[PR\]|PR:)\s*/i, ''],
    [/للكمبيوتر الشخصي/g, 'للحاسوب (PC)'],
    [/الكمبيوتر الشخصي/g, 'الحاسوب (PC)'],
    [/أجهزة الكمبيوتر الشخصية/g, 'أجهزة الـ PC'],
    [/كمبيوتر شخصي/g, 'حاسوب PC'],
    [/لبطاقة الرسومات/g, 'لبطاقة الرسوميات'],
    [/بطاقة الرسومات/g, 'بطاقة الرسوميات'],
    [/بطاقات الرسومات/g, 'بطاقات الرسوميات'],
    [/كارت الشاشة/g, 'بطاقة الرسوميات'],
    [/لوحدة معالجة الرسومات/g, 'لمعالج الرسوميات (GPU)'],
    [/وحدة معالجة الرسومات/g, 'معالج الرسوميات (GPU)'],
    [/لوحدة المعالجة المركزية/g, 'للمعالج (CPU)'],
    [/وحدة المعالجة المركزية/g, 'المعالج (CPU)'],
    [/ذاكرة وصول عشوائي \(RAM\)/g, 'ذاكرة عشوائية (RAM)'],
    [/ذاكرة الوصول العشوائي/g, 'الذاكرة العشوائية (RAM)'],
    [/تتبع الأشعة/g, 'تتبع الأشعة (Ray Tracing)'],
    [/مقطع دعائي/g, 'عرض تشويقي'],
    [/مقاطع دعائية/g, 'عروض تشويقية'],
    [/مقطورة جديدة/g, 'عرض تشويقي جديد'],
    [/مقطورة/g, 'عرض تشويقي'],
    [/تاريخ الإصدار/g, 'موعد الإطلاق'],
    [/الرسوم المتحركة اليابانية/g, 'الأنمي'],
    [/القصص المصورة الكورية/g, 'المانهوا الكورية'],
    [/الكاريكاتير الكوري/g, 'المانهوا الكورية'],
    [/القصص المصورة اليابانية/g, 'المانجا'],
    [/سيارة رياضية متعددة الاستخدامات/g, 'سيارة SUV'],
    [/سيارات رياضية متعددة الاستخدامات/g, 'سيارات SUV'],
    [/تصحيح جديد/g, 'تحديث جديد'],
    [/إطلاق نار من منظور الشخص الأول/g, 'تصويب من منظور الشخص الأول'],
    [/لعب الأدوار/g, 'تقمص الأدوار (RPG)'],
    [/العالم المفتوح/g, 'العالم المفتوح'],
    [/بلاي ستيشن/g, 'PlayStation'],
    [/بلايستيشن/g, 'PlayStation'],
    [/إكس بوكس/g, 'Xbox'],
    [/اكسبوكس/g, 'Xbox'],
    [/نينتندو سويتش/g, 'Nintendo Switch'],
    [/نينتندو/g, 'Nintendo'],
    [/نفيديا/g, 'NVIDIA'],
    [/إنفيديا/g, 'NVIDIA'],
    [/انفيديا/g, 'NVIDIA'],
    [/إيه إم دي/g, 'AMD'],
    [/إنتل/g, 'Intel'],
    [/ستيم/g, 'Steam'],
    [/ميتاكريتيك/g, 'Metacritic'],
    [/أوبن كريتيك/g, 'OpenCritic'],
    [/روتن توماتوز/g, 'Rotten Tomatoes'],
    [/أوبن إيه آي/g, 'OpenAI'],
    [/طباعة ثلاثية الابعاد/g, 'الطباعة ثلاثية الأبعاد'],
    [/طابعة ثلاثية الابعاد/g, 'طابعة ثلاثية الأبعاد'],
    [/طابعات ثلاثية الابعاد/g, 'طابعات ثلاثية الأبعاد'],
    [/الطباعة 3D/g, 'الطباعة ثلاثية الأبعاد'],
    [/لالمعالج/g, 'للمعالج'],
    [/لالحاسوب/g, 'للحاسوب'],
    [/يقول التقرير أن/g, 'وفقاً لتقرير جديد،'],
    [/تم الإعلان عن أن/g, 'أُعلن رسمياً أن'],
    [/قد يكون لدى/g, 'قد يحصل'],
    [/من المقرر أن يتم إصداره/g, 'المقرر إطلاقه'],
    [/أصبح الآن متاحاً/g, 'أصبح متاحاً الآن'],
    [/، والمزيد\b/g, ' وغيرها'],
    [/ والمزيد\b/g, ' وغيرها'],
    [/\s+([،؛:؟!.,])/g, '$1'],
    [/([،؛])\s*/g, '$1 '],
    [/\s{2,}/g, ' '],
  ];

  for (const [pattern, rep] of replacements) {
    out = out.replace(pattern, rep);
  }

  if (isTitle) {
    out = out
      .replace(/^مراجعة:\s*/i, 'مراجعة: ')
      .replace(/\s*\.\s*$/, '')
      .trim();
  }

  return out.trim();
}

// Tier 1: LLM Editorial Arabic Rewrite via Vercel AI Gateway (when configured & funded)
async function rewriteBatchWithAIGateway(items) {
  const token = process.env.AI_GATEWAY_API_KEY || process.env.VERCEL_OIDC_TOKEN;
  if (!token) return null;

  const payloadItems = items.map((a, idx) => ({
    i: idx,
    c: a.category,
    t: a.title,
    e: a.excerpt,
    b: (a.body || []).slice(0, 2),
  }));

  const response = await fetch('https://ai-gateway.vercel.sh/v1/chat/completions', {
    method: 'POST',
    signal: AbortSignal.timeout(9000),
    headers: {
      Authorization: `Bearer ${token}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      model: 'google/gemini-2.5-flash-lite',
      temperature: 0.3,
      response_format: { type: 'json_object' },
      messages: [
        {
          role: 'system',
          content:
            'أنت محرر أخبار عربي محترف في منصة ألعاب وPC وذكاء اصطناعي وطباعة ثلاثية الأبعاد وترفيه وسيارات (ShinShadi Radar). أعد صياغة كل عنصر بأسلوب صحفي عربي سلس وجذاب وطبيعي (تجنب الترجمة الحرفية)، مع الحفاظ على أسماء الألعاب والأفلام والبطاقات والنماذج والشركات العالمية بصيغتها المعروفة (مثل PlayStation, NVIDIA, RTX, Steam, OpenAI, Claude, Gemini, Bambu Lab, Prusa, GTA VI). أعد JSON بالصيغة: {"items":[{"i":0,"t":"عنوان عربي جذاب","e":"ملخص صحفي عربي","b":["فقرة عربية 1","فقرة عربية 2"]}]} بنفس عدد العناصر وترتيبها.',
        },
        {
          role: 'user',
          content: JSON.stringify(payloadItems),
        },
      ],
    }),
  });

  if (!response.ok) return null;
  const json = await response.json();
  const content = json?.choices?.[0]?.message?.content;
  if (!content) return null;

  const parsed = JSON.parse(content);
  if (!Array.isArray(parsed?.items)) return null;

  const resultMap = new Map();
  for (const row of parsed.items) {
    if (typeof row?.i === 'number' && row.t) {
      resultMap.set(row.i, {
        title: polishArabicJournalism(row.t, { isTitle: true }),
        excerpt: polishArabicJournalism(row.e || row.t),
        body: Array.isArray(row.b) && row.b.length ? row.b.map((p) => polishArabicJournalism(p)) : null,
      });
    }
  }
  return resultMap.size > 0 ? resultMap : null;
}

// Tier 2: Fast Chunked Neural Translation + Editorial Arabic Polisher (zero keys, always available)
async function translateTextsViaGoogle(texts) {
  if (!texts.length) return [];

  const SEP = '\n⟦S⟧\n';
  const MAX_CHUNK_CHARS = 1500;
  const chunks = [];
  let current = [];
  let currentLen = 0;

  for (let i = 0; i < texts.length; i++) {
    const t = String(texts[i] || '').replace(/⟦S⟧/g, ' ').trim();
    const addLen = t.length + SEP.length;
    if (current.length > 0 && currentLen + addLen > MAX_CHUNK_CHARS) {
      chunks.push(current);
      current = [];
      currentLen = 0;
    }
    current.push({ index: i, text: t });
    currentLen += addLen;
  }
  if (current.length > 0) chunks.push(current);

  const output = new Array(texts.length).fill('');

  // Run chunks in controlled parallel waves of 6
  for (let w = 0; w < chunks.length; w += 6) {
    const wave = chunks.slice(w, w + 6);
    await Promise.all(
      wave.map(async (chunk) => {
        const joined = chunk.map((c) => c.text).join(SEP);
        try {
          const url = `https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=ar&dt=t&q=${encodeURIComponent(joined)}`;
          const res = await fetch(url, {
            signal: AbortSignal.timeout(5500),
            headers: { 'User-Agent': BROWSER_UA },
          });
          if (!res.ok) throw new Error(`HTTP ${res.status}`);
          const data = await res.json();
          const fullTranslated = Array.isArray(data?.[0])
            ? data[0].map((seg) => seg?.[0] || '').join('')
            : '';
          const parts = fullTranslated.split(/\s*⟦\s*[Ssس]\s*⟧\s*/);
          if (parts.length === chunk.length) {
            chunk.forEach((c, idx) => {
              output[c.index] = parts[idx].trim();
            });
          } else {
            // Fallback per-item within chunk if separator got altered
            await Promise.all(
              chunk.map(async (c) => {
                try {
                  const u2 = `https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=ar&dt=t&q=${encodeURIComponent(c.text)}`;
                  const r2 = await fetch(u2, { signal: AbortSignal.timeout(4000), headers: { 'User-Agent': BROWSER_UA } });
                  const d2 = await r2.json();
                  output[c.index] = Array.isArray(d2?.[0]) ? d2[0].map((s) => s?.[0] || '').join('').trim() : c.text;
                } catch {
                  output[c.index] = c.text;
                }
              })
            );
          }
        } catch {
          chunk.forEach((c) => {
            output[c.index] = c.text;
          });
        }
      })
    );
  }

  return output;
}

async function ensureAllArabic(articles) {
  let cache = null;
  try {
    cache = getCache({ namespace: 'shinshadi-ar-v1' });
  } catch {
    cache = null;
  }

  const toTranslate = [];
  let cachedHits = 0;

  // Check cache + identify non-Arabic articles
  await Promise.all(
    articles.map(async (art) => {
      const titleAr = isAlreadyArabic(art.title);
      const excerptAr = isAlreadyArabic(art.excerpt);
      const bodyAr = (art.body || []).every((p) => isAlreadyArabic(p));
      if (titleAr && excerptAr && bodyAr) return;

      if (cache) {
        try {
          const hit = await cache.get(art.id);
          if (hit && hit.title && isAlreadyArabic(hit.title)) {
            art.originalTitle = art.title;
            art.title = hit.title;
            art.excerpt = hit.excerpt || art.excerpt;
            art.body = Array.isArray(hit.body) && hit.body.length ? hit.body : art.body;
            art.keyPoints = Array.isArray(hit.keyPoints) && hit.keyPoints.length ? hit.keyPoints : art.keyPoints;
            cachedHits += 1;
            return;
          }
        } catch {
          // Ignore runtime cache errors outside Vercel runtime
        }
      }

      toTranslate.push(art);
    })
  );

  if (toTranslate.length === 0) {
    return { translatedCount: 0, cachedHits, mode: 'cache-only' };
  }

  let aiSucceeded = false;
  const remainingForFallback = [];

  // Attempt Tier 1: AI Gateway editorial rewriting in batches of 20
  if (process.env.AI_GATEWAY_API_KEY || process.env.VERCEL_OIDC_TOKEN) {
    try {
      const firstBatch = toTranslate.slice(0, 20);
      const firstMap = await rewriteBatchWithAIGateway(firstBatch);
      if (firstMap && firstMap.size > 0) {
        aiSucceeded = true;
        const applyMap = (batch, map) => {
          batch.forEach((art, idx) => {
            const tr = map.get(idx);
            if (tr && tr.title) {
              art.originalTitle = art.title;
              art.title = tr.title;
              art.excerpt = tr.excerpt || art.excerpt;
              if (tr.body && tr.body.length) art.body = tr.body;
              art.keyPoints = (art.body || [art.excerpt]).slice(0, 3).map((p) => (p.length > 145 ? `${p.slice(0, 142)}…` : p));
            } else {
              remainingForFallback.push(art);
            }
          });
        };
        applyMap(firstBatch, firstMap);

        const restBatches = [];
        for (let i = 20; i < toTranslate.length; i += 20) {
          restBatches.push(toTranslate.slice(i, i + 20));
        }
        await Promise.all(
          restBatches.map(async (batch) => {
            const m = await rewriteBatchWithAIGateway(batch).catch(() => null);
            if (m) applyMap(batch, m);
            else remainingForFallback.push(...batch);
          })
        );
      } else {
        remainingForFallback.push(...toTranslate);
      }
    } catch {
      remainingForFallback.push(...toTranslate);
    }
  } else {
    remainingForFallback.push(...toTranslate);
  }

  // Tier 2: Fast Chunked Neural Translation + Editorial Arabic Polisher
  if (remainingForFallback.length > 0) {
    const flatTexts = [];
    const pointers = [];

    for (const art of remainingForFallback) {
      const p = { art, titleIdx: -1, excerptIdx: -1, bodyIndices: [] };
      if (!isAlreadyArabic(art.title)) {
        p.titleIdx = flatTexts.length;
        flatTexts.push(art.title);
      }
      if (!isAlreadyArabic(art.excerpt)) {
        p.excerptIdx = flatTexts.length;
        flatTexts.push(art.excerpt);
      }
      const bodySlice = (art.body || []).slice(0, 2);
      for (const para of bodySlice) {
        if (!isAlreadyArabic(para) && para !== art.excerpt) {
          p.bodyIndices.push(flatTexts.length);
          flatTexts.push(para.slice(0, 320));
        }
      }
      pointers.push(p);
    }

    const translated = await translateTextsViaGoogle(flatTexts);

    for (const p of pointers) {
      const art = p.art;
      if (p.titleIdx >= 0 && translated[p.titleIdx]) {
        art.originalTitle = art.title;
        art.title = polishArabicJournalism(translated[p.titleIdx], { isTitle: true });
      }
      if (p.excerptIdx >= 0 && translated[p.excerptIdx]) {
        art.excerpt = polishArabicJournalism(translated[p.excerptIdx]);
      }
      const newBody = [];
      for (const bi of p.bodyIndices) {
        if (translated[bi]) newBody.push(polishArabicJournalism(translated[bi]));
      }
      if (newBody.length > 0) {
        art.body = newBody;
      } else if (art.excerpt && isAlreadyArabic(art.excerpt)) {
        art.body = [art.excerpt];
      }
      art.keyPoints = (art.body || [art.excerpt])
        .slice(0, 3)
        .map((s) => (s.length > 145 ? `${s.slice(0, 142).trim()}…` : s));
    }
  }

  // Persist newly translated entries to Vercel Runtime Cache for 24 hours
  if (cache) {
    await Promise.allSettled(
      toTranslate.map((art) =>
        isAlreadyArabic(art.title)
          ? cache.set(
              art.id,
              {
                title: art.title,
                excerpt: art.excerpt,
                body: art.body,
                keyPoints: art.keyPoints,
              },
              { ttl: 86400, tags: ['ar-translations'] }
            )
          : Promise.resolve()
      )
    );
  }

  return {
    translatedCount: toTranslate.length,
    cachedHits,
    mode: aiSucceeded ? 'ai-gateway' : 'editorial-nmt',
  };
}

function detectEntertainmentSubCategory(feed, title, tags) {
  const hay = `${title} ${tags.join(' ')}`.toLowerCase();
  if (/manhwa|webtoon|مانهوا|ويبتون|كوري|korean comic/.test(hay)) return 'manhwa';
  if (/manga|مانجا|shonen jump|kodansha|viz media|chapter \d/.test(hay)) return 'manga';
  if (feed.subCategory === 'cinema' || /movie|film|box office|trailer|cinema|فيلم|سينما/.test(hay)) return 'cinema';
  return feed.subCategory || 'anime';
}

const THREE_D_PRINTING_RE =
  /\b(3d\s*print(?:er|ers|ing|ed)?|bambu\s*lab|prusa|creality|elegoo|anycubic|voron|bambulab|filament|resin\s*printer|fdm\s*printer|sla\s*printer|additive\s+manufacturing|extruder|hotend|slicer)\b|طباعة\s*ثلاثية|طابعة\s*ثلاثية|طابعات\s*ثلاثية|الطباعة\s*ثلاثية/;

const AI_TOPIC_RE =
  /\b(openai|chatgpt|gpt-?[45o]|claude\s*\d?|anthropic|gemini\s*(?:ai|pro|flash|ultra|\d)|deepseek|midjourney|sora|llama\s*\d|mistral|grok|artificial\s+intelligence|generative\s+ai|ai\s+model|ai\s+agent|large\s+language\s+model|llm|perplexity|hugging\s*face)\b|الذكاء\s*الاصطناعي|ذكاء\s*اصطناعي/;

function resolveCategoryAndSubCategory(feed, title, excerpt, tags) {
  const hay = `${title} ${tags.join(' ')}`.toLowerCase();
  const fullHay = `${title} ${excerpt} ${tags.join(' ')}`.toLowerCase();

  if (feed.category === 'ai3d') {
    if (THREE_D_PRINTING_RE.test(fullHay)) {
      return { category: 'ai3d', subCategory: '3d-printing' };
    }
    if (AI_TOPIC_RE.test(fullHay)) {
      return { category: 'ai3d', subCategory: 'ai' };
    }
    return { category: 'ai3d', subCategory: feed.subCategory || 'ai' };
  }

  // Separate AI & 3D Printing out of PC and other non-review sections into dedicated ai3d section
  if (feed.category !== 'reviews') {
    if (THREE_D_PRINTING_RE.test(hay)) {
      return { category: 'ai3d', subCategory: '3d-printing' };
    }
    if (feed.category === 'pc' && AI_TOPIC_RE.test(hay)) {
      return { category: 'ai3d', subCategory: 'ai' };
    }
  }

  if (feed.category === 'entertainment') {
    return { category: 'entertainment', subCategory: detectEntertainmentSubCategory(feed, title, tags) };
  }

  return { category: feed.category, subCategory: feed.subCategory };
}

function parseRssItems(xml, feed) {
  const blocks = xml.match(/<item[\s>][\s\S]*?<\/item>|<entry[\s>][\s\S]*?<\/entry>/gi) || [];
  const items = [];

  for (const block of blocks) {
    if (items.length >= feed.limit) break;

    const rawTitle = extractTag(block, 'title');
    let title = stripHtml(rawTitle);
    if (!title || title.length < 8) continue;

    let sourceName = feed.source;
    const gnSource = extractTag(block, 'source');
    if (gnSource) {
      sourceName = stripHtml(gnSource) || feed.source;
      title = title.replace(new RegExp(`\\s*-\\s*${sourceName.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}$`), '').trim();
    }

    let link = stripHtml(extractTag(block, 'link'));
    if (!link) {
      const atomLink = block.match(/<link[^>]+href=["']([^"']+)["'][^>]*>/i);
      if (atomLink) link = decodeEntities(atomLink[1]).trim();
    }

    const rawDate =
      extractTag(block, 'pubDate') ||
      extractTag(block, 'published') ||
      extractTag(block, 'updated') ||
      extractTag(block, 'dc:date');

    let dateObj = rawDate ? new Date(rawDate) : new Date();
    if (Number.isNaN(dateObj.getTime())) dateObj = new Date();

    const descriptionHtml = extractTag(block, 'description') || extractTag(block, 'summary');
    const contentHtml = extractTag(block, 'content:encoded') || extractTag(block, 'content');

    const paragraphs = extractParagraphs(contentHtml, descriptionHtml, title);
    const excerpt = buildExcerpt(paragraphs, descriptionHtml, title);
    const rawCategories = extractAllTags(block, 'category')
      .map((t) => t.replace(/^#/, '').replace(/\s+/g, '_').slice(0, 26))
      .filter((t) => t.length >= 2 && t.length <= 26);

    const resolved = resolveCategoryAndSubCategory(feed, title, excerpt, rawCategories);
    const category = resolved.category;
    const subCategory = resolved.subCategory;
    const image = extractImage(block, `${contentHtml}\n${descriptionHtml}`, FALLBACK_IMAGES[category] || FALLBACK_IMAGES.gaming);

    const tags = Array.from(new Set([...rawCategories.slice(0, 3), sourceName.replace(/\s+/g, '_')]));
    if (subCategory === 'manhwa' && !tags.includes('مانهوا')) tags.unshift('مانهوا');
    if (subCategory === 'manga' && !tags.includes('مانجا')) tags.unshift('مانجا');
    if (subCategory === 'car-review' && !tags.includes('مراجعة_سيارات')) tags.unshift('مراجعة_سيارات');
    if (subCategory === '3d-printing' && !tags.includes('طباعة_3D')) tags.unshift('طباعة_3D');
    if (subCategory === 'ai' && !tags.includes('ذكاء_اصطناعي')) tags.unshift('ذكاء_اصطناعي');

    const keyPoints = paragraphs
      .slice(0, 3)
      .map((p) => (p.length > 140 ? `${p.slice(0, 137).trim()}…` : p));

    let score = null;
    let scoreScale = null;
    let verdict = null;
    if (category === 'reviews') {
      const m10 = `${title} ${excerpt}`.match(/\b(\d(?:\.\d)?|10)\s*\/\s*10\b/);
      if (m10) {
        score = parseFloat(m10[1]);
        scoreScale = '10';
        verdict = score >= 8 ? 'ممتاز' : score >= 6.5 ? 'جيد جداً' : 'متوسط';
      }
    }

    items.push({
      id: makeStableId(`live-${category}`, link || title),
      category,
      subCategory,
      ratingPlatform: feed.ratingPlatform || null,
      score,
      scoreScale,
      verdict,
      reviewCount: null,
      mediaType: category === 'reviews' ? 'game' : null,
      isBreaking: false,
      isFeatured: false,
      date: dateObj.toISOString().slice(0, 10),
      publishedAt: dateObj.toISOString(),
      dateLabel: formatArabicDateLabel(dateObj),
      readTime: estimateReadTime(paragraphs),
      title,
      excerpt,
      keyPoints,
      body: paragraphs,
      tags,
      image,
      fallbackImage: FALLBACK_IMAGES[category] || FALLBACK_IMAGES.gaming,
      source: sourceName,
      sourceUrl: /^https?:\/\//i.test(link) ? link : '',
      shares: 0,
      isLive: true,
    });
  }

  return items;
}

async function fetchRssFeed(feed) {
  const response = await fetch(feed.url, {
    signal: AbortSignal.timeout(5500),
    headers: {
      'User-Agent': BROWSER_UA,
      Accept: 'application/rss+xml, application/xml, text/xml, application/atom+xml;q=0.9, */*;q=0.8',
    },
  });
  if (!response.ok) throw new Error(`HTTP ${response.status} from ${feed.source}`);
  const xml = await response.text();
  return parseRssItems(xml, feed);
}

function sentimentToArabic(sentiment, score) {
  const s = (sentiment || '').toLowerCase();
  if (s.includes('universal') || score >= 85) return 'إشادة عالمية';
  if (s.includes('favorable') || score >= 75) return 'مراجعات إيجابية';
  if (s.includes('mixed') || score >= 55) return 'آراء متباينة';
  return 'تقييم نقدي';
}

async function fetchMetacritic(productType) {
  const url = `https://backend.metacritic.com/finder/metacritic/web?sortBy=-metaScore&productType=${productType}&releaseYearMin=2025&releaseYearMax=2026&limit=8`;
  const res = await fetch(url, {
    signal: AbortSignal.timeout(5500),
    headers: { 'User-Agent': BROWSER_UA, Accept: 'application/json' },
  });
  if (!res.ok) throw new Error(`Metacritic ${productType} HTTP ${res.status}`);
  const json = await res.json();
  const items = json?.data?.items || [];
  const isGame = productType === 'games';

  return items
    .filter((i) => i?.title && typeof i?.criticScoreSummary?.score === 'number')
    .slice(0, 6)
    .map((item, idx) => {
      const score = item.criticScoreSummary.score;
      const reviews = item.criticScoreSummary.reviewCount || null;
      const verdict = sentimentToArabic(item.criticScoreSummary.sentiment, score);
      const bucket = item.image?.bucketPath;
      const image = bucket
        ? `https://www.metacritic.com/a/img/catalog${bucket}`
        : FALLBACK_IMAGES.reviews;
      const link = `https://www.metacritic.com/${isGame ? 'game' : 'movie'}/${item.slug}/`;
      const dateStr = item.releaseDate || `${item.premiereYear || 2026}-01-01`;
      const dateObj = new Date(dateStr);
      const validDate = Number.isNaN(dateObj.getTime()) ? new Date() : dateObj;
      const rawDesc = item.description ? stripHtml(item.description) : '';
      const arSummary = `حصل ${isGame ? 'عنوان اللعبة' : 'فيلم'} "${item.title}" على تقييم ${score} من 100 على منصة Metacritic بتصنيف "${verdict}"${reviews ? ` استناداً إلى ${reviews} مراجعة نقدية معتمدة` : ''}.`;

      return {
        id: makeStableId(`mc-${productType}`, item.slug || item.title),
        category: 'reviews',
        subCategory: isGame ? 'game-review' : 'cinema-review',
        ratingPlatform: 'metacritic',
        score,
        scoreScale: '100',
        verdict,
        reviewCount: reviews,
        mediaType: isGame ? 'game' : 'movie',
        isBreaking: false,
        isFeatured: false,
        date: validDate.toISOString().slice(0, 10),
        publishedAt: new Date(Date.now() - idx * 90000).toISOString(),
        dateLabel: `تقييم Metacritic • ${item.premiereYear || validDate.getFullYear()}`,
        readTime: 'ملخص تقييم',
        title: `تقييم Metacritic: ${item.title} يحصد ${score}/100 (${verdict})`,
        cleanTitle: item.title,
        excerpt: arSummary,
        keyPoints: [
          `الدرجة الرسمية على Metacritic: ${score} من 100 (${verdict}).`,
          reviews ? `عدد مراجعات النقاد المعتمدة: ${reviews} مراجعة.` : `التصنيف: ${isGame ? 'لعبة فيديو' : 'فيلم سينمائي'}.`,
          `تاريخ الإصدار: ${dateStr}`,
        ],
        body: rawDesc ? [arSummary, rawDesc] : [arSummary],
        tags: ['Metacritic', isGame ? 'تقييم_ألعاب' : 'تقييم_أفلام', 'ShinShadi_Radar'],
        image,
        fallbackImage: isGame ? FALLBACK_IMAGES.gaming : FALLBACK_IMAGES.reviews,
        source: 'Metacritic',
        sourceUrl: link,
        shares: 0,
        isLive: true,
      };
    });
}

async function fetchOpenCritic() {
  const res = await fetch('https://opencritic.com/', {
    signal: AbortSignal.timeout(6000),
    headers: { 'User-Agent': BROWSER_UA, 'Accept-Language': 'en-US,en;q=0.9' },
  });
  if (!res.ok) throw new Error(`OpenCritic HTTP ${res.status}`);
  const html = await res.text();
  const stateMatch = html.match(/<script[^>]*id="serverApp-state"[^>]*>([\s\S]*?)<\/script>/i);
  if (!stateMatch) throw new Error('OpenCritic state missing');

  const raw = stateMatch[1]
    .replace(/&q;/g, '"')
    .replace(/&s;/g, "'")
    .replace(/&a;/g, '&')
    .replace(/&l;/g, '<')
    .replace(/&g;/g, '>');
  const parsed = JSON.parse(raw);

  const pool = [];
  for (const key of ['game/hall-of-fame/2026', 'game/popular', 'game/recently-released']) {
    const entry = parsed[key];
    const arr = Array.isArray(entry) ? entry : Array.isArray(entry?.b) ? entry.b : [];
    for (const g of arr) {
      if (g?.name && typeof g?.topCriticScore === 'number' && g.topCriticScore > 0) {
        pool.push(g);
      }
    }
  }

  const seen = new Set();
  const results = [];
  for (const g of pool) {
    if (seen.has(g.id)) continue;
    seen.add(g.id);
    if (results.length >= 6) break;

    const score = Math.round(g.topCriticScore);
    const tierMap = { Mighty: 'استثنائي (Mighty)', Strong: 'قوي (Strong)', Fair: 'جيد (Fair)', Weak: 'ضعيف (Weak)' };
    const verdict = tierMap[g.tier] || (score >= 84 ? 'استثنائي (Mighty)' : 'قوي (Strong)');
    const slug = g.name.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
    const link = `https://opencritic.com/game/${g.id}/${slug}`;
    const imgRaw = g.images?.banner?.og || g.images?.box?.og || g.images?.banner?.sm || '';
    const image = imgRaw ? (imgRaw.startsWith('http') ? imgRaw : `https://img.opencritic.com/${imgRaw}`) : FALLBACK_IMAGES.gaming;
    const platforms = (g.Platforms || []).map((p) => p.shortName || p.name).filter(Boolean).slice(0, 4);

    results.push({
      id: makeStableId('oc', String(g.id)),
      category: 'reviews',
      subCategory: 'game-review',
      ratingPlatform: 'opencritic',
      score,
      scoreScale: '100',
      verdict,
      reviewCount: g.numReviews || null,
      mediaType: 'game',
      isBreaking: false,
      isFeatured: false,
      date: (g.firstReleaseDate || new Date().toISOString()).slice(0, 10),
      publishedAt: new Date(Date.now() - results.length * 120000).toISOString(),
      dateLabel: `تقييم OpenCritic • ${g.tier || 'مباشر'}`,
      readTime: 'ملخص تقييم',
      title: `تقييم OpenCritic: لعبة ${g.name} تسجل ${score}/100`,
      cleanTitle: g.name,
      excerpt: `حققت لعبة ${g.name} متوسط تقييم ${score}/100 بتصنيف ${verdict} على منصة OpenCritic${platforms.length ? ` لمنصات: ${platforms.join(' / ')}` : ''}.`,
      keyPoints: [
        `متوسط تقييم النقاد على OpenCritic: ${score} من 100.`,
        `التصنيف الرسمي: ${verdict}.`,
        platforms.length ? `المنصات المتوفرة: ${platforms.join(' • ')}.` : 'مراجعة شاملة متوفرة على الصفحة الرسمية.',
      ],
      body: [
        `تتألق لعبة "${g.name}" في قائمة التقييمات العالمية على OpenCritic بدرجة ${score}/100 وتصنيف "${verdict}".`,
        platforms.length
          ? `تتوفر اللعبة على المنصات التالية: ${platforms.join('، ')}. يمكنك الاطلاع على كافة مراجعات النقاد عبر الرابط الرسمي.`
          : 'يمكنك متابعة آراء النقاد التفصيلية عبر صفحة اللعبة على OpenCritic.',
      ],
      tags: ['OpenCritic', 'تقييم_ألعاب', ...platforms.slice(0, 2)],
      image,
      fallbackImage: FALLBACK_IMAGES.gaming,
      source: 'OpenCritic',
      sourceUrl: link,
      shares: 0,
      isLive: true,
    });
  }

  return results;
}

async function fetchRottenTomatoes() {
  const res = await fetch('https://www.rottentomatoes.com/browse/movies_in_theaters/', {
    signal: AbortSignal.timeout(6000),
    headers: { 'User-Agent': BROWSER_UA, 'Accept-Language': 'en-US,en;q=0.9' },
  });
  if (!res.ok) throw new Error(`RottenTomatoes HTTP ${res.status}`);
  const html = await res.text();
  const ldMatch = html.match(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/i);
  if (!ldMatch) throw new Error('RottenTomatoes JSON-LD missing');

  const parsed = JSON.parse(ldMatch[1]);
  const rawList = parsed?.itemListElement?.itemListElement || parsed?.itemListElement || [];

  return rawList
    .filter((m) => m?.name && m?.aggregateRating?.ratingValue)
    .slice(0, 6)
    .map((m, idx) => {
      const score = parseInt(m.aggregateRating.ratingValue, 10);
      const reviews = m.aggregateRating.reviewCount || null;
      const verdict = score >= 75 ? 'إشادة نقدية (Fresh 🍅)' : score >= 60 ? 'إيجابي (Fresh 🍅)' : 'متباين (Rotten)';
      const year = m.dateCreated || '2026';

      return {
        id: makeStableId('rt', m.url || m.name),
        category: 'reviews',
        subCategory: 'cinema-review',
        ratingPlatform: 'rottentomatoes',
        score,
        scoreScale: '%',
        verdict,
        reviewCount: reviews,
        mediaType: 'movie',
        isBreaking: false,
        isFeatured: false,
        date: `${year}-12-01`,
        publishedAt: new Date(Date.now() - (idx + 1) * 180000).toISOString(),
        dateLabel: `Rotten Tomatoes • ${year}`,
        readTime: 'تقييم سينما',
        title: `تقييم Rotten Tomatoes: فيلم ${m.name} ينال ${score}% من النقاد`,
        cleanTitle: m.name,
        excerpt: `سجّل الفيلم السينمائي "${m.name}" نسبة ${score}% على مؤشر Tomatometer بتصنيف ${verdict}${reviews ? ` بناءً على ${reviews} مراجعة نقدية` : ''}.`,
        keyPoints: [
          `مؤشر Rotten Tomatoes (Tomatometer): ${score}% (${verdict}).`,
          reviews ? `مبني على ${reviews} مراجعة نقدية معتمدة.` : 'من أبرز أفلام شباك التذاكر الحالية.',
          `سنة العرض: ${year}.`,
        ],
        body: [
          `حصد فيلم "${m.name}" تقييماً بلغ ${score}% على موقع Rotten Tomatoes بتصنيف ${verdict}.`,
          reviews
            ? `استندت النتيجة إلى ${reviews} مراجعة من نقاد السينما المعتمدين، ويمكنك قراءة ملخص آراء النقاد عبر الرابط الرسمي.`
            : 'يمكنك متابعة آراء النقاد والجمهور وتفاصيل العرض عبر صفحة الفيلم الرسمية.',
        ],
        tags: ['RottenTomatoes', 'تقييم_أفلام', 'سينما'],
        image: m.image || FALLBACK_IMAGES.reviews,
        fallbackImage: FALLBACK_IMAGES.reviews,
        source: 'Rotten Tomatoes',
        sourceUrl: m.url || 'https://www.rottentomatoes.com/',
        shares: 0,
        isLive: true,
      };
    });
}

async function fetchIMDbRatings() {
  const res = await fetch('https://v3-cinemeta.strem.io/catalog/movie/top.json', {
    signal: AbortSignal.timeout(5500),
    headers: { 'User-Agent': BROWSER_UA, Accept: 'application/json' },
  });
  if (!res.ok) throw new Error(`IMDb catalog HTTP ${res.status}`);
  const json = await res.json();
  const metas = json?.metas || [];

  return metas
    .filter((m) => m?.id?.startsWith('tt') && m?.name && m?.imdbRating && parseFloat(m.imdbRating) > 0)
    .slice(0, 6)
    .map((m, idx) => {
      const score = parseFloat(m.imdbRating);
      const verdict = score >= 8.0 ? 'تقييم مرتفع جداً ★' : score >= 7.0 ? 'تقييم قوي ★' : 'تقييم جيد ★';
      const genres = Array.isArray(m.genres) ? m.genres.slice(0, 3) : [];
      const year = m.releaseInfo || '2026';
      const rawDesc = m.description ? stripHtml(m.description) : '';
      const arSummary = `يتصدر فيلم "${m.name}" قائمة الأعمال الرائجة على IMDb بتقييم ${score} من 10 (${verdict}).`;

      return {
        id: makeStableId('imdb', m.id),
        category: 'reviews',
        subCategory: 'cinema-review',
        ratingPlatform: 'imdb',
        score,
        scoreScale: '10',
        verdict,
        reviewCount: null,
        mediaType: 'movie',
        isBreaking: false,
        isFeatured: false,
        date: `${String(year).slice(0, 4)}-12-01`,
        publishedAt: new Date(Date.now() - (idx + 2) * 200000).toISOString(),
        dateLabel: `تقييم IMDb • ${year}`,
        readTime: 'تقييم سينما',
        title: `تقييم IMDb: فيلم ${m.name} يحقق ${score}/10`,
        cleanTitle: m.name,
        excerpt: arSummary,
        keyPoints: [
          `تقييم الجمهور العالمي على IMDb: ${score} من 10 (${verdict}).`,
          genres.length ? `التصنيف السينمائي: ${genres.join(' • ')}.` : `سنة العرض: ${year}.`,
          `معرّف العمل على IMDb: ${m.id}.`,
        ],
        body: rawDesc ? [arSummary, rawDesc] : [arSummary],
        tags: ['IMDb', 'تقييم_أفلام', ...genres.slice(0, 2)],
        image: m.background || m.poster || FALLBACK_IMAGES.reviews,
        fallbackImage: FALLBACK_IMAGES.reviews,
        source: 'IMDb',
        sourceUrl: `https://www.imdb.com/title/${m.id}/`,
        shares: 0,
        isLive: true,
      };
    });
}

export async function GET(request) {
  const startedAt = performance.now();
  const url = new URL(request.url);
  const forceFresh = url.searchParams.get('fresh') === '1';

  try {
    const tasks = [
      ...RSS_FEEDS.map((f) => ({ name: f.source, run: () => fetchRssFeed(f) })),
      { name: 'Metacritic Games', run: () => fetchMetacritic('games') },
      { name: 'Metacritic Movies', run: () => fetchMetacritic('movies') },
      { name: 'OpenCritic', run: () => fetchOpenCritic() },
      { name: 'Rotten Tomatoes', run: () => fetchRottenTomatoes() },
      { name: 'IMDb', run: () => fetchIMDbRatings() },
    ];

    const settled = await Promise.allSettled(tasks.map((t) => t.run()));

    let sourcesOk = 0;
    const collected = [];

    settled.forEach((res, idx) => {
      if (res.status === 'fulfilled') {
        sourcesOk += 1;
        collected.push(...res.value);
      } else {
        console.error(`[api/news] Failed source ${tasks[idx].name}:`, res.reason?.message || res.reason);
      }
    });

    // Deduplicate
    const seen = new Set();
    const articles = [];
    for (const item of collected) {
      const key = item.sourceUrl ? `${item.ratingPlatform || item.category}:${item.sourceUrl}` : item.title.toLowerCase();
      if (seen.has(key)) continue;
      seen.add(key);
      articles.push(item);
    }

    // Sort newest first
    articles.sort((a, b) => new Date(b.publishedAt).getTime() - new Date(a.publishedAt).getTime());

    // Translate and editorially polish every non-Arabic article into natural Arabic
    const trStats = await ensureAllArabic(articles);

    // Mark featured: newest gaming article with external image (never from reviews)
    const featuredIdx = articles.findIndex(
      (a) => a.category === 'gaming' && a.image && a.image.startsWith('http')
    );
    if (featuredIdx >= 0) {
      articles[featuredIdx].isFeatured = true;
    } else {
      const firstNewsIdx = articles.findIndex((a) => a.category !== 'reviews');
      if (firstNewsIdx >= 0) articles[firstNewsIdx].isFeatured = true;
    }

    // Mark breaking across news categories only (keep reviews completely separate)
    const breakingPerCat = {};
    let breakingTotal = 0;
    for (const art of articles) {
      if (art.category === 'reviews') continue;
      const count = breakingPerCat[art.category] || 0;
      if (count < 2 && breakingTotal < 12) {
        art.isBreaking = true;
        breakingPerCat[art.category] = count + 1;
        breakingTotal += 1;
      }
    }

    const outcome =
      sourcesOk === tasks.length ? 'success' : sourcesOk > 0 ? 'partial' : 'error';

    metric('news.refresh', 1, { outcome });
    metric('news.article_count', articles.length);
    metric('news.translated_count', trStats.translatedCount);
    metric('news.duration_ms', Math.round(performance.now() - startedAt));

    return Response.json(
      {
        updatedAt: new Date().toISOString(),
        refreshIntervalMs: 300000,
        sourcesOk,
        sourcesTotal: tasks.length,
        translationMode: trStats.mode,
        translatedCount: trStats.translatedCount,
        cachedTranslations: trStats.cachedHits,
        articles,
      },
      {
        status: 200,
        headers: {
          'Cache-Control': forceFresh
            ? 'no-store'
            : 'public, s-maxage=300, stale-while-revalidate=60',
          'Content-Type': 'application/json; charset=utf-8',
        },
      }
    );
  } catch (error) {
    console.error('[api/news] Unexpected error:', error);
    metric('news.refresh', 1, { outcome: 'error' });
    metric('news.duration_ms', Math.round(performance.now() - startedAt));

    return Response.json(
      {
        updatedAt: new Date().toISOString(),
        refreshIntervalMs: 300000,
        sourcesOk: 0,
        sourcesTotal: RSS_FEEDS.length + 5,
        articles: [],
        error: 'Failed to fetch live feeds',
      },
      {
        status: 500,
        headers: { 'Cache-Control': 'no-store' },
      }
    );
  }
}
