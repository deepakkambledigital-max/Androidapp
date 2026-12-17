'use strict';

/**
 * Rohit Properties Cloud Functions (Firebase Functions v2, Node 20).
 *
 * Security model:
 * - Admin access comes only from the `admin: true` custom claim.
 * - The first admin claim can be bootstrapped ONLY by the authorised owner
 *   mobile number after Firebase Phone Auth verifies it on the server.
 * - Customers never receive the owner's contact number from any function.
 * - Topic notifications never include customer names, mobile numbers or messages.
 */

const { setGlobalOptions } = require('firebase-functions/v2');
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const logger = require('firebase-functions/logger');
const admin = require('firebase-admin');

admin.initializeApp();
const db = admin.firestore();
const { FieldValue } = admin.firestore;

// Mumbai region. The Flutter app uses FirebaseFunctions.instanceFor(region: 'asia-south1').
setGlobalOptions({ region: 'asia-south1', maxInstances: 10 });

// Private server-side constant. It is never returned to customers or logged.
const OWNER_PHONE_E164 = '+918390439957';

// App Check is enforced on every callable. Local debug builds must register
// the debug token printed in Logcat with Firebase Console -> App Check.
const CALL_OPTIONS = { enforceAppCheck: true };

const PROPERTY_TYPES = ['flat', 'bungalow', 'shop', 'office', 'warehouse', 'plot'];
const CATEGORIES = ['residential', 'commercial', 'plot'];
const FURNISHING = ['unfurnished', 'semi_furnished', 'furnished'];
const PARKING = ['none', 'open', 'covered', 'covered_and_open'];
const LISTING_ACTIONS = ['approve', 'reject', 'request_info', 'add_note'];

function adminOnly(request) {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'Mobile OTP login pahije.');
  }
  if (request.auth.token.admin !== true) {
    throw new HttpsError('permission-denied', 'Admin access nahi aahe.');
  }
  return request.auth.uid;
}

function cleanString(value, maxLength) {
  return typeof value === 'string' ? value.trim().slice(0, maxLength) : '';
}

function toInt(value) {
  const n = Number(value);
  return Number.isFinite(n) ? Math.trunc(n) : 0;
}

function toPositiveIntOrNull(value) {
  const n = toInt(value);
  return n > 0 ? n : null;
}

function toIntOrNull(value) {
  if (value === null || value === undefined || value === '') return null;
  const n = Number(value);
  return Number.isFinite(n) ? Math.trunc(n) : null;
}

function toCoordinate(value, min, max) {
  if (value === null || value === undefined || value === '') return null;
  const n = Number(value);
  if (!Number.isFinite(n) || n < min || n > max) return null;
  return n;
}

