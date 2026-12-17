'use strict';

/**
 * Sample data seeder for Rohit Properties.
 *
 * Usage (from the functions/ folder, after `npm install`):
 *   FIREBASE_PROJECT_ID=your-project-id STORAGE_BUCKET=your-project-id.firebasestorage.app node seed.js
 *
 * Authentication: uses GOOGLE_APPLICATION_CREDENTIALS pointing to a Firebase
 * service account JSON key, or `gcloud auth application-default login`.
 * For local emulators set FIRESTORE_EMULATOR_HOST (and STORAGE_EMULATOR_HOST)
 * and pass FIREBASE_PROJECT_ID=demo-rohit.
 *
 * The script uploads the 4 sample photos from seed_assets/ and writes sample
 * properties, banners and app_settings/app_config. It never writes API keys,
 * contact numbers or user data.
 */

const path = require('path');
const fs = require('fs');
const admin = require('firebase-admin');

const projectId = process.env.FIREBASE_PROJECT_ID || process.env.GCLOUD_PROJECT || '';
if (!projectId) {
  console.error('FIREBASE_PROJECT_ID (or GCLOUD_PROJECT) env var pahije.');
  process.exit(1);
}
const bucketName = process.env.STORAGE_BUCKET || `${projectId}.firebasestorage.app`;

admin.initializeApp({
  credential: admin.credential.applicationDefault(),
  projectId,
  storageBucket: bucketName,
});
const db = admin.firestore();
const bucket = admin.storage().bucket(bucketName);
const { FieldValue } = admin.firestore;

async function uploadSeedImage(fileName) {
  const localPath = path.join(__dirname, 'seed_assets', fileName);
  if (!fs.existsSync(localPath)) {
    throw new Error(`Seed image sapadli nahi: ${localPath}`);
  }
  const destination = `properties/seed_assets/${fileName}`;
  await bucket.upload(localPath, {
    destination,
    metadata: {
      contentType: 'image/png',
      cacheControl: 'public, max-age=31536000',
    },
  });
  // Public read is allowed by Storage rules for properties/**. This URL works
  // without a download token, so the app can cache and show it.
  return `https://firebasestorage.googleapis.com/v0/b/${bucketName}/o/${encodeURIComponent(destination)}?alt=media`;
}

