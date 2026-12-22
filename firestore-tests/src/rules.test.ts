// Testy reguł Firestore na emulatorze: `npm test` w firestore-tests (wymaga Javy).
import { readFileSync } from "node:fs";
import { after, before, beforeEach, test } from "node:test";

import {
  RulesTestEnvironment,
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from "@firebase/rules-unit-testing";
import {
  addDoc,
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  serverTimestamp,
  setDoc,
  updateDoc,
  writeBatch,
} from "firebase/firestore";

let env: RulesTestEnvironment;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-icerolls",
    firestore: { rules: readFileSync(`${__dirname}/../../firestore.rules`, "utf8"), host: "127.0.0.1", port: 8080 },
  });
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "admins/szefowa@gmail.com"), { role: "owner" });
    await setDoc(doc(db, "admins/obsluga@gmail.com"), { role: "staff" });
    await setDoc(doc(db, "menuItems/gofr"), { categoryId: "waffles", name: { pl: "Gofr", en: "Waffle" }, prices: [], active: true });
    await setDoc(doc(db, "users/ala"), { displayName: "Ala", marketingConsent: false, stamps: 3, rewardsRedeemed: 0 });
    await setDoc(doc(db, "users/pelna"), { displayName: "Ewa", marketingConsent: false, stamps: 10, rewardsRedeemed: 1 });
  });
});

after(async () => {
  await env?.cleanup();
});

const guest = () => env.unauthenticatedContext().firestore();
const customer = (uid = "ala") => env.authenticatedContext(uid, { email: `${uid}@example.com`, email_verified: true }).firestore();
// E-mail w tokenie wielkimi literami: reguły porównują małymi.
const owner = () => env.authenticatedContext("szefowa", { email: "Szefowa@gmail.com", email_verified: true }).firestore();
const staff = () => env.authenticatedContext("obsluga", { email: "obsluga@gmail.com", email_verified: true }).firestore();
const unverifiedOwner = () => env.authenticatedContext("podszywka", { email: "szefowa@gmail.com", email_verified: false }).firestore();
const fakeClaim = () => env.authenticatedContext("ktos", { email: "ktos@x.pl", email_verified: true, role: "owner" }).firestore();

const stampUpdate = (stamps: number, rewardsRedeemed: number) => ({ stamps, rewardsRedeemed, lastStampAt: serverTimestamp() });

type Db = ReturnType<ReturnType<RulesTestEnvironment["authenticatedContext"]>["firestore"]>;

/** Zmiana karty tak jak w aplikacji: users/{uid} i nowy wpis auditLog w jednym zapisie. */
async function changeCard(
  db: Db,
  actor: string,
  uid: string,
  before: number,
  stamps: number,
  rewardsRedeemed: number,
  audit: Record<string, unknown> = {},
  userExtra: Record<string, unknown> = {},
) {
  const batch = writeBatch(db);
  const auditRef = doc(collection(db, "auditLog"));
  batch.update(doc(db, `users/${uid}`), { ...stampUpdate(stamps, rewardsRedeemed), lastAuditId: auditRef.id, ...userExtra });
  batch.set(auditRef, {
    uid: actor,
    action: "addStamps",
    path: `users/${uid}`,
    stampsBefore: before,
    stampsAfter: stamps,
    rewardsAfter: rewardsRedeemed,
    at: serverTimestamp(),
    ...audit,
  });
  return batch.commit();
}

test("menu czyta każdy, zmienia tylko właściciel", async () => {
  await assertSucceeds(getDoc(doc(guest(), "menuItems/gofr")));
  await assertFails(setDoc(doc(guest(), "menuItems/gofr"), { active: false }));
  await assertFails(updateDoc(doc(customer(), "menuItems/gofr"), { active: false }));
  await assertFails(setDoc(doc(customer(), "promotions/p"), { active: true }));
  await assertFails(setDoc(doc(fakeClaim(), "shop/settings"), { name: "x" }));
  await assertFails(setDoc(doc(unverifiedOwner(), "shop/settings"), { name: "x" }));
  await assertSucceeds(setDoc(doc(owner(), "menuItems/lody"), { categoryId: "rolls", name: { pl: "Lody", en: "Rolls" }, prices: [] }));
  await assertSucceeds(setDoc(doc(owner(), "shop/settings"), { name: "Ice Rolls" }));
  await assertSucceeds(deleteDoc(doc(owner(), "menuItems/lody")));
});

test("obsługa może tylko wyłączyć pozycję", async () => {
  await assertSucceeds(updateDoc(doc(staff(), "menuItems/gofr"), { active: false }));
  await assertFails(updateDoc(doc(staff(), "menuItems/gofr"), { prices: [{ grosze: 1 }] }));
  await assertFails(setDoc(doc(staff(), "categories/x"), { name: { pl: "x" } }));
});