function sanitizeImages(value, max = 10) {
  if (!Array.isArray(value)) return [];
  return value
    .filter((url) => typeof url === 'string' && /^https:\/\//i.test(url.trim()))
    .map((url) => url.trim().slice(0, 600))
    .slice(0, max);
}

function sanitizeAmenities(value) {
  if (!Array.isArray(value)) return [];
  return value
    .filter((item) => typeof item === 'string')
    .map((item) => item.trim().slice(0, 40))
    .filter(Boolean)
    .slice(0, 25);
}

async function audit(actorUid, action, details = {}) {
  try {
    await db.collection('admin_audit').add({
      actorUid,
      action,
      details,
      createdAt: FieldValue.serverTimestamp(),
    });
  } catch (error) {
    logger.warn('Audit write failed', error);
  }
}

async function sendTopic(topic, title, body, data = {}) {
  try {
    const stringData = {};
    Object.entries(data).forEach(([key, value]) => {
      if (value !== undefined && value !== null) stringData[key] = String(value);
    });
    await admin.messaging().send({
      topic,
      notification: { title, body },
      data: stringData,
      android: { priority: 'high' },
    });
  } catch (error) {
    // Never log tokens, phone numbers or message bodies.
    logger.warn(`FCM topic send failed: ${topic}`, error);
  }
}

/** Builds a clean public property document from a customer listing. */
function sanitizeListingProperty(listing, images, propertyId, listingId) {
  const p = listing.propertyDetails && typeof listing.propertyDetails === 'object' ? listing.propertyDetails : {};
  const title = cleanString(p.title, 100);
  const price = toInt(p.price);
  const carpetArea = toInt(p.carpetArea);
  if (title.length < 5 || price <= 0 || carpetArea <= 0) {
    throw new HttpsError('failed-precondition', 'Listing chi property mahiti apurni aahe. Customer kade aajhi mahiti magaa.');
  }
  const rawCategory = CATEGORIES.includes(p.category) ? p.category : 'residential';
  const typeAllowed = p.propertyType && PROPERTY_TYPES.includes(p.propertyType) ? p.propertyType : 'flat';
  const type = CATEGORIES.includes(rawCategory) && PROPERTY_TYPES.includes(p.propertyType)
    ? p.propertyType
    : (rawCategory === 'plot' ? 'plot' : (rawCategory === 'commercial' ? 'shop' : 'flat'));
  const transactionType = p.transactionType === 'rent' ? 'rent' : 'buy';
  const region = p.region === 'PMC' || p.region === 'PCMC' ? p.region : 'PCMC';
  return {
    propertyId,
    title,
    description: cleanString(p.description, 1500),
    propertyType: typeAllowed === type ? type : type,
    category: rawCategory,
    transactionType,
    price,
    location: cleanString(p.location, 80) || 'Pune',
    region,
    address: cleanString(p.address, 250),
    latitude: toCoordinate(p.latitude, -90, 90),
    longitude: toCoordinate(p.longitude, -180, 180),
    bhk: rawCategory === 'plot' ? 0 : Math.max(0, Math.min(10, toInt(p.bhk))),
    carpetArea,
    builtUpArea: toPositiveIntOrNull(p.builtUpArea),
    floor: toIntOrNull(p.floor),
    totalFloors: toPositiveIntOrNull(p.totalFloors),
    facing: cleanString(p.facing, 30),
    furnishing: FURNISHING.includes(p.furnishing) ? p.furnishing : 'unfurnished',
    parking: PARKING.includes(p.parking) ? p.parking : 'none',
    amenities: sanitizeAmenities(p.amenities),
    possessionStatus: p.possessionStatus === 'under_construction' ? 'under_construction' : 'ready',
    projectName: cleanString(p.projectName, 80),
    images,
    mahaReraNumber: cleanString(p.mahaReraNumber, 30),
    verificationStatus: 'owner_submitted',
    isFeatured: false,
    availabilityStatus: 'available',
    createdBy: 'user_listing',
    ownerId: typeof listing.userId === 'string' ? listing.userId : '',
    sourceListingId: listingId,
  };
}

/**
 * First-admin bootstrap. Succeeds only when the verified Firebase Phone Auth
 * token belongs to the authorised owner number. Runs server-side only.
 */
exports.bootstrapAdmin = onCall(CALL_OPTIONS, async (request) => {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'Mobile OTP login pahije.');
  }
  const token = request.auth.token;
  const provider = token.firebase && token.firebase.sign_in_provider;
  if (provider !== 'phone' || token.phone_number !== OWNER_PHONE_E164) {
    throw new HttpsError('permission-denied', 'Ha number admin bootstrap sathi authorised nahi aahe.');
  }
  const user = await admin.auth().getUser(request.auth.uid);
  const claims = Object.assign({}, user.customClaims || {}, { admin: true });
  await admin.auth().setCustomUserClaims(user.uid, claims);
  await audit(user.uid, 'bootstrap_admin');
  return { admin: true };
});

/**
 * Admin review of a customer listing: approve (publishes a property), reject,
 * request more information, or save an internal note.
 */
