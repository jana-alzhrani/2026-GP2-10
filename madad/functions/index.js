const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const { defineSecret } = require('firebase-functions/params');
const admin = require('firebase-admin');

admin.initializeApp();

const GEMINI_API_KEY = defineSecret('GEMINI_API_KEY');
const RECOMMENDER_SECRET = defineSecret('RECOMMENDER_SECRET');

const GEMINI_URL =
    'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent';
const RECOMMENDER_URL = 'https://madad-recommender-1066829548492.europe-west1.run.app';

const ITEM_TYPES = [
    'shirt', 't-shirt', 'sweater', 'pants', 'skirt', 'dress', 'jacket', 'coat', 'thobe',
    'shemagh', 'abaya', 'shoe', 'bag', 'hat', 'shawl', 'glasses', 'watch', 'belt', 'gloves',
];

const COUNTED_DONATION_STATUSES = ['published', 'available', 'delivered'];
const BENEFICIARY_ROLES = ['beneficiary', 'مستفيد'];

exports.changeCourierPhone = onCall({ region: 'europe-west1' }, async (request) => {
    const callerUid = request.auth && request.auth.uid;
    if (!callerUid) {
        throw new HttpsError('unauthenticated', 'Sign in first.');
    }

    const db = admin.firestore();

    const caller = await db.collection('Users').doc(callerUid).get();
    if (!caller.exists || caller.get('role') !== 'admin') {
        throw new HttpsError('permission-denied', 'Admins only.');
    }

    const data = request.data || {};
    const userId = data.userId;
    const phone = data.phone;

    if (typeof userId !== 'string' || userId.length === 0) {
        throw new HttpsError('invalid-argument', 'Missing userId.');
    }

    if (typeof phone !== 'string' || !/^05\d{8}$/.test(phone)) {
        throw new HttpsError('invalid-argument', 'Invalid phone.');
    }

    const userRef = db.collection('Users').doc(userId);
    const user = await userRef.get();
    if (!user.exists || user.get('role') !== 'courier') {
        throw new HttpsError('not-found', 'Courier not found.');
    }

    const international = '+966' + phone.substring(1);

    const [localMatch, intlMatch, invite] = await Promise.all([
        db.collection('Users').where('phone', '==', phone).limit(2).get(),
        db.collection('Users').where('phone', '==', international).limit(2).get(),
        db.collection('couriers').doc(phone).get(),
    ]);

    const usedByOther = [...localMatch.docs, ...intlMatch.docs].some((d) => d.id !== userId);
    if (usedByOther || invite.exists) {
        throw new HttpsError('already-exists', 'Phone already in use.');
    }

    try {
        await admin.auth().updateUser(userId, { phoneNumber: international });
    } catch (e) {
        if (e.code === 'auth/phone-number-already-exists') {
            throw new HttpsError('already-exists', 'Phone already in use.');
        }
        if (e.code === 'auth/user-not-found') {
            throw new HttpsError('failed-precondition', 'Courier has no login account.');
        }
        throw new HttpsError('internal', 'Could not update phone.');
    }

    await userRef.update({ phone });

    return { ok: true };
});

async function recalculatePublicStats() {
    const db = admin.firestore();

    const [donations, beneficiaries, deliveredItems] = await Promise.all([
        db
            .collection('donations')
            .where('status', 'in', COUNTED_DONATION_STATUSES)
            .select('donorId', 'donorID', 'userId')
            .get(),
        db.collection('Users').where('role', 'in', BENEFICIARY_ROLES).count().get(),
        db.collection('items').where('status', '==', 'delivered').count().get(),
    ]);

    const donorIds = new Set();

    donations.forEach((doc) => {
        const data = doc.data();
        const donorId = String(data.donorId ?? data.donorID ?? data.userId ?? '').trim();
        if (donorId) donorIds.add(donorId);
    });

    await db.collection('stats').doc('public').set({
        donorsCount: donorIds.size,
        clothingCount: deliveredItems.data().count,
        familiesCount: beneficiaries.data().count,
    });
}

exports.updatePublicStats = onSchedule(
    { schedule: 'every 60 minutes', region: 'europe-west1', timeZone: 'Asia/Riyadh' },
    async () => {
        await recalculatePublicStats();
    },
);

exports.refreshPublicStats = onCall({ region: 'europe-west1' }, async (request) => {
    if (!request.auth) {
        throw new HttpsError('unauthenticated', 'Sign in first.');
    }

    await recalculatePublicStats();

    return { ok: true };
});