test("rola: każdy widzi tylko swój dokument admins", async () => {
  await assertSucceeds(getDoc(doc(owner(), "admins/szefowa@gmail.com")));
  await assertSucceeds(getDoc(doc(customer(), "admins/ala@example.com")));
  await assertFails(getDoc(doc(customer(), "admins/szefowa@gmail.com")));
  await assertFails(setDoc(doc(customer(), "admins/ala@example.com"), { role: "owner" }));
  await assertFails(setDoc(doc(owner(), "admins/ala@example.com"), { role: "owner" }));
});

test("klient nie dopisze sobie pieczątek", async () => {
  await assertSucceeds(getDoc(doc(customer(), "users/ala")));
  await assertFails(getDoc(doc(customer("ola"), "users/ala")));
  await assertFails(updateDoc(doc(customer(), "users/ala"), stampUpdate(4, 0)));
  await assertFails(changeCard(customer(), "ala", "ala", 3, 4, 0));
  await assertFails(updateDoc(doc(customer(), "users/ala"), { role: "owner" }));
  const profile = { displayName: "Ola", email: "ola@example.com", marketingConsent: false, createdAt: serverTimestamp() };
  await assertFails(setDoc(doc(customer("ola"), "users/ola"), { ...profile, stamps: 10 }));
  await assertSucceeds(setDoc(doc(customer("ola"), "users/ola"), profile));
});