exports.reviewUserListing = onCall(CALL_OPTIONS, async (request) => {
  const adminUid = adminOnly(request);
  const listingId = cleanString(request.data && request.data.listingId, 120);
  const action = cleanString(request.data && request.data.action, 20);
  const note = cleanString(request.data && request.data.note, 500);
  if (!listingId) throw new HttpsError('invalid-argument', 'Listing ID pahije.');
  if (!LISTING_ACTIONS.includes(action)) throw new HttpsError('invalid-argument', 'Action chook aahe.');

  const listingRef = db.collection('user_listings').doc(listingId);
  const listingSnap = await listingRef.get();
  if (!listingSnap.exists) throw new HttpsError('not-found', 'Listing sapadli nahi.');
  const listing = listingSnap.data() || {};
  const userId = typeof listing.userId === 'string' ? listing.userId : '';

  if (action === 'add_note') {
    await listingRef.update({ adminNotes: note, updatedAt: FieldValue.serverTimestamp() });
    await audit(adminUid, 'listing_add_note', { listingId });
    return { status: listing.status || 'pending', note };
  }

  if (action === 'reject' || action === 'request_info') {
    if (note.length < 3) throw new HttpsError('invalid-argument', 'Note kamit kami 3 akshare cha pahije.');
    const status = action === 'reject' ? 'rejected' : 'needs_info';
    const update = {
      status,
      adminNotes: note,
      reviewedAt: FieldValue.serverTimestamp(),
      reviewedBy: adminUid,
      updatedAt: FieldValue.serverTimestamp(),
    };
    if (action === 'reject') update.rejectionReason = note;
    await listingRef.update(update);
    if (userId) {
      if (action === 'reject') {
        await sendTopic(`user_${userId}`, 'Listing update', 'Tumchi listing approve zali nahi. Reason app madhil My Listings madhe paha.', { route: '/my-listings', listingId });
      } else {
        await sendTopic(`user_${userId}`, 'Listing babat aajhi mahiti pahije', note, { route: '/my-listings', listingId });
      }
    }
    await audit(adminUid, action === 'reject' ? 'listing_reject' : 'listing_request_info', { listingId });
    return { status };
  }

  // Approve: publish as a public property (idempotent for already-live listings).
  const images = sanitizeImages(listing.images, 5);
  if (images.length === 0) throw new HttpsError('failed-precondition', 'Listing madhe kunhi image nahi.');
  let propertyId = typeof listing.approvedPropertyId === 'string' ? listing.approvedPropertyId : '';
  if (listing.status === 'approved' && propertyId) {
    const existing = await db.collection('properties').doc(propertyId).get();
    if (existing.exists) {
      return { status: 'approved', propertyId, alreadyApproved: true };
    }
  }
  const propertyRef = propertyId ? db.collection('properties').doc(propertyId) : db.collection('properties').doc();
  propertyId = propertyRef.id;
  const property = sanitizeListingProperty(listing, images, propertyId, listingId);
  const batch = db.batch();
  batch.set(propertyRef, Object.assign({}, property, {
    createdAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
  }));
  batch.update(listingRef, {
    status: 'approved',
    approvedPropertyId: propertyId,
    rejectionReason: '',
    adminNotes: note || cleanString(listing.adminNotes, 500),
    reviewedAt: FieldValue.serverTimestamp(),
    reviewedBy: adminUid,
    updatedAt: FieldValue.serverTimestamp(),
  });
  await batch.commit();

  if (userId) {
    await sendTopic(userId ? `user_${userId}` : 'announcements', 'Tumchi listing approve zali!', 'Tumchi property Rohit Properties app var live zali aahe.', {
      route: `/property/${propertyId}`,
      propertyId,
      listingId,
    });
  }
  await audit(adminUid, 'listing_approve', { listingId, propertyId });
  return { status: 'approved', propertyId };
});

