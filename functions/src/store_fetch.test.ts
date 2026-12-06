import assert from 'node:assert/strict';
import { test } from 'node:test';
import type { VerifiedPurchase } from './entitlements';
import { isNewerApplePurchase } from './store_fetch';

const now = Date.parse('2026-10-06T12:00:00Z');

function applePurchase(overrides: Partial<VerifiedPurchase> = {}): VerifiedPurchase {
  return {
    store: 'app_store',
    productId: 'field_guide_yearly',
    token: '1000',
    expiresAt: now + 86_400_000,
    revoked: false,
    signedDate: now,
    accountToken: null,
    environment: 'Production',
    subscription: true,
    ...overrides,
  };
}

test('isNewerApplePurchase prefers newer signedDate over expiry and revocation', () => {
  const olderRevoked = applePurchase({ signedDate: now - 1000, revoked: true, expiresAt: now + 200_000_000 });
  const newerActive = applePurchase({ signedDate: now, revoked: false, expiresAt: now + 100_000 });
  assert.equal(isNewerApplePurchase(newerActive, olderRevoked), true);
  assert.equal(isNewerApplePurchase(olderRevoked, newerActive), false);
});

test('isNewerApplePurchase prefers revoked over longer expiry when signedDate matches', () => {
  const revokedShort = applePurchase({ signedDate: now, revoked: true, expiresAt: now + 100_000 });
  const activeLong = applePurchase({ signedDate: now, revoked: false, expiresAt: now + 200_000_000 });
  assert.equal(isNewerApplePurchase(revokedShort, activeLong), true);
  assert.equal(isNewerApplePurchase(activeLong, revokedShort), false);

  const undatedRevoked = applePurchase({ signedDate: null, revoked: true, expiresAt: now + 100_000 });
  const undatedActive = applePurchase({ signedDate: null, revoked: false, expiresAt: now + 200_000_000 });
  assert.equal(isNewerApplePurchase(undatedRevoked, undatedActive), true);
  assert.equal(isNewerApplePurchase(undatedActive, undatedRevoked), false);
});

test('isNewerApplePurchase breaks ties on equal signedDate and revocation by expiry', () => {
  const shorter = applePurchase({ signedDate: now, revoked: false, expiresAt: now + 100_000 });
  const longer = applePurchase({ signedDate: now, revoked: false, expiresAt: now + 200_000 });
  assert.equal(isNewerApplePurchase(longer, shorter), true);
  assert.equal(isNewerApplePurchase(shorter, longer), false);
});