function buildProperties(img) {
  const base = {
    latitude: null,
    longitude: null,
    projectName: '',
    mahaReraNumber: '',
    createdBy: 'seed',
    ownerId: '',
    sourceListingId: '',
  };
  const list = [
    {
      propertyId: 'seed_wakad_3bhk',
      title: '3 BHK Premium Flat in Wakad',
      description: 'Bright 3 BHK flat in a gated society on Datta Mandir Road, Wakad. East-facing with covered parking, lift, 24x7 security and power backup. Close to schools, hospitals and Wakad bridge.',
      propertyType: 'flat', category: 'residential', transactionType: 'buy', price: 8500000,
      location: 'Wakad', region: 'PCMC', address: 'Datta Mandir Road, Wakad, Pimpri-Chinchwad, Pune',
      bhk: 3, carpetArea: 1150, builtUpArea: 1380, floor: 5, totalFloors: 12, facing: 'East',
      furnishing: 'semi_furnished', parking: 'covered',
      amenities: ['Lift', 'Covered Parking', '24x7 Security', 'Power Backup', 'Gym', 'Kids Play Area', 'Gated Society'],
      possessionStatus: 'ready', images: [img.hero, img.villa1],
      mahaReraNumber: 'P52100012345', verificationStatus: 'rera_registered', isFeatured: true,
      availabilityStatus: 'available',
    },
    {
      propertyId: 'seed_hinjewadi_2bhk',
      title: '2 BHK Smart Home in Hinjewadi Phase 1',
      description: 'Well-planned 2 BHK flat near Hinjewadi Phase 1 IT park. Ideal for working professionals. Modular kitchen, covered parking and quick access to Mumbai-Bengaluru highway.',
      propertyType: 'flat', category: 'residential', transactionType: 'buy', price: 6200000,
      location: 'Hinjewadi', region: 'PCMC', address: 'Phase 1, Hinjewadi, Pimpri-Chinchwad, Pune',
      bhk: 2, carpetArea: 820, builtUpArea: 995, floor: 3, totalFloors: 11, facing: 'North-East',
      furnishing: 'semi_furnished', parking: 'covered',
      amenities: ['Lift', 'Covered Parking', '24x7 Security', 'Power Backup', 'Garden / Park', 'CCTV'],
      possessionStatus: 'ready', images: [img.tour, img.villa2],
      mahaReraNumber: '', verificationStatus: 'agent_verified', isFeatured: true,
      availabilityStatus: 'available',
    },
    {
      propertyId: 'seed_baner_4bhk',
      title: '4 BHK Luxury Bungalow in Baner',
      description: 'Spacious 4 BHK bungalow with private garden and two-car parking in a prime Baner locality. Documents reviewed by the Rohit Properties team. Great option for a large family.',
      propertyType: 'bungalow', category: 'residential', transactionType: 'buy', price: 32500000,
      location: 'Baner', region: 'PMC', address: 'Baner Road, Baner, Pune, Maharashtra',
      bhk: 4, carpetArea: 2650, builtUpArea: 3200, floor: 0, totalFloors: 2, facing: 'West',
      furnishing: 'unfurnished', parking: 'covered_and_open',
      amenities: ['Covered Parking', '24x7 Security', 'Power Backup', 'Garden / Park', 'CCTV', 'Water Supply'],
      possessionStatus: 'ready', images: [img.villa2, img.hero],
      mahaReraNumber: '', verificationStatus: 'documents_reviewed', isFeatured: true,
      availabilityStatus: 'available',
    },
    {
      propertyId: 'seed_kharadi_office',
      title: 'Ready Office Space in Kharadi',
      description: 'Ready-to-move office space in a reputed commercial building in Kharadi. Suitable for IT, consulting and startup teams. Lift, security and visitor parking available.',
      propertyType: 'office', category: 'commercial', transactionType: 'rent', price: 85000,
      location: 'Kharadi', region: 'PMC', address: 'EON Free Zone Road, Kharadi, Pune',
      bhk: 0, carpetArea: 1450, builtUpArea: 1600, floor: 4, totalFloors: 9, facing: 'North',
      furnishing: 'semi_furnished', parking: 'covered',
      amenities: ['Lift', 'Covered Parking', '24x7 Security', 'Power Backup', 'CCTV', 'Fire Safety'],
      possessionStatus: 'ready', images: [img.tour],
      mahaReraNumber: '', verificationStatus: 'agent_verified', isFeatured: false,
      availabilityStatus: 'available',
    },
    {
      propertyId: 'seed_punawale_shop',
      title: 'High-Visibility Shop in Punawale',
      description: 'Ground-floor shop on the main Punawale road with good frontage. Suitable for retail, bakery, clinic or salon. Listing submitted by owner; details to be verified before booking.',
      propertyType: 'shop', category: 'commercial', transactionType: 'rent', price: 42000,
      location: 'Punawale', region: 'PCMC', address: 'Main Road, Punawale, Pimpri-Chinchwad, Pune',
      bhk: 0, carpetArea: 550, builtUpArea: 610, floor: 0, totalFloors: 6, facing: 'East',
      furnishing: 'unfurnished', parking: 'open',
      amenities: ['Power Backup', 'Water Supply', 'Visitor Parking'],
      possessionStatus: 'ready', images: [img.hero],
      mahaReraNumber: '', verificationStatus: 'owner_submitted', isFeatured: false,
      availabilityStatus: 'available',
    },
    {
      propertyId: 'seed_ravet_plot',
      title: 'Clear-Title Residential Plot in Ravet',
      description: 'NA residential plot in a developing Ravet pocket with 40 ft internal road access. Good for self-use bungalow or small residential project. MahaRERA registered layout.',
      propertyType: 'plot', category: 'plot', transactionType: 'buy', price: 9500000,
      location: 'Ravet', region: 'PCMC', address: 'Ravet BRT Road, Ravet, Pimpri-Chinchwad, Pune',
      bhk: 0, carpetArea: 2400, builtUpArea: null, floor: null, totalFloors: null, facing: 'North',
      furnishing: 'unfurnished', parking: 'none',
      amenities: ['Gated Society', 'Water Supply'],
      possessionStatus: 'ready', images: [img.villa1],
      mahaReraNumber: 'P52100023456', verificationStatus: 'rera_registered', isFeatured: false,
      availabilityStatus: 'available',
    },
    {
      propertyId: 'seed_aundh_2bhk_rent',
      title: '2 BHK Furnished Flat for Rent in Aundh',
      description: 'Fully furnished 2 BHK flat in Aundh with ACs, wardrobes, sofa and dining set. Family or working professionals preferred. Close to Aundh market and ITI Road.',
      propertyType: 'flat', category: 'residential', transactionType: 'rent', price: 38000,
      location: 'Aundh', region: 'PMC', address: 'ITI Road, Aundh, Pune',
      bhk: 2, carpetArea: 980, builtUpArea: 1120, floor: 2, totalFloors: 7, facing: 'South',
      furnishing: 'furnished', parking: 'covered',
      amenities: ['Lift', 'Covered Parking', '24x7 Security', 'Power Backup', 'Gym'],
      possessionStatus: 'ready', images: [img.villa1, img.tour],
      mahaReraNumber: '', verificationStatus: 'agent_verified', isFeatured: false,
      availabilityStatus: 'available',
    },
    {
      propertyId: 'seed_hadapsar_3bhk',
      title: '3 BHK Spacious Flat in Hadapsar',
      description: 'Spacious 3 BHK flat with large living room and balcony in a family-friendly Hadapsar society. Easy access to Magarpatta, SP Infocity and Solapur Road.',
      propertyType: 'flat', category: 'residential', transactionType: 'buy', price: 10500000,
      location: 'Hadapsar', region: 'PMC', address: 'Sasane Nagar, Hadapsar, Pune',
      bhk: 3, carpetArea: 1320, builtUpArea: 1560, floor: 6, totalFloors: 13, facing: 'North-West',
      furnishing: 'unfurnished', parking: 'covered',
      amenities: ['Lift', 'Covered Parking', '24x7 Security', 'Power Backup', 'Clubhouse', 'Garden / Park', 'Kids Play Area'],
      possessionStatus: 'ready', images: [img.hero, img.villa2],
      mahaReraNumber: '', verificationStatus: 'documents_reviewed', isFeatured: false,
      availabilityStatus: 'available',
    },
  ];
  return list.map((p) => Object.assign({}, base, p));
}