/** Admin broadcast to all customers subscribed to the announcements topic. */
exports.sendBroadcastNotification = onCall(CALL_OPTIONS, async (request) => {
  const adminUid = adminOnly(request);
  const title = cleanString(request.data && request.data.title, 60);
  const body = cleanString(request.data && request.data.body, 240);
  if (title.length < 3) throw new HttpsError('invalid-argument', 'Title kamit kami 3 akshare cha pahije.');
  if (body.length < 5) throw new HttpsError('invalid-argument', 'Message kamit kami 5 akshare cha pahije.');
  const configSnap = await db.doc('app_settings/app_config').get();
  const config = configSnap.exists ? configSnap.data() : {};
  if (config.notificationSettings && config.notificationSettings.announcements === false) {
    throw new HttpsError('failed-precondition', 'Announcement notifications App Settings madhe band aahet.');
  }
  try {
    await admin.messaging().send({
      topic: 'announcements',
      notification: { title, body },
      data: { route: '/notifications' },
      android: { priority: 'high' },
    });
  } catch (error) {
    logger.error('Broadcast send failed', error);
    throw new HttpsError('internal', 'Notification pathavla gela nahi. Thodi vel nantar try kara.');
  }
  await audit(adminUid, 'send_broadcast', { titleLength: title.length });
  return { sent: true };
});

/** Customer account deletion request, processed by the admin later. */
exports.requestAccountDeletion = onCall(CALL_OPTIONS, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Mobile OTP login pahije.');
  const uid = request.auth.uid;
  const phone = typeof request.auth.token.phone_number === 'string' ? request.auth.token.phone_number : '';
  await db.collection('deletion_requests').doc(uid).set({
    userId: uid,
    phoneNumber: phone,
    status: 'pending',
    requestedAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
  }, { merge: true });
  await audit(uid, 'account_deletion_requested');
  return { requested: true };
});

/** Notifies customers when a new available property is published. */
exports.onPropertyCreated = onDocumentCreated('properties/{propertyId}', async (event) => {
  const data = event.data ? event.data.data() : null;
  if (!data || data.availabilityStatus !== 'available') return;
  const configSnap = await db.doc('app_settings/app_config').get();
  const config = configSnap.exists ? configSnap.data() : {};
  if (config.notificationSettings && config.notificationSettings.newProperties === false) return;
  const title = cleanString(data.title, 80) || 'Navi property';
  const location = cleanString(data.location, 50);
  const region = cleanString(data.region, 10);
  const place = [location, region].filter(Boolean).join(', ');
  const body = place ? `${place} madhe navi property add zali aahe.` : 'Navi property add zali aahe.';
  await sendTopic('new_properties', 'Navi property add zali!', `${title} · ${body}`.slice(0, 180), {
    propertyId: event.params.propertyId,
    route: `/property/${event.params.propertyId}`,
  });
});

/** Admin alert for new enquiries. Contains no customer PII. */
exports.onLeadCreated = onDocumentCreated('leads/{leadId}', async (event) => {
  const data = event.data ? event.data.data() : null;
  if (!data) return;
  await sendTopic('admin_alerts', 'Navi enquiry aali', 'Admin panel madhil Leads madhe navi enquiry paha.', {
    route: '/admin/leads',
    leadId: event.params.leadId,
  });
});

/** Admin alert for new customer listings awaiting review. */
exports.onUserListingCreated = onDocumentCreated('user_listings/{listingId}', async (event) => {
  await sendTopic('admin_alerts', 'Navi listing review sathi aali', 'User Listings madhe navi listing approve kiva reject kara.', {
    route: '/admin/listings',
    listingId: event.params.listingId,
  });
});

/** Admin alert for account deletion requests. */
exports.onDeletionRequestCreated = onDocumentCreated('deletion_requests/{uid}', async (event) => {
  await sendTopic('admin_alerts', 'Account deletion request', 'Customer ne account deletion request pathavli aahe.', {
    route: '/admin',
  });
});