test("zgoda marketingowa zawsze z datą", async () => {
  await assertFails(updateDoc(doc(customer(), "users/ala"), { marketingConsent: true }));
  await assertFails(updateDoc(doc(customer(), "users/ala"), { marketingConsent: true, marketingConsentAt: null }));
  await assertSucceeds(updateDoc(doc(customer(), "users/ala"), { marketingConsent: true, marketingConsentAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(customer(), "users/ala"), { marketingConsentAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(customer(), "users/ala"), { marketingConsent: false, marketingConsentAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(doc(customer(), "users/ala"), { marketingConsent: false, marketingConsentAt: null }));
  await assertSucceeds(updateDoc(doc(customer(), "users/ala"), { displayName: "Alicja" }));
});

test("klient usuwa tylko swoje konto", async () => {
  await assertFails(deleteDoc(doc(customer("ola"), "users/ala")));
  await assertFails(deleteDoc(doc(staff(), "users/ala")));
  await assertFails(deleteDoc(doc(owner(), "users/ala")));
  await assertSucceeds(deleteDoc(doc(customer(), "users/ala")));
});

test("e-mail w nowym profilu musi być ten z tokenu", async () => {
  const profile = { displayName: "Ola", marketingConsent: false, createdAt: serverTimestamp() };
  await assertFails(setDoc(doc(customer("ola"), "users/ola"), { ...profile, email: "szefowa@gmail.com" }));
  await assertFails(setDoc(doc(customer("ola"), "users/ola"), { ...profile, email: null }));
  await assertFails(setDoc(doc(customer("ola"), "users/ola"), profile));
  await assertSucceeds(setDoc(doc(customer("ola"), "users/ola"), { ...profile, email: "ola@example.com" }));
});

test("listy klientów nie pobiera nikt", async () => {
  await assertFails(getDocs(collection(owner(), "users")));
  await assertFails(getDocs(collection(staff(), "users")));
  await assertFails(getDocs(collection(customer(), "users")));
  await assertSucceeds(getDoc(doc(staff(), "users/ala")));
});

test("obsługa dopisuje pieczątki w granicach karty", async () => {
  await assertSucceeds(changeCard(staff(), "obsluga", "ala", 3, 5, 0));
  await assertFails(changeCard(staff(), "obsluga", "ala", 5, 11, 0)); // +6 naraz
  await assertFails(changeCard(owner(), "szefowa", "ala", 5, 4, 1));
  await assertFails(changeCard(owner(), "szefowa", "ala", 5, 2, 0));
  await assertSucceeds(changeCard(owner(), "szefowa", "ala", 5, 10, 0));
  // Nadwyżka ponad pełną kartę przechodzi na następną.
  await assertSucceeds(changeCard(owner(), "szefowa", "ala", 10, 13, 0));
});

test("na koncie najwyżej 30 pieczątek", async () => {
  await env.withSecurityRulesDisabled((ctx) => updateDoc(doc(ctx.firestore(), "users/ala"), { stamps: 28 }));
  await assertFails(changeCard(owner(), "szefowa", "ala", 28, 31, 0));
  await assertSucceeds(changeCard(owner(), "szefowa", "ala", 28, 30, 0));
});

test("zmiana pieczątek bez wpisu w dzienniku jest odrzucana", async () => {
  // Bez wpisu i bez lastAuditId.
  await assertFails(updateDoc(doc(owner(), "users/ala"), stampUpdate(4, 0)));
  // lastAuditId wskazuje wpis, którego nikt nie dodał.
  await assertFails(updateDoc(doc(owner(), "users/ala"), { ...stampUpdate(4, 0), lastAuditId: "nie-ma" }));
  // Wpis z innymi liczbami niż zmiana.
  await assertFails(changeCard(owner(), "szefowa", "ala", 3, 5, 0, { stampsAfter: 4 }));
  await assertFails(changeCard(owner(), "szefowa", "ala", 2, 5, 0));
  // Wpis podpisany cudzym uid albo dla innego klienta.
  await assertFails(changeCard(owner(), "obsluga", "ala", 3, 5, 0));
  await assertFails(changeCard(owner(), "szefowa", "ala", 3, 5, 0, { path: "users/pelna" }));
  // Stary wpis z dziennika nie wystarczy: musi powstać w tym samym zapisie.
  const db = owner();
  const old = doc(collection(db, "auditLog"));
  await assertSucceeds(
    setDoc(old, { uid: "szefowa", action: "x", path: "users/ala", stampsBefore: 3, stampsAfter: 4, rewardsAfter: 0, at: serverTimestamp() }),
  );
  await assertFails(updateDoc(doc(db, "users/ala"), { ...stampUpdate(4, 0), lastAuditId: old.id }));
  // Inne pola przy okazji zmiany karty.
  await assertFails(changeCard(owner(), "szefowa", "ala", 3, 5, 0, {}, { displayName: "Hack" }));
});

test("nagroda tylko z pełnej karty", async () => {
  await assertFails(changeCard(owner(), "szefowa", "ala", 3, 0, 1));
  await assertFails(changeCard(owner(), "szefowa", "pelna", 10, 0, 3));
  await assertSucceeds(changeCard(owner(), "szefowa", "pelna", 10, 0, 2));
});

test("nagroda zdejmuje 10, nadwyżka zostaje", async () => {
  await env.withSecurityRulesDisabled((ctx) => updateDoc(doc(ctx.firestore(), "users/pelna"), { stamps: 13 }));
  await assertFails(changeCard(owner(), "szefowa", "pelna", 13, 0, 2)); // nadwyżka by przepadła
  await assertFails(changeCard(owner(), "szefowa", "pelna", 13, 4, 2));
  await assertSucceeds(changeCard(owner(), "szefowa", "pelna", 13, 3, 2));
});

test("dziennik zmian", async () => {
  const entry = (uid: string) => ({ uid, action: "x", path: "/", at: serverTimestamp() });
  await assertSucceeds(addDoc(collection(owner(), "auditLog"), entry("szefowa")));
  await assertFails(addDoc(collection(owner(), "auditLog"), entry("ktos")));
  await assertFails(addDoc(collection(customer(), "auditLog"), entry("ala")));
  await assertFails(getDoc(doc(staff(), "auditLog/a")));
});

test("grafik: układa właściciel, widzi obsługa, klient nic", async () => {
  const week = { shifts: [{ workerId: "ola", weekday: 0, start: "11:00", end: "16:00" }] };
  await assertSucceeds(setDoc(doc(owner(), "workers/ola"), { name: "Ola", colorIndex: 2, sortOrder: 0 }));
  await assertSucceeds(setDoc(doc(owner(), "schedule/2026-12-21"), week));
  await assertSucceeds(getDoc(doc(staff(), "schedule/2026-12-21")));
  await assertSucceeds(getDocs(collection(staff(), "workers")));
  await assertFails(setDoc(doc(staff(), "schedule/2026-12-21"), { shifts: [] }));
  await assertFails(setDoc(doc(staff(), "workers/kuba"), { name: "Kuba", colorIndex: 1, sortOrder: 0 }));
  await assertFails(getDoc(doc(customer(), "schedule/2026-12-21")));
  await assertFails(getDocs(collection(guest(), "workers")));
  await assertFails(setDoc(doc(owner(), "schedule/zly-tydzien"), week));
  await assertFails(setDoc(doc(owner(), "schedule/2026-12-28"), { ...week, extra: true }));
  await assertFails(setDoc(doc(owner(), "workers/x"), { name: "x".repeat(41), colorIndex: 0 }));
  await assertSucceeds(deleteDoc(doc(owner(), "workers/ola")));
  await assertFails(deleteDoc(doc(staff(), "schedule/2026-12-21")));
});

test("wszystko inne zamknięte", async () => {
  await assertFails(getDoc(doc(owner(), "private/x")));
  await assertFails(setDoc(doc(customer(), "stickers/lada-1"), { revoked: false }));
});