const IMAGE_PROMPT = `Check the image.

Type notes (group similar items, do not split): Shirt = button or collared top (shirt, blouse, polo); T-Shirt = t-shirt, tank top or simple jersey top; Sweater = warm top (sweater, hoodie, cardigan, sweatshirt); Pants = any bottoms (pants, jeans, shorts, leggings); Dress = dress, jalabiya, jumpsuit, romper or baby onesie; Jacket = light jacket, blazer or vest; Coat = heavy winter coat; Thobe = Saudi/Gulf men's long robe (also bisht); Shemagh = men's Gulf head cloth (shemagh/ghutra); Abaya = women's long cloak (a tarha/hijab/headscarf also counts as Abaya); Sleepwear = use the closest type (T-Shirt or Pants); Shawl = shawl or neck/winter scarf (not a hijab); Glasses = sunglasses or eyeglasses; Watch = wrist watch; Belt = belt; Gloves = gloves or mittens; Bag = any bag (handbag, backpack, school bag, clutch, tote, crossbody, wallet); Skirt = skirt; Hat = hat or cap; Shoe = any footwear (shoes, sandals, slippers, boots).

If it is NOT a valid item from the type list above, answer only:
{"valid": false}

Reject if:
- the photo is so dark that the item cannot be recognized (black or dark-colored items on a dark background are fine)
- so blurry that the item cannot be recognized
- not one of the types in the list

If it is valid, answer only with JSON (no extra text) in this format:
{
  "valid": true,
  "type": "Shirt | T-Shirt | Sweater | Pants | Skirt | Dress | Jacket | Coat | Thobe | Shemagh | Abaya | Shoe | Bag | Hat | Shawl | Glasses | Watch | Belt | Gloves",
  "shortDescription": "short English product title like an online fashion store, 3-10 words: color + material/pattern + style + item (e.g. 'Light blue cotton long sleeve button shirt')"
}`;

function parseJsonFromText(text) {
    const start = text.indexOf('{');
    const end = text.lastIndexOf('}');
    if (start === -1 || end <= start) return null;
    try {
        return JSON.parse(text.substring(start, end + 1));
    } catch (_) {
        return null;
    }
}

exports.checkItemImage = onCall(
    { region: 'europe-west1', secrets: [GEMINI_API_KEY], timeoutSeconds: 60 },
    async (request) => {
        if (!request.auth) {
            throw new HttpsError('unauthenticated', 'Sign in first.');
        }

        const data = request.data || {};
        const image = data.image;

        if (typeof image !== 'string' || image.length === 0) {
            throw new HttpsError('invalid-argument', 'Missing image.');
        }

        if (image.length > 8000000) {
            throw new HttpsError('invalid-argument', 'Image too large.');
        }

        const mimeType = ['image/jpeg', 'image/png', 'image/webp'].includes(data.mimeType)
            ? data.mimeType
            : 'image/jpeg';

        const response = await fetch(GEMINI_URL, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
                'x-goog-api-key': GEMINI_API_KEY.value(),
            },
            body: JSON.stringify({
                contents: [
                    {
                        parts: [
                            { text: IMAGE_PROMPT },
                            { inline_data: { mime_type: mimeType, data: image } },
                        ],
                    },
                ],
            }),
            signal: AbortSignal.timeout(50000),
        });

        if (!response.ok) {
            throw new HttpsError('unavailable', 'Image check failed.');
        }

        const body = await response.json();
        const text = String(body?.candidates?.[0]?.content?.parts?.[0]?.text ?? '');
        const parsed = parseJsonFromText(text);
        const type = String(parsed?.type ?? '').trim().toLowerCase();

        if (!parsed || parsed.valid !== true || !ITEM_TYPES.includes(type)) {
            return { valid: false };
        }

        return {
            valid: true,
            type,
            shortDescription: String(parsed.shortDescription ?? '').trim().slice(0, 200),
        };
    },
);

exports.embedItem = onCall(
    { region: 'europe-west1', secrets: [RECOMMENDER_SECRET], timeoutSeconds: 120 },
    async (request) => {
        if (!request.auth) {
            throw new HttpsError('unauthenticated', 'Sign in first.');
        }

        const data = request.data || {};
        const itemId = data.itemId;

        if (typeof itemId !== 'string' || itemId.length === 0) {
            throw new HttpsError('invalid-argument', 'Missing itemId.');
        }

        const itemRef = admin.firestore().collection('items').doc(itemId);
        const item = await itemRef.get();

        if (!item.exists) {
            throw new HttpsError('not-found', 'Item not found.');
        }

        const force = data.force === true && item.get('donorId') === request.auth.uid;
        const existing = item.get('embedding');

        if (!force && Array.isArray(existing) && existing.length > 0) {
            return { embedding: existing };
        }

        const imageUrl = String(item.get('imageUrl') ?? '');
        if (!imageUrl) {
            throw new HttpsError('failed-precondition', 'Item has no image.');
        }

        const response = await fetch(`${RECOMMENDER_URL}/embed`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
                'x-app-secret': RECOMMENDER_SECRET.value(),
            },
            body: JSON.stringify({
                imageUrl,
                description: String(item.get('description') ?? ''),
            }),
            signal: AbortSignal.timeout(100000),
        });

        if (!response.ok) {
            throw new HttpsError('unavailable', 'Embedding failed.');
        }

        const body = await response.json();
        const embedding = body?.embedding;

        if (!Array.isArray(embedding) || embedding.length === 0) {
            throw new HttpsError('internal', 'No embedding returned.');
        }

        await itemRef.update({ embedding });

        return { embedding };
    },
);