function defaultConfig() {
  const locations = [
    ['Wakad', 'PCMC'], ['Hinjewadi', 'PCMC'], ['Pimpri', 'PCMC'], ['Chinchwad', 'PCMC'], ['Moshi', 'PCMC'],
    ['Ravet', 'PCMC'], ['Punawale', 'PCMC'], ['Tathawade', 'PCMC'], ['Akurdi', 'PCMC'], ['Nigdi', 'PCMC'],
    ['Pimple Saudagar', 'PCMC'], ['Pimple Nilakh', 'PCMC'], ['Bhosari', 'PCMC'], ['Chikhali', 'PCMC'],
    ['Charholi', 'PCMC'], ['Dudulgaon', 'PCMC'],
    ['Baner', 'PMC'], ['Balewadi', 'PMC'], ['Aundh', 'PMC'], ['Bavdhan', 'PMC'], ['Kothrud', 'PMC'],
    ['Hadapsar', 'PMC'], ['Wagholi', 'PMC'], ['Kharadi', 'PMC'], ['Viman Nagar', 'PMC'], ['Magarpatta', 'PMC'],
  ].map(([name, region]) => ({ name, region }));
  return {
    supportedLocations: locations,
    propertyCategories: [
      { id: 'residential', label: 'Residential', active: true },
      { id: 'commercial', label: 'Commercial', active: true },
      { id: 'plot', label: 'Plot & Land', active: true },
    ],
    budgetOptions: [2000000, 4000000, 6000000, 8000000, 10000000, 15000000, 20000000],
    stampDutyPercent: 6.0,
    registrationPercent: 1.0,
    gstPercent: 5.0,
    notificationSettings: { newProperties: true, announcements: true },
    playStoreUrl: '',
    updatedAt: FieldValue.serverTimestamp(),
  };
}

async function main() {
  console.log(`Seeding project ${projectId} (bucket ${bucketName})…`);
  const img = {};
  for (const key of ['hero', 'tour', 'villa1', 'villa2']) {
    img[key] = await uploadSeedImage(`${key}.png`);
    console.log(`Uploaded seed image: ${key}.png`);
  }

  const properties = buildProperties(img);
  const batch = db.batch();
  for (const p of properties) {
    batch.set(db.collection('properties').doc(p.propertyId), Object.assign({}, p, {
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    }));
  }

  batch.set(db.collection('banners').doc('seed_buy_home'), {
    bannerId: 'seed_buy_home',
    title: 'Buy Your Dream Home in PMC & PCMC',
    subtitle: 'Explore verified flats, bungalows and plots across Pune and Pimpri-Chinchwad.',
    imageUrl: img.hero,
    actionType: 'search',
    actionTarget: 'buy',
    isActive: true,
    sortOrder: 0,
    theme: 'navy',
    updatedAt: FieldValue.serverTimestamp(),
  });
  batch.set(db.collection('banners').doc('seed_commercial'), {
    bannerId: 'seed_commercial',
    title: 'Commercial Spaces for Your Business',
    subtitle: 'Shops, offices and warehouses in high-growth localities.',
    imageUrl: img.tour,
    actionType: 'search',
    actionTarget: 'shops',
    isActive: true,
    sortOrder: 1,
    theme: 'gold',
    updatedAt: FieldValue.serverTimestamp(),
  });
  batch.set(db.collection('app_settings').doc('app_config'), defaultConfig());
  await batch.commit();

  console.log(`Seed complete: ${properties.length} properties, 2 banners, app_config.`);
  console.log('Next: login in the app with the owner mobile number to bootstrap the admin claim.');
  process.exit(0);
}

main().catch((error) => {
  console.error('Seed failed:', error);
  process.exit(1);
});
