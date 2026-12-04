import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  setDoc,
  updateDoc,
} from 'firebase/firestore';

const projectId = 'demo-clothify';
const imageUrl =
  'https://res.cloudinary.com/i3tsmkmq/image/upload/v1/test-shirt.png';
const validClothing = {
  imageUrl,
  title: 'T-shirt test',
  category: 'Haut',
  size: 'M',
  brand: 'Clothify',
  price: 49,
};

let testEnvironment;

before(async () => {
  if (!process.env.FIRESTORE_EMULATOR_HOST) {
    throw new Error(
      'Run these tests through the Firebase Firestore emulator launcher.',
    );
  }

  testEnvironment = await initializeTestEnvironment({
    projectId,
    firestore: {
      rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'),
    },
  });
});

after(async () => {
  if (testEnvironment) {
    await testEnvironment.cleanup();
  }
});

beforeEach(async () => {
  await testEnvironment.clearFirestore();
  await testEnvironment.withSecurityRulesDisabled(async (context) => {
    const firestore = context.firestore();
    await Promise.all([
      setDoc(doc(firestore, 'users/alice'), {}),
      setDoc(doc(firestore, 'users/bob'), {}),
      setDoc(doc(firestore, 'clothes/existing'), validClothing),
    ]);
  });
});

function firestoreFor(uid) {
  return testEnvironment.authenticatedContext(uid).firestore();
}

test('clothing creation requires a profile and accepts Clothify image URLs', async () => {
  await assertSucceeds(
    setDoc(doc(firestoreFor('alice'), 'clothes/created'), validClothing),
  );
  await assertFails(
    setDoc(
      doc(testEnvironment.unauthenticatedContext().firestore(), 'clothes/anon'),
      validClothing,
    ),
  );
  await assertFails(
    setDoc(
      doc(firestoreFor('missing-profile'), 'clothes/no-profile'),
      validClothing,
    ),
  );
});

test('clothing creation rejects invalid fields and non-Clothify image URLs', async () => {
  const { price, ...missingPrice } = validClothing;
  const invalidDocuments = [
    ['missing field', missingPrice],
    ['extra field', { ...validClothing, owner: 'alice' }],
    ['wrong cloud', {
      ...validClothing,
      imageUrl:
        'https://res.cloudinary.com/another-cloud/image/upload/test-shirt.png',
    }],
    ['lookalike cloud', {
      ...validClothing,
      imageUrl:
        'https://res.cloudinary.com/i3tsmkmq.evil/image/upload/test-shirt.png',
    }],
    ['non-HTTPS URL', {
      ...validClothing,
      imageUrl:
        'http://res.cloudinary.com/i3tsmkmq/image/upload/test-shirt.png',
    }],
    ['query string', {
      ...validClothing,
      imageUrl: `${imageUrl}?download=1`,
    }],
    ['blank title', { ...validClothing, title: ' \t ' }],
    ['blank brand', { ...validClothing, brand: ' \n ' }],
    ['unknown category', { ...validClothing, category: 'Accessoire' }],
    ['incompatible size', { ...validClothing, category: 'Haut', size: '40' }],
    ['zero price', { ...validClothing, price: 0 }],
    ['negative price', { ...validClothing, price: -1 }],
    ['fractional price', { ...validClothing, price: 1.5 }],
    ['string price', { ...validClothing, price: '49' }],
  ];

  const firestore = firestoreFor('alice');
  for (const [index, [caseName, data]] of invalidDocuments.entries()) {
    await assertFails(
      setDoc(doc(firestore, `clothes/invalid-${index}`), data),
      `Expected rejection for ${caseName}`,
    );
  }
});

test('positive integer prices and category-specific sizes are accepted', async () => {
  const supportedCategorySizes = [
    ['Haut', 'XS'],
    ['Veste', 'XXL'],
    ['Pantalon', '34'],
    ['Short', '48'],
    ['Robe', '40'],
    ['Jupe', '46'],
  ];
  const firestore = firestoreFor('alice');

  for (const [index, [category, size]] of supportedCategorySizes.entries()) {
    await assertSucceeds(
      setDoc(doc(firestore, `clothes/category-${index}`), {
        ...validClothing,
        category,
        size,
        price: 1,
      }),
    );
  }
});

test('clothing documents cannot be updated or deleted by clients', async () => {
  const firestore = firestoreFor('alice');
  const existingClothing = doc(firestore, 'clothes/existing');

  await assertFails(updateDoc(existingClothing, { title: 'Changed' }));
  await assertFails(deleteDoc(existingClothing));
});

test('cart access is isolated by user and owner operations remain available', async () => {
  const aliceFirestore = firestoreFor('alice');
  const bobFirestore = firestoreFor('bob');
  const aliceCart = doc(aliceFirestore, 'users/alice/cartItems/item');
  const bobCart = doc(bobFirestore, 'users/bob/cartItems/item');

  await assertSucceeds(setDoc(aliceCart, { clothingId: 'existing' }));
  await assertSucceeds(setDoc(bobCart, { clothingId: 'existing' }));
  await assertSucceeds(getDoc(aliceCart));
  await assertSucceeds(getDocs(collection(aliceFirestore, 'users/alice/cartItems')));
  await assertSucceeds(deleteDoc(aliceCart));

  const bobReadingAliceCart = doc(bobFirestore, 'users/alice/cartItems/item');
  const bobWritingAliceCart = doc(
    bobFirestore,
    'users/alice/cartItems/forbidden',
  );
  await assertFails(getDoc(bobReadingAliceCart));
  await assertFails(
    getDocs(collection(bobFirestore, 'users/alice/cartItems')),
  );
  await assertFails(
    setDoc(bobWritingAliceCart, { clothingId: 'existing' }),
  );
  await assertFails(deleteDoc(bobReadingAliceCart));
  await assertFails(
    updateDoc(bobCart, { clothingId: 'another-clothing' }),
  );
});
